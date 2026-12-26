import CoreGraphics
import Foundation
import ImageIO
import UniformTypeIdentifiers

/// Vector masters in a 1024-unit coordinate system. All light is from the top left.
private func tint(_ hex: Int, _ alpha: Double = 1) -> CGColor {
    CGColor(srgbRed: Double(hex >> 16 & 255) / 255, green: Double(hex >> 8 & 255) / 255,
            blue: Double(hex & 255) / 255, alpha: alpha)
}

private struct Ink {
    let c: CGContext
    let white = tint(0xFFFFFF)
    let black = tint(0x000000)
    let bright = [0xFF9460, 0xFFDF60, 0x84D5FF, 0xD2F978]
    let pure = [0xFF5429, 0xFFB225, 0x459FFF, 0xA4DA3F]
    let foot = [0xA71A09, 0xBC5809, 0x1956BE, 0x508114]
    let shade = [0x621106, 0x8C3B07, 0x113777, 0x295508]

    func gradient(_ shape: CGPath, _ colors: [Int], start: CGPoint? = nil, end: CGPoint? = nil,
                  points: [CGFloat]? = nil) {
        let box = shape.boundingBoxOfPath
        c.saveGState()
        c.addPath(shape)
        c.clip()
        let stops = colors.map { tint($0) }
        let gradient = CGGradient(colorsSpace: CGColorSpace(name: CGColorSpace.sRGB)!,
                                  colors: stops as CFArray, locations: points)!
        c.drawLinearGradient(gradient, start: start ?? CGPoint(x: box.midX, y: box.minY),
                             end: end ?? CGPoint(x: box.midX, y: box.maxY),
                             options: [.drawsBeforeStartLocation, .drawsAfterEndLocation])
        c.restoreGState()
    }

    func fill(_ path: CGPath, _ color: CGColor) {
        c.addPath(path)
        c.setFillColor(color)
        c.fillPath()
    }

    func stroke(_ path: CGPath, _ color: CGColor, _ width: Double) {
        c.addPath(path)
        c.setLineWidth(width)
        c.setStrokeColor(color)
        c.setLineJoin(.round)
        c.strokePath()
    }

    func blurred(_ path: CGPath, _ base: CGColor, _ color: CGColor, y: Double, blur: Double, x: Double = 0) {
        c.saveGState()
        c.setShadow(offset: .init(width: x, height: -y), blur: blur, color: color)
        fill(path, base)
        c.restoreGState()
    }

    /// Continuously rounded corners using three tangential segments at each quarter.
    func block(_ x: CGFloat, _ y: CGFloat, _ w: CGFloat, _ h: CGFloat, _ radius: CGFloat) -> CGPath {
        let p = CGMutablePath()
        let r = min(radius, w/2, h/2)
        p.move(to: .init(x: x+r, y:y))
        let corners = [CGPoint(x:x+w, y:y),CGPoint(x:x+w, y:y+h),CGPoint(x:x, y:y+h),CGPoint(x:x, y:y)]
        for (i, corner) in corners.enumerated() {
            func pt(_ a: Double, _ b: Double) -> CGPoint {
                let dx = [-a, -b, a, b][i] * r
                let dy = [b, -a, -b, a][i] * r
                return CGPoint(x: corner.x + dx, y: corner.y + dy)
            }
            p.addLine(to: pt(1,0))
            p.addCurve(to: pt(0.235,0.105), control1: pt(0.584,0), control2: pt(0.383,0.024))
            p.addCurve(to: pt(0.105,0.235), control1: pt(0.176,0.137), control2: pt(0.137,0.176))
            p.addCurve(to: pt(0,1), control1: pt(0.024,0.383), control2: pt(0,0.584))
        }
        p.closeSubpath()
        return p
    }

    func chassis(dark: Bool, pocket: Bool) {
        let base = block(100,100,824,824,312)
        blurred(base, tint(0x313139), tint(0x000000,0.25), y: 11, blur: 14)
        gradient(base, dark ? [0x161616,0x323237,0x0F0F10] : [0xCBC9BD,0xF9F9F5,0x85837A])
        let side = block(103,102,818,813,307)
        let darkSides = [0x262627,0x56585A,0x414244,0x1A1B1C,0x1D1E1F,0x303133,0x1A1B1C,0x111212]
        let ivorySides = [0xA7A295,0xFCFCF8,0xD7D5CF,0xAAA69B,0xCAC7C1,0xA29F97,0x827F77,0xBBB9AF]
        gradient(side, dark ? darkSides : ivorySides,
            start: .init(x: 115, y: 787),end: .init(x: 922, y: 808),
            points: [0,0.09,0.155,0.247,0.64,0.82,0.96,1])
        let bevel = block(108,101,808,pocket ? 763 : 723,307)
        gradient(bevel, dark ? [0xBFBFC3,0x717275,0x303133,0x242426] : [0xFEFEFC,0xFFFFFF,0xE1E0D8,0xEFEEE9])
        let top = block(120,108,784,pocket ? 734 : 689,298)
        gradient(top, dark ? [0x747679,0x454649,0x373839] : [0xFFFFFF,0xEFEEE8,0xF9F8F2],
                 start: .init(x: 439,y: 99),end:.init(x:572,y:800),points:[0,0.8,1])
        stroke(block(115,105,794,pocket ? 749 : 705,305), tint(0xFFFFFF,dark ? 0.12 : 0.56), 4)
        if pocket {
            let well = block(154,148,716,666,258)
            gradient(well, [0x101012,0x2C2C2E])
            stroke(well, tint(0x000000,0.65), 5)
            let inner = block(167,164,690,635,240)
            gradient(inner, [0x222325,0x0C0D10])
        }
    }

    func coloredKeys(dark: Bool, inset: Bool, play: Bool, scale: CGFloat = 1.0, curve: CGFloat = 0) {
        chassis(dark: dark, pocket: inset)
        c.saveGState()
        c.translateBy(x: 519, y: inset ? 469 : 450)
        c.scaleBy(x: scale, y: scale)
        c.rotate(by: 0.245)
        for i in 0..<4 {
            let offset = Double(i) - 1.5
            let w: Double = inset ? 119 : 114
            let h = play ? (465.0 - 94.0 * Double(i)) : (inset ? 414.0 - curve*offset*offset : 369.0)
            let top = play ? -h/2 - offset*37 : -h/2 - offset*65
            let left = offset * (w + 17.5) - w/2
            let side = block(left,top, w,h+32,41)
            blurred(side,tint(shade[i]),tint(0x020109,0.48),y:17,blur:17,x:7)
            gradient(side,[shade[i],foot[i],shade[i]],start:.init(x:left,y:0),end:.init(x:left+w,y:0))
            let bevel = block(left,top,w,h+5,41)
            gradient(bevel,[bright[i],pure[i],foot[i]],points:[0,0.89,1])
            let surface = block(left+3,top+3,w-6,h-5,39)
            gradient(surface,[bright[i],pure[i]],start:.init(x:left,y:top),end:.init(x:left+80,y:top+h*0.79))
            stroke(surface,tint(0xFFFFFF,0.27),2.3)
            stroke(block(left+5,top+5,w-10,h-10,37),tint(0xFFFFFF,0.1),3)
        }
        c.restoreGState()
    }

    func printKey() {
        chassis(dark:false, pocket:false)
        c.saveGState()
        c.translateBy(x:512,y:459)
        c.rotate(by:0.23)
        for i in 0..<3 {
            let offset = Double(i)-1
            let left = offset*157 - 62
            let y = -202 - offset*68
            let mark = block(left,y,124,399,42)
            blurred(mark,tint(0x222222),tint(0xFFFFFF,0.9), y:3, blur:1)
            gradient(mark,i == 0 ? [0xFB6533,0xF13211] : [0x2B2D30,0x19191B])
        }
        c.restoreGState()
    }
}

@main
enum Draw {
    static func main() throws {
        let pixels = 2048
        for i in 0...3 {
            autoreleasepool {
                let c = CGContext(data: nil, width: pixels, height: pixels, bitsPerComponent: 8,
                                  bytesPerRow: pixels*4, space: CGColorSpace(name: CGColorSpace.sRGB)!,
                                  bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
                c.scaleBy(x:2,y:2)
                c.translateBy(x: 0, y: 1024)
                c.scaleBy(x: 1, y: -1)
                let ink = Ink(c:c)
                switch i {
                case 0: ink.coloredKeys(dark:true, inset:true, play:false, scale:0.89)
                case 1: ink.coloredKeys(dark:false, inset:true, play:false, scale:0.88)
                case 2: ink.coloredKeys(dark:true, inset:true, play:false, scale:0.92,curve:36)
                default: ink.coloredKeys(dark:false, inset:false, play:true,scale:1.02)
                }
                let file = URL(fileURLWithPath: ".work/icon\(i).png")
                let sink = CGImageDestinationCreateWithURL(file as CFURL, UTType.png.identifier as CFString,1,nil)!
                CGImageDestinationAddImage(sink,c.makeImage()!,nil)
                precondition(CGImageDestinationFinalize(sink))
            }
        }
    }
}
