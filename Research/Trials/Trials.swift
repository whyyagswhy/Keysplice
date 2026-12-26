import AppKit
import AVFoundation

struct Span {
    var lo, hi, first, last: Int
}
struct Samples {
    let frames: [CGImage]
    let spans: [Span]
    static func read(url: URL) async throws -> Samples {
        let asset = AVURLAsset(url:url)
        let track = try await asset.loadTracks(withMediaType:.video)[0]
        print("track loaded", ProcessInfo.processInfo.systemUptime)
        let reader = try AVAssetReader(asset:asset)
        let out = AVAssetReaderTrackOutput(track:track, outputSettings:[
            kCVPixelBufferPixelFormatTypeKey as String:kCVPixelFormatType_32BGRA])
        reader.add(out)
        guard reader.startReading() else {throw reader.error!}
        print("reading", ProcessInfo.processInfo.systemUptime)
        var frames = [CGImage](), starts=[Int](repeating:999,count:640), ends=[Int](repeating:0,count:640)
        var history=[[Int]]()
        var previous=[UInt8](repeating:0,count:640*288)
        while let sample = out.copyNextSampleBuffer(), let px = sample.imageBuffer {
            if frames.count % 30 == 0 {print("frame",frames.count,ProcessInfo.processInfo.systemUptime)}
            CVPixelBufferLockBaseAddress(px,.readOnly)
            defer{ CVPixelBufferUnlockBaseAddress(px,.readOnly) }
            let bytes = CVPixelBufferGetBaseAddress(px)!.assumingMemoryBound(to:UInt8.self)
            let stride = CVPixelBufferGetBytesPerRow(px)
            let ctx = CGContext(data:bytes, width:640,height:288,bitsPerComponent:8,bytesPerRow:stride,
                space:CGColorSpaceCreateDeviceRGB(),bitmapInfo:CGImageAlphaInfo.premultipliedFirst.rawValue|CGBitmapInfo.byteOrder32Little.rawValue)!
            var hits=[Int](repeating:0,count:640)
            for y in 0..<288 {
                for x in 0..<640 {
                    let here = bytes[y*stride + x*4 + 1], at = y*640+x
                    if !frames.isEmpty && abs(Int(here)-Int(previous[at]))>28 {
                        hits[x]+=1
                        starts[x] = min(starts[x],frames.count)
                        ends[x] = frames.count
                    }
                    previous[at] = here
                }
            }
            history.append(hits)
            let copy=Data(bytes:bytes,count:stride*288)
            frames.append(CGImage(width:640,height:288,bitsPerComponent:8,bitsPerPixel:32,bytesPerRow:stride,
                space:ctx.colorSpace!,bitmapInfo:ctx.bitmapInfo,provider:CGDataProvider(data:copy as CFData)!,
                decode:nil,shouldInterpolate:true,intent:.defaultIntent)!)
        }
        var spans = [Span]()
        for x in 0..<640 where ends[x]>0 {
            if let last=spans.last, x-last.hi<24 {
                spans[spans.count-1] = Span(lo:last.lo,hi:x,first:min(starts[x],last.first),last:max(ends[x],last.last))
            } else {
                spans.append(Span(lo:x,hi:x,first:starts[x],last:ends[x]))
            }
        }
        let filtered = spans.compactMap { span -> Span? in
            let intervals = history.indices.filter { history[$0][span.lo...span.hi].reduce(0,+) >= 35 }
            guard let first=intervals.first, let last=intervals.last else {return nil}
            return Span(lo:span.lo,hi:span.hi,first:first,last:last)
        }
        return Samples(frames:frames,spans:filtered)
    }
}

@MainActor final class Bench: NSView {
    let windowGlass=NSVisualEffectView()
    var origin = 0.0
    override func draw(_ dirtyRect:NSRect) {
        NSColor.white.setFill(); bounds.fill()
        for x in 0..<720{
            if (x/(1+(x/90)*2))%2 == 0 {
                NSColor.black.setFill()
                NSRect(x:Double(x)+origin,y:70,width:1,height:220).fill()
            }
        }
        ("Slide test chart   /   DRAG" as NSString).draw(at:NSPoint(x:26,y:26),withAttributes:[.font:NSFont.monospacedSystemFont(ofSize:15,weight:.medium),.foregroundColor:NSColor.black])
    }
    override func mouseDragged(with event:NSEvent) {
        origin = max(-80,min(80,event.locationInWindow.x-360)); needsDisplay=true
        print("chart shifted",origin)
    }
    func install() {
        windowGlass.frame=NSRect(x:0,y:70,width:720,height:110)
        windowGlass.blendingMode = .withinWindow
        windowGlass.state = .active
        windowGlass.material = .sidebar
        addSubview(windowGlass)
    }
}

@MainActor final class Player: NSView {
    var movie: Samples!
    var starts = [Int:Double]()
    var keys=["a","s","d","f"]
    override var acceptsFirstResponder:Bool {true}
    override func keyDown(with e:NSEvent){
        guard let i = keys.firstIndex(of:e.charactersIgnoringModifiers ?? ""), i<movie.spans.count else{return}
        starts[i]=e.timestamp
        print("key",i,e.timestamp)
        redraw()
    }
    func redraw(){
        needsDisplay=true
        if starts.values.contains(where:{ ProcessInfo.processInfo.systemUptime-$0<0.8 }){
            DispatchQueue.main.asyncAfter(deadline:.now()+1/60.0){[weak self] in self?.redraw()}
        }
    }
    override func draw(_ dirtyRect:NSRect) {
        NSColor.windowBackgroundColor.setFill();bounds.fill()
        let ctx=NSGraphicsContext.current!.cgContext
        let dest=CGRect(x:40,y:68,width:640,height:288)
        ctx.draw(movie.frames[0],in:dest)
        for (i,span) in movie.spans.prefix(4).enumerated(){
            let time = starts[i].map{ProcessInfo.processInfo.systemUptime-$0} ?? -3.0
            let n = max(0,min(movie.frames.count-1,span.first+Int(time*30)))
            ctx.saveGState()
            ctx.clip(to:CGRect(x:40+span.lo-4,y:68,width:span.hi-span.lo+9,height:288))
            ctx.draw(movie.frames[n],in:dest)
            ctx.restoreGState()
            let label = keys[i].uppercased()+" · "+(time<0 ? "ready" : (n>=span.last ? "done" : "in play"))
            (label as NSString).draw(at: NSPoint(x:40+(span.lo+span.hi)/2-42,y:24),
                withAttributes:[.font:NSFont.monospacedSystemFont(ofSize:14,weight:.medium),.foregroundColor:NSColor.labelColor])
        }
    }
}

@main @MainActor final class Trials:NSObject,NSApplicationDelegate {
    let win = NSWindow(contentRect:NSRect(x:0,y:0,width:720,height:360),styleMask:[.titled,.closable],backing:.buffered,defer:false)
    let root = URL(fileURLWithPath:CommandLine.arguments[1])
    static func main() {
        DispatchQueue.global().asyncAfter(deadline:.now()+12) { exit(2) }
        let app=NSApplication.shared
        app.setActivationPolicy(.regular)
        let delegate=Trials()
        app.delegate=delegate
        withExtendedLifetime(delegate){app.run()}
    }
    func shot(_ file:String){
        let view=win.contentView!.superview!
        view.displayIfNeeded()
        let r=view.bitmapImageRepForCachingDisplay(in:view.bounds)!
        view.cacheDisplay(in:view.bounds,to:r)
        if file=="Chart" {
            for f in [0.40,0.65] {
                let row=(0..<r.pixelsWide).compactMap { r.colorAt(x:$0,y:Int(Double(r.pixelsHigh)*f))?.usingColorSpace(.sRGB)?.greenComponent }
                print("test row",f,"min",row.min() ?? 0,"max",row.max() ?? 0)
            }
        }
        try! r.representation(using:.png,properties:[:])!.write(to:root.appendingPathComponent(file+".png"))
    }
    func key(_ code:UInt16,_ letter:String) {
        for t in [NSEvent.EventType.keyDown,.keyUp] {
            NSApp.postEvent(NSEvent.keyEvent(with:t, location:.zero, modifierFlags:[], timestamp:ProcessInfo.processInfo.systemUptime, windowNumber:win.windowNumber,context:nil,characters:letter,charactersIgnoringModifiers:letter,isARepeat:false,keyCode:code)!,atStart:false)
        }
    }
    func applicationDidFinishLaunching(_ n:Notification) {
        let bench=Bench(frame:NSRect(x:0,y:0,width:720,height:360))
        win.title="B  /  Material bench"
        win.contentView=bench
        bench.install()
        win.center();win.makeKeyAndOrderFront(nil);NSApp.activate()
        Task{
           do {
            try await Task.sleep(for:.milliseconds(550))
            shot("Chart")
            for (t,x) in [(NSEvent.EventType.leftMouseDown,360),(.leftMouseDragged,302),(.leftMouseUp,302)] {
                NSApp.postEvent(NSEvent.mouseEvent(with:t,location:NSPoint(x:x,y:200),modifierFlags:[],timestamp:ProcessInfo.processInfo.systemUptime,windowNumber:win.windowNumber,context:nil,eventNumber:1,clickCount:1,pressure:1)!,atStart:false)
            }
            try await Task.sleep(for:.milliseconds(350))
            shot("Shifted")
            let start=ProcessInfo.processInfo.systemUptime
            print("starting", start)
            let source=try await Samples.read(url:Bundle.main.url(forResource:"Shapes",withExtension:"mp4")!)
            print("decode seconds",ProcessInfo.processInfo.systemUptime-start,"frame count",source.frames.count,"spans",source.spans)
            let player=Player(frame:bench.frame); player.movie=source
            win.title="M  /  Perform a flat movie"
            win.contentView=player;win.makeFirstResponder(player)
            try await Task.sleep(for:.milliseconds(300))
            shot("Unplayed")
            key(2,"d")
            try await Task.sleep(for:.milliseconds(300))
            shot("Right")
            key(0,"a")
            try await Task.sleep(for:.milliseconds(320))
            shot("Left")
            key(1,"s")
            try await Task.sleep(for:.milliseconds(750))
            shot("All")
           } catch {print(error)}
            NSApp.terminate(nil)
        }
    }
}
