import CoreGraphics
import Foundation

/// A single consumer per instance. Preview and export use the same compositing operation.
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
        if times == previous && lastAreas == boxes { return lastImage }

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
