// Run from the repository root with swift Design/Brand/Wordmarks.swift.
// The letter outlines, including the rounded square on the i, are drawn here.
// They need no installed fonts or external files.
import AppKit

let folder = URL(fileURLWithPath: "Design/Brand")
let colors = ["#ff603a", "#ffba24", "#58aeff", "#a9d749"]
let fills = ["Ink": "#202122", "Ivory": "#f8f6ee"]

func bars(_ ink: String? = nil) -> String {
    // Offset each key a little earlier, then tilt the entire set like the app's Mark.
    var elements = [#"<g transform="rotate(16 64 64)">"#]
    for i in 0..<4 {
        let color = ink ?? colors[i]
        elements.append("""
            <rect x="\(14+26*i)" y="\(46-11*i)" width="20" height="70" rx="6.25" fill="\(color)"/>
        """)
    }
    elements.append("  </g>")
    return elements.joined(separator: "\n")
}

let k = "M0 0H21V41L56 0H81L45 41L82 95H57L31 56L21 67V95H0Z"
let e = """
M71 64H20C21 75 27 81 38 81C46 81 51 78 54 73L70 78C65 90 54 97 37 97\
C14 97 0 82 0 59C0 37 15 22 36 22C58 22 71 37 71 59Z\
M20 51H51C50 43 45 37 36 37C27 37 22 42 20 51Z
"""
let y = """
M0 24H22L38 73L53 24H74L47 99C41 116 33 122 17 122H8V105H15\
C22 105 26 102 28 95Z
"""
let s = """
M0 74L18 71C20 78 26 82 35 82C42 82 47 79 47 75C47 70 42 69 30 66\
C13 63 3 57 3 44C3 31 15 22 34 22C51 22 63 30 65 43L47 46C45 40 41 37 33 37\
C26 37 22 39 22 43C22 47 26 49 39 51C57 55 66 60 66 74C66 88 53 97 34 97\
C14 97 2 88 0 74Z
"""
let p = """
M0 24H19V33C24 26 32 22 42 22C60 22 74 37 74 59C74 82 60 97 42 97\
C32 97 25 93 20 87V121H0Z\
M19 59C19 71 26 80 37 80C47 80 54 72 54 59C54 47 47 39 37 39C26 39 19 47 19 59Z
"""
let l = "M0 0H20V95H0Z"
let i = """
M0 24H20V95H0Z\
M4 -2H16Q20.5 -2 20.5 2.5V11Q20.5 15.5 16 15.5H4Q-0.5 15.5 -0.5 11V2.5Q-0.5 -2 4 -2Z
"""
let c = """
M70 47L51 51C49 43 44 39 37 39C26 39 20 47 20 59C20 72 26 80 37 80\
C45 80 50 75 52 67L71 71C68 87 55 97 37 97C15 97 0 81 0 59C0 37 15 22 37 22\
C55 22 68 32 70 47Z
"""

func word(_ color: String) -> String {
    let letters = [(0, k), (79, e), (148, y), (222, s), (296, p),
                   (377, l), (408, i), (436, c), (510, e)]
    let paths = letters.map { offset, d in
        "    <path transform=\"translate(\(offset) 0)\" d=\"\(d)\"/>"
    }
    return """
    <g fill="\(color)" fill-rule="evenodd" transform="translate(160 13)">
    \(paths.joined(separator: "\n"))
      </g>
    """
}

func save(_ name: String, content: String, width: Int = 128, height: Int = 128) throws {
    let svg = """
    <svg xmlns="http://www.w3.org/2000/svg" width="\(width)" height="\(height)" viewBox="0 0 \(width) \(height)" role="img">
      <title>Keysplice</title>
      \(content)
    </svg>

    """
    try svg.write(to: folder.appendingPathComponent("\(name).svg"), atomically: true, encoding: .utf8)
    if let target = ProcessInfo.processInfo.environment["KEYSPLICE_LOGO_PNG"] {
        let scale = width == 128 ? 8 : 3
        let bitmap = NSBitmapImageRep(
            bitmapDataPlanes: nil, pixelsWide: width*scale, pixelsHigh: height*scale,
            bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
            colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
        bitmap.size = NSSize(width: width, height: height)
        guard let image = NSImage(data:Data(svg.utf8)) else { throw CocoaError(.fileReadCorruptFile) }
        NSGraphicsContext.saveGraphicsState()
        NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: bitmap)
        image.draw(in: NSRect(origin:.zero, size:bitmap.size))
        NSGraphicsContext.restoreGraphicsState()
        let url = URL(fileURLWithPath:target).appendingPathComponent("\(name).png")
        try bitmap.representation(using:.png,properties:[:])!.write(to:url)
    }
}

try save("Mark", content: bars())
for (variant, ink) in fills {
    try save("Mark-\(variant)", content: bars(ink))
    try save("Keysplice-\(variant)", content: """
        <g transform="translate(6 7)">\(bars())</g>
          \(word(ink))
        """, width: 747, height: 144)
}
