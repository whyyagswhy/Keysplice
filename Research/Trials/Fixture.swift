import CoreGraphics
import Foundation

// Original independent UI motions. The detector never sees these coordinates.
let space = CGColorSpace(name: CGColorSpace.sRGB)!
let bitmap = CGContext(data:nil, width:640, height:288,bitsPerComponent:8,bytesPerRow:640*4,space:space,
    bitmapInfo:CGImageAlphaInfo.noneSkipLast.rawValue)!
@MainActor func capsule(_ rect: CGRect, _ radius: CGFloat, _ rgb: Int) {
    let components = [16,8,0].map { CGFloat(rgb >> $0 & 255) / 255 } + [1]
    bitmap.setFillColor(CGColor(colorSpace:space,components:components)!)
    bitmap.addPath(CGPath(roundedRect:rect,cornerWidth:radius,cornerHeight:radius,transform:nil))
    bitmap.fillPath()
}
for i in 0..<90 {
    func pulse(_ start:Int) -> Double {
        let t = Double(max(0, min(18, i-start))) / 18.0
        return t*t*(3-2*t)
    }
    capsule(CGRect(x:0,y:0,width:640,height:288),0,0x14212b)
    let left = pulse(11), center = pulse(37), right = pulse(62)
    capsule(CGRect(x:50,y:106,width:136,height:76),38,left>0.5 ? 0xe4553a : 0x2f3f4e)
    capsule(CGRect(x:56+left*60,y:112,width:64,height:64),32,0xffeed0)
    for j in -1...1 {
        let h = 32 + (90-Double(abs(j))*42)*center
        capsule(CGRect(x:307+Double(j)*38,y:144-h/2,width:26,height:h),13,0x90e9a6)
    }
    let size=40+84*right
    bitmap.saveGState()
    bitmap.translateBy(x:522,y:144)
    bitmap.rotate(by:right*Double.pi/4)
    capsule(CGRect(x:-size/2,y:-size/2,width:size,height:size),8,0xfec854)
    bitmap.restoreGState()
    FileHandle.standardOutput.write(Data(bytes:bitmap.data!, count:640*288*4))
}
