import AppKit

// Draw the three early layouts in AppKit. All measurements are in points.
@MainActor enum Study {
    static let paper = 0xE8E6DF, black = 0x242525, ink = 0x181918
    static let tints = [0xFF643C,0xF7C045,0x71BFFF,0xBADA73]
    static var g:CGContext {NSGraphicsContext.current!.cgContext}
    static func color(_ h:Int, _ a:Double=1) -> NSColor {
        NSColor(srgbRed: Double(h>>16 & 255)/255, green:Double(h>>8 & 255)/255, blue:Double(h & 255)/255, alpha:a)
    }
    static func box(_ x:Double,_ y:Double,_ w:Double,_ h:Double,_ fill:Int,_ radius:Double=0,_ alpha:Double=1) {
        color(fill,alpha).setFill()
        NSBezierPath(roundedRect:NSRect(x:x,y:y,width:w,height:h),xRadius:radius,yRadius:radius).fill()
    }
    static func dot(_ x:Double,_ y:Double,_ r:Double,_ c:Int,_ a:Double=1) {
        color(c,a).setFill()
        NSBezierPath(ovalIn:NSRect(x:x-r,y:y-r,width:r*2,height:r*2)).fill()
    }
    static func type(_ str:String,_ x:Double,_ y:Double,_ size:Double,_ c:Int,_ weight:NSFont.Weight = .regular,
                     _ style:String="system",_ align:Double=0,_ spacing:Double=0){
        var font=NSFont.systemFont(ofSize:size,weight:weight)
        switch style {
        case "mono":font = NSFont.monospacedSystemFont(ofSize:size,weight:weight)
        case "serif":font = NSFont(name:"Baskerville-Italic",size:size) ?? font
        case "dense":font = NSFont(name:"HelveticaNeue-CondensedBlack",size:size) ?? font
        default:break
        }
        let attrs:[NSAttributedString.Key:Any]=[.font:font,.foregroundColor:color(c),.kern:spacing]
        let s=str as NSString
        s.draw(at: CGPoint(x:x-s.size(withAttributes:attrs).width*align,y:y),withAttributes:attrs)
    }
    static func skew(_ x:Double,_ y:Double,_ angle:Double,_ action:()->Void){
        g.saveGState()
        g.translateBy(x:x,y:y)
        g.rotate(by:angle)
        action()
        g.restoreGState()
    }
    static func traffic(_ top:Double) {
        for (i,c) in [0xff6057,0xfebc2e,0x28c740].enumerated(){dot(Double(i*20+25),top,6,c)}
    }
    static func logo(_ x:Double,_ y:Double,_ c:Int) {
        for i in 0..<3 {
            skew(x+Double(i*8),y+Double((2-i)*3),0.26) { box(-3,-9,6,18,c,1.8) }
        }
    }
    static func instrument(_ x:Double,_ y:Double,_ i:Int,_ scale:Double=1) {
        let c=tints[i]
        g.saveGState()
        g.translateBy(x:x,y:y);g.scaleBy(x:scale,y:scale)
        switch i{
        case 0:
            for j in 0..<18 {
                skew(0,24,Double(j)*0.23-2.09) {
                    box(-13,-102,26,109,c,6)
                    box(-13,-102,26,109,0x381607,6,0.04+Double(17-j)*0.024)
                    box(-11,-100,22,35,c,4)
                    box(-10,-99,20,1,0xffffff,0,0.7)
                }
            }
            dot(0,24,11,0x211C18);dot(0,24,6,c)
        case 1:
            for j in 0..<8 {
                let a=Double(j)
                skew(-45+a*12,34-a*9,-0.24) {
                    let p=NSBezierPath(ovalIn:NSRect(x:-34,y:-61,width:68,height:122))
                    p.lineWidth=11
                    color(0x6B4216).setStroke();p.stroke()
                    p.transform(using: AffineTransform(translationByX:-1,byY:-1))
                    p.lineWidth=8;color(c).setStroke();p.stroke()
                }
            }
        case 2:
            for j in 0..<8 {
                let a=Double(j)
                skew(0,56-a*16,0.0) {
                    g.scaleBy(x:1,y:0.5)
                    g.rotate(by:0.5+a*0.08)
                    box(-58,-55,116,116,0x245697,12)
                    box(-61,-61,116,116,c,12)
                    box(-61,-61,116,116,0x093c7d,12,0.065*(7-a))
                }
            }
        default:
            for j in 0..<18 {
                skew(0,0,Double(j)*Double.pi/9) {
                    box(-11,-92,22,54,c,6)
                    box(3,-92,9,54,0x41552b,5,0.4)
                }
            }
            dot(0,0,70,c);dot(0,0,35,0x465631);dot(0,4,32,0x191B1D)
        }
        g.restoreGState()
    }
    static func explicitTimeline() {
        box(0,0,1100,748,0x17191C)
        box(0,0,1100,60,0x27292E);traffic(30)
        type("Keysplice",99,18,19,0xFFFFFF,.bold)
        type("Movement 01     /     03:00",550,22,13,0xc8c8c8,.medium,"mono",0.5)
        box(979,14,98,32,0xC5DB68,6)
        type("Export",1028,21,14,black,.bold,"system",0.5)
        box(164,84,772,318,0xE7E3DA,4)
        type("F O R M    S T U D I E S     /    0 1",188,104,10,black,.semibold,"mono")
        for i in 0..<4 {instrument(259+Double(i)*194,253,i,0.82)}
        type("Play source",26,429,14,0xd8d8d8,.medium)
        type("00:01.182",550,419,26,0xf4f4f4,.medium,"mono",0.5)
        type("Record performance    ●",1072,427,15,0xff725f,.semibold,"system",1)
        box(0,468,1100,280,0x23252a)
        for j in 0..<81 {
            let x=176+Double(j)*11.2
            box(x,470,1,j%10==0 ? 278:8,0x36383c)
            if j%10==0 {type("." + String(j/10),x+3,480,10,0x999ca1,.medium,"mono")}
        }
        for i in 0..<4 {
            let y=508+Double(i)*58
            box(0,y-9,1100,1,0x333638)
            box(24,y,36,36,0x46484d,6)
            type(["A","S","D","F"][i],42,y+6,18,0xffffff,.bold,"mono",0.5)
            type("Region 0"+String(i+1),74,y+9,13,0xeaeaea,.semibold)
            let x=194+Double(i)*166
            box(x,y,285,36,tints[i],4)
            for j in 0...50{let h=(1+sin(Double(j)*0.38))*8+3;box(x+15+Double(j)*5,y+18-h/2,3,h,black,1,0.65)}
        }
        box(546,472,2,276,0xf9f8ff)
    }
    static func console() {
        box(0,0,1100,748,paper);traffic(31)
        logo(103,29,black);type("Keysplice",136,17,21,black,.bold,"system",0,-0.6)
        type("Open clip...",907,24,14,ink,.medium,"system",1)
        box(940,14,133,35,black,18)
        type("Export take",1007,23,14,0xffffff,.semibold,"system",0.5)
        box(23,70,1054,385,0xffffff,19);box(23,68,1054,385,0xB3B1AB,19)
        box(25,70,1050,380,0x101111,17);box(29,75,1042,371,0x191B1D,15)
        type("●  KINETIC STUDY",55,98,12,0xd3d3d1,.medium,"mono",0.0,0.7)
        type("SAMPLE  /  01",1040,98,12,0x969696,.medium,"mono",1)
        for i in 0..<4 {
            let x=167+Double(i)*255
            instrument(x,249,i,1.09)
            type(["A","S","D","F"][i],x,386,15,tints[i],.bold,"mono",0.5)
        }
        dot(48,492,7,0xf65329)
        type("Tap the keys in any order",69,478,21,black,.semibold,"system",0,-0.4)
        type("▷   Original        ↺   Reset",1049,481,15,black,.semibold,"system",1)
        box(32,526,1036,143,0x3f403d,14)
        for i in 0..<4 {
            let x=38+Double(i)*257.5
            box(x,533,252,130,0xACA9A2,10)
            box(x+4,533,244,117,0xfaf8f2,9)
            box(x+5,535,242,115,0xF4F2EC,9)
            type(["A","S","D","F"][i],x+23,545,40,0x272928,.semibold)
            box(x+178,561,45,9,tints[i],4)
            for j in 0..<53 {
                let a = Double(j)
                let h = 2+abs(sin(a*0.19+Double(i))*sin(a*0.45))*27*exp(-a/39)
                box(x+23+a*3.95,618-h/2,2.2,h,black,1)
            }
        }
        type("DEMO    /    Form study.mov",40,696,13,0x53534e,.medium,"mono")
        for i in 0..<40 {box(460+Double(i)*4.6,694,2.1,18,0x9a9993,1)}
        type("00:00.000",1054,690,22,black,.medium,"mono",1)
    }
    static func folio() {
        let c=0x1f2920
        box(0,0,1100,748,0xF7F3E8);traffic(31)
        type("Keysplice",37,75,62,c,.regular,"serif")
        type("File   /   Example 01",1061,24,14,c,.medium,"mono",1)
        box(36,156,1028,2,c)
        box(36,182,635,445,0xd94526)
        type("Kinetic",56,174,164,0xf8efd9,.heavy,"dense",0,-5)
        type("matter",56,331,162,c,.heavy,"dense",0,-5)
        for j in 0..<23 {box(65+Double(j)*24,528,17,64,0xf9efda,0,0.34+Double(j)/34)}
        type("01    /    Original recording",38,648,15,c,.medium,"mono")
        type("Perform a new take.",706,180,29,c,.medium,"serif")
        for j in 0..<4 {
            let y=248+Double(j)*90
            box(706,y,357,1,0xC4BFB1)
            type(["A","S","D","F"][j],710,y+12,50,c,.medium,"serif")
            type(["Rise","Set","Shift","Settle"][j],777,y+31,21,c,.medium)
            type("0."+String(120+j*270)+"  s",1058,y+35,14,c,.medium,"mono",1)
        }
        box(706,627,358,58,c)
        type("Play this take   →",885,644,20,0xf8f5eb,.medium,"system",0.5)
    }
    static func render(_ name:String,_ drawing:()->Void){
        let rep=NSBitmapImageRep(bitmapDataPlanes:nil,pixelsWide:2200,pixelsHigh:1496,bitsPerSample:8,samplesPerPixel:4,hasAlpha:true,isPlanar:false,colorSpaceName:.deviceRGB,bytesPerRow:0,bitsPerPixel:32)!
        rep.size=NSSize(width:1100,height:748)
        let base=NSGraphicsContext(bitmapImageRep:rep)!
        NSGraphicsContext.saveGraphicsState()
        let context=base.cgContext
        context.translateBy(x:0,y:748);context.scaleBy(x:1,y:-1)
        NSGraphicsContext.current=NSGraphicsContext(cgContext:context,flipped:true)
        drawing()
        NSGraphicsContext.restoreGraphicsState()
        try! rep.representation(using:.png,properties:[:])!.write(to:URL(fileURLWithPath:"Design/Studies/"+name+".png"))
    }
    static func run(){render("Sequence",explicitTimeline);render("Console",console);render("Folio",folio)}
}
Study.run()
