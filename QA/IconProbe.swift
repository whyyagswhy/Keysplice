import AppKit

@main @MainActor enum IconProbe {
    static func main() throws {
        let app = URL(fileURLWithPath: CommandLine.arguments[1])
        let result = URL(fileURLWithPath: CommandLine.arguments[2])
        let metadata = Bundle(url: app)?.infoDictionary
        print("Icon file", metadata?["CFBundleIconFile"] ?? "missing")
        let icon = NSWorkspace.shared.icon(forFile: app.path)
        print("Loaded", icon.representations.map { $0.pixelsWide })
        icon.size = NSSize(width: 256, height: 256)
        let frame = CGRect(origin: .zero, size: icon.size)
        guard let bitmap = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: 256, pixelsHigh: 256,
                                            bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true,
                                            isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0,
                                            bitsPerPixel: 0),
              let context = NSGraphicsContext(bitmapImageRep: bitmap) else { exit(2) }
        NSGraphicsContext.current = context
        icon.draw(in: frame)
        context.flushGraphics()
        NSGraphicsContext.current = nil
        guard let png = bitmap.representation(using: .png, properties: [:]) else { exit(3) }
        try png.write(to: result)
    }
}
