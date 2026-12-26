// Run from the project root. Supply an output directory for installer art and the link preview.
import AppKit

guard CommandLine.arguments.count == 2 else { throw CocoaError(.fileNoSuchFile) }
let out = URL(fileURLWithPath: CommandLine.arguments[1], isDirectory:true)
try FileManager.default.createDirectory(at: out, withIntermediateDirectories: true)

func color(_ hex: Int, _ alpha: Double = 1) -> NSColor {
    NSColor(srgbRed: Double(hex >> 16) / 255, green: Double(hex >> 8 & 255) / 255,
            blue: Double(hex & 255) / 255, alpha: alpha)
}

let keyColors = [0xFF6442, 0xFFBD37, 0x67B6FF, 0xB2DD5D]
let ink = color(0x202122)
let logo = NSImage(contentsOfFile: "Design/Brand/Keysplice-Ink.svg")!
let window = NSImage(contentsOfFile: "Documentation/Screenshots/Play.png")!

func canvas(_ name: String, width: Int, height: Int, scale: Int, draw: (CGContext) -> Void) throws {
    let bitmap = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: width * scale,
            pixelsHigh: height * scale, bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true,
            isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
    bitmap.size = NSSize(width: width, height: height)
    NSGraphicsContext.saveGraphicsState()
    let cg = NSGraphicsContext(bitmapImageRep: bitmap)!.cgContext
    cg.translateBy(x: 0, y: CGFloat(height))
    cg.scaleBy(x: 1, y: -1)
    NSGraphicsContext.current = NSGraphicsContext(cgContext: cg, flipped: true)
    NSGraphicsContext.current?.imageInterpolation = .high
    let page = NSRect(x: 0, y: 0, width: width, height: height)
    NSGradient(starting: color(0xF8F6EF), ending: color(0xE3E1DA))!.draw(in: page, angle: 65)
    draw(cg)
    NSGraphicsContext.restoreGraphicsState()
    let png = bitmap.representation(using:.png, properties:[:])!
    try png.write(to: out.appendingPathComponent(name + ".png"))
}

func image(_ image:NSImage, at x:CGFloat, _ y:CGFloat, width:CGFloat) {
    let h = width * image.size.height / image.size.width
    image.draw(in:NSRect(x:x,y:y,width:width,height:h),from:.zero,operation:.sourceOver,
               fraction:1,respectFlipped:true,hints:nil)
}

func letter(_ text:String, center:NSPoint, size:CGFloat, weight:NSFont.Weight, spacing:CGFloat = 0) {
    let s = NSAttributedString(string:text,attributes:[
        .font:NSFont.systemFont(ofSize:size,weight:weight),.foregroundColor:ink,.kern:spacing])
    s.draw(at:NSPoint(x:center.x - s.size().width / 2, y:center.y - s.size().height / 2))
}

func rounded(_ x:CGFloat, _ y:CGFloat, _ width:CGFloat, _ height:CGFloat, _ radius:CGFloat) -> NSBezierPath {
    NSBezierPath(roundedRect: NSRect(x:x,y:y,width:width,height:height),xRadius:radius,yRadius:radius)
}

func card(_ cg:CGContext) {
    image(logo,at:55,74,width:231)
    let lines = ["Play a screen", "recording like", "an instrument."]
    for (i, line) in lines.enumerated() {
        let s = NSAttributedString(string:line,attributes:[
            .font:NSFont.systemFont(ofSize:62,weight:.bold), .foregroundColor:ink,.kern:-2.75])
        s.draw(at:NSPoint(x:55,y:181 + 66*i))
    }
    for (i,key) in ["A","S","D","F"].enumerated() {
        let x = 57 + CGFloat(i) * 80
        let down = i == 3 // F is the key down in the captured frame.
        let y: CGFloat = down ? 495 : 488
        let body = rounded(x,488,69,68,14)
        cg.saveGState()
        cg.setShadow(offset:CGSize(width:0,height:-4),blur:5,color:color(0x352816,0.2).cgColor)
        color(keyColors[i]).blended(withFraction:0.50,of:.black)!.setFill()
        body.fill()
        cg.restoreGState()
        let cap = rounded(x+1,y,67,59,13)
        let face = color(keyColors[i])
        NSGradient(starting:face.blended(withFraction:0.18,of:.white)!,ending:face)!.draw(in:cap,angle:90)
        letter(key,center:NSPoint(x:x+34.5,y:y+29),size:26,weight:.bold)
    }
    cg.saveGState()
    cg.setShadow(offset:CGSize(width:0,height:-17),blur:28,color:color(0x24211D,0.31).cgColor)
    image(window,at:522,86,width:712)
    cg.restoreGState()
}

func installer(_ cg:CGContext) {
    image(logo,at:218,45,width:204)
    // These are recessed beds for the real Finder icons. Finder supplies names and targets.
    for x:CGFloat in [155,485] {
        let well = rounded(x-75,127,150,123,26)
        cg.saveGState()
        cg.setShadow(offset:CGSize(width:0,height:-2),blur:1,color:color(0xFFFFFF,0.85).cgColor)
        NSGradient(starting:color(0xDCDAD3),ending:color(0xE5E2DB))!.draw(in:well,angle:90)
        cg.restoreGState()
        color(0x17130F,0.1).setStroke()
        well.lineWidth = 1
        well.stroke()
    }
    for i in 0..<4 {
        let point = 269 + 16 * CGFloat(i)
        let p = rounded(point,186,13,7,3.5)
        color(keyColors[i]).setFill()
        p.fill()
    }
    let arrow = NSBezierPath()
    arrow.move(to:NSPoint(x:338,y:189.5))
    arrow.line(to:NSPoint(x:368,y:189.5))
    arrow.move(to:NSPoint(x:357,y:178.5))
    arrow.line(to:NSPoint(x:368,y:189.5))
    arrow.line(to:NSPoint(x:357,y:200.5))
    arrow.lineWidth = 5
    arrow.lineCapStyle = .round
    arrow.lineJoinStyle = .round
    ink.setStroke()
    arrow.stroke()
    letter("Drag Keysplice into Applications",center:NSPoint(x:320,y:306),size:18,weight:.semibold,spacing:-0.35)
}

try canvas("Keysplice-Preview",width:1280,height:640,scale:1,draw:card)
try canvas("Install",width:640,height:404,scale:1,draw:installer)
try canvas("Install@2x",width:640,height:404,scale:2,draw:installer)
