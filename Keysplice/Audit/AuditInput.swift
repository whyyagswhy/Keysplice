#if KEYSPLICE_AUDIT
import AppKit

struct CheckFailure: Error, CustomStringConvertible {
    let description: String
    init(_ description: String) { self.description = description }
}

extension Audit {
    func expect(_ value: Bool, _ label: String) throws {
        if !value { throw CheckFailure(label) }
        print("OK",label)
    }

    func dumpUI(_ node: Any, depth: Int = 0) {
        guard let o = node as? NSObject, depth < 12 else { return }
        let obj: AnyObject = o
        let role = obj.accessibilityRole?()?.rawValue ?? "root"
        let label = obj.accessibilityLabel?() ?? ""
        let title = obj.accessibilityTitle?() ?? ""
        let value = o.responds(to: NSSelectorFromString("accessibilityValue")) ? (o.perform(NSSelectorFromString("accessibilityValue"))?.takeUnretainedValue() as? String ?? "") : ""
        let frame = obj.accessibilityFrame?() ?? .zero
        let local = window.convertFromScreen(frame)
        print(String(repeating: " ", count: depth), role, label, title, value,
              Int(local.midX), Int(window.frame.height-local.midY), "\(Int(frame.width))x\(Int(frame.height))")
        for child in obj.accessibilityChildren?() ?? [] {
            dumpUI(child, depth: depth+1)
        }
    }

    func menuCommand(_ action: Command) throws {
        for submenu in NSApp.mainMenu?.items.compactMap(\.submenu) ?? [] {
            if let item = submenu.items.first(where: { $0.target === app && $0.tag == action.rawValue }) {
                submenu.update()
                if !item.isEnabled || !app.validateMenuItem(item) {
                    print("menu state", item.title, "AppKit",item.isEnabled,"delegate",app.validateMenuItem(item),
                          "undo",deck.history.canUndo,"redo",deck.history.canRedo,"activity",deck.activity)
                }
                try expect(item.isEnabled && app.validateMenuItem(item), "enabled \(item.title)")
                submenu.performActionForItem(at: submenu.index(of: item))
                return
            }
        }
        throw CheckFailure("missing menu command \(action)")
    }

    @discardableResult
    func shortcut(_ letter: String, _ code: UInt16, flags: NSEvent.ModifierFlags = .command) -> Bool {
        // Core Graphics supplies the current keyboard layout's real shifted character pair.
        // No global event is posted. Only this application's menu sees the event.
        let options = flags
        guard let raw = CGEvent(keyboardEventSource: nil, virtualKey: code, keyDown: true) else { return false }
        raw.flags = CGEventFlags(rawValue:UInt64(options.rawValue))
        guard let e = NSEvent(cgEvent:raw) else { return false }
        let found = NSApp.mainMenu?.performKeyEquivalent(with:e) ?? false
        print("shortcut",letter,found)
        return found
    }

    /// Coordinates from the top-left of the app window in points.
    func mouse(_ x: Double, _ y: Double, to end: CGPoint? = nil, settle: Int = 165) async throws {
        let source = NSPoint(x: x, y: window.frame.height-y)
        let dest = end.map { NSPoint(x: $0.x, y: window.frame.height-$0.y) } ?? source
        let view = window.contentView!.superview!.hitTest(source)
        print("mouse",x,y,view.map {String(describing:type(of:$0))} ?? "nil")
        for (i,kind) in ([NSEvent.EventType.leftMouseDown] + (end == nil ? [] : Array(repeating: .leftMouseDragged, count: 5)) + [.leftMouseUp]).enumerated() {
            let t = min(1, CGFloat(i)/5)
            let p = CGPoint(x: source.x + t * (dest.x-source.x), y: source.y + t * (dest.y-source.y))
            let event = NSEvent.mouseEvent(with:kind,location:p,modifierFlags:[],
                timestamp:ProcessInfo.processInfo.systemUptime,windowNumber:window.windowNumber,
                context:nil,eventNumber:i+1,clickCount:1,pressure:kind == .leftMouseUp ? 0 : 1)!
            NSApp.postEvent(event,atStart:false)
            if end != nil { try await pause(30) }
        }
        try await pause(settle)
    }

    func controlStudy() async throws {
        try await pause(450)
        dumpUI(window.contentView!)
        for m in NSApp.mainMenu?.items.compactMap(\.submenu) ?? [] {
            print("menu",m.title,m.items.map { "\($0.title) \($0.keyEquivalent) \($0.keyEquivalentModifierMask.rawValue) alt=\($0.isAlternate) hidden=\($0.isHidden)" })
        }
        try snapshot("01-start")
        try await mouse(385, 555)
        try expect(deck.take.hits == [Hit(area: 1, frame: 0)], "mouse struck S exactly once")
        try snapshot("02-spring")
        key(" ",49)
        try await pause(100)
        try expect(shortcut("c",8), "copy shortcut dispatched")
        try await pause(100)
        try snapshot("03-copy")
        print("clipboard",deck.targetPasteboard.string(forType:.string)?.prefix(120) ?? "")
        try await mouse(851,32)
        try snapshot("04-areas")
        try expect(deck.editor != nil, "toolbar Areas")
        try snapshot("05-menu")
        dumpUI(window.contentView!)
        let old = deck.editor?.selectedBox
        try await mouse(160,248,to:CGPoint(x:150,y:232))
        try expect(deck.editor?.selectedBox != old, "moved selection")
        try snapshot("06-moved")
        try await mouse(343,677,to:CGPoint(x:489,y:677))
        try expect((70...78).contains(deck.head.frame), "score drag")
        try snapshot("06b-scrub")
        key("\u{1b}",53)
        try menuCommand(.help)
        try await pause(160)
        try snapshot("07-guide")
        key("\u{1b}",53)
        key("r",15)
        try await pause(160)
        try menuCommand(.closeClip)
        try await pause(160)
        try snapshot("08-empty")
        try menuCommand(.demo)
        try await pause(100)
        try snapshot("09-loading")
        for _ in 0..<250 where deck.loading { try await pause(70) }
        try await pause(180)
        key("d",2)
        try await pause(250)
        deck.stop()
        try menuCommand(.closeClip)
        try await pause(120)
        try snapshot("10-discard")
    }
}
#endif
