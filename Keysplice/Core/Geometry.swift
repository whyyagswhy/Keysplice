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
        return Self(x: left, y: top, width: min(frame.width, right + pad) - left,
                    height: min(frame.height, bottom + pad) - top)
    }

    func isInside(_ size: PixelSize) -> Bool {
        width > 0 && height > 0 && x >= 0 && y >= 0 && right <= size.width && bottom <= size.height
    }

    func scaled(from fromSize: PixelSize, to toSize: PixelSize) -> Self {
        func horizontal(_ v: Int) -> Int { (v * toSize.width + fromSize.width / 2) / fromSize.width }
        func vertical(_ v: Int) -> Int { (v * toSize.height + fromSize.height / 2) / fromSize.height }
        return Self(x: horizontal(x), y: vertical(y), width: horizontal(right) - horizontal(x),
                    height: vertical(bottom) - vertical(y))
    }

    func displayed(in rect: CGRect, canvas: PixelSize) -> CGRect {
        let sx = rect.width / CGFloat(canvas.width)
        let sy = rect.height / CGFloat(canvas.height)
        return CGRect(x: rect.minX + CGFloat(x) * sx, y: rect.minY + CGFloat(y) * sy,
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
        let scale = min(1.0, Double(longEdge) / Double(max(width, height)),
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
