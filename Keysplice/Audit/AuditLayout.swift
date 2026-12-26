#if KEYSPLICE_AUDIT
import AppKit

extension Audit {
    func resize(_ width: CGFloat, _ height: CGFloat) async throws {
        let center = window.frame
        let size = CGSize(width: width, height: height)
        let rect = CGRect(
            x: center.midX - width / 2, y: center.midY - height / 2, width: size.width, height: size.height)
        window.setFrame(rect, display: true, animate: false)
        try await pause(240)
    }

    func focusStudy() async throws {
        trace("keyboard navigation")
        let saved = window.firstResponder
        var receivedFocus = false
        for i in 0..<4 {
            if i == 3 { window.selectPreviousKeyView(nil) } else { window.selectNextKeyView(nil) }
            try await pause(90)
            print("FOCUS", i, String(describing: window.firstResponder.map { type(of: $0) }))
            if window.firstResponder is NSView { receivedFocus = true }
            if i == 0 { try snapshot("01a-tab") }
        }
        try expect(receivedFocus, "keyboard can reach a SwiftUI control")
        arrow(124)
        try expect(deck.head.frame == 1, "focused frame step")
        arrow(123)
        try expect(deck.head.frame == 0, "focused frame back")
        try await pause(100)
        try adjustSlider("Original playhead", increment: true)
        try await pause(130)
        try expect(deck.head.frame == 1, "AX moves one frame")
        try adjustSlider("Original playhead", increment: false)
        try await pause(130)
        try expect(deck.head.frame == 0, "AX returns to zero")
        window.makeFirstResponder(saved ?? window)
        try await pause(100)

        func throughApplication(_ down: Bool, repeating: Bool = false) throws {
            guard
                let event = NSEvent.keyEvent(
                    with: down ? .keyDown : .keyUp,
                    location: .zero, modifierFlags: [], timestamp: ProcessInfo.processInfo.systemUptime,
                    windowNumber: window.windowNumber, context: nil, characters: "s",
                    charactersIgnoringModifiers: "s", isARepeat: repeating, keyCode: 1)
            else { throw CheckFailure("create event for NSApplication") }
            NSApp.sendEvent(event)
        }
        try throughApplication(true)
        try await pause(165)
        try expect(deck.pressed.contains(1), "key held via application event dispatch")
        for _ in 0..<7 { try throughApplication(true, repeating: true) }
        try expect(deck.take.hits.count == 1 && deck.take.hits.first?.area == 1, "repeat suppression at app level")
        try throughApplication(false)
        try await pause(150)
        try expect(deck.pressed.isEmpty, "key released via application event dispatch")
        escape()
        try expect(!deck.hasTake && deck.activity == .idle, "clean after application key release")
        try await pause(100)
    }

    func ready() async throws {
        for _ in 0..<450 where deck.loading { try await pause(80) }
        if let issue = deck.problem { throw CheckFailure("Open failed. " + issue) }
        try expect(deck.ready, "opened \(deck.clip?.name ?? "?")")
        try await pause(160)
    }
}
#endif
