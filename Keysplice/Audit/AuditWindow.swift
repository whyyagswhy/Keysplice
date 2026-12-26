#if KEYSPLICE_AUDIT
import AppKit
import Darwin

extension Audit {
    /// Check the restriction on this process alone. The test sends no packets, even without the profile.
    func offlineStudy() throws {
        guard FileManager.default.fileExists(atPath: root.appendingPathComponent("isolation.txt").path) else {
            trace("standard process environment")
            return
        }
        let fd = socket(AF_INET, SOCK_STREAM, IPPROTO_TCP)
        if fd == -1 {
            try expect(errno == EPERM, "test process denied TCP")
            return
        }
        defer { Darwin.close(fd) }
        var address = sockaddr_in()
        address.sin_len = UInt8(MemoryLayout<sockaddr_in>.size)
        address.sin_family = sa_family_t(AF_INET)
        address.sin_addr.s_addr = INADDR_LOOPBACK.bigEndian
        let size = socklen_t(address.sin_len)
        let denied = withUnsafePointer(to: &address) { pointer in
            pointer.withMemoryRebound(to: sockaddr.self, capacity: 1) {
                Darwin.bind(fd, $0, size) == -1 && errno == EPERM
            }
        }
        try expect(denied, "local test port refused with offline profile")
    }

    /// Capture the key's travel separately so these snapshots don't slow down the playback test.
    func keyTravelStudy() async throws {
        trace("key travel")
        let folder = root.appendingPathComponent("Travel", isDirectory: true)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        guard let surface = window.contentView?.superview else { throw CheckFailure("missing surface") }
        let box = try target("Play movement D").frame.insetBy(dx: -2, dy: -6)
        let rect = surface.convert(
            CGRect(x: box.minX, y: window.frame.height - box.maxY, width: box.width, height: box.height), from: nil
        ).integral
        var frames: [(Int, NSBitmapImageRep)] = []
        let clock = ProcessInfo.processInfo
        let start = clock.systemUptime
        for instant in [
            0, 16, 32, 48, 64, 80, 96, 112, 130, 148, 175, 200, 220, 238, 258, 278, 305, 330, 360, 408, 470, 590, 740,
        ] {
            let rest = instant - Int((clock.systemUptime - start) * 1000)
            // Yield even when a capture runs late so the spring and key-up handler can run.
            if instant > 0 { try await pause(max(8, rest)) }
            if instant == 16 || instant == 220 { simulateKey("d", code: 2, pressed: true) }
            if instant == 112 || instant == 258 { simulateKey("d", code: 2, pressed: false) }
            guard let rep = surface.bitmapImageRepForCachingDisplay(in: rect) else {
                throw CheckFailure("travel bitmap")
            }
            surface.cacheDisplay(in: rect, to: rep)
            frames.append((Int((clock.systemUptime - start) * 1000), rep))
        }
        try expect(deck.take.hits.map(\.area) == [2, 2], "interrupt and retrigger")
        try expect(deck.pressed.isEmpty, "spring released on its own")
        escape()
        try expect(!deck.hasTake && deck.pressed.isEmpty, "clean release")
        for (i, item) in frames.enumerated() {
            try autoreleasepool {
                guard let data = item.1.representation(using: .png, properties: [:]) else {
                    throw CheckFailure("key sample")
                }
                try data.write(to: folder.appendingPathComponent(String(format: "%02d-%03dms.png", i, item.0)))
            }
        }
        try await pause(160)
    }

    func systemStudy() async throws {
        trace("app and window commands")
        let others = NSApp.windows
        try menuCommand(.about)
        try await pause(540)
        guard
            let about = NSApp.windows.first(where: {
                $0 !== window && $0.isVisible && !others.contains($0) && $0.styleMask.contains(.closable)
            })
        else {
            throw CheckFailure("new About window")
        }
        try snapshot("63-about", of: about)
        about.performClose(nil)
        try await pause(140)
        try expect(!about.isVisible, "close about")
        let start = window.frame.size
        try standard(#selector(NSWindow.performZoom(_:)))
        try await shot("64-zoom", wait: 560)
        try expect(start != window.frame.size, "zoom")
        try standard(#selector(NSWindow.performZoom(_:)))
        try await pause(520)
        try expect(abs(window.frame.width - start.width) < 2, "zoom back")
        try standardShortcut(#selector(NSWindow.performMiniaturize(_:)), code: 46)
        try await pause(690)
        try expect(window.isMiniaturized, "minimize")
        window.deminiaturize(nil)
        try await pause(740)
        try expect(!window.isMiniaturized && window.isVisible, "restore")
        try standardShortcut(#selector(NSApplication.hide(_:)), code: 4, window: false)
        try await pause(480)
        try expect(NSApp.isHidden, "hide")
        NSApp.unhideWithoutActivation()
        try await pause(400)
        try expect(!NSApp.isHidden && window.isVisible, "unhide")
        try await fullScreenStudy()
        try await resize(1080, 710)
    }

    /// AppKit replaces the Full Screen shortcut with Globe-F and a hidden
    /// equivalent on some hosts. Only system-provided items can use Globe.
    func screenShortcut(_ required: NSEvent.ModifierFlags) throws -> Bool {
        let action = #selector(NSWindow.toggleFullScreen(_:))
        let groups = NSApp.mainMenu?.items.compactMap(\.submenu) ?? []
        guard let menu = groups.first(where: { $0.items.contains(where: { $0.action == action }) }),
            let event = CGEvent(keyboardEventSource: nil, virtualKey: 3, keyDown: true)
        else {
            throw CheckFailure("full screen command")
        }
        let controls = menu.items.filter { $0.action == action }
        print("system key bindings", controls.map { [$0.keyEquivalentModifierMask.rawValue, $0.isHidden ? 1 : 0] })
        guard controls.contains(where: { $0.keyEquivalentModifierMask == required }) else { return false }
        let previous = controls.map(\.target)
        defer { for (item, original) in zip(controls, previous) { item.target = original } }
        for item in controls { item.target = window }
        event.flags = CGEventFlags(rawValue: UInt64(required.rawValue))
        guard let key = NSEvent(cgEvent: event) else { throw CheckFailure("full screen key") }
        return menu.performKeyEquivalent(with: key)
    }

    func fullScreenStudy() async throws {
        trace("native full screen")
        guard !window.styleMask.contains(.fullScreen) else { throw CheckFailure("starts windowed") }
        let globe = try screenShortcut(.function)
        if !globe { try standard(#selector(NSWindow.toggleFullScreen(_:))) }
        print("globe entered", globe)
        for _ in 0..<50 where !window.styleMask.contains(.fullScreen) { try await pause(70) }
        try await pause(1080)
        guard window.styleMask.contains(.fullScreen) else { throw CheckFailure("full screen refused") }
        try snapshot("65-full-screen")
        let fullTitle = try target("Keysplice")
        try expect(deck.fullScreen && fullTitle.frame.minX < 90, "full-screen title alignment")
        let controls = NSApp.mainMenu?.items.compactMap(\.submenu).flatMap(\.items) ?? []
        try expect(controls.contains(where: { $0.title == "Exit Full Screen" && !$0.isHidden }), "exit menu label")
        let alternate = try screenShortcut([.command, .control])
        if !alternate { try standard(#selector(NSWindow.toggleFullScreen(_:))) }
        print("alternate exited", alternate)
        for _ in 0..<50 where window.styleMask.contains(.fullScreen) { try await pause(70) }
        try await pause(990)
        try expect(!window.styleMask.contains(.fullScreen), "exit full screen")
        try snapshot("66-windowed")
        let regularTitle = try target("Keysplice")
        try expect(!deck.fullScreen && regularTitle.frame.minX > 100, "restore space for traffic lights")
        try expect(alternate, "Control-Command-F binding")
        if controls.contains(where: {
            $0.action == #selector(NSWindow.toggleFullScreen(_:)) && $0.keyEquivalentModifierMask == .function
        }) {
            try expect(globe, "Globe-F binding")
        }
    }
}
#endif
