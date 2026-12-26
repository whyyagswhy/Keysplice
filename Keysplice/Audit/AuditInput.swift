#if KEYSPLICE_AUDIT
import AppKit

struct CheckFailure: Error, CustomStringConvertible {
    let description: String
    init(_ description: String) { self.description = description }
}

extension Audit {
    func expect(_ value: Bool, _ label: String) throws {
        if !value { throw CheckFailure(label) }
        print("OK", label)
    }

    func menuCommand(_ action: Command) throws {
        for submenu in NSApp.mainMenu?.items.compactMap(\.submenu) ?? [] {
            if let item = submenu.items.first(where: { $0.target === app && $0.tag == action.rawValue }) {
                submenu.update()
                if !item.isEnabled || !app.validateMenuItem(item) {
                    print(
                        "menu state", item.title, "AppKit", item.isEnabled, "delegate", app.validateMenuItem(item),
                        "undo", deck.history.canUndo, "redo", deck.history.canRedo, "activity", deck.activity)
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
        raw.flags = CGEventFlags(rawValue: UInt64(options.rawValue))
        guard let e = NSEvent(cgEvent: raw) else { return false }
        let found = NSApp.mainMenu?.performKeyEquivalent(with: e) ?? false
        print("shortcut", letter, found)
        return found
    }

    /// Coordinates from the top-left of the app window in points.
    func mouse(_ x: Double, _ y: Double, to end: CGPoint? = nil, settle: Int = 165) async throws {
        let source = NSPoint(x: x, y: window.frame.height - y)
        let dest = end.map { NSPoint(x: $0.x, y: window.frame.height - $0.y) } ?? source
        let view = window.contentView!.superview!.hitTest(source)
        print("mouse", x, y, view.map { String(describing: type(of: $0)) } ?? "nil")
        for (i, kind)
            in ([NSEvent.EventType.leftMouseDown] + (end == nil ? [] : Array(repeating: .leftMouseDragged, count: 5))
            + [.leftMouseUp]).enumerated()
        {
            let t = min(1, CGFloat(i) / 5)
            let p = CGPoint(x: source.x + t * (dest.x - source.x), y: source.y + t * (dest.y - source.y))
            let event = NSEvent.mouseEvent(
                with: kind, location: p, modifierFlags: [],
                timestamp: ProcessInfo.processInfo.systemUptime, windowNumber: window.windowNumber,
                context: nil, eventNumber: i + 1, clickCount: 1, pressure: kind == .leftMouseUp ? 0 : 1)!
            NSApp.postEvent(event, atStart: false)
            if end != nil { try await pause(30) }
        }
        try await pause(settle)
    }
}
#endif
