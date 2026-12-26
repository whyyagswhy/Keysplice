import AppKit
import UniformTypeIdentifiers

enum Request {
    case load(URL)
    case close
    case quit
}

extension Deck {
    var hasUnsavedTake: Bool { hasTake && state != exported }

    func chooseClip() {
        guard let window, window.attachedSheet == nil, !exporting else { return }
        stop()
        let panel = NSOpenPanel()
        panel.allowedContentTypes = [.quickTimeMovie, .mpeg4Movie, .init(filenameExtension: "m4v") ?? .movie]
        panel.allowsMultipleSelection = false
        panel.canChooseDirectories = false
        panel.prompt = "Open"
        panel.message = "Choose up to 8 seconds of movement against a steady background."
        #if KEYSPLICE_AUDIT
        panel.directoryURL = auditDirectory
        #endif
        panel.beginSheetModal(for: window) { [weak self] result in
            if result == .OK, let url = panel.url { self?.request(.load(url)) }
        }
    }

    func request(_ next: Request) {
        guard !exporting else { return }
        stop()
        showGuide = false
        if hasUnsavedTake {
            pending = next
        } else {
            fulfill(next)
        }
    }

    func fulfill(_ request: Request) {
        pending = nil
        switch request {
        case .load(let url): open(url)
        case .close: closeClip()
        case .quit:
            quitting = true
            NSApp.terminate(nil)
        }
    }

    func exportPanel() {
        guard let window, window.attachedSheet == nil, let clip, ready, hasTake else { return }
        stop()
        let panel = NSSavePanel()
        panel.allowedContentTypes = [.mpeg4Movie]
        panel.nameFieldStringValue = String(clip.name.prefix(80)) + " Take.mp4"
        panel.prompt = "Export"
        panel.message = "Silent MP4  ·  \(clip.size.label)  ·  \(clip.rate) fps. Choose a new name."
        panel.canCreateDirectories = true
        #if KEYSPLICE_AUDIT
        panel.directoryURL = auditDirectory
        #endif
        panel.beginSheetModal(for: window) { [weak self] response in
            if response == .OK, let url = panel.url { self?.writeTake(to: url) }
        }
    }

    func writeTake(to url: URL) {
        guard let clip, ready, hasTake, !exporting else { return }
        stop()
        let snapshot = state
        exporting = true
        exportProgress = 0
        exportNumber += 1
        let number = exportNumber
        exportTask = Task.detached(priority: .userInitiated) { [weak self] in
            do {
                try await MovieExport.write(snapshot, clip: clip, to: url) { [weak self] value in
                    Task { @MainActor in
                        if let self, self.exportNumber == number { self.exportProgress = value }
                    }
                }
                await self?.wrote(number: number, state: snapshot, error: nil)
            } catch is CancellationError {
                return
            } catch {
                let text = (error as? MovieExport.Failure)?.localizedDescription ?? ClipError.writing.localizedDescription
                await self?.wrote(number: number, state: snapshot, error: text)
            }
        }
    }

    private func wrote(number: Int, state: Arrangement, error: String?) {
        guard number == exportNumber else { return }
        exporting = false
        exportTask = nil
        if let error {
            problemTitle = "Couldn’t export take"
            problem = error
        } else {
            exported = state
            announce("Movie exported")
        }
    }

    func cancelExport() {
        exportNumber += 1
        exportTask?.cancel()
        exportTask = nil
        exporting = false
    }

    func copyTiming() {
        guard let clip, hasTake, ready else { return }
        stop()
        let text = TimingSheet.text(for: state, clip: clip)
        let board = targetPasteboard
        board.clearContents()
        announce(board.setString(text, forType: .string) ? "Timing sheet copied" : "Couldn’t copy timing")
    }

    func announce(_ message: String) {
        banner = message
        if let window {
            NSAccessibility.post(element: window, notification: .announcementRequested, userInfo: [
                .announcement: message,
                .priority: NSAccessibilityPriorityLevel.medium.rawValue
            ])
        }
        messageTask?.cancel()
        messageTask = Task { [weak self] in
            do { try await Task.sleep(for: .seconds(2.3)) } catch { return }
            self?.banner = nil
        }
    }
}
