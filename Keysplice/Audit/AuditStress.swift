#if KEYSPLICE_AUDIT
import AppKit

extension Audit {
    func simulateKey(
        _ name: String, code: UInt16, pressed: Bool, repeating: Bool = false, modifiers: NSEvent.ModifierFlags = []
    ) {
        let kind: NSEvent.EventType = pressed ? .keyDown : .keyUp
        let native = NSEvent.keyEvent(
            with: kind, location: .zero, modifierFlags: modifiers,
            timestamp: ProcessInfo.processInfo.systemUptime, windowNumber: window.windowNumber,
            context: nil, characters: name, charactersIgnoringModifiers: name, isARepeat: repeating, keyCode: code)!
        window.sendEvent(native)
    }

    func guideStudy() async throws {
        trace("clicking guide letters")
        guard let stage = deck.output as? StageView, let clip = deck.clip else { throw CheckFailure("no active stage") }
        let frame = stage.convert(stage.bounds, to: nil)
        let canvas = clip.size.fit(in: stage.bounds)
        let boxes = deck.areas.map { $0.box.displayed(in: canvas, canvas: clip.size) }
        let tags = GuidePlacement.centers(boxes, in: stage.bounds.size, image: canvas)
        for key in tags.indices {
            let pt = tags[key]
            try await mouse(frame.minX + pt.x, window.frame.height - frame.maxY + pt.y, settle: 80)
            if key == 0 { try snapshot("20f-pressed-letter") }
            try expect(deck.take.hits == [Hit(area: key, frame: 0)], "tap guide \(Keys.names[key])")
            escape()
        }
        deck.hover = 1
        try await shot("20g-hover")
        key("g", 5)
        try await shot("20h-hidden-hover")
        deck.hover = nil
        try await shot("20i-hidden")
        try await pause(130)
        try await mouse(frame.minX + tags[0].x, window.frame.height - frame.maxY + tags[0].y)
        try expect(!deck.hasTake, "hidden guide is inert")
        key("g", 5)
        try await pause(120)
    }

    func trickyStudy() async throws {
        trace("crowded guides and modifier release")
        guard let size = deck.clip?.size else { throw CheckFailure("no clip") }
        func fraction(_ x: Double, _ y: Double, _ w: Double, _ h: Double) -> PixelBox {
            PixelBox(
                x: Int(Double(size.width) * x), y: Int(Double(size.height) * y),
                width: Int(Double(size.width) * w), height: Int(Double(size.height) * h))
        }
        deck.beginEditing()
        deck.editor = AreaDraft(
            size: size,
            boxes: [
                fraction(0.02, 0.10, 0.21, 0.34), fraction(0.02, 0.53, 0.21, 0.32),
                fraction(0.28, 0.03, 0.17, 0.90), fraction(0.55, 0.45, 0.13, 0.33),
            ])
        deck.endEditing(apply: true)
        try expect(deck.ready && deck.areas.count == 4, "four staggered blocks")
        try await shot("20a-packed")
        deck.undo()
        try await pause(150)
        simulateKey("s", code: 1, pressed: true)
        try await pause(190)
        simulateKey("s", code: 1, pressed: false, modifiers: .command)
        try await shot("20b-key-up", wait: 290)
        try expect(deck.pressed.isEmpty, "Command held at letter release")
        simulateKey("f", code: 3, pressed: true)
        try await pause(140)
        simulateKey("f", code: 3, pressed: false, modifiers: .control)
        try expect(deck.pressed.isEmpty, "Control held at letter release")
        escape()
        try expect(!deck.hasTake, "interrupted take abandoned")
        try await pause(190)
    }

    func stressStudy() async throws {
        trace("stress")
        try await ready()
        let keys = ["a", "s", "d", "f"]
        simulateKey("a", code: 0, pressed: true)
        try await pause(200)
        for _ in 0..<10 { simulateKey("a", code: 0, pressed: true, repeating: true) }
        try expect(deck.take.hits.count == 1 && deck.pressed == [0], "held key never autorepeats")
        try snapshot("49-held")
        simulateKey("a", code: 0, pressed: false)
        try await pause(90)
        try expect(deck.pressed.isEmpty, "release after hold")
        escape()

        let pad = try target("Play movement A").center
        for i in 0..<32 {
            let x = pad.x + CGFloat(i % 4) * 255
            try await mouse(x, pad.y, settle: 13)
        }
        try await pause(100)
        try expect(deck.take.hits.count == 32, "32 rapid click events")
        try snapshot("50-fast-clicks")
        space()
        let previous = deck.state
        let prefix = ProcessInfo.processInfo.systemUptime
        for i in 0..<Take.maxCount {
            deck.strike(i % 4, at: prefix + Double(i) / 60)
        }
        try expect(deck.take.hits.count == Take.maxCount, "128 bounded taps")
        try snapshot("51-capacity")
        deck.strike(1, at: prefix + 2.21)
        try expect(deck.take.hits == [Hit(area: 1, frame: 0)], "overflow starts fresh take")
        escape()
        try expect(deck.take.hits.count == Take.maxCount, "escape preserves full take")
        deck.undo()
        try expect(deck.state == previous, "undo entire full take")
        deck.reset()
        let clock = ProcessInfo.processInfo.systemUptime
        for i in 0...9 { deck.strike(i % 4, at: clock + Double(i)) }
        deck.strike(2, at: clock + 9.999)
        try expect(deck.take.hits == [Hit(area: 2, frame: 0)], "last partial frame wraps to fresh take")
        escape()
        try expect(deck.take.hits.count == 10, "previous ten seconds intact")
        deck.reset()
        for i in 0..<12 {
            key(keys[i % 4], UInt16(i % 4))
            try await pause(5)
            escape()
        }
        try expect(deck.take.isEmpty && deck.activity == .idle, "rapid abort")
        simulateKey("d", code: 2, pressed: true)
        try await pause(145)
        let bus = NSWorkspace.shared.notificationCenter
        bus.post(name: NSWorkspace.willSleepNotification, object: NSWorkspace.shared)
        try expect(deck.activity == .idle && deck.hasTake, "process-local sleep stops live take")
        bus.post(name: NSWorkspace.didWakeNotification, object: NSWorkspace.shared)
        try expect(deck.pressed.isEmpty && deck.ready, "process-local wake releases keys")
        try await shot("52-wake")
        try await click("Reset")
        simulateKey("s", code: 1, pressed: true)
        app.windowDidResignKey(Notification(name: NSWindow.didResignKeyNotification, object: window))
        try expect(deck.pressed.isEmpty, "key-window loss clears latch")
        escape()
        for _ in 0..<5 {
            deck.openDemo("Delivery")
            escape()
        }
        try await pause(500)
        try expect(deck.clip?.name == "Kinetic" && deck.ready, "cancelled tasks cannot install later")
        deck.auditReduceMotion = true
        simulateKey("f", code: 3, pressed: true)
        try await shot("53-reduced", wait: 100)
        simulateKey("f", code: 3, pressed: false)
        try expect(deck.reduceMotion(false), "motion preference")
        space()
        deck.auditReduceMotion = false
        deck.reset()
    }

    func layoutRound() async throws {
        trace("layouts")
        window.appearance = NSAppearance(named: .aqua)
        try await resize(400, 300)
        try expect(window.frame.width >= 730 && window.frame.height >= 526, "tiny window constrained")
        try snapshot("54-min")
        try await click("File Copy")
        try await ready()
        try expect(deck.clip?.name == "Delivery" && deck.areas.count == 3, "visible File Copy study")
        try snapshot("54a-file-copy")
        key("d", 2)
        try await shot("54b-finish-hint", wait: 170)
        space()
        let savedTake = deck.take
        try await click("Kinetic")
        try expect(deck.pending != nil, "protect edits when switching examples")
        escape()
        try await pause(150)
        try expect(deck.take == savedTake && deck.clip?.name == "Delivery", "switch cancelled")
        try await click("Kinetic")
        if root.lastPathComponent.contains("-active") {
            window.makeKeyAndOrderFront(nil)
            NSApp.activate()
            for _ in 0..<24 where !NSApp.isActive || !window.isKeyWindow { try await pause(60) }
            try await pause(220)
            try snapshot("54c-active-choice")
            try expect(NSApp.isActive && window.isKeyWindow, "discard window has keyboard focus")
            try await click("Discard Take")
            try expect(deck.pending == nil, "active mouse confirms discard")
        } else {
            // The destructive button should not act as a first click through
            // an inactive window. Test its pointer path in round-sizing-active.
            try accessiblePress("Discard Take")
            try await pause(175)
        }
        try await ready()
        try expect(deck.clip?.name == "Kinetic" && !deck.hasTake, "return to kinetic study")
        let title = try target("Keysplice")
        try expect(title.frame.height < 32, "one-line title")
        try await click("Areas")
        try snapshot("55-min-edit")
        try await click("Cancel")
        try menuCommand(.help)
        try await shot("56-min-guide")
        escape()
        try await resize(1080, 710)
        try snapshot("57-light")
        for w in [789, 790, 815, 899, 900, 939, 940, 1009, 1010] {
            try await resize(CGFloat(w), 586)
            let label = try target("Kinetic")
            try expect(label.frame.width >= 40, "demo title readable at \(w) pt")
            let second = try target("File Copy")
            let opener = try target("Open Clip")
            try expect(
                label.frame.maxX < second.frame.minX && second.frame.maxX < opener.frame.minX,
                "study separation at \(w) pt")
            let buttons = nodes().filter { $0.role == "AXButton" && !$0.frame.isEmpty }
            let safe = CGRect(x: -1, y: -1, width: CGFloat(w) + 2, height: 588)
            try expect(buttons.allSatisfy { safe.contains($0.frame) }, "button bounds at \(w) pt")
            try snapshot("57-\(w)")
        }
        try await resize(1080, 710)
        key("f", 3)
        try await pause(130)
        key("s", 1)
        try await shot("58-light-hit", wait: 190)
        key("d", 2)
        try await pause(145)
        space()
        try await shot("59-light-take")
        arrow(123, .option)
        try await shot("59a-light-cue")
        try await resize(1960, 1110)
        try snapshot("60-large")
        window.appearance = NSAppearance(named: .darkAqua)
        try await resize(774, 798)
        try snapshot("61-tall")
        try await resize(1436, 584)
        try snapshot("62-wide")
        try await resize(1080, 710)
        try await click("Reset")
        try expect(deck.take.isEmpty && deck.head.frame == 0, "reset after geometry changes")
    }
}
#endif
