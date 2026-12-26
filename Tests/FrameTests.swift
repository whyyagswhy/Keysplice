import Compression
import XCTest

final class FrameTests: XCTestCase {
    private func heldClip(value: UInt8 = 42) -> Clip {
        // Six tiles, including partial tiles at both edges. Only the last tile changes first.
        let size = PixelSize(width: 131, height: 69)
        let encoder = TileEncoder(size)
        let scratch = UnsafeMutableRawPointer.allocate(
            byteCount: max(1, compression_encode_scratch_buffer_size(COMPRESSION_LZ4)), alignment: 64)
        defer { scratch.deallocate() }
        var bytes = Data(repeating: 255, count: size.pixels * 4)
        func frame() -> Picture {
            bytes.withUnsafeBytes { encoder.store($0.baseAddress!, scratch: scratch) }
        }
        let first = frame()
        let initialHold = frame()
        bytes[bytes.count - 4] = value
        let changed = frame()
        let hold = frame()
        bytes[0] = 0
        let final = frame()
        let finalHold = frame()
        let incomplete = Picture(tiles: Array(final.tiles.dropLast()), byteCount: 0)
        // Insert another copy of a nonzero-byte picture, as the decoder does for a gap in timestamps.
        let frames = [first, initialHold, changed, changed, hold, final, finalHold, incomplete]
        return Clip(
            url: URL(fileURLWithPath: "/held.mp4"), size: size, original: size, rate: 60,
            frames: frames, field: MotionField(size: size), suggestions: [])
    }

    func testSourceCacheHandlesHoldsSkippedChangesAndBackwardSeeks() throws {
        let clip = heldClip()
        let painter = Painter(clip)
        let start = try XCTUnwrap(painter.source(at: 0))
        XCTAssertTrue(start === painter.source(at: 1))
        let changed = try XCTUnwrap(painter.source(at: 4))
        XCTAssertFalse(changed === start)
        XCTAssertTrue(changed === painter.source(at: 4))
        XCTAssertTrue(changed === painter.source(at: 3))
        XCTAssertTrue(changed === painter.source(at: 2))
        let final = try XCTUnwrap(painter.source(at: 6))
        XCTAssertFalse(final === changed)
        XCTAssertNil(painter.source(at: -1))
        XCTAssertNil(painter.source(at: clip.frames.count))
        XCTAssertNil(painter.source(at: 7))
        XCTAssertTrue(final === painter.source(at: 5))
        XCTAssertTrue(start === painter.source(at: 0))
        for index in [6, 1, 4, 5, 2, 3, 0, 4, 1, 5, 6] {
            let expected = try XCTUnwrap(clip.frames[index].makeImage(clip.size)?.dataProvider?.data)
            let actual = try XCTUnwrap(painter.source(at: index)?.dataProvider?.data)
            XCTAssertEqual(actual as Data, expected as Data, "frame \(index)")
        }
    }

    func testSourceCacheDoesNotCrossComparisonOrClipBoundaries() throws {
        let clip = heldClip()
        let painter = Painter(clip)
        let box = PixelBox(x: 0, y: 0, width: clip.size.width, height: clip.size.height)
        let area = Movement(box: box, first: 2, last: 4, energy: Array(repeating: 1, count: clip.frames.count))
        var state = Arrangement(areas: [area])
        state.take.strike(0, frame: 0, rate: clip.rate)
        let source = try XCTUnwrap(painter.source(at: 5))
        let take = try XCTUnwrap(painter.composite(state, at: 5))
        XCTAssertNotEqual(source.dataProvider?.data as Data?, take.dataProvider?.data as Data?)
        XCTAssertTrue(source === painter.source(at: 5))
        XCTAssertTrue(take === painter.composite(state, at: 5))

        let replacement = heldClip(value: 127)
        let other = try XCTUnwrap(Painter(replacement).source(at: 5))
        XCTAssertNotEqual(source.dataProvider?.data as Data?, other.dataProvider?.data as Data?)
    }

    func testSourceRetainsOldImagesAndRollsBackInvalidPartialFrames() throws {
        let size = PixelSize(width: 139, height: 197)
        let encoder = TileEncoder(size)
        let scratch = UnsafeMutableRawPointer.allocate(
            byteCount: max(1, compression_encode_scratch_buffer_size(COMPRESSION_LZ4)), alignment: 64)
        defer { scratch.deallocate() }
        var pixels = Data(repeating: 255, count: size.pixels * 4)
        var expected = [Data]()
        func picture() -> Picture {
            expected.append(pixels)
            return pixels.withUnsafeBytes { encoder.store($0.baseAddress!, scratch: scratch) }
        }
        var frames = [picture()]
        pixels[pixels.count - 4] = 0
        frames.append(picture())
        for y in 63...64 {
            for x in 63...64 { pixels[(y * size.width + x) * 4 + 2] = 0 }
        }
        frames.append(picture())
        frames.append(picture())
        pixels = Data(repeating: 0, count: pixels.count)
        frames.append(picture())

        // A real first-tile change followed by a malformed last tile must publish neither change.
        var broken = frames[2].tiles
        broken[0] = frames[4].tiles[0]
        broken[broken.count - 1] = pixels.withUnsafeBytes {
            Picture.Tile(raw: $0.baseAddress!, length: 1, scratch: scratch)
        }
        frames.append(Picture(tiles: broken, byteCount: 0))
        for tile in [frames[0].tiles[0], frames[4].tiles[0]] {
            frames.append(Picture(tiles: frames[2].tiles + [tile], byteCount: 0))
        }
        let clip = Clip(
            url: URL(fileURLWithPath: #filePath), size: size, original: size, rate: 60, frames: frames,
            field: MotionField(size: size), suggestions: [])
        let painter = Painter(clip)
        let cached = try XCTUnwrap(painter.source(at: 2))
        XCTAssertNil(frames[5].makeImage(size))
        XCTAssertNil(painter.source(at: 5))
        XCTAssertTrue(cached === painter.source(at: 3))
        var held = [(Int, CGImage)]()
        for i in [0, 1, 2, 3, 1, 4, 2, 1, 0] {
            held.append((i, try XCTUnwrap(painter.source(at: i))))
        }
        for (i, image) in held {
            XCTAssertEqual(try XCTUnwrap(image.dataProvider?.data) as Data, expected[i])
        }
        XCTAssertEqual(try XCTUnwrap(cached.dataProvider?.data) as Data, expected[2])
        for i in [6, 7] {
            // Preserve the full decoder's behavior for a tile beyond the raster.
            let direct = try XCTUnwrap(frames[i].makeImage(size)?.dataProvider?.data)
            XCTAssertEqual(try XCTUnwrap(painter.source(at: i)?.dataProvider?.data) as Data, direct as Data)
        }
    }

    func testTilesHandleNoiseCompressionSharingAndFringes() throws {
        let size = PixelSize(width: 139, height: 197)
        let encoder = TileEncoder(size)
        let workspace = UnsafeMutableRawPointer.allocate(
            byteCount: max(1, compression_encode_scratch_buffer_size(COMPRESSION_LZ4)), alignment: 64)
        defer { workspace.deallocate() }
        var bytes = Data(repeating: 0, count: size.pixels * 4)
        var sequence = UInt32(4131)
        for i in 0..<(size.pixels * 4) {
            sequence = sequence &* 1_664_525 &+ 1_013_904_223
            bytes[i] = UInt8(sequence >> 24)
        }
        func encode(_ data: Data) -> Picture {
            data.withUnsafeBytes { encoder.store($0.baseAddress!, scratch: workspace) }
        }
        func assertEqual(_ image: Picture, _ bytes: Data) throws {
            let copy = try XCTUnwrap(image.makeImage(size)?.dataProvider?.data) as Data
            XCTAssertEqual(copy, bytes)
        }
        let first = encode(bytes)
        XCTAssertEqual(first.tiles.count, 12)
        XCTAssertTrue(first.byteCount >= bytes.count * 9 / 10)
        try assertEqual(first, bytes)
        let twin = encode(bytes)
        XCTAssertEqual(twin.byteCount, 0)
        XCTAssertTrue(zip(first.tiles, twin.tiles).allSatisfy { $0 === $1 })
        bytes[bytes.count - 1] ^= 1
        let changed = encode(bytes)
        try assertEqual(changed, bytes)
        XCTAssertEqual(zip(first.tiles, changed.tiles).filter { $0 !== $1 }.count, 1)
        XCTAssertTrue(first.tiles[0] === changed.tiles[0])
        XCTAssertFalse(first.tiles[11] === changed.tiles[11])
        let simple = Data(repeating: 44, count: bytes.count)
        let still = encode(simple)
        XCTAssertLessThan(still.byteCount, bytes.count / 5)
        try assertEqual(still, simple)
        try assertEqual(changed, bytes)
        XCTAssertNil(Picture(tiles: [], byteCount: 0).makeImage(size))
    }

    func testFieldRejectsNoiseAndFindsDiscreteChange() throws {
        let size = PixelSize(width: 320, height: 180)
        var field = MotionField(size: size)
        var data = Data(repeating: 0, count: size.pixels * 4)
        func append(_ pixels: Data) throws {
            try pixels.withUnsafeBytes { raw in
                try field.append(UnsafeMutableRawPointer(mutating: raw.baseAddress!), rowBytes: size.width * 4)
            }
        }
        try append(data)
        data = Data(repeating: 7, count: data.count)
        try append(data)
        XCTAssertTrue(field.suggestions().isEmpty)
        for y in 30..<90 {
            for x in 185..<250 { data[(y * size.width + x) * 4 + 2] = 180 }
        }
        try append(data)
        field.repeatPrevious()
        let motion = try XCTUnwrap(field.suggestions().first)
        XCTAssertEqual(motion.first, 1)
        XCTAssertEqual(motion.last, 3)
        XCTAssertEqual(motion.energy, [0, 0, 1, 0])
        XCTAssertTrue(motion.box.x <= 185 && motion.box.right >= 250)
        XCTAssertNil(field.movement(in: .init(x: 30, y: 0, width: 45, height: 90)))
    }

    func testLongChainStillFormsOneAreaAndFourKeyLimit() throws {
        let size = PixelSize(width: 640, height: 360)
        var field = MotionField(size: size)
        var pixels = Data(repeating: 0, count: size.pixels * 4)
        try pixels.withUnsafeMutableBytes { raw in
            let p = raw.baseAddress!
            try field.append(p, rowBytes: 2560)
            for x in stride(from: 24, to: 590, by: 100) {
                for y in 100..<195 { memset(p.advanced(by: (y * 640 + x) * 4), 255, 60 * 4) }
            }
            try field.append(p, rowBytes: 2560)
            XCTAssertEqual(field.suggestions().count, 4)
            XCTAssertEqual(field.suggestions(maximum: 6).count, 6)
            for y in 100..<110 { memset(p.advanced(by: y * 2560), 255, 2560) }
            try field.append(p, rowBytes: 2560)
            XCTAssertEqual(field.suggestions().count, 1)
        }
    }

    func testRegionSumsMatchEveryCellAtCropEdgesAndInGaps() throws {
        let columns = 9
        let rows = 7
        var peaks = [UInt16](repeating: 0, count: columns * rows)
        var reference = peaks
        XCTAssertNil(MotionGrid(peaks, columns: columns, peaks: &peaks))
        for pattern in 0..<4 {
            var cells = [UInt16](repeating: 0, count: columns * rows)
            for i in cells.indices {
                let x = i % columns
                let y = i / columns
                switch pattern {
                case 0 where x == 7 && y == 1: cells[i] = 1
                case 1 where x >= 2 && x < 7 && y >= 2 && y < 6:
                    cells[i] = i.isMultiple(of: 2) ? 0 : UInt16(i + 1)
                case 2 where y == 2 || y == 5: cells[i] = 2_223
                case 3: cells[i] = UInt16((271 * i) % 2_224)
                default: break
                }
                reference[i] = max(reference[i], cells[i])
            }
            let grid = try XCTUnwrap(MotionGrid(cells, columns: columns, peaks: &peaks))
            XCTAssertEqual(peaks, reference)
            for y0 in 0..<rows {
                for y1 in (y0 + 1)...rows {
                    for x0 in 0..<columns {
                        for x1 in (x0 + 1)...columns {
                            var expected = 0
                            for y in y0..<y1 {
                                for x in x0..<x1 { expected += Int(cells[y * columns + x]) }
                            }
                            XCTAssertEqual(grid.sum(x0: x0, y0: y0, x1: x1, y1: y1), expected)
                        }
                    }
                }
            }
        }
    }

    func testRegionCrossingWordBoundaries() throws {
        // A single row can cross 65,535. Crops that cross these boundaries still sum exactly.
        for tail in 14...16 {
            let row = [UInt16](repeating: 2_184, count: 30) + [UInt16(tail)]
            var peaks = [UInt16](repeating: 0, count: row.count * 2)
            let grid = try XCTUnwrap(MotionGrid(row + row, columns: row.count, peaks: &peaks))
            XCTAssertEqual(grid.sum(x0: 0, y0: 0, x1: 31, y1: 1), 65_520 + tail)
            XCTAssertEqual(grid.sum(x0: 0, y0: 1, x1: 31, y1: 2), 65_520 + tail)
            XCTAssertEqual(grid.sum(x0: 1, y0: 0, x1: 31, y1: 2), (65_520 - 2_184 + tail) * 2)
        }
    }

    func testRegionMaximumAndOffCenterSubrectangles() throws {
        let side = 120
        var peaks = [UInt16](repeating: 0, count: side * side)
        var cells = [UInt16](repeating: 2_223, count: peaks.count)
        let full = try XCTUnwrap(MotionGrid(cells, columns: side, peaks: &peaks))
        XCTAssertEqual(full.sum(x0: 0, y0: 0, x1: side, y1: side), side * side * 2_223)
        for i in cells.indices { cells[i] = UInt16((i * 641 + 7) % 2_224) }
        let grid = try XCTUnwrap(MotionGrid(cells, columns: side, peaks: &peaks))
        for i in 0..<80 {
            let left = 13 * i % 60
            let top = 31 * i % 60
            let right = side - 37 * i % 60
            let bottom = side - 23 * i % 60
            var expected = 0
            for y in top..<bottom {
                for x in left..<right { expected += Int(cells[y * side + x]) }
            }
            XCTAssertEqual(grid.sum(x0: left, y0: top, x1: right, y1: bottom), expected)
        }
    }

    func testFaintChangesBelowSuggestionThresholdStillDriveManualAreas() throws {
        let size = PixelSize(width: 103, height: 57)
        var field = MotionField(size: size)
        for intensity: UInt8 in [0, 9, 28] {
            var pixels = [UInt8](repeating: intensity, count: size.pixels * 4)
            try pixels.withUnsafeMutableBytes { try field.append($0.baseAddress!, rowBytes: size.width * 4) }
            if intensity == 9 {
                XCTAssertTrue(field.suggestions().isEmpty)
                field.repeatPrevious()
            }
        }
        field.repeatPrevious()
        let box = PixelBox(x: 1, y: 2, width: 102, height: 55)
        let motion = try XCTUnwrap(field.movement(in: box))
        XCTAssertEqual(motion.box, box)
        XCTAssertEqual(motion.first, 0)
        XCTAssertEqual(motion.last, 4)
        XCTAssertEqual(motion.energy, [0, (Float(1) / 11).squareRoot(), 0, 1, 0])
    }
}
