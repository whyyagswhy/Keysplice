import AppKit
import CoreText
import ImageIO

/// Use ImageIO thumbnails to review the app's own PNGs without loading a whole round into memory.
@main @MainActor enum Sheet {
    static func main() throws {
        let args = CommandLine.arguments
        guard args.count >= 5, let columns = Int(args[1]), let side = Int(args[2]),
            columns > 0, side >= 150
        else { exit(1) }
        let output = URL(fileURLWithPath: args[3])
        let inputs = args.dropFirst(4).map { URL(fileURLWithPath: $0) }
        let rows = (inputs.count + columns - 1) / columns
        let frameStudy = inputs.allSatisfy { $0.deletingLastPathComponent().lastPathComponent == "Frames" }
        let step = Int(Double(side) * (frameStudy ? 0.35 : 0.72)) + 25
        let width = side * columns
        let height = step * rows
        let rep = NSBitmapImageRep(
            bitmapDataPlanes: nil, pixelsWide: width, pixelsHigh: height,
            bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB,
            bytesPerRow: 0, bitsPerPixel: 0)!
        let context = NSGraphicsContext(bitmapImageRep: rep)!
        NSGraphicsContext.current = context
        let c = context.cgContext
        NSColor(srgbRed: 0.115, green: 0.115, blue: 0.125, alpha: 1).setFill()
        NSRect(x: 0, y: 0, width: width, height: height).fill()
        c.interpolationQuality = .high
        let font = CTFontCreateWithName("Menlo" as CFString, 12, nil)
        let white = CGColor(gray: 1, alpha: 1)
        for (i, url) in inputs.enumerated() {
            try autoreleasepool {
                let options: [CFString: Any] = [
                    kCGImageSourceCreateThumbnailFromImageAlways: true,
                    kCGImageSourceThumbnailMaxPixelSize: side * 2,
                    kCGImageSourceShouldCacheImmediately: true,
                ]
                guard let source = CGImageSourceCreateWithURL(url as CFURL, nil),
                    let image = CGImageSourceCreateThumbnailAtIndex(source, 0, options as CFDictionary)
                else {
                    throw CocoaError(.fileReadCorruptFile)
                }
                let y = CGFloat(height - (i / columns + 1) * step)
                let x = CGFloat(i % columns * side)
                let scale = min(CGFloat(side - 10) / CGFloat(image.width), CGFloat(step - 29) / CGFloat(image.height))
                let w = CGFloat(image.width) * scale
                let h = CGFloat(image.height) * scale
                let rect = CGRect(
                    x: x + (CGFloat(side) - w) / 2, y: y + 23 + (CGFloat(step - 23) - h) / 2, width: w, height: h)
                c.draw(image, in: rect)
                let text = url.deletingPathExtension().lastPathComponent
                let value = NSAttributedString(
                    string: text,
                    attributes: [
                        NSAttributedString.Key(kCTFontAttributeName as String): font,
                        NSAttributedString.Key(kCTForegroundColorAttributeName as String): white,
                    ])
                c.textMatrix = .identity
                c.textPosition = CGPoint(x: rect.minX, y: y + 8)
                CTLineDraw(CTLineCreateWithAttributedString(value), c)
            }
        }
        NSGraphicsContext.current = nil
        try rep.representation(using: .jpeg, properties: [.compressionFactor: 0.925])!.write(to: output)
    }
}
