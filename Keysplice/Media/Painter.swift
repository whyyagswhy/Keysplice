import CoreGraphics
import Foundation

/// Preview and export draw the same way. Give each consumer its own painter.
final class Painter {
    private let clip: Clip
    private let still: Data
    private let firstImage: CGImage?
    private var sourceFrame = 0
    private var sourceImage: CGImage?
    private let scratch = UnsafeMutableRawPointer.allocate(byteCount: Picture.side * Picture.side * 4, alignment: 64)
    private var previous: [Int] = []
    private var lastAreas: [PixelBox] = []
    private var lastImage: CGImage?

    init(_ clip: Clip) {
        self.clip = clip
        let image = clip.frames.first?.makeImage(clip.size)
        firstImage = image
        sourceImage = image
        still = image?.dataProvider?.data as Data? ?? Data()
    }

    deinit { scratch.deallocate() }

    func source(at frame: Int) -> CGImage? {
        guard clip.frames.indices.contains(frame) else { return nil }
        if frame == sourceFrame { return sourceImage }

        // Tile objects are immutable. Compare with the actual cached picture, even when
        // scrubbing backwards or skipping a change. A zero byte count only describes
        // the delta from a picture's predecessor in the file.
        if frame == 0 {
            sourceImage = firstImage
        } else if !clip.frames[frame].tiles.elementsEqual(clip.frames[sourceFrame].tiles, by: ===) {
            guard let image = clip.frames[frame].makeImage(clip.size) else { return nil }
            sourceImage = image
        }
        sourceFrame = frame
        return sourceImage
    }

    func composite(_ state: Arrangement, at frame: Int) -> CGImage? {
        let times = state.take.sources(at: frame, in: state.areas)
        if times.allSatisfy({ $0 == 0 }) { return firstImage }
        let boxes = state.areas.map(\.box)
        if let lastImage, boxes == lastAreas, times == previous || sameAreaTiles(at: times) {
            return lastImage
        }

        let size = clip.size
        guard still.count == size.pixels * 4 else { return nil }
        var output = still
        let ok = output.withUnsafeMutableBytes { data -> Bool in
            guard let raw = data.baseAddress else { return false }
            for (i, box) in boxes.enumerated() where times[i] > 0 {
                guard box.isInside(size), clip.frames.indices.contains(times[i]),
                    overlay(clip.frames[times[i]], box: box, onto: raw)
                else { return false }
            }
            return true
        }
        guard ok, let provider = CGDataProvider(data: output as CFData) else { return nil }
        let image = CGImage(
            width: size.width, height: size.height, bitsPerComponent: 8, bitsPerPixel: 32,
            bytesPerRow: size.width * 4, space: FrameFormat.colorSpace, bitmapInfo: FrameFormat.info,
            provider: provider, decode: nil, shouldInterpolate: true, intent: .defaultIntent)
        previous = times
        lastAreas = boxes
        lastImage = image
        return image
    }

    /// Times can advance while all the pixels in the played areas hold still.
    /// Compare immutable tiles with the last rendered sources, even on a backwards seek.
    private func sameAreaTiles(at times: [Int]) -> Bool {
        guard times.count == previous.count else { return false }
        let side = Picture.side
        let columns = (clip.size.width + side - 1) / side
        for i in times.indices where times[i] != previous[i] {
            // Zero skips an overlay entirely. A key starting or stopping needs a fresh composite.
            let prior = previous[i]
            let next = times[i]
            guard prior > 0, next > 0, clip.frames.indices.contains(next) else { return false }
            // The cached image has already validated its source frame and box.
            let a = clip.frames[prior].tiles
            let b = clip.frames[next].tiles
            let box = lastAreas[i]
            for row in box.y / side...(box.bottom - 1) / side {
                let first = row * columns + box.x / side
                let last = row * columns + (box.right - 1) / side
                guard last < a.count, last < b.count else { return false }
                for tile in first...last where a[tile] !== b[tile] { return false }
            }
        }
        return true
    }

    private func overlay(_ picture: Picture, box: PixelBox, onto output: UnsafeMutableRawPointer) -> Bool {
        let pitch = Picture.side
        let canvas = clip.size
        let across = (canvas.width + pitch - 1) / pitch
        for row in box.y / pitch...(box.bottom - 1) / pitch {
            let y = row * pitch
            let height = min(pitch, canvas.height - y)
            for col in box.x / pitch...(box.right - 1) / pitch {
                let x = col * pitch
                let width = min(pitch, canvas.width - x)
                let tileIndex = row * across + col
                guard picture.tiles.indices.contains(tileIndex),
                    picture.tiles[tileIndex].unpack(to: scratch, count: width * height * 4)
                else { return false }
                let left = max(x, box.x)
                let right = min(x + width, box.right)
                for line in max(y, box.y)..<min(y + height, box.bottom) {
                    let dest = output.advanced(by: (line * canvas.width + left) * 4)
                    let source = scratch.advanced(by: ((line - y) * width + left - x) * 4)
                    memcpy(dest, source, (right - left) * 4)
                }
            }
        }
        return true
    }
}
