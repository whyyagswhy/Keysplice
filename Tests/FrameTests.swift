import Compression
import XCTest

final class FrameTests: XCTestCase {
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
}
