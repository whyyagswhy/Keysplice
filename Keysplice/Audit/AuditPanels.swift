#if KEYSPLICE_AUDIT
import AppKit

extension Audit {
    func trace(_ text: String) {
        FileHandle.standardOutput.write(Data(("• " + text + "\n").utf8))
    }

    func sampleFolder() throws -> URL {
        let folder = root.appendingPathComponent("Panel", isDirectory: true)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: false)
        let clip = Bundle.main.url(forResource: "Delivery", withExtension: "mp4")!
        let file = folder.appendingPathComponent("Transfer.mp4")
        try Data(contentsOf: clip).write(to: file, options: .withoutOverwriting)
        deck.auditDirectory = folder
        return file
    }

    func sheet() async throws -> NSSavePanel {
        for _ in 0..<50 where window.attachedSheet == nil { try await pause(80) }
        try await pause(460)
        guard let current = deck.auditPanel else { throw CheckFailure("missing sheet") }
        trace("Panel \(type(of: current)) attached=\(window.attachedSheet != nil) visible=\(current.isVisible)")
        return current
    }

    func waitForDismissal() async throws {
        for _ in 0..<50 where window.attachedSheet != nil { try await pause(60) }
        try await pause(140)
        try expect(window.attachedSheet == nil, "sheet dismissed")
    }

    func projectOnly(_ location: URL?) -> Bool {
        guard let url = location, let folder = deck.auditDirectory else { return false }
        return url.standardizedFileURL.path == folder.standardizedFileURL.path
    }

    /// The system service owns OK. Use the external test controller for those buttons.
    /// Never synthesize approval or inspect a folder outside the test.
    func panels() async throws {
        try await pause(250)
        let sample = try sampleFolder()
        try expect(shortcut("o", 31), "Open Clip shortcut")
        let open = try await sheet()
        open.cancel(nil)
        try await waitForDismissal()
        try expect(deck.clip?.name == "Kinetic", "cancel leaves previous clip")
        try await click("Open Clip")
        guard let open = try await sheet() as? NSOpenPanel, projectOnly(open.directoryURL) else {
            deck.auditPanel?.cancel(nil)
            throw CheckFailure("open directory")
        }
        try snapshot("01-choosing")
        try await waitForService()
        try await ready()
        try expect(
            deck.clip?.url.standardizedFileURL.path == sample.standardizedFileURL.path, "opened sample through service")
        try snapshot("02-opened")
        key("s", 1)
        try await pause(200)
        key("d", 2)
        try await pause(140)
        key(" ", 49)
        try expect(shortcut("e", 14), "Export shortcut")
        let save = try await sheet()
        save.cancel(nil)
        try await waitForDismissal()
        try expect(deck.hasUnsavedTake && !deck.exporting, "save cancel keeps take")
        try await click("Export")
        let panel = try await sheet()
        guard !(panel is NSOpenPanel) else { throw CheckFailure("Expected save panel") }
        if !projectOnly(panel.directoryURL) || !projectOnly(panel.url?.deletingLastPathComponent()) {
            panel.directoryURL = root
            try await pause(240)
            panel.directoryURL = sample.deletingLastPathComponent()
            panel.nameFieldStringValue = "Transfer Take.mp4"
            try await pause(700)
        }
        let link = panel.url?.deletingLastPathComponent()
        let message =
            "local \(link?.path.hasPrefix(root.path) == true), correct leaf \(link?.lastPathComponent == "Panel"), valid tag \(panel.url?.lastPathComponent == "Transfer Take.mp4"), directory \(projectOnly(panel.directoryURL)), location \(projectOnly(panel.url?.deletingLastPathComponent())), confirmed name \(panel.nameFieldStringValue == "Transfer Take.mp4")"
        try Data(message.utf8).write(to: root.appendingPathComponent("state.txt"))
        for _ in 0..<1500 {
            if projectOnly(panel.url?.deletingLastPathComponent()) || window.attachedSheet == nil { break }
            try await pause(160)
        }
        guard projectOnly(panel.directoryURL), projectOnly(panel.url?.deletingLastPathComponent()),
            window.attachedSheet != nil
        else {
            try snapshot("directory-unavailable")
            panel.cancel(nil)
            throw CheckFailure("save directory")
        }
        try snapshot("03-saving")
        try await waitForService()
        for _ in 0..<400 where deck.exporting { try await pause(60) }
        try expect(
            deck.exported == deck.state && deck.problem == nil, "completed export \(deck.problem ?? "without error")")
        let movie = sample.deletingLastPathComponent().appendingPathComponent("Transfer Take.mp4")
        let result = try await Decoder.read(movie)
        try expect(result.frames.count == deck.take.end(deck.areas, rate: deck.rate), "export duration matched")
        try snapshot("04-saved")
        try Data("Verified open, export and round trip".utf8)
            .write(to: root.appendingPathComponent("verified.txt"), options: .withoutOverwriting)
    }

    private func waitForService() async throws {
        for _ in 0..<900 {
            if window.attachedSheet == nil { break }
            try await pause(100)
        }
        try await waitForDismissal()
    }
}
#endif
