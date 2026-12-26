import AppKit

/// A deterministic file-copy view, captured as it copies the bundled movie in chunks.
/// This tool never reads from the desktop. The temporary destination is unique per run.
@main @MainActor
enum Delivery {
    static func main() throws {
        let input = URL(fileURLWithPath: "Keysplice/Resources/Kinetic.mp4")
        let bytes = try Data(contentsOf: input)
        let test = URL(fileURLWithPath: ".work", isDirectory: true).appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: test, withIntermediateDirectories: false)
        let destination = test.appendingPathComponent("Kinetic copy.mp4")
        try Data().write(to: destination, options: .withoutOverwriting)
        let writer = try FileHandle(forWritingTo: destination)
        let app = NSApplication.shared
        app.setActivationPolicy(.accessory)
        app.finishLaunching()
        let view = CopyProgress(frame: NSRect(x: 0, y: 0, width: 768, height: 288))
        view.payload = ByteCountFormatter.string(fromByteCount: Int64(bytes.count), countStyle: .file)
        let window = NSWindow(contentRect: view.frame, styleMask: .borderless, backing: .buffered, defer: false)
        window.contentView = view
        window.appearance = NSAppearance(named: .aqua)
        window.isReleasedWhenClosed = false
        window.center()
        window.orderBack(nil)
        var written = 0
        let first = 28
        let last = 103
        for frame in 0..<158 {
            let t = min(1.0, max(0, Double(frame - first) / Double(last - first)))
            let next = Int((Double(bytes.count) * t * t * (3 - 2 * t)).rounded())
            if next > written { try writer.write(contentsOf: bytes[written..<next]) }
            written = next
            if frame == last {
                try writer.synchronize()
                try writer.close()
                let check = try Data(contentsOf: destination)
                precondition(check == bytes)
                view.completeFrame = frame
            }
            view.progress = Double(written) / Double(bytes.count)
            view.frameIndex = frame
            autoreleasepool {
                view.needsDisplay = true
                view.displayIfNeeded()
                let bitmap = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: 1536, pixelsHigh: 576,
                    bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB,
                    bytesPerRow: 1536 * 4, bitsPerPixel: 32)!
                bitmap.size = view.bounds.size
                view.cacheDisplay(in: view.bounds, to: bitmap)
                FileHandle.standardOutput.write(Data(bytes: bitmap.bitmapData!, count: 1536 * 576 * 4))
            }
        }
        window.close()
    }
}

@MainActor private final class CopyProgress: NSView {
    var completeFrame: Int?
    var progress = 0.0
    var frameIndex = 0
    var payload = ""

    override var isFlipped: Bool { true }
    override var isOpaque: Bool { true }

    func rgb(_ value: Int, _ a: Double = 1.0) -> NSColor {
        .init(srgbRed: CGFloat((value >> 16) & 255) / 255, green: CGFloat((value >> 8) & 255) / 255,
              blue: CGFloat(value & 255) / 255, alpha: a)
    }
    func box(_ x: Double, _ y: Double, _ w: Double, _ h: Double, _ r: Double) -> NSBezierPath {
        NSBezierPath(roundedRect: .init(x: x, y: y, width: w, height: h), xRadius: r, yRadius: r)
    }
    func fill(_ shape: NSBezierPath, _ color: NSColor) { color.setFill(); shape.fill() }
    func shade(_ shape: NSBezierPath, _ a: Int, _ b: Int) {
        NSGradient(starting: rgb(a), ending: rgb(b))!.draw(in: shape, angle: 90)
    }
    func stroke(_ shape: NSBezierPath, _ color: NSColor, _ width: CGFloat) {
        color.setStroke()
        shape.lineWidth = width
        shape.lineCapStyle = .round
        shape.lineJoinStyle = .round
        shape.stroke()
    }
    var cg: CGContext { NSGraphicsContext.current!.cgContext }
    func shadow(_ color: Int, _ a: Double, _ radius: Double, _ y: Double, draw: () -> Void) {
        cg.saveGState()
        cg.setShadow(offset: .init(width: 0, height: y), blur: radius, color: rgb(color, a).cgColor)
        draw()
        cg.restoreGState()
    }
    func label(_ text: String, _ x: Double, _ y: Double, _ size: Double, _ weight: NSFont.Weight, _ color: Int) {
        let font = NSFont.systemFont(ofSize: size, weight: weight)
        text.draw(at: CGPoint(x: x, y: y), withAttributes: [.font:font,.foregroundColor:rgb(color),.kern:-size*0.015])
    }
    func advance(_ at: Int, _ length: Int) -> Double {
        min(1, max(0, Double(frameIndex - at) / Double(length)))
    }
    func spring(_ x: Double) -> Double {
        x >= 1 ? 1 : 1 - exp(-7*x) * (cos(11*x) + 7.0/11.0*sin(11*x))
    }

    override func draw(_ dirtyRect: NSRect) {
        rgb(0xF6F6FA).setFill()
        bounds.fill()
        folder()
        label("Kinetic.mp4", 252, 82, 29, .semibold, 0x22242A)
        label(payload + "   ·   MPEG-4 movie", 253, 126, 17, .medium, 0x686B77)
        let runway = box(253, 169, 310, 12, 6)
        fill(runway, rgb(0xDCDDE4))
        stroke(runway, rgb(0x000000, 0.04), 0.9)
        if progress > 0 {
            cg.saveGState()
            runway.addClip()
            shade(box(253-12, 169, 12+310*progress, 12, 6), 0x488EFD, 0x1069EE)
            cg.restoreGState()
        }
        confirmation()
    }

    func folder() {
        let move = spring(advance(9, 44))
        let settle = sin(advance(18, 18) * .pi)
        cg.saveGState()
        cg.translateBy(x: 134, y: 146 + settle * 3)
        cg.scaleBy(x: 1 + settle * 0.027, y: 1 - settle * 0.044)
        let back = NSBezierPath()
        back.move(to: .init(x: -77, y: -41))
        back.curve(to: .init(x: -65, y: -53), controlPoint1: .init(x: -77, y: -49), controlPoint2: .init(x: -73, y: -53))
        back.line(to: .init(x: -28, y: -53))
        back.curve(to: .init(x: -4, y: -42), controlPoint1: .init(x: -19, y: -53), controlPoint2: .init(x: -14, y: -42))
        back.line(to: .init(x: 65, y: -42))
        back.curve(to: .init(x: 77, y: -30), controlPoint1: .init(x: 73, y: -42), controlPoint2: .init(x: 77, y: -38))
        back.line(to: .init(x: 72, y: 50))
        back.line(to: .init(x: -72, y: 50))
        back.close()
        shade(back, 0x3CA8F8, 0x0C5CB9)
        stroke(back, rgb(0x1857AC, 0.45), 1)
        cg.saveGState()
        cg.translateBy(x: 8 * (1-move), y: -46 + 56*move)
        cg.rotate(by: (0.143*(1-move) - 0.032*move))
        let page = box(-51, -44, 102, 83, 8)
        shadow(0x121834, 0.2, 4, 3) { fill(page, .white) }
        stroke(page, rgb(0x63636B, 0.1), 1)
        shade(box(-46, -39, 92, 64, 5), 0xFF8A47, 0xFB4432)
        let triangle = NSBezierPath()
        triangle.move(to: .init(x: -9, y: -21))
        triangle.line(to: .init(x: 13, y: -7))
        triangle.line(to: .init(x: -9, y: 7))
        triangle.close()
        fill(triangle, .white)
        stroke(triangle, .white, 3)
        cg.restoreGState()
        let face = box(-79, -23 + 5*settle, 158, 85 - 5*settle, 13)
        shadow(0x002E70, 0.22, 11, 5) { fill(face, rgb(0x2890EF)) }
        shade(face, 0x77D6FF, 0x188FF3)
        stroke(face, rgb(0x0862AB, 0.33), 1)
        let edge = box(-77.5, -21.5 + 5*settle, 155, 82 - 5*settle, 11.5)
        stroke(edge, rgb(0xFFFFFF, 0.3), 1.2)
        cg.restoreGState()
    }

    func confirmation() {
        let start = completeFrame ?? 10000
        let t = spring(advance(start, 40))
        let circle = NSBezierPath(ovalIn: .init(x: -41, y: -41, width: 82, height: 82))
        cg.saveGState()
        cg.translateBy(x: 657, y: 136)
        fill(circle, rgb(0xE3EAF5))
        let arrow = NSBezierPath()
        arrow.move(to: .init(x: 0, y: -18))
        arrow.line(to: .init(x: 0, y: 14))
        arrow.move(to: .init(x: -15, y: 2))
        arrow.line(to: .init(x: 0, y: 17))
        arrow.line(to: .init(x: 15, y: 2))
        stroke(arrow, rgb(0x276EE6), 6)
        if t > 0 {
            cg.scaleBy(x: t, y: t)
            shade(circle, 0x24C581, 0x07995F)
            let check = NSBezierPath()
            let u = advance(start+6, 15)
            check.move(to: .init(x: -17, y: -1))
            check.line(to: .init(x: -17 + min(1,u*3)*12, y: -1 + min(1,u*3)*13))
            if u > 1.0/3 {
                check.line(to: .init(x: -5+24*(u*1.5-0.5), y: 12 - 26*(u*1.5-0.5)))
            }
            stroke(check, .white, 7)
        }
        cg.restoreGState()
    }
}
