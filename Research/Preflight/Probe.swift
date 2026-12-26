import AppKit

@MainActor final class Probe: NSObject, NSApplicationDelegate {
    let window = NSWindow(contentRect: NSRect(x: 0,y: 0,width: 390,height: 160),
        styleMask: [.titled,.closable], backing: .buffered, defer: false)
    let label = NSTextField(labelWithString: "Ready")
    var events = 0
    @objc func count(_ sender: Any?) {
        events += 1
        label.stringValue = "Received \(events) of 2 events"
        print("event", events)
    }
    func applicationDidFinishLaunching(_ notification: Notification) {
        window.title = "Input probe"
        window.center()
        let button = NSButton(title: "Press or click", target:self, action:#selector(count(_:)))
        button.keyEquivalent = "\r"
        button.frame = NSRect(x: 120,y: 32,width: 150,height: 34)
        label.alignment = .center
        label.font = .systemFont(ofSize: 20, weight: .medium)
        label.frame = NSRect(x: 0,y: 90,width: 390,height: 32)
        window.contentView!.addSubview(label)
        window.contentView!.addSubview(button)
        window.makeKeyAndOrderFront(nil)
        NSApp.activate()
        print("launched", window.windowNumber, "screens",NSScreen.screens.count)
        DispatchQueue.main.asyncAfter(deadline:.now()+0.4) { [self] in
            for type in [NSEvent.EventType.leftMouseDown, .leftMouseUp] {
                let event = NSEvent.mouseEvent(with:type, location:NSPoint(x:195,y:49), modifierFlags:[],
                    timestamp:ProcessInfo.processInfo.systemUptime, windowNumber:window.windowNumber,
                    context:nil,eventNumber:1,clickCount:1,pressure:1)!
                NSApp.postEvent(event, atStart:false)
            }
        }
        DispatchQueue.main.asyncAfter(deadline:.now()+0.9) { [self] in
            for type in [NSEvent.EventType.keyDown,.keyUp] {
                let event = NSEvent.keyEvent(with:type,location:.zero,modifierFlags:[],
                    timestamp:ProcessInfo.processInfo.systemUptime,windowNumber:window.windowNumber,
                    context:nil,characters:"\r",charactersIgnoringModifiers:"\r",isARepeat:false,keyCode:36)!
                NSApp.postEvent(event,atStart:false)
            }
        }
        DispatchQueue.main.asyncAfter(deadline:.now()+1.5) { [self] in
            let v = window.contentView!.superview!
            v.displayIfNeeded()
            if let rep = v.bitmapImageRepForCachingDisplay(in:v.bounds) {
                v.cacheDisplay(in:v.bounds,to:rep)
                let file = URL(fileURLWithPath:CommandLine.arguments[1])
                try! rep.representation(using:.png,properties:[:])!.write(to:file)
                print("snapshot", rep.pixelsWide, rep.pixelsHigh)
            }
            print("success",events == 2)
            NSApp.terminate(nil)
        }
    }
}
let app = NSApplication.shared
app.setActivationPolicy(.regular)
let delegate = Probe()
app.delegate = delegate
app.run()
