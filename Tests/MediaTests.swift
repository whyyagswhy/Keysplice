import AVFoundation
import XCTest

@MainActor final class MediaTests: XCTestCase {
    func movie(_ name: String) throws -> URL {
        try XCTUnwrap(Bundle(for: Self.self).url(forResource: name, withExtension: "mp4"))
    }

    func clip(_ name: String) async throws -> Clip {
        try await Decoder.read(movie(name))
    }

    func folder() throws -> URL {
        let url = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
            .appendingPathComponent(".work/TestOutput/" + UUID().uuidString)
        try FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
        return url
    }

    func rgb(_ im: CGImage?, _ x: Int, _ y: Int) throws -> [Int] {
        let image = try XCTUnwrap(im)
        let pixels = try XCTUnwrap(image.dataProvider?.data) as Data
        let i = y * image.bytesPerRow + x * 4
        return [Int(pixels[i + 2]), Int(pixels[i + 1]), Int(pixels[i])]
    }

    func checkCorners(_ image: CGImage?) throws {
        func color(_ x: Int, _ y: Int, _ target: [Int], line: UInt = #line) throws {
            let value = try rgb(image, x, y)
            XCTAssertTrue(
                zip(value, target).allSatisfy { abs($0 - $1) < 20 },
                "\(x),\(y) expected \(target) got \(value)", line: line)
        }
        try color(24, 48, [0, 128, 0])
        try color(72, 48, [0, 0, 255])
        try color(24, 144, [255, 0, 0])
        try color(72, 144, [255, 255, 255])
    }

    func testPortraitRespectsDisplayMatrix() async throws {
        let study = try await clip("Portrait")
        XCTAssertEqual(study.size, PixelSize(width: 96, height: 192))
        let area = try XCTUnwrap(study.suggestions.first)
        XCTAssertGreaterThan(area.box.midX, 48)
        XCTAssertGreaterThan(area.box.midY, 96)
        try checkCorners(study.frames.last?.makeImage(study.size))
    }

    func testSubthresholdChangesStillUpdateTheMotionReferenceAcrossHolds() throws {
        let size = PixelSize(width: 64, height: 64)
        var bank = FrameBank(size: size, transform: .identity, rate: 30)
        var buffer: CVPixelBuffer?
        let result = CVPixelBufferCreate(
            nil, size.width, size.height, kCVPixelFormatType_32BGRA, nil, &buffer)
        XCTAssertEqual(result, kCVReturnSuccess)
        let pixel = try XCTUnwrap(buffer)
        func fill(_ value: UInt8) throws {
            XCTAssertEqual(CVPixelBufferLockBaseAddress(pixel, []), kCVReturnSuccess)
            defer { CVPixelBufferUnlockBaseAddress(pixel, []) }
            let bytes = try XCTUnwrap(CVPixelBufferGetBaseAddress(pixel))
            memset(bytes, Int32(value), CVPixelBufferGetBytesPerRow(pixel) * size.height)
        }
        // The first two increases stay below the motion threshold. Only a true
        // repeat may skip sampling, or the later increase will look too large.
        let levels: [UInt8] = [0, 7, 7, 15, 15, 24]
        for (index, level) in levels.enumerated() {
            try fill(level)
            try bank.ingest(pixel, time: Double(index) / 30)
        }
        XCTAssertEqual(bank.frames.map { $0.byteCount == 0 }, [false, false, true, false, true, false])
        let box = PixelBox(x: 0, y: 0, width: size.width, height: size.height)
        let area = try XCTUnwrap(bank.field.movement(in: box))
        XCTAssertEqual(area.energy, [0, 0, 0, 0, 0, 1])
        XCTAssertEqual(area.first, 4)
        XCTAssertEqual(area.last, 5)
    }

    func testSparseTimesAreHeld() async throws {
        let study = try await clip("Sparse")
        XCTAssertEqual(study.rate, 30)
        XCTAssertEqual(study.frames.count, 43)
        XCTAssertEqual(study.suggestions.map(\.first), [14])
        XCTAssertEqual(study.suggestions.map(\.last), [34])
        XCTAssertTrue(study.frames[0].tiles[0] === study.frames[14].tiles[0])
        let full = PixelBox(x: 0, y: 0, width: study.size.width, height: study.size.height)
        let motion = try XCTUnwrap(study.field.movement(in: full))
        XCTAssertEqual(motion.energy.count, study.frames.count)
        XCTAssertEqual(motion.energy[17], 0)
    }

    func testFourKScalingAndSourceBounds() async throws {
        let study = try await clip("Cinema")
        XCTAssertEqual(study.original, PixelSize(width: 3840, height: 2160))
        XCTAssertEqual(study.size, PixelSize(width: 1600, height: 900))
        XCTAssertEqual(study.rate, 24)
        XCTAssertEqual(study.frames.count, 12)
        let body = try XCTUnwrap(study.suggestions.first)
        XCTAssertEqual(body.first, 5)
        let source = body.box.scaled(from: study.size, to: study.original)
        XCTAssertTrue(source.x <= 100 && source.y <= 200 && source.right >= 1000 && source.bottom >= 1600)
    }

    func testSteadyClipAndInterfaceRows() async throws {
        let still = try await clip("Still")
        XCTAssertTrue(still.suggestions.isEmpty)
        XCTAssertNil(still.field.movement(in: .init(x: 0, y: 0, width: 100, height: 60)))
        XCTAssertEqual(still.frames.dropFirst().reduce(0) { $0 + $1.byteCount }, 0)
        let rows = try await clip("Steps")
        XCTAssertEqual(rows.suggestions.map(\.first), [5, 17, 29, 41])
        XCTAssertEqual(rows.suggestions.map(\.last), [7, 19, 31, 43])
        XCTAssertEqual(rows.field.suggestions(maximum: 2).count, 2)
        XCTAssertNil(rows.field.movement(in: .init(x: -1, y: 0, width: 200, height: 30)))
    }

    func testBundledExamplesAreSeparatedWithoutMetadata() async throws {
        for (name, count, starts) in [("Kinetic", 168, [9, 37, 68, 97]), ("Delivery", 158, [9, 29, 104])] {
            let item = try await clip(name)
            XCTAssertEqual(item.rate, 60)
            XCTAssertEqual(item.frames.count, count)
            XCTAssertEqual(item.suggestions.map(\.first), starts)
            for (i, movement) in item.suggestions.enumerated() {
                XCTAssertTrue(movement.box.isInside(item.size))
                XCTAssertEqual(movement.trace(columns: 56).max(), 1)
                for other in item.suggestions.dropFirst(i + 1) { XCTAssertFalse(movement.box.intersects(other.box)) }
            }
        }
    }
}
