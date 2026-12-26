import Compression
import CoreGraphics
import Foundation

enum ClipError: LocalizedError {
    case unsupported, tooLong, unusableSize, fileLimit, tooLarge, tooShort, unreadable, noVideo, timeout
    case writing, missingExample, noMotion, cannotRead

    var errorDescription: String? {
        switch self {
        case .unsupported: "Choose a MOV, MP4 or M4V file on your Mac."
        case .tooLong: "Trim this recording to 8 seconds or less."
        case .unusableSize: "Use a clip whose width and height are each 32 to 5,120 pixels."
        case .fileLimit: "This file is over 800 MB. Trim the clip or choose a smaller file."
        case .tooLarge: "This clip needs too much memory. Try a shorter clip or a lower resolution."
        case .tooShort: "This clip is too short. Choose a video with at least two frames."
        case .unreadable: "Keysplice couldn't read the video. Try exporting a copy as H.264."
        case .noVideo: "This file has no video track."
        case .timeout: "The clip took too long to open. Try a shorter copy saved on this Mac."
        case .writing: "Check that you can save to this folder and have enough space on the disk."
        case .missingExample: "The demo movie is missing. Open another clip."
        case .noMotion: "Keysplice couldn't find any movement. Try a clip with a steady background."
        case .cannotRead: "Keysplice can't access this file. Try a copy in a folder you can open."
        }
    }
}

/// Each frame points directly to its tiles. Unchanged tiles can belong to many frames,
/// so seeking never requires decoding earlier frames.
struct Picture: Sendable {
    static let side = 64
    let tiles: [Tile]
    let byteCount: Int

    final class Tile: Sendable {
        let bytes: Data
        init(raw: UnsafeRawPointer, length: Int, scratch: UnsafeMutableRawPointer) {
            let source = raw.assumingMemoryBound(to: UInt8.self)
            var data = Data(count: length)
            let written = data.withUnsafeMutableBytes { ptr in
                compression_encode_buffer(
                    ptr.baseAddress!.assumingMemoryBound(to: UInt8.self),
                    length, source, length, scratch, COMPRESSION_LZ4)
            }
            if written == 0 || written == length {
                bytes = Data(bytes: source, count: length)
            } else {
                bytes = data.withUnsafeBytes { Data(bytes: $0.baseAddress!, count: written) }
            }
        }

        func unpack(to dest: UnsafeMutableRawPointer, count: Int) -> Bool {
            bytes.withUnsafeBytes { src in
                if bytes.count == count {
                    memcpy(dest, src.baseAddress!, count)
                    return true
                }
                return compression_decode_buffer(
                    dest.assumingMemoryBound(to: UInt8.self), count,
                    src.baseAddress!.assumingMemoryBound(to: UInt8.self), bytes.count, nil, COMPRESSION_LZ4) == count
            }
        }
    }

    static func enumerate(_ size: PixelSize, visit: (Int, Int, Int) -> Void) {
        for y in stride(from: 0, to: size.height, by: side) {
            let rows = min(side, size.height - y)
            for x in stride(from: 0, to: size.width, by: side) {
                visit((y * size.width + x) * 4, min(side, size.width - x) * 4, rows)
            }
        }
    }

    func makeImage(_ size: PixelSize) -> CGImage? {
        let length = size.pixels * 4
        var buffer = Data(count: length)
        var valid = true
        buffer.withUnsafeMutableBytes { target in
            let temp = UnsafeMutableRawPointer.allocate(byteCount: Self.side * Self.side * 4, alignment: 64)
            defer { temp.deallocate() }
            var index = 0
            Self.enumerate(size) { offset, width, rows in
                guard valid, index < tiles.count, tiles[index].unpack(to: temp, count: width * rows) else {
                    valid = false
                    return
                }
                index += 1
                let dst = target.baseAddress!.advanced(by: offset)
                for row in 0..<rows {
                    memcpy(dst.advanced(by: row * size.width * 4), temp.advanced(by: row * width), width)
                }
            }
        }
        guard valid, let provider = CGDataProvider(data: buffer as CFData) else { return nil }
        return CGImage(
            width: size.width, height: size.height, bitsPerComponent: 8, bitsPerPixel: 32,
            bytesPerRow: size.width * 4, space: FrameFormat.colorSpace, bitmapInfo: FrameFormat.info,
            provider: provider, decode: nil, shouldInterpolate: true, intent: .defaultIntent)
    }
}

final class TileEncoder {
    private let size: PixelSize
    private let previous: UnsafeMutableRawPointer
    private let temp = UnsafeMutableRawPointer.allocate(byteCount: Picture.side * Picture.side * 4, alignment: 64)
    private var latest: [Picture.Tile] = []

    init(_ size: PixelSize) {
        self.size = size
        previous = .allocate(byteCount: size.pixels * 4, alignment: 64)
    }

    deinit {
        temp.deallocate()
        previous.deallocate()
    }

    /// Input is the tightly packed working raster. A zero byte count on return
    /// means the sample matched the previous raster, including alpha and edges.
    func store(_ bytes: UnsafeRawPointer, scratch: UnsafeMutableRawPointer) -> Picture {
        // Compare each tile row contiguously. Only bands with a difference
        // need per-tile comparisons. Swift keeps the shared array until a change.
        var tiles = latest
        var total = 0
        var index = 0
        var nextBand = 0
        var bandMatches = false
        Picture.enumerate(size) { offset, width, rows in
            defer { index += 1 }
            let cur = bytes.advanced(by: offset)
            let ref = previous.advanced(by: offset)
            if offset == nextBand {
                let band = rows * size.width * 4
                nextBand += band
                bandMatches = !latest.isEmpty && memcmp(cur, ref, band) == 0
            }
            if bandMatches || (!latest.isEmpty && identical(cur, ref, width: width, rows: rows)) { return }
            for row in 0..<rows {
                let delta = row * size.width * 4
                memcpy(temp.advanced(by: row * width), cur.advanced(by: delta), width)
                memcpy(ref.advanced(by: delta), cur.advanced(by: delta), width)
            }
            let tile = Picture.Tile(raw: temp, length: width * rows, scratch: scratch)
            if latest.isEmpty { tiles.append(tile) } else { tiles[index] = tile }
            total += tile.bytes.count
        }
        latest = tiles
        return Picture(tiles: tiles, byteCount: total)
    }

    private func identical(_ a: UnsafeRawPointer, _ b: UnsafeRawPointer, width: Int, rows: Int) -> Bool {
        for row in 0..<rows {
            let delta = row * size.width * 4
            if memcmp(a.advanced(by: delta), b.advanced(by: delta), width) != 0 { return false }
        }
        return true
    }
}

enum FrameFormat {
    static let info = CGBitmapInfo(
        rawValue: CGBitmapInfo.byteOrder32Little.rawValue | CGImageAlphaInfo.premultipliedFirst.rawValue)
    static let colorSpace = CGColorSpace(name: CGColorSpace.sRGB)!
}

struct Clip: Sendable {
    let url: URL
    let size: PixelSize
    let original: PixelSize
    let rate: Int
    let frames: [Picture]
    let field: MotionField
    let suggestions: [Movement]

    var seconds: Double { Double(frames.count) / Double(rate) }
    var name: String { url.deletingPathExtension().lastPathComponent }
}
