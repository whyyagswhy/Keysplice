#if KEYSPLICE_AUDIT
import AppKit

extension Audit {
    /// Keep input and window captures in this process. The tests need no global screen or keyboard access.
    func round() async throws {
        trace("run \(root.lastPathComponent) pid \(getpid())")
        try offlineStudy()
        window.appearance = NSAppearance(named: .darkAqua)
        if deck.loading { try await shot("00-first-read", wait: 50) }
        let mode = root.lastPathComponent
        if mode.contains("-finder") {
            let test = mode.contains("portrait") ? "Portrait" : "Steps"
            for _ in 0..<120 where deck.clip?.name != test { try await pause(60) }
            try await ready()
            try expect(
                deck.clip?.url.standardizedFileURL == fixture(test).standardizedFileURL
                    && deck.areas.count == (test == "Steps" ? 4 : 1) && !deck.hasTake, "cold launch from file")
            try snapshot("01-file")
            try Data("Opened \(test).mp4. Playable movements: \(deck.areas.count).".utf8)
                .write(to: root.appendingPathComponent("verified.txt"), options: .withoutOverwriting)
            return
        }
        try await ready()
        try expect(deck.clip?.name == "Kinetic" && deck.areas.count == 4 && !deck.hasTake, "fresh launch")
        try snapshot("01-first")
        if mode.contains("-help") {
            try await helpStudy()
            return
        }
        if mode.contains("-tags") {
            try await guideStudy()
            return
        }
        if mode.contains("-cadence") {
            for i in 1...4 {
                try await instrumentedReplay("pass" + String(i), channel: .source, stride: 0)
            }
            return
        }
        if mode.contains("-dialogs") {
            try await closeStudy()
            try await exportStudy()
            try Data("Three native alerts confirmed. Export decoded and checked.".utf8)
                .write(to: root.appendingPathComponent("verified.txt"), options: .withoutOverwriting)
            return
        }
        if mode.contains("-sizing") {
            try await layoutRound()
            return
        }
        if mode.contains("-focus") {
            try await focusStudy()
            return
        }
        if mode.contains("-direct") {
            try await directStudy()
            return
        }
        if mode.contains("-tricky") {
            try await trickyStudy()
            return
        }
        if mode.contains("-native") {
            try await closeStudy()
            deck.reset()
            try await keyTravelStudy()
            try await systemStudy()
            return
        }
        if mode.contains("-confirm") {
            key("d", 2)
            try await pause(340)
            space()
            try menuCommand(.closeClip)
            try await shot("pending")
            for _ in 0..<1000 where deck.pending != nil { try await pause(100) }
            try await shot("response")
            try expect(deck.clip == nil, "driver discard")
            return
        }
        if mode.contains("-compare") {
            try await performanceStudy()
            try await keyTravelStudy()
            return
        }
        if mode.contains("-travel") {
            try await keyTravelStudy()
            return
        }
        if mode.contains("-screen") {
            try await fullScreenStudy()
            return
        }
        if mode.contains("-window") {
            try await systemStudy()
            return
        }
        if mode.contains("-stress") {
            try await stressStudy()
            try await layoutRound()
            return
        }
        if mode.contains("-input") {
            try await inputStudy()
            return
        }
        if mode.contains("-writer") {
            deck.openDemo("Delivery")
            try await ready()
            key("s", 1)
            try await pause(195)
            space()
            try await exportStudy()
            return
        }
        if mode.contains("-editor") {
            try await editorStudy()
            return
        }
        if !mode.contains("-files") {
            try await focusStudy()
            try await performanceStudy()
            try await editorStudy()
        }
        try await closeStudy()
        try await exportStudy()
        try await inputStudy()
        try await directStudy()
        try await guideStudy()
        try await trickyStudy()
        try await stressStudy()
        try await layoutRound()
        try await keyTravelStudy()
        try await systemStudy()
        try await benchmark()
    }

    private func helpStudy() async throws {
        func check(_ words: String, _ name: String, keys: String) async throws {
            let prior = deck.state
            try menuCommand(.help)
            try await shot(name)
            let labels = nodes().filter { $0.role == "AXStaticText" }
            let text = labels.first { $0.value.contains(words) }
            try expect(text != nil, "guide for " + name)
            try expect(labels.contains { $0.value == keys }, "guide shows keys " + keys)
            let button = try target("Got It")
            try expect(window.frame.height > button.frame.maxY && button.frame.minY > 0, "dismiss button fits")
            escape()
            try await pause(150)
            try expect(!deck.showGuide && deck.state == prior, "closing help preserves the take and areas")
        }
        try await check("twist the plates", "guide-kinetic", keys: "A  S  D  F")
        try await resize(730, 526)
        try await check("twist the plates", "guide-small", keys: "A  S  D  F")
        try menuCommand(.delivery)
        try await ready()
        try await check("checkmark appears", "guide-file-copy", keys: "A  S  D")
        deck.strike(2)
        deck.stop()
        try await check("compare both versions", "guide-take", keys: "A  S  D")
        deck.reset()

        // Reassign the three areas. The demo's old key order would now be wrong.
        let boxes = deck.areas.map(\.box)
        deck.beginEditing()
        deck.clearAreas()
        for (index, box) in boxes.reversed().enumerated() {
            deck.editor?.propose(box, replacing: index)
        }
        deck.endEditing(apply: true)
        try expect(deck.areas.map(\.box) == Array(boxes.reversed()), "changed demo keys")
        try await check("Each key plays", "guide-custom", keys: "A  S  D")
        deck.open(fixture("Portrait"))
        try await ready()
        try await check("Tap A to play", "guide-one", keys: "A")
        deck.open(fixture("Still"))
        try await ready()
        try await check("draw a box", "guide-still", keys: "A  S  D  F")
        deck.closeClip()
        try await check("try the Kinetic demo", "guide-empty", keys: "A  S  D  F")
    }

    func performanceStudy() async throws {
        trace("instruments")
        var elements = nodes()
        for _ in 0..<12
        where elements.filter({ $0.role == "AXButton" && $0.label.hasPrefix("Play movement") }).count < 4 {
            try await pause(80)
            elements = nodes()
        }
        print("AX", elements.map { $0.role + "=" + $0.label })
        try expect(
            elements.filter { $0.role == "AXButton" && $0.label.hasPrefix("Play movement") }.count == 4,
            "4 accessible keys")
        try expect(elements.contains { $0.role == "AXSlider" && $0.label == "Original playhead" }, "adjustable time")
        try expect(!elements.contains { $0.role == "AXUnknown" }, "no unnamed roles")
        let clock = try target("Elapsed and total time")
        print("CLOCK", clock.role, clock.value)
        try expect(clock.role == "AXStaticText" && clock.value.contains("Frame 0"), "spoken counter starts at zero")
        try expect(elements.contains { $0.role == "AXImage" && $0.label == "Screen recording" }, "named movie")
        try expect(
            elements.contains { $0.label == "Play movement A" && $0.value.contains("Left") }, "position described")
        for action in Command.allCases {
            let item = try menuItem(action)
            try expect(app.validateMenuItem(item) == deck.permits(action), "validation \(action)")
        }
        try expect(!deck.permits(.copy) && !deck.permits(.export) && !deck.permits(.undo), "empty take guard")
        let sourceStarts = deck.areas.map(\.first).sorted()
        try expect(deck.permits(.nextCue) && !deck.permits(.previousCue), "at the start of a clip")
        try expect(shortcut("right", 124, flags: .option), "next cue shortcut in menu")
        try expect(deck.head.frame == sourceStarts[0], "first original cue")
        try await shot("01b-first-cue")
        arrow(124, .option)
        try expect(deck.head.frame == sourceStarts[1], "second original cue")
        try expect(shortcut("left", 123, flags: .option), "previous cue shortcut in menu")
        try expect(deck.head.frame == sourceStarts[0], "previous original cue")
        try menuCommand(.nextCue)
        try expect(deck.head.frame == sourceStarts[1], "next via Performance")
        try menuCommand(.previousCue)
        try expect(deck.head.frame == sourceStarts[0], "previous via Performance")
        deck.seek(0)
        try await click("Original")
        try expect(deck.activity == .original, "source button")
        try snapshot("02-original")
        let originalButton = try target("Original")
        print("PLAYBUTTON", originalButton.value)
        try expect(originalButton.value.contains("stop"), "spoken original stop action")
        try await click("Original")
        try expect(deck.activity == .idle, "source stop")
        key("o", 31)
        try await pause(120)
        try expect(deck.activity == .original, "O starts playback")
        space()
        try expect(deck.activity == .idle, "space pauses original")
        try menuCommand(.source)
        try await pause(100)
        try menuCommand(.source)
        try await scrub(fraction: 0.55)
        let mark = deck.head.frame
        try expect((90...94).contains(mark), "scrub to 55 percent")
        arrow(123)
        arrow(124, .shift)
        try expect(deck.head.frame == mark + 9, "arrow frame steps")
        try await shot("03-scrub")
        key("g", 5)
        try expect(!deck.showGuides, "G hides guides")
        try await shot("04-clean")
        try menuCommand(.guides)
        try expect(deck.showGuides, "guides menu")
        try await click("Play movement D", settle: 53)
        try expect(deck.activity == .live && deck.take.hits.first == Hit(area: 2, frame: 0), "keycap down")
        try snapshot("05-strike")
        try expect(!deck.permits(.nextCue) && !deck.permits(.previousCue), "no cue jumps while recording")
        key("a", 0)
        key("f", 3)
        try await shot("06-live-chord", wait: 147)
        try await click("Finish")
        try expect(deck.activity == .idle && deck.take.hits.map(\.area) == [2, 0, 3], "finish keeps the sequence")
        let take = deck.take
        try snapshot("07-finished")
        try await click("Take")
        try expect(deck.activity == .replay, "take button")
        try snapshot("08-replay")
        let takeButton = try target("Take")
        try expect(takeButton.value.contains("stop"), "spoken take stop action")
        try await click("Take")
        try expect(deck.activity == .idle, "take pauses")
        try await scrub("Take playhead", fraction: 0.42)
        try expect(abs(deck.head.frame - Int(Double(deck.total) * 0.42)) < 2, "scrub take")
        let beforeStep = deck.head.frame
        for increment in [true, false] {
            try adjustSlider("Take playhead", increment: increment)
            try await pause(130)
            let position = beforeStep + (increment ? 1 : 0)
            try expect(deck.head.frame == position && deck.channel == .take, "adjust the take one frame")
            let clock = try target("Elapsed and total time")
            try expect(clock.value.contains("Frame \(position)."), "take frame for VoiceOver")
        }
        try await comparisonStudy()
        try await navigateTake()
        try await click("Original")
        try await click("Take")
        try expect(deck.activity == .replay, "source to replay switch")
        space()
        try await click("Copy timing sheet")
        let sheet = deck.targetPasteboard.string(forType: .string) ?? ""
        try expect(
            sheet.contains("Unplayed. Stays on the first frame.") && sheet.contains("0 ms    D") && sheet.contains("Cue order"),
            "copied actual timing")
        try snapshot("09-copied")
        try menuCommand(.copy)
        try expect(shortcut("c", 8), "copy shortcut")
        try expect(deck.targetPasteboard.string(forType: .string) == sheet, "same cue sheet")
        try await click("Reset")
        try expect(!deck.hasTake && deck.head.frame == 0, "reset click")
        try expect(shortcut("z", 6), "undo shortcut")
        try expect(deck.take == take, "undo recovered last take")
        try expect(shortcut("z", 6, flags: [.command, .shift]), "redo shortcut")
        try expect(!deck.hasTake && deck.history.canUndo && !deck.history.canRedo, "redo reset")
        try await pause(180)
        try menuCommand(.undo)
        try expect(deck.take == take, "undo menu")
        try await shot("10-restored")
        try menuCommand(.redo)
        try expect(!deck.hasTake, "redo menu")
        let origin = try spot(CGPoint(x: 0.39, y: 0.5))
        try await mouse(origin.x, origin.y)
        try expect(deck.take.hits.first?.area == 1, "stage click")
        escape()
        try expect(!deck.hasTake, "escape removes live attempt")
        for action in [Command.keyD, .keyF, .keyA, .keyS] {
            try menuCommand(action)
            try await pause(45)
        }
        try menuCommand(.play)
        try expect(deck.take.hits.map(\.area) == [2, 3, 0, 1], "four key menu cues")
        try await pause(100)
        try menuCommand(.play)
        try expect(deck.activity == .replay, "play menu")
        try menuCommand(.reset)
        try expect(deck.activity == .idle && !deck.hasTake, "reset menu")
        key("f", 3)
        try await pause(70)
        key("r", 15)
        try expect(!deck.hasTake, "R clears")
        space()
        try expect(deck.activity == .original, "space plays without take")
        escape()
        try expect(deck.activity == .idle, "escape exits playback")
        key("a")
        try await pause(52)
        try expect(shortcut("z", 6), "undo live")
        try expect(!deck.hasTake, "live undo discards only current")
        try await shot("11-reset")
    }

    func navigateTake() async throws {
        let state = deck.state
        let starts = Set(deck.take.hits.map(\.frame)).sorted()
        try expect(starts.count >= 2 && starts.first == 0, "multiple recorded starts")
        deck.seek(0)
        for time in starts.dropFirst() {
            arrow(124, .option)
            try expect(deck.head.frame == time && deck.channel == .take, "next recorded start")
        }
        try expect(!deck.permits(.nextCue), "last cue is a hard stop")
        try await shot("07d-last-cue")
        let mark = deck.head.frame
        arrow(124, .option)
        try expect(deck.head.frame == mark, "never wrap at the end")
        key("b", 11)
        try expect(deck.head.frame == mark && deck.channel == .source, "compare at a cue")
        key("b", 11)
        for time in starts.dropLast().reversed() {
            arrow(123, .option)
            try expect(deck.head.frame == time && deck.comparison == nil, "earlier cue releases comparison")
        }
        try expect(!deck.permits(.previousCue) && deck.state == state, "navigation never changes the take")
        try await shot("07e-take-cue")
        space()
        try await pause(90)
        arrow(123, .option)
        try expect(deck.activity == .idle && starts.contains(deck.head.frame), "jump out of playback")
    }

    func comparisonStudy() async throws {
        trace("compare")
        let take = deck.take
        let moment = deck.head.frame
        key("b", 11)
        try expect(deck.activity == .idle && deck.channel == .source && deck.head.frame == moment, "matched original")
        try await shot("07a-before")
        let originalClock = try target("Elapsed and total time")
        try expect(originalClock.value.contains("Frame \(moment)."), "spoken frame after switching to Original")
        try await click("Compare at current time")
        try expect(deck.channel == .take && deck.head.frame == moment, "matched take")
        try snapshot("07b-after")
        try menuCommand(.compare)
        try await pause(160)
        try await scrub(fraction: 0.97)
        let original = deck.head.frame
        try expect(deck.comparison == nil, "scrub sets a new time")
        key("b", 11)
        try await shot("07c-ended")
        try expect(deck.showingEnd && deck.head.frame == deck.total - 1, "shorter side holds its last picture")
        let originalSize = window.frame.size
        try await resize(730, 526)
        try snapshot("07cc-min-end")
        try expect(nodes().contains { $0.label.hasPrefix("B to return to") }, "narrow comparison help")
        try await resize(originalSize.width, originalSize.height)
        key("b", 11)
        try expect(deck.channel == .source && deck.head.frame == original, "restored long clock")
        arrow(123)
        try expect(deck.comparison == nil && deck.head.frame == original - 1, "arrow releases comparison")
        space()
        try await pause(240)
        let replay = deck.head.frame
        key("b", 11)
        try expect(
            deck.activity == .idle && deck.head.frame == replay && deck.channel == .source, "freeze during replay")
        key("b", 11)
        try expect(deck.take == take && deck.channel == .take && deck.head.frame == replay, "identical aligned take")
        try await pause(160)
    }

    func editorStudy() async throws {
        trace("editor")
        key("s", 1)
        try await pause(100)
        space()
        let old = deck.state
        try await click("Areas")
        try expect(deck.editor?.boxes.count == 4, "editor button")
        try snapshot("12-editor")
        try await click("Select area F")
        try expect(deck.editor?.selected == 3, "select F")
        try await click("Select area A")
        try await click("Select area D")
        try await click("Select area S")
        try expect(deck.editor?.selected == 1, "select by buttons")
        let before = deck.editor?.selectedBox
        key("a")
        key("s", 1)
        key("d", 2)
        key("f", 3)
        key("s", 1)
        arrow(124)
        arrow(126, .shift)
        arrow(123, .option)
        arrow(125, [.shift, .option])
        if let box = before, let after = deck.editor?.selectedBox {
            try expect(
                box.x + 1 == after.x && box.y - 10 == after.y && after.width == box.width - 1
                    && after.height == box.height + 10,
                "move and resize with arrows")
        } else {
            throw CheckFailure("no editor selection")
        }
        try await shot("13-nudge")
        let draftBoxes = deck.editor?.boxes
        let priorSize = window.frame.size
        try await resize(730, 526)
        try snapshot("13a-narrow-take")
        key("f", 3)
        try await shot("13aa-coordinates")
        try expect(deck.editorDescription.contains("x 1"), "four-digit editor position")
        key("s", 1)
        try standardShortcut(#selector(NSWindow.performClose(_:)), code: 13)
        try await shot("13b-close-guard")
        try expect(
            deck.editor?.boxes == draftBoxes && deck.editor?.message != nil, "close preserves changed boundaries")
        try standardShortcut(#selector(NSApplication.terminate(_:)), code: 12, window: false)
        try await pause(160)
        try expect(
            deck.editor?.boxes == draftBoxes && deck.pending == nil, "quit preserves changed boundaries and take")
        try await resize(priorSize.width, priorSize.height)
        try await click("Cancel")
        try expect(deck.editor == nil && deck.state == old, "cancelling retains take")
        try expect(shortcut("r", 15), "edit shortcut")
        try await pause(145)
        try await click("Remove")
        try expect(deck.editor?.boxes.count == 3, "remove")
        try await click("Add")
        try expect(deck.editor?.boxes.count == 4, "add")
        key("\u{7f}", 51)
        try expect(deck.editor?.boxes.count == 3, "delete")
        key("n", 45)
        try expect(deck.editor?.boxes.count == 4, "keyboard add")
        try await click("Clear All")
        try expect(deck.editor?.boxes.count == 0 && deck.draftMovements.isEmpty, "clear areas")
        enter()
        try expect(deck.editor != nil, "empty areas not committed")
        try snapshot("14-cleared")
        try await drag(.init(x: 0.03, y: 0.04), .init(x: 0.031, y: 0.044))
        try expect(deck.editor?.message != nil, "reject tiny box")
        try snapshot("15-too-small")
        try await drag(.init(x: 0.28, y: 0.01), .init(x: 0.44, y: 0.06))
        try expect(deck.editor?.boxes.count == 1, "draw quiet region")
        try await click("Done")
        try expect(deck.editor?.message?.hasPrefix("No motion") == true, "motionless area stays editable")
        try snapshot("16-no-motion")
        try await click("Clear All")
        try await drag(.init(x: 0.015, y: 0.11), .init(x: 0.24, y: 0.86))
        try expect(deck.editor?.boxes.count == 1, "draw A")
        try await drag(.init(x: 0.38, y: 0.84), .init(x: 0.19, y: 0.17))
        try expect(deck.editor?.message?.contains("overlap") == true, "overlap rejected")
        try snapshot("17-overlap")
        try await drag(.init(x: 0.47, y: 0.86), .init(x: 0.265, y: 0.13))
        try expect(deck.editor?.boxes.count == 2, "draw backwards")
        let area = deck.editor?.selectedBox
        try await drag(.init(x: 0.47, y: 0.86), .init(x: 0.48, y: 0.9))
        try expect((deck.editor?.selectedBox?.width ?? 0) > (area?.width ?? 0), "resize corner")
        try await drag(.init(x: 0.12, y: 0.5), .init(x: 0.13, y: 0.49))
        try expect(deck.editor?.selected == 0, "move A")
        try await scrub(fraction: 0.25)
        try expect(deck.draftMovements.compactMap { $0 }.count == 2, "live score for two areas")
        try snapshot("18-manual")
        try await click("Done")
        try expect(deck.editor == nil && deck.areas.count == 2 && !deck.hasTake, "new mapping clears take")
        try snapshot("19-two-parts")
        try menuCommand(.undo)
        try expect(deck.state == old, "undo area change restores take")
        try await pause(130)
        try menuCommand(.redo)
        try expect(deck.areas.count == 2, "redo mapping")
        try await pause(130)
        try menuCommand(.edit)
        try await pause(150)
        try await click("Auto Detect")
        enter()
        try expect(deck.areas.count == 4 && deck.editor == nil, "redetect and commit with Return")
        try menuCommand(.edit)
        escape()
        try expect(deck.editor == nil, "escape cancels editing")
        try await shot("20-redetected")
        try menuCommand(.edit)
        arrow(124)
        try expect(deck.editor?.boxes != deck.areas.map(\.box), "draft without a recorded take")
        let reply = app.applicationShouldTerminate(NSApp)
        try expect(reply == .terminateCancel && deck.editor?.message != nil, "quit protects draft without take")
        escape()
        try expect(deck.editor == nil, "explicitly discard draft")
    }
}
#endif
