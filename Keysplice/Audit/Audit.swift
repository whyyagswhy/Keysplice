#if KEYSPLICE_AUDIT
import AppKit

/// Only present in local instrumented builds. Send inputs to this window, never to the frontmost app.
@MainActor final class Audit {
    let app: KeyspliceApp
    var window: InstrumentWindow { app.window }
    var deck: Deck { app.deck }
    let root: URL

    init(_ app: KeyspliceApp, path: String) {
        self.app = app
        root = URL(fileURLWithPath: path, isDirectory: true)
    }

    static func run(_ app: KeyspliceApp, path: String) {
        DispatchQueue.global().asyncAfter(deadline: .now() + 330) { exit(97) }
        Task { @MainActor in
            let audit = Audit(app, path: path)
            do {
                try await audit.scenario()
                app.deck.targetPasteboard.releaseGlobally()
                print("PASS")
                if app.deck.available && !app.deck.hasUnsavedTake {
                    try audit.standard(#selector(NSApplication.terminate(_:)),window:false)
                } else {
                    // Only diagnostic subroutines can finish with a throwaway take.
                    app.deck.quitting = true
                    NSApp.terminate(nil)
                }
            } catch {
                try? Data("FAILED \(error)".utf8).write(to:audit.root.appendingPathComponent("failure.txt"),options:.withoutOverwriting)
                print("FAILED",error)
                exit(2)
            }
        }
    }

    func pause(_ milliseconds: Int) async throws {
        try await Task.sleep(for: .milliseconds(milliseconds))
    }

    func snapshot(_ name: String, of surface: NSWindow? = nil) throws {
        let window = surface ?? self.window
        guard let v = window.contentView?.superview, !v.bounds.isEmpty else {
            throw CheckFailure("No frame to capture at \(window.frame), minimum \(window.minSize)")
        }
        v.layoutSubtreeIfNeeded()
        v.displayIfNeeded()
        guard let rep = v.bitmapImageRepForCachingDisplay(in: v.bounds) else {
            throw CheckFailure("No backing store at \(v.bounds), minimum \(window.minSize)")
        }
        v.cacheDisplay(in: v.bounds, to: rep)
        let url = root.appendingPathComponent(name+".png")
        guard let data = rep.representation(using: .png, properties: [:]) else {
            throw CheckFailure("Failed to encode \(name)")
        }
        try data.write(to: url)
        print(name, window.frame.size, deck.activity, deck.head.frame, deck.areas.count, deck.take.hits)
    }

    func key(_ letter: String, _ code: UInt16 = 0, mods: NSEvent.ModifierFlags = []) {
        for type in [NSEvent.EventType.keyDown, .keyUp] {
            let e = NSEvent.keyEvent(with: type, location: .zero, modifierFlags: mods,
                                     timestamp: ProcessInfo.processInfo.systemUptime,
                                     windowNumber: window.windowNumber, context: nil, characters: letter,
                                     charactersIgnoringModifiers: letter, isARepeat: false, keyCode: code)!
            window.sendEvent(e)
        }
    }

    func scenario() async throws {
        if root.lastPathComponent.hasPrefix("round-") {
            deck.auditDirectory = root
            try await round()
            return
        }
        for _ in 0..<250 where deck.loading { try await pause(70) }
        deck.auditDirectory = root
        if root.lastPathComponent.hasPrefix("bench-") {
            try await benchmark()
            return
        }
        if root.lastPathComponent.hasPrefix("panels-") {
            try await panels()
            return
        }
        if root.lastPathComponent.hasPrefix("layout-") {
            try await layoutStudy()
            return
        }
        if root.lastPathComponent.hasPrefix("controls-") {
            try await controlStudy()
            return
        }
        try await pause(400)
        try snapshot("01-stage")
        key("d",2)
        try await pause(275)
        try snapshot("02-twist")
        key("a")
        key("f",3)
        try await pause(180)
        try snapshot("03-chord")
        key("s",1)
        key("d",2)
        try await pause(2450)
        try snapshot("04-take")
        key(" ",49)
        try await pause(320)
        try snapshot("05-replay")
        deck.stop()
        deck.undo()
        try await pause(180)
        try snapshot("06-undo")
        deck.redo()
        window.appearance = NSAppearance(named: .aqua)
        try await pause(320)
        try snapshot("07-light")
    }
}
#endif
