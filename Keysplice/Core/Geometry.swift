import Foundation

/// Integer pixels, upper left origin. Half-open intervals keep adjacent crops unambiguous.
struct PixelBox: Hashable, Sendable {
    var x: Int
    var y: Int
    var width: Int
    var height: Int

    var right: Int { x + width }
    var bottom: Int { y + height }
    var midX: Int { x + width / 2 }
    var midY: Int { y + height / 2 }
    var area: Int { width * height }

    func intersects(_ other: Self) -> Bool {
        min(right, other.right) > max(x, other.x) && min(bottom, other.bottom) > max(y, other.y)
    }

    func union(_ other: Self) -> Self {
        let left = min(x, other.x)
        let top = min(y, other.y)
        return Self(x: left, y: top, width: max(right, other.right) - left, height: max(bottom, other.bottom) - top)
    }

    func expanded(by pad: Int, in frame: PixelSize) -> Self {
        let left = max(0, x - pad)
        let top = max(0, y - pad)
        return Self(
            x: left, y: top, width: min(frame.width, right + pad) - left,
            height: min(frame.height, bottom + pad) - top)
    }

    func isInside(_ size: PixelSize) -> Bool {
        width > 0 && height > 0 && x >= 0 && y >= 0 && right <= size.width && bottom <= size.height
    }

    func scaled(from fromSize: PixelSize, to toSize: PixelSize) -> Self {
        func horizontal(_ v: Int) -> Int { (v * toSize.width + fromSize.width / 2) / fromSize.width }
        func vertical(_ v: Int) -> Int { (v * toSize.height + fromSize.height / 2) / fromSize.height }
        return Self(
            x: horizontal(x), y: vertical(y), width: horizontal(right) - horizontal(x),
            height: vertical(bottom) - vertical(y))
    }

    func displayed(in rect: CGRect, canvas: PixelSize) -> CGRect {
        let sx = rect.width / CGFloat(canvas.width)
        let sy = rect.height / CGFloat(canvas.height)
        return CGRect(
            x: rect.minX + CGFloat(x) * sx, y: rect.minY + CGFloat(y) * sy,
            width: CGFloat(width) * sx, height: CGFloat(height) * sy)
    }
}

struct PixelSize: Hashable, Sendable {
    let width: Int
    let height: Int
    var pixels: Int { width * height }
    var rect: CGRect { CGRect(x: 0, y: 0, width: width, height: height) }
    var label: String { "\(width) × \(height)" }

    /// Keep the aspect ratio and make both dimensions even for 4:2:0 output.
    func workingSize(longEdge: Int = 1800, pixelLimit: Int = 1_440_000) -> PixelSize {
        let scale = min(
            1.0, Double(longEdge) / Double(max(width, height)),
            (Double(pixelLimit) / Double(pixels)).squareRoot())
        func fit(_ value: Int) -> Int { max(2, 2 * Int((Double(value) * scale / 2).rounded(.down))) }
        return PixelSize(width: fit(width), height: fit(height))
    }

    func fit(in rect: CGRect) -> CGRect {
        let ratio = min(rect.width / CGFloat(width), rect.height / CGFloat(height))
        let w = CGFloat(width) * ratio
        let h = CGFloat(height) * ratio
        return CGRect(x: rect.midX - w / 2, y: rect.midY - h / 2, width: w, height: h)
    }
}

extension PixelBox {
    func position(in size: PixelSize) -> String {
        let horizontal = midX * 3 / max(1, size.width)
        let vertical = midY * 3 / max(1, size.height)
        let rows = [
            ["top left", "top center", "top right"],
            ["left", "center", "right"],
            ["bottom left", "bottom center", "bottom right"],
        ]
        return rows[min(2, max(0, vertical))][min(2, max(0, horizontal))]
    }
}

/// Align the labels under a row when there is room. An area spanning two rows
/// must never pull both of their labels into the same spot.
enum GuidePlacement {
    static func centers(_ rects: [CGRect], in stage: CGSize, image: CGRect? = nil) -> [CGPoint] {
        // A progress bar can share a row with a folder many times its height.
        // Only use this more permissive test when the whole row shares a band
        // and the regions have no horizontal overlap.
        let line = rects.sorted { $0.minX < $1.minX }
        let top = line.map(\.minY).max() ?? 0
        let bottom = line.map(\.maxY).min() ?? 0
        let singleRow = top < bottom && zip(line, line.dropFirst()).allSatisfy { $0.maxX <= $1.minX }
        var reserved: [CGRect] = []
        return rects.map { rect in
            let row = rects.filter {
                singleRow || abs(rect.midY - $0.midY) <= min(rect.height, $0.height) * 0.42
            }
            let baseline = row.map(\.maxY).max() ?? rect.maxY
            var choices = [
                CGPoint(x: rect.midX, y: baseline + 19),
                CGPoint(x: rect.midX, y: rect.maxY + 19),
                CGPoint(x: rect.midX, y: rect.minY - 19),
                CGPoint(x: rect.maxX + 22, y: rect.midY),
                CGPoint(x: rect.minX - 22, y: rect.midY),
            ]
            // Use the empty margin beside a tall recording in preference to
            // placing a letter over unrelated pixels above its region.
            if let image, image.width < stage.width * 0.65,
                rect.maxY + 35 > stage.height, image.minX >= 47
            {
                let right = rect.midX >= image.midX
                let margin = right ? image.maxX + 24 : image.minX - 24
                choices.insert(CGPoint(x: margin, y: rect.midY), at: 0)
            }
            // Dense groups of very small marks can be narrower than a label.
            for step in 1...4 {
                for sign: CGFloat in [-1, 1] {
                    choices.append(CGPoint(x: rect.midX + sign * 36 * CGFloat(step), y: rect.maxY + 19))
                    choices.append(CGPoint(x: rect.midX, y: rect.maxY + 19 + sign * 30 * CGFloat(step)))
                }
            }
            var best = CGRect.null
            var bestCover = CGFloat.infinity
            for point in choices {
                let x = min(max(21, point.x), stage.width - 21)
                let y = min(max(18, point.y), stage.height - 18)
                let zone = CGRect(x: x - 17, y: y - 14, width: 34, height: 28)
                if reserved.contains(where: { $0.intersects(zone) }) { continue }
                let obscured = rects.reduce(CGFloat.zero) { sum, other in
                    let part = zone.intersection(other)
                    return sum + (part.isNull ? 0 : part.width * part.height)
                }
                if obscured < bestCover {
                    best = zone
                    bestCover = obscured
                    if obscured == 0 { break }
                }
            }
            guard !best.isNull else { return CGPoint(x: rect.midX, y: rect.midY) }
            reserved.append(best)
            return CGPoint(x: best.midX, y: best.midY)
        }
    }
}
