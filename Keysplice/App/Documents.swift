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
        auditPanel = panel
        panel.directoryURL = auditDirectory
        #endif
        panel.beginSheetModal(for: window) { [weak self] result in
            if result == .OK, let url = panel.url {
                #if KEYSPLICE_AUDIT
                guard
                    url.deletingLastPathComponent().standardizedFileURL.path
                        == self?.auditDirectory?.standardizedFileURL.path
                else { return }
                #endif
                self?.request(.load(url))
            }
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
        if clip.url.deletingLastPathComponent().path != Bundle.main.resourceURL?.path {
            panel.directoryURL = clip.url.deletingLastPathComponent()
        }
        #if KEYSPLICE_AUDIT
        auditPanel = panel
        if clip.url.deletingLastPathComponent().path != auditDirectory?.path {
            panel.directoryURL = auditDirectory
        }
        #endif
        panel.allowedContentTypes = [.mpeg4Movie]
        panel.nameFieldStringValue = String(clip.name.prefix(80)) + " Take.mp4"
        panel.prompt = "Export"
        panel.message = "Silent MP4  ·  \(clip.size.label)  ·  \(clip.rate) fps. Choose a new name."
        panel.canCreateDirectories = true
        panel.beginSheetModal(for: window) { [weak self] response in
            if response == .OK, let url = panel.url {
                #if KEYSPLICE_AUDIT
                let inside =
                    url.deletingLastPathComponent().standardizedFileURL.path
                    == self?.auditDirectory?.standardizedFileURL.path
                if let dir = self?.auditDirectory {
                    let message =
                        "service confirmed. Inside expected folder \(inside), filename as expected \(url.lastPathComponent == "Transfer Take.mp4")"
                    try? Data(message.utf8).write(
                        to: dir.deletingLastPathComponent().appendingPathComponent("save.txt"),
                        options: .withoutOverwriting)
                }
                guard inside else { return }
                #endif
                self?.writeTake(to: url)
            }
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
                await self?.wrote(number: number, state: nil, error: nil)
            } catch {
                let text =
                    (error as? MovieExport.Failure)?.localizedDescription ?? ClipError.writing.localizedDescription
                await self?.wrote(number: number, state: snapshot, error: text)
            }
        }
    }

    private func wrote(number: Int, state: Arrangement?, error: String?) {
        guard number == exportNumber else { return }
        exportNumber += 1
        exporting = false
        exportTask = nil
        if let error {
            problemTitle = "Couldn’t export take"
            problem = error
        } else if let state {
            exported = state
            announce("Movie exported")
        } else {
            announce("Export cancelled", notice: .cancelled)
        }
    }

    func cancelExport() {
        // Leave the document locked until the writer has removed its partial
        // file. If the atomic move already succeeded, report the real outcome.
        exportTask?.cancel()
    }

    func copyTiming() {
        guard let clip, hasTake, ready else { return }
        stop()
        let text = TimingSheet.text(for: state, clip: clip)
        let board = targetPasteboard
        board.clearContents()
        let delivered = board.setString(text, forType: .string)
        announce(delivered ? "Timing sheet copied" : "Couldn’t copy timing", notice: delivered ? .success : .failure)
    }

    func announce(_ message: String, notice: Notice = .success) {
        self.notice = notice
        banner = message
        if let window {
            NSAccessibility.post(
                element: window, notification: .announcementRequested,
                userInfo: [
                    .announcement: message,
                    .priority: NSAccessibilityPriorityLevel.medium.rawValue,
                ])
        }
        messageTask?.cancel()
        messageTask = Task { [weak self] in
            do { try await Task.sleep(for: .seconds(2.3)) } catch { return }
            self?.banner = nil
        }
    }
}
