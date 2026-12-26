#if KEYSPLICE_AUDIT
import AppKit

extension Audit {
    struct Node {
        var role: String
        var label: String
        var value: String
        var enabled: Bool
        var frame: CGRect
        var center: CGPoint { .init(x: frame.midX, y: frame.midY) }
    }

    func nodes() -> [Node] {
        func elements(_ node: Any, depth: Int) -> [Node] {
            guard let o = node as? NSObject, depth < 14 else { return [] }
            let obj: AnyObject = o
            let role = obj.accessibilityRole?()?.rawValue ?? ""
            let name = obj.accessibilityLabel?() ?? ""
            let title = obj.accessibilityTitle?() ?? ""
            let sel = NSSelectorFromString("accessibilityValue")
            let value = o.responds(to: sel) ? (o.perform(sel)?.takeUnretainedValue() as? String ?? "") : ""
            let raw = obj.accessibilityFrame?() ?? .zero
            let local = window.convertFromScreen(raw)
            let rect = CGRect(
                x: local.minX, y: window.frame.height - local.maxY, width: local.width, height: local.height)
            let label = [name, title, value].first { !$0.isEmpty } ?? ""
            var all = [
                Node(
                    role: role, label: label, value: value, enabled: obj.isAccessibilityEnabled?() ?? true, frame: rect)
            ]
            for child in obj.accessibilityChildren?() ?? [] {
                all.append(contentsOf: elements(child, depth: depth + 1))
            }
            return all
        }
        guard let host = window.contentView else { return [] }
        return elements(host, depth: 0)
    }

    func accessiblePress(_ title: String) throws {
        func find(_ item: Any, depth: Int) -> Bool {
            guard let o = item as? NSObject, depth < 14 else { return false }
            let obj: AnyObject = o
            if (obj.accessibilityTitle?() == title || obj.accessibilityLabel?() == title)
                && obj.accessibilityRole?() == NSAccessibility.Role.button
            {
                return obj.accessibilityPerformPress?() == true
            }
            return (obj.accessibilityChildren?() ?? []).contains { find($0, depth: depth + 1) }
        }
        try expect(find(window.contentView!, depth: 0), "accessibility press \(title)")
    }

    func adjustSlider(_ label: String, increment: Bool) throws {
        func adjust(_ item: Any, depth: Int) -> Bool {
            guard let o = item as? NSObject, depth < 14 else { return false }
            let obj: AnyObject = o
            if (obj.accessibilityTitle?() == label || obj.accessibilityLabel?() == label)
                && obj.accessibilityRole?() == NSAccessibility.Role.slider
            {
                return increment
                    ? obj.accessibilityPerformIncrement?() == true : obj.accessibilityPerformDecrement?() == true
            }
            return (obj.accessibilityChildren?() ?? []).contains { adjust($0, depth: depth + 1) }
        }
        try expect(adjust(window.contentView!, depth: 0), increment ? "AX increment" : "AX decrement")
    }

    func target(_ label: String) throws -> Node {
        let list = nodes()
        guard let result = list.first(where: { $0.label == label && !$0.frame.isEmpty }) else {
            print("Available", list.map(\.label))
            throw CheckFailure("Missing accessible target \(label)")
        }
        return result
    }

    func click(_ label: String, settle: Int = 150) async throws {
        let item = try target(label)
        try expect(item.role == "AXButton" && item.enabled, "click enabled \(label)")
        try await mouse(item.center.x, item.center.y, settle: settle)
    }

    func shot(_ name: String, wait: Int = 130) async throws {
        try await pause(wait)
        try snapshot(name)
    }

    func waitLoaded() async throws {
        for _ in 0..<440 where deck.loading { try await pause(80) }
        try expect(!deck.loading, "reader returned")
        try await pause(120)
    }

    func fixture(_ name: String) -> URL {
        URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
            .deletingLastPathComponent().appendingPathComponent("Tests/Fixtures/\(name).mp4")
    }

    /// A file drag normally comes from a different process. Making AppKit consume a
    /// sandbox extension from the originating process instead emits EPERM on this OS.
    static func provideDrop() -> Never {
        DispatchQueue.global().asyncAfter(deadline: .now() + 6) { exit(97) }
        let args = CommandLine.arguments
        guard args.count >= 4, args[2].hasPrefix("studio.keysplice.test-") else { exit(3) }
        let board = NSPasteboard(name: .init(args[2]))
        board.clearContents()
        let objects = args.dropFirst(3).map { URL(fileURLWithPath: $0) as NSURL }
        guard board.writeObjects(objects) else { exit(1) }
        FileHandle.standardOutput.write(Data([1]))
        _ = FileHandle.standardInput.readData(ofLength: 1)
        exit(0)
    }

    /// Keep the provider alive until the consumer has read its drop, just as
    /// the Finder stays alive during a drag. The provider has its own watchdog.
    func withBoard(_ urls: [URL], receive: @MainActor (NSPasteboard) async throws -> Void) async throws {
        let board = deck.targetPasteboard
        let writer = Process()
        writer.executableURL = Bundle.main.executableURL
        writer.arguments = ["--provide-drop", board.name.rawValue] + urls.map { $0.path }
        let gate = Pipe()
        let handshake = Pipe()
        writer.standardInput = gate
        writer.standardOutput = handshake
        try writer.run()
        defer {
            gate.fileHandleForWriting.closeFile()
            writer.waitUntilExit()
        }
        let token = handshake.fileHandleForReading.readData(ofLength: 1)
        try expect(token == Data([1]) && writer.isRunning, "file URLs on isolated board")
        try await receive(board)
    }

    func host() throws -> DropHost {
        guard let v = window.contentView as? DropHost else { throw CheckFailure("unexpected root") }
        return v
    }

    func drop(_ url: URL) async throws {
        let appView = try host()
        try await withBoard([url]) { file in
            try expect(appView.accepts(file) == .copy, "accepts drop")
            try expect(appView.receive(file), "dropped \(url.lastPathComponent)")
        }
        try await waitLoaded()
    }

    func menuItem(_ command: Command) throws -> NSMenuItem {
        for m in NSApp.mainMenu?.items.compactMap(\.submenu) ?? [] {
            if let it = m.items.first(where: { $0.target === app && $0.tag == command.rawValue }) {
                m.update()
                return it
            }
        }
        throw CheckFailure("menu not installed")
    }

    func standard(_ selector: Selector, window targetWindow: Bool = true) throws {
        for menu in NSApp.mainMenu?.items.compactMap(\.submenu) ?? [] {
            if let item = menu.items.first(where: { $0.action == selector && !$0.isHidden }) {
                let recipient: AnyObject = targetWindow ? window : NSApp
                try expect(NSApp.sendAction(selector, to: recipient, from: item), "native \(item.title)")
                return
            }
        }
        throw CheckFailure("No system menu for \(selector)")
    }

    /// The inactive test app cannot count on a system first responder. Match
    /// the installed item in an NSMenu with the exact native receiver set.
    func standardShortcut(
        _ selector: Selector, code: UInt16,
        flags: NSEvent.ModifierFlags = .command, window isWindow: Bool = true
    ) throws {
        let actions = NSApp.mainMenu?.items.compactMap(\.submenu).flatMap(\.items) ?? []
        guard let action = actions.first(where: { $0.action == selector && !$0.isHidden }),
            let button = action.copy() as? NSMenuItem,
            let cg = CGEvent(keyboardEventSource: nil, virtualKey: code, keyDown: true)
        else {
            throw CheckFailure("standard keyboard shortcut \(selector)")
        }
        cg.flags = CGEventFlags(rawValue: UInt64(flags.rawValue))
        let relay = NSMenu()
        relay.autoenablesItems = false
        button.target = isWindow ? self.window : NSApp
        button.isEnabled = true
        relay.addItem(button)
        guard let event = NSEvent(cgEvent: cg) else { throw CheckFailure("key equivalent \(selector)") }
        try expect(relay.performKeyEquivalent(with: event), "keyboard \(button.title)")
    }

    func escape() { key("\u{1b}", 53) }
    func enter() { key("\r", 36) }
    func space() { key(" ", 49) }
    func arrow(_ code: UInt16, _ flags: NSEvent.ModifierFlags = []) {
        let characters = ["\u{f702}", "\u{f703}", "\u{f701}", "\u{f700}"]
        key(characters[Int(code) - 123], code, mods: flags)
    }

    func scrub(_ label: String = "Original playhead", fraction: Double) async throws {
        let lane = try target(label).frame
        try await mouse(
            lane.minX + 5, lane.midY, to: CGPoint(x: lane.minX + 4 + (lane.width - 8) * fraction, y: lane.midY))
    }

    func screen() throws -> CGRect {
        guard let surface = deck.output as? StageView, let clip = deck.clip else { throw CheckFailure("no canvas") }
        let rect = surface.convert(surface.bounds, to: nil)
        let bounds = CGRect(x: rect.minX, y: window.frame.height - rect.maxY, width: rect.width, height: rect.height)
        return clip.size.fit(in: bounds)
    }

    func spot(_ unit: CGPoint) throws -> CGPoint {
        let r = try screen()
        return .init(x: r.minX + unit.x * r.width, y: r.minY + unit.y * r.height)
    }

    func drag(_ from: CGPoint, _ to: CGPoint) async throws {
        let a = try spot(from)
        try await mouse(a.x, a.y, to: spot(to))
    }
}
#endif
