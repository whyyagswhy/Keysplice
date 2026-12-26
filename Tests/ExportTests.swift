import AVFoundation
import Compression
import XCTest

extension MediaTests {
    private func perform(_ keys: [(Int, Int)], in clip: Clip) -> Arrangement {
        var state = Arrangement(areas: clip.suggestions)
        for (index, time) in keys {
            state.take.strike(index, frame: time, rate: clip.rate)
        }
        return state
    }

    func testDecodedBadInputAndLimits() async throws {
        func reject(_ url: URL, _ expected: ClipError, line: UInt = #line) async {
            do {
                _ = try await Decoder.read(url)
                XCTFail("Unexpectedly decoded \(url.lastPathComponent)", line: line)
            } catch {
                XCTAssertEqual((error as? ClipError) ?? .unreadable, expected, line: line)
            }
        }
        let work = try folder()
        let bad = work.appendingPathComponent("flat.mp4")
        try Data("invalid".utf8).write(to: bad)
        let large = work.appendingPathComponent("large.mov")
        try Data().write(to: large)
        let handle = try FileHandle(forWritingTo: large)
        try handle.truncate(atOffset: 800_000_001)
        try handle.close()
        defer { try? FileManager.default.removeItem(at: large) }
        await reject(bad, .unreadable)
        await reject(work.appendingPathComponent("missing.mp4"), .cannotRead)
        await reject(work.appendingPathComponent("wrong.png"), .unsupported)
        await reject(URL(string: "https://example.invalid/video.mp4")!, .unsupported)
        await reject(large, .fileLimit)
        await reject(try movie("Wide"), .unusableSize)
        await reject(try movie("Long"), .tooLong)
        await reject(try movie("Single"), .tooShort)
        await reject(try movie("Silence"), .noVideo)
    }

    func testTransferredAreaPixelsWhileOtherAreasWait() async throws {
        let source = try await clip("Steps")
        let painter = Painter(source)
        let state = perform([(3, 0), (0, 5), (3, 12)], in: source)
        XCTAssertNil(painter.source(at: -1))
        XCTAssertNil(painter.source(at: source.frames.count))
        let start = try XCTUnwrap(painter.source(at: 0)?.dataProvider?.data) as Data
        for time in [0, 1, 3, 7, 11, 12, 13, 14, 19, 1024, 3] {
            let image = try XCTUnwrap(painter.composite(state, at: time))
            let actual = try XCTUnwrap(image.dataProvider?.data) as Data
            var expected = start
            let rows = state.take.sources(at: time, in: state.areas)
            for (i, position) in rows.enumerated() where position != 0 {
                let box = state.areas[i].box
                let pixels = try XCTUnwrap(painter.source(at: position)?.dataProvider?.data) as Data
                for row in box.y..<box.bottom {
                    let a = (row * source.size.width + box.x) * 4
                    let b = a + box.width * 4
                    expected.replaceSubrange(a..<b, with: pixels[a..<b])
                }
            }
            XCTAssertEqual(expected, actual, "Mismatch at \(time)")
            XCTAssertTrue(image === painter.composite(state, at: time))
        }
        let black = try rgb(painter.composite(state, at: 2), 100, 80)
        let bright = try rgb(painter.composite(state, at: 2), 520, 260)
        XCTAssertLessThan(black.max()!, 10)
        XCTAssertGreaterThan(bright[0], 235)
        XCTAssertGreaterThan(bright[1], 235)
        XCTAssertLessThan(bright[2], 20)
    }

    func testSilentExportRoundTripsWithExactTiming() async throws {
        let study = try await clip("Steps")
        let state = perform([(2, 0), (0, 5), (3, 5), (1, 14), (2, 22)], in: study)
        let file = try folder().appendingPathComponent("round trip.mp4")
        try await MovieExport.write(state, clip: study, to: file)
        let result = try await Decoder.read(file)
        let audio = try await AVURLAsset(url: file).loadTracks(withMediaType: .audio)
        XCTAssertTrue(audio.isEmpty)
        XCTAssertEqual(result.size, study.size)
        XCTAssertEqual(result.rate, study.rate)
        XCTAssertEqual(result.frames.count, state.take.end(state.areas, rate: study.rate))
        let preview = Painter(study)
        let encoded = Painter(result)
        var worst = 0.0
        for i in 0..<result.frames.count {
            let a = try XCTUnwrap(preview.composite(state, at: i)?.dataProvider?.data)
            let b = try XCTUnwrap(encoded.source(at: i)?.dataProvider?.data)
            let p = try XCTUnwrap(CFDataGetBytePtr(a))
            let q = try XCTUnwrap(CFDataGetBytePtr(b))
            var error = 0
            var count = 0
            for j in stride(from: 0, to: CFDataGetLength(a), by: 4 * 13) {
                for k in 0...2 { error += abs(Int(p[j + k]) - Int(q[j + k])) }
                count += 3
            }
            worst = max(worst, Double(error) / Double(count))
        }
        XCTAssertLessThan(worst, 6.0)
    }

    func testRotatedExportPreservesOrientation() async throws {
        let study = try await clip("Portrait")
        let state = perform([(0, 0)], in: study)
        let file = try folder().appendingPathComponent("rotation.mp4")
        try await MovieExport.write(state, clip: study, to: file)
        let output = try await Decoder.read(file)
        XCTAssertEqual(output.size, study.size)
        try checkCorners(output.frames.last?.makeImage(output.size))
    }

    func testExportGuardrailsAndCleanup() async throws {
        let study = try await clip("Delivery")
        let state = perform([(0, 0), (1, 1)], in: study)
        let work = try folder()
        let file = work.appendingPathComponent("existing.mp4")
        let sentinel = Data("Other work".utf8)
        try sentinel.write(to: file)
        do {
            try await MovieExport.write(state, clip: study, to: file)
            XCTFail("Overwrote an existing destination")
        } catch MovieExport.Failure.exists {}
        XCTAssertEqual(try Data(contentsOf: file), sentinel)
        do {
            try await MovieExport.write(state, clip: study, to: work.appendingPathComponent("other.mov"))
            XCTFail("Unexpected output container")
        } catch MovieExport.Failure.invalid {}
        do {
            try await MovieExport.write(Arrangement(areas: study.suggestions), clip: study, to: file)
            XCTFail("Empty output")
        } catch MovieExport.Failure.empty {}
        let cancel = work.appendingPathComponent("cancel.mp4")
        let job = Task {
            try await MovieExport.write(state, clip: study, to: cancel) { fraction in
                if fraction > 0.05 { withUnsafeCurrentTask { $0?.cancel() } }
            }
        }
        do {
            try await job.value
            XCTFail("Export finished after cancellation")
        } catch is CancellationError {}
        XCTAssertEqual(try FileManager.default.contentsOfDirectory(atPath: work.path), ["existing.mp4"])
    }

    func testCueSheetAccountsForChordsHoldsAndRetriggers() async throws {
        let study = try await clip("Steps")
        let state = perform([(0, 0), (2, 0), (0, 9), (3, 10)], in: study)
        let text = TimingSheet.text(for: state, clip: study)
        XCTAssertTrue(text.contains("640 × 360 px at 30 fps"))
        XCTAssertTrue(text.contains("Start at 0 ms, 300 ms"))
        XCTAssertTrue(text.contains("Unplayed. Stays on the first frame."))
        XCTAssertTrue(text.contains("Change compares each tap with that key's first cue in the original."))
        XCTAssertTrue(text.contains("Earlier taps show a minus sign, later ones a plus."))
        XCTAssertTrue(text.contains("(\(state.take.end(state.areas,rate:study.rate)) frames)"))
        let rows = text.components(separatedBy: "\n").filter { $0.hasPrefix(" ") && !$0.contains("Source") }
        XCTAssertEqual(rows.count, 5)
        XCTAssertEqual(Set(rows.map(\.count)).count, 1)
        let fields = rows.map { $0.split(separator: " ").joined(separator: " ") }
        XCTAssertEqual(fields.first, "Time Key Change Frame")
        XCTAssertTrue(fields.contains("300 ms A +133 ms 9"))
        XCTAssertTrue(fields.contains("0 ms A -167 ms 0"))
        XCTAssertTrue(fields.contains("0 ms D -967 ms 0"))
        XCTAssertTrue(fields.contains { $0.hasPrefix("333 ms F ") && $0.hasSuffix(" 10") })
        XCTAssertFalse(text.contains(study.url.deletingLastPathComponent().path))
    }

    func testReadingCanBeCancelled() async throws {
        let url = try movie("Delivery")
        let task = Task {
            try await Decoder.read(url) { fraction in
                if fraction > 0 { withUnsafeCurrentTask { $0?.cancel() } }
            }
        }
        do {
            _ = try await task.value
            XCTFail("An interrupted open cannot become the current clip")
        } catch is CancellationError {}
    }
}

extension MediaTests {
    func testCompositeReusesOnlyMatchingAreaTiles() async throws {
        let size = PixelSize(width: 137, height: 131)
        let encoder = TileEncoder(size)
        let scratch = UnsafeMutableRawPointer.allocate(
            byteCount: max(1, compression_encode_scratch_buffer_size(COMPRESSION_LZ4)), alignment: 64)
        defer { scratch.deallocate() }
        let white = Data(repeating: 255, count: size.pixels * 4)
        var pixels = white
        func store() -> Picture {
            pixels.withUnsafeBytes { encoder.store($0.baseAddress!, scratch: scratch) }
        }
        var frames = [store()]
        pixels[(62 * size.width + 62) * 4] = 0
        let leftOnly = pixels
        frames.append(store())
        pixels[(130 * size.width + 136) * 4] = 0
        let both = pixels
        frames.append(store())
        pixels[(64 * size.width + 64) * 4] = 0
        frames.append(store())
        frames.append(store())
        frames.append(Picture(tiles: [], byteCount: 0))
        let study = Clip(
            url: try movie("Steps"), size: size, original: size, rate: 60, frames: frames,
            field: MotionField(size: size), suggestions: [])
        let painter = Painter(study)
        let left = PixelBox(x: 61, y: 62, width: 4, height: 3)
        let corner = PixelBox(x: 134, y: 128, width: 3, height: 3)
        func region(_ box: PixelBox, starting first: Int = 1) -> Movement {
            Movement(box: box, first: first, last: max(first, 4), energy: [])
        }
        func solo(_ area: Movement) -> Arrangement {
            var score = Arrangement(areas: [area])
            score.take.strike(0, frame: 0, rate: 60)
            return score
        }
        func buffer(_ score: Arrangement, _ frame: Int) throws -> Data {
            try XCTUnwrap(painter.composite(score, at: frame)?.dataProvider?.data) as Data
        }

        let one = solo(region(left))
        let start = try XCTUnwrap(painter.composite(one, at: 0))
        // A pixel changed elsewhere in the clip. The area spans four tiles.
        XCTAssertTrue(painter.composite(one, at: 1) === start)
        XCTAssertEqual(try buffer(one, 1), leftOnly)
        let changed = try XCTUnwrap(painter.composite(one, at: 2))
        XCTAssertFalse(changed === start)
        XCTAssertTrue(painter.composite(one, at: 3) === changed)
        XCTAssertEqual(try buffer(one, 0), leftOnly)
        XCTAssertEqual(try buffer(solo(region(corner)), 0), white)

        var two = Arrangement(areas: [region(left), region(corner, starting: 2)])
        two.take.strike(0, frame: 0, rate: 60)
        two.take.strike(1, frame: 1, rate: 60)
        XCTAssertEqual(try buffer(two, 1), both)
        XCTAssertEqual(try buffer(two, 0), leftOnly)
        XCTAssertEqual(try buffer(two, 2), pixels)
        XCTAssertEqual(try buffer(two, -1), white)
        XCTAssertEqual(try buffer(two, 1), both)

        // A missing tile list or invalid frame index must not serve the prior image.
        XCTAssertEqual(try buffer(one, 1), leftOnly)
        for index in [5, 6] {
            XCTAssertNil(painter.composite(solo(region(left, starting: index)), at: 0))
        }
        XCTAssertEqual(try buffer(one, 1), leftOnly)
    }
}
