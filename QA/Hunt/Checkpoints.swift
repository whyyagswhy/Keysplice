import AppKit

// Compare the app's own content, without copying anything from the desktop.
extension Audit {
    private func capture(_ label: String) async throws {
        try await pause(300)
        guard let view = app.window.contentView else { throw CocoaError(.fileReadUnknown) }
        view.layoutSubtreeIfNeeded()
        view.displayIfNeeded()
        guard let bitmap = view.bitmapImageRepForCachingDisplay(in: view.bounds) else {
            throw CocoaError(.fileReadUnknown)
        }
        view.cacheDisplay(in: view.bounds, to: bitmap)
        guard let data = bitmap.representation(using: .png, properties: [:]) else {
            throw CocoaError(.fileWriteUnknown)
        }
        try data.write(to: root.appendingPathComponent(label + ".png"), options: .withoutOverwriting)
        print("IMAGE", label, deck.head.frame, deck.total, deck.channel, deck.take.hits.count)
    }

    func checkpoints() async throws {
        guard let movie = deck.clip, deck.areas.count == 4 else { throw CocoaError(.fileReadUnknown) }
        app.window.appearance = NSAppearance(named: .darkAqua)
        try await capture("01-original")
        deck.seek(40)
        try await capture("02-scrub")
        let start = ProcessInfo.processInfo.systemUptime
        for (key, frame) in [(3, 0), (1, 0), (0, 38), (3, 56), (2, 82)] {
            deck.strike(key, at: start + Double(frame) / Double(movie.rate))
        }
        deck.stop()
        for frame in [0, 38, 61, deck.total - 1] {
            deck.seek(frame)
            try await capture("03-take-\(frame)")
        }
        deck.seek(61)
        deck.compare()
        try await capture("04-compare")
        deck.compare()
        try await capture("05-return")
        deck.reset()
        deck.beginEditing()
        deck.clearAreas()
        let box = PixelBox(x: 12, y: 8, width: movie.size.width - 32, height: movie.size.height - 28)
        deck.editor?.propose(box, replacing: 0)
        deck.seek(73)
        try await capture("06-edited")
        deck.endEditing(apply: false)
        let begin = ProcessInfo.processInfo.systemUptime
        for i in 0..<128 {
            deck.strike(i % 4, at: begin + Double(i) * 3 / 128)
        }
        deck.stop()
        guard deck.take.hits.count == 128 else { throw CocoaError(.fileReadUnknown) }
        deck.seek(112)
        try await capture("07-dense")
        app.window.appearance = NSAppearance(named: .aqua)
        app.window.setContentSize(NSSize(width: 730, height: 526))
        for frame in [0, 104, deck.total - 1] {
            deck.seek(frame)
            try await capture("08-small-\(frame)")
        }
        deck.undo()
        try await capture("09-undo")
        deck.redo()
        try await capture("10-redo")
        deck.reset()
    }
}
