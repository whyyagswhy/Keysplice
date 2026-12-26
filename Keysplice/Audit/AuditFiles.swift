#if KEYSPLICE_AUDIT
import AppKit
import AVFoundation

extension Audit {
    func dismissBusy(_ title: String, shotName: String) async throws {
        for _ in 0..<50 where app.busyAlert?.window.isVisible != true { try await pause(60) }
        try await pause(360)
        guard let busy = app.busyAlert, busy.window.isVisible, let ok = busy.buttons.first else {
            throw CheckFailure("missing “" + title + "”")
        }
        try expect(busy.messageText == title && ok.title == "OK" && ok.isEnabled, title)
        try snapshot(shotName, of: busy.window)
        if root.lastPathComponent.contains("-dialogs") {
            for _ in 0..<650 where app.busyAlert != nil { try await pause(100) }
        } else {
            ok.performClick(nil)
        }
        try await waitForDismissal()
        try expect(app.busyAlert == nil, "busy guard released")
    }

    func closeStudy() async throws {
        trace("help and replacement")
        try menuCommand(.help)
        try await shot("21-help")
        try await click("Got It")
        try expect(deck.ready && !deck.showGuide, "close guide button")
        try expect(shortcut("/", 44), "how to play shortcut")
        try expect(deck.showGuide, "guide shown")
        enter()
        try expect(!deck.showGuide, "guide return")
        try menuCommand(.help)
        escape()
        key("f", 3)
        try await pause(90)
        space()
        try await pause(220)
        let state = deck.state
        try menuCommand(.closeClip)
        try await shot("22-discard")
        try expect(deck.pending != nil, "pending clip close")
        app.application(NSApp, open: [fixture("Steps")])
        try await dismissBusy("You have an unsaved take", shotName: "22a-busy")
        try expect(deck.pending != nil && deck.state == state, "queued choice preserved")
        try await click("Keep Take")
        try expect(deck.state == state && deck.ready, "keep take")
        try expect(shortcut("w", 13, flags: [.command, .shift]), "close clip shortcut")
        enter()
        try expect(deck.pending == nil && deck.state == state, "return is safe in discard")
        try menuCommand(.delivery)
        try await pause(120)
        escape()
        try expect(deck.state == state && deck.ready, "cancel replacement")
        try standardShortcut(#selector(NSWindow.performClose(_:)), code: 13)
        try await pause(140)
        try expect(deck.pending != nil && window.isVisible, "guard window close")
        escape()
        try standardShortcut(#selector(NSApplication.terminate(_:)), code: 12, window: false)
        try expect(deck.pending != nil && !deck.quitting, "guard app quit")
        escape()
        try await pause(160)
        try menuCommand(.delivery)
        try await pause(180)
        try accessiblePress("Discard Take")
        try await pause(180)
        try await ready()
        try expect(deck.clip?.name == "Delivery", "AX discard and replace")
        key("d", 2)
        try await pause(170)
        space()
        try menuCommand(.closeClip)
        try await pause(180)
        guard
            let event = NSEvent.keyEvent(
                with: .keyDown, location: .zero, modifierFlags: [.command],
                timestamp: ProcessInfo.processInfo.systemUptime, windowNumber: window.windowNumber, context: nil,
                characters: "d", charactersIgnoringModifiers: "d", isARepeat: false, keyCode: 2)
        else { throw CheckFailure("Command-D") }
        try expect(window.performKeyEquivalent(with: event), "explicit discard shortcut")
        try await pause(240)
        try expect(deck.clip == nil && deck.available, "discard cleared clip")
        try snapshot("23-empty")
        for command in [Command.undo, .redo, .reset, .copy, .guides, .keyA, .edit, .play, .export] {
            try expect(!deck.permits(command), "empty disables \(command)")
        }
        try await click("Open Clip…", settle: 180)
        let open = try await sheet()
        app.application(NSApp, open: [fixture("Steps")])
        try expect(deck.clip == nil && app.busyAlert != nil, "dialog keeps priority")
        open.cancel(nil)
        try await dismissBusy("A file dialog was open", shotName: "23a-busy")
        try expect(deck.clip == nil && deck.available, "cancel empty open")
        try await click("Try the Demo", settle: 40)
        if deck.loading {
            try snapshot("24-loading")
            if deck.loading { try await click("Cancel", settle: 100) }
        }
        try expect(!deck.loading && deck.clip == nil, "cancel demo")
        try expect(shortcut("1", 18), "kinetic demo shortcut")
        try await ready()
        try expect(deck.clip?.name == "Kinetic", "reload example")
        try await pause(130)
        try menuCommand(.delivery)
        try await ready()
        try expect(deck.areas.count == 3, "file copy example")
        try snapshot("25-interface")
        key("d", 2)
        try await shot("26-check-first", wait: 340)
        key("s", 1)
        try await shot("27-progress", wait: 395)
        key("a", 0)
        try await pause(180)
        space()
        try expect(deck.take.hits.map(\.area) == [2, 1, 0], "file copy in reverse")
    }

    func exportStudy() async throws {
        trace("output")
        try await click("Export")
        let prompt = try await sheet()
        try expect(!(prompt is NSOpenPanel), "export presents save panel")
        prompt.cancel(nil)
        try await waitForDismissal()
        try expect(deck.hasUnsavedTake, "cancel save")
        try expect(shortcut("e", 14), "export shortcut")
        (try await sheet()).cancel(nil)
        try await waitForDismissal()
        try menuCommand(.export)
        (try await sheet()).cancel(nil)
        try await waitForDismissal()

        let file = root.appendingPathComponent("Delivery proof.mp4")
        let cancel = root.appendingPathComponent("cancelled.mp4")
        let pixels = deck.clip?.size
        let state = deck.state
        let count = deck.take.end(deck.areas, rate: deck.rate)
        deck.writeTake(to: cancel)
        try expect(deck.exporting, "writer launched")
        try expect(
            !app.windowShouldClose(window) && app.applicationShouldTerminate(NSApp) == .terminateCancel,
            "protect unfinished export")
        escape()
        try expect(
            deck.exporting && deck.exportTask?.isCancelled == true
                && app.applicationShouldTerminate(NSApp) == .terminateCancel,
            "keep quit guard until cancelled writer has released the file")
        escape()
        for _ in 0..<60 where deck.exporting { try await pause(30) }
        try expect(
            !FileManager.default.fileExists(atPath: cancel.path) && deck.state == state && !deck.exporting,
            "cancel leaves no partial output")
        // Use a longer take so the Cancel button stays on screen long enough to click.
        let base = ProcessInfo.processInfo.systemUptime
        for step in 0..<9 { deck.strike(1, at: base + Double(step)) }
        deck.stop()
        try expect(deck.take.hits.count == 9, "long render setup")
        let longFile = root.appendingPathComponent("cancel-button.mp4")
        deck.writeTake(to: longFile)
        try await pause(root.lastPathComponent.hasSuffix("-slow") ? 380 : 80)
        try expect(deck.exporting, "long export in progress")
        try await click("Cancel", settle: 180)
        for _ in 0..<60 where deck.exporting { try await pause(30) }
        try expect(deck.banner == "Export cancelled", "cancellation acknowledged")
        try await shot("27a-cancelled")
        try expect(
            !deck.exporting && !FileManager.default.fileExists(atPath: longFile.path),
            "cancel button leaves no partial movie")
        try expect(
            !FileManager.default.contentsOfDirectory(atPath: root.path).contains { $0.hasPrefix(".keysplice-") },
            "render intermediates removed")
        deck.undo()
        try expect(deck.state == state, "restore short performance after cancelling")
        try await pause(160)

        deck.writeTake(to: file)
        for _ in 0..<12 {
            try await pause(8)
            if nodes().contains(where: { $0.label == "Exporting a silent MP4" }) { break }
        }
        let progress = nodes().first { $0.label == "Exporting a silent MP4" }
        try expect(deck.exporting && progress?.role == "AXProgressIndicator", "visible rendering progress")
        try snapshot("28-rendering")
        app.application(NSApp, open: [fixture("Steps")])
        // The export can finish while the alert is still up. Read it in that state.
        for _ in 0..<300 where deck.exporting { try await pause(60) }
        try expect(!deck.exporting && deck.state == state && deck.clip?.name == "Delivery",
                   "the export finished without opening the other clip")
        try await dismissBusy("Couldn’t open the clip during export", shotName: "28a-busy")
        try expect(deck.ready && !deck.hasUnsavedTake && deck.exported == state, "successful export")
        try await shot("29-exported")
        let proof = try await Decoder.read(file)
        let tracks = try await AVURLAsset(url: file).loadTracks(withMediaType: .audio)
        try expect(
            proof.frames.count == count && proof.size == pixels && tracks.isEmpty, "decode result, size, silence")
        deck.copyTiming()
        guard let sheet = deck.targetPasteboard.string(forType: .string), let source = deck.clip,
            source.url == Bundle.main.url(forResource: "Delivery", withExtension: "mp4")
        else { throw CheckFailure("missing timing sheet for the shipped example") }
        try expect(sheet == TimingSheet.text(for: state, clip: source), "copied timing matches the exported take")
        try Data(sheet.utf8).write(to: root.appendingPathComponent("Delivery proof.txt"), options: .withoutOverwriting)
        let bytes = try Data(contentsOf: file)
        deck.writeTake(to: file)
        for _ in 0..<300 where deck.exporting { try await pause(60) }
        try expect(deck.problem?.hasPrefix("A file with that name already exists") == true, "existing destination error")
        let same = try Data(contentsOf: file)
        try expect(bytes == same && deck.state == state, "original remains identical")
        try await shot("30-overwrite")
        try await click("Dismiss")
        try expect(deck.ready, "dismiss export error")
        try menuCommand(.closeClip)
        try expect(deck.clip == nil && deck.pending == nil, "export permits safe close")
    }

    func directStudy() async throws {
        trace("Finder, Dock and open documents")
        let external = root.lastPathComponent.contains("-alert")
        guard let kinetic = Bundle.main.url(forResource: "Kinetic", withExtension: "mp4"),
            let delivery = Bundle.main.url(forResource: "Delivery", withExtension: "mp4")
        else { throw CheckFailure("example movies missing") }
        // Limit this test to the file LaunchServices hands us and the app's own movies.
        let file = external ? delivery : fixture("Steps")
        key("a")
        try await pause(85)
        space()
        let old = deck.state
        app.application(NSApp, open: [file])
        try expect(deck.pending != nil && deck.state == old, "Finder respects an unsaved performance")
        try await shot("20c-file-replace")
        escape()
        try expect(deck.ready && deck.state == old, "cancel keeps exact performance")
        try menuCommand(.edit)
        arrow(124)
        let draft = deck.editor?.boxes
        app.application(NSApp, open: [file])
        try await pause(550)
        guard let busy = app.busyAlert, busy.window.isVisible, let ok = busy.buttons.first else {
            throw CheckFailure("busy sheet unavailable")
        }
        try snapshot("20d-busy", of: busy.window)
        app.application(NSApp, open: [file])
        try expect(app.busyAlert === busy && window.attachedSheet === busy.window, "single busy sheet")
        try expect(ok.title == "OK" && ok.isEnabled, "actionable busy alert")
        if root.lastPathComponent.contains("-alert") {
            for _ in 0..<900 where app.busyAlert != nil { try await pause(100) }
        } else {
            ok.performClick(nil)
        }
        try await waitForDismissal()
        try expect(
            app.busyAlert == nil && deck.editor?.boxes == draft && deck.editor != nil,
            "opening a movie preserves uncommitted work")
        escape()
        key("r", 15)
        app.application(NSApp, open: [file, file])
        try expect(deck.problem != nil && deck.clip?.name == "Kinetic", "direct multi-file guard")
        escape()
        try menuCommand(.help)
        app.application(NSApp, open: [file])
        try await ready()
        try expect(deck.clip?.url == file && deck.areas.count == (external ? 3 : 4), "direct file from guide")
        try snapshot("20e-file")
        let last = external ? kinetic : fixture("Portrait")
        deck.openDemo("Delivery")
        app.application(NSApp, open: [last])
        try await ready()
        try expect(deck.clip?.url == last, "last request wins while loading")
        if !external {
            deck.openDemo()
            try await ready()
        }
        if root.lastPathComponent.contains("-alert") {
            try Data("Busy sheet dismissed. Draft and take preserved.".utf8).write(
                to: root.appendingPathComponent("verified.txt"), options: .withoutOverwriting)
        }
    }

    /// Replace only our own copy. Finder can deliver different movies at the very same path.
    private func checkReplacement() async throws {
        let url = root.appendingPathComponent("replace-\(UUID().uuidString).mp4")
        try Data(contentsOf: fixture("Steps")).write(to: url, options: .withoutOverwriting)
        defer { try? FileManager.default.removeItem(at: url) }
        deck.open(url)
        try await ready()
        guard let original = deck.clip, let view = deck.output as? StageView else {
            throw CheckFailure("missing stage for the replacement test")
        }
        func checkPicture(_ expected: CGImage?, _ name: String, on stage: StageView? = nil) throws {
            guard let pixels = expected?.dataProvider?.data,
                let actual = (stage ?? view).displayedPicture?.dataProvider?.data
            else { throw CheckFailure("missing picture for " + name) }
            try expect((actual as Data) == (pixels as Data), name)
        }
        deck.seek(16)
        try checkPicture(original.frames[16].makeImage(original.size), "held original")
        deck.strike(3)
        deck.stop()
        deck.seek(4)
        let expected = Painter(original).composite(deck.state, at: 4)
        try checkPicture(expected, "take after a hold")
        deck.compare()
        try checkPicture(original.frames[4].makeImage(original.size), "seek back across a change")
        let size = window.frame.size
        try await resize(730, 526)
        deck.compare()
        try checkPicture(expected, "same take after resizing and comparing")
        try await resize(size.width, size.height)
        deck.reset()
        try Data(contentsOf: fixture("Portrait")).write(to: url, options: .atomic)
        deck.open(url)
        try await ready()
        guard let replacement = deck.clip, replacement.url == original.url else {
            throw CheckFailure("the new movie should use the same URL")
        }
        try expect(replacement.size != original.size, "replacement has a different raster")
        guard let visible = deck.output as? StageView else { throw CheckFailure("missing replacement stage") }
        let first = replacement.frames.first?.makeImage(replacement.size)
        try checkPicture(first, "fresh image at the same URL", on: visible)
        // Loading can rebuild the SwiftUI hierarchy. Also exercise updateNSView's
        // reuse path on the original stage, even when SwiftUI made a new one.
        view.replaceIfNeeded(replacement)
        try checkPicture(first, "reused stage discards the old picture")
    }

    func inputStudy() async throws {
        trace("input and malformed recordings")
        try await pause(130)
        let host = try host()
        let input = fixture("Steps")
        try await withBoard([input]) { pb in
            try expect(host.accepts(pb) == .copy && deck.draggedOver, "show drop target")
            try await shot("31-drop-zone")
            try expect(host.receive(pb), "accept a file board")
        }
        try await ready()
        try expect(deck.clip?.name == "Steps" && deck.areas.count == 4, "independent 2 by 2 recording")
        try snapshot("32-grid")
        key("d", 2)
        try await shot("33-grid-hit", wait: 150)
        space()
        key("r", 15)
        try await withBoard([input, fixture("Still")]) { many in
            try expect(!host.receive(many) && deck.problem != nil, "reject multi-file drop")
        }
        try await shot("34-many")
        enter()
        try expect(deck.clip?.name == "Steps" && deck.ready, "multi-drop leaves current clip")
        try await drop(fixture("Still"))
        try expect(deck.ready && deck.areas.isEmpty, "no motion")
        try snapshot("35-still")
        try await click("Draw Areas")
        try await click("Auto Detect")
        try expect(deck.editor?.message != nil && deck.editor?.boxes.isEmpty == true, "manual for still")
        try snapshot("36-still-edit")
        try await click("Cancel")
        try await click("Open Another Clip…")
        (try await sheet()).cancel(nil)
        try await waitForDismissal()
        try await drop(fixture("Portrait"))
        try expect(
            deck.clip?.size == PixelSize(width: 96, height: 192) && deck.areas.first?.box.midX ?? 0 > 48,
            "portrait orientation")
        key("a")
        try await pause(145)
        space()
        try await shot("37-portrait")
        key("r", 15)
        try await drop(fixture("Cinema"))
        try expect(deck.clip?.original.width == 3840 && deck.clip?.size.width == 1600, "4K scaled")
        try snapshot("38-high-resolution")
        key("a")
        try await pause(140)
        space()
        deck.copyTiming()
        try expect(
            deck.targetPasteboard.string(forType: .string)?.contains("3840 × 2160") == true,
            "original coordinates retained")
        key("r", 15)
        try await drop(fixture("Sparse"))
        try expect(deck.clip?.frames.count == 43, "variable-frame-rate gap fill")
        try await scrub(fraction: 0.55)
        try snapshot("39-sparse-scrub")

        let huge = root.appendingPathComponent("too-big.mp4")
        let bad = root.appendingPathComponent("corrupt.mp4")
        let denied = root.appendingPathComponent("unreadable.mov")
        try Data("not a movie".utf8).write(to: bad)
        try Data().write(to: huge)
        let file = try FileHandle(forWritingTo: huge)
        try file.truncate(atOffset: 800_000_001)
        try file.close()
        defer { try? FileManager.default.removeItem(at: huge) }
        // Make a fresh empty file with no read access. Never chmod an existing file.
        let fd = Darwin.open(denied.path, O_WRONLY | O_EXCL | O_CREAT, 0)
        try expect(fd >= 0, "made a new unreadable local fixture")
        Darwin.close(fd)
        defer { try? FileManager.default.removeItem(at: denied) }
        let wrong = root.appendingPathComponent("unsupported.jpg")
        try Data().write(to: wrong, options: .withoutOverwriting)
        let cases: [(URL, ClipError, String)] = [
            (fixture("Long"), .tooLong, "40-too-long"),
            (fixture("Single"), .tooShort, "41-too-short"),
            (fixture("Silence"), .noVideo, "42-no-video"),
            (fixture("Wide"), .unusableSize, "43-too-wide"),
            (bad, .unreadable, "44-corrupt"),
            (huge, .fileLimit, "45-oversized"),
            (denied, .cannotRead, "46-read-denied"),
            (wrong, .unsupported, "47-wrong-format"),
        ]
        for (url, error, name) in cases {
            try await drop(url)
            try expect(
                deck.problem == error.localizedDescription && deck.clip?.name == "Sparse", "friendly error \(error)")
            try expect(
                deck.failedFilename == url.lastPathComponent && nodes().contains { $0.label == url.lastPathComponent },
                "failed file named in the error")
            try snapshot(name)
            if name == "46-read-denied" { try await click("Dismiss") } else { escape() }
            try expect(
                deck.ready && deck.failedFilename == nil && deck.clip?.name == "Sparse", "recover after \(error)")
        }
        try await pause(120)
        try await checkReplacement()
        let long = root.appendingPathComponent(
            "Release Candidate 13 · どうぞ 🎚️ " + String(repeating: "Long ", count: 23) + "Final.mov")
        try Data(contentsOf: input).write(to: long, options: .withoutOverwriting)
        try await drop(long)
        try expect(deck.clip?.url.lastPathComponent == long.lastPathComponent, "long Unicode file")
        try await resize(730, 526)
        try snapshot("48-long-name")
        try await resize(1080, 710)
        try menuCommand(.open)
        (try await sheet()).cancel(nil)
        try await waitForDismissal()
        try expect(shortcut("o", 31), "open shortcut")
        (try await sheet()).cancel(nil)
        try await waitForDismissal()
        try expect(shortcut("2", 19), "interface shortcut")
        try await ready()
        try expect(deck.clip?.name == "Delivery", "interface shortcut result")
        try menuCommand(.demo)
        try await ready()
        try expect(deck.clip?.name == "Kinetic", "return to demo")
    }
}
#endif
