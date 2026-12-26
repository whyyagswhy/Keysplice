import AppKit
import SwiftUI

@main @MainActor
final class KeyspliceApp: NSObject, NSApplicationDelegate, NSWindowDelegate {
    let deck = Deck()
    var window: InstrumentWindow!
    private var initialFiles: [URL] = []
    private(set) var busyAlert: NSAlert?

    static func main() {
        #if KEYSPLICE_AUDIT
        if CommandLine.arguments.dropFirst().first == "--provide-drop" { Audit.provideDrop() }
        #endif
        let app = NSApplication.shared
        app.setActivationPolicy(.regular)
        let delegate = KeyspliceApp()
        app.delegate = delegate
        withExtendedLifetime(delegate) { app.run() }
    }

    func applicationDidFinishLaunching(_ notification: Notification) {
        // Supply the bundled artwork even when LaunchServices still has a generic icon
        // cached for a development build at the same path.
        if let url = Bundle.main.url(forResource: "Keysplice", withExtension: "icns"),
            let art = NSImage(contentsOf: url)
        {
            NSApp.applicationIconImage = art
        }
        let frame = NSRect(x: 0, y: 0, width: 1080, height: 710)
        window = InstrumentWindow(
            contentRect: frame, styleMask: [.titled, .closable, .miniaturizable, .resizable, .fullSizeContentView],
            backing: .buffered, defer: false)
        window.deck = deck
        deck.window = window
        window.title = "Keysplice"
        window.titleVisibility = .hidden
        window.titlebarAppearsTransparent = true
        window.titlebarSeparatorStyle = .none
        let bar = NSToolbar(identifier: "Console")
        bar.displayMode = .iconOnly
        window.toolbar = bar
        window.toolbarStyle = .unified
        window.isReleasedWhenClosed = false
        window.isMovableByWindowBackground = false
        window.collectionBehavior = [.fullScreenPrimary]
        window.isRestorable = false
        let host = DropHost(rootView: Console(deck: deck))
        host.sizingOptions = [.minSize]
        window.contentView = host
        window.minSize = NSSize(width: 730, height: 526)
        window.delegate = self
        window.center()
        installCommands()
        NSWorkspace.shared.notificationCenter.addObserver(
            self, selector: #selector(willSleep),
            name: NSWorkspace.willSleepNotification, object: nil)
        NSWorkspace.shared.notificationCenter.addObserver(
            self, selector: #selector(didWake),
            name: NSWorkspace.didWakeNotification, object: nil)
        if initialFiles.isEmpty {
            deck.openDemo()
        } else {
            openFromFinder(initialFiles)
            initialFiles.removeAll()
        }
        #if KEYSPLICE_AUDIT
        if let base = CommandLine.arguments.firstIndex(of: "--audit"), CommandLine.arguments.indices.contains(base + 1)
        {
            window.orderFront(nil)
            Audit.run(self, path: CommandLine.arguments[base + 1])
            return
        }
        #endif
        window.makeKeyAndOrderFront(nil)
        NSApp.activate()
    }

    func application(_ application: NSApplication, open urls: [URL]) {
        guard !urls.isEmpty else { return }
        if window == nil { initialFiles += urls } else { openFromFinder(urls) }
    }

    private func openFromFinder(_ urls: [URL]) {
        if window.isMiniaturized { window.deminiaturize(nil) }
        guard !deck.exporting, deck.editor == nil, deck.pending == nil, window.attachedSheet == nil else {
            guard busyAlert == nil else { return }
            let alert = NSAlert()
            if deck.editor != nil {
                alert.messageText = "Finish editing areas first"
                alert.informativeText = "Choose Done or Cancel in Areas, then open the new movie again."
            } else if deck.exporting {
                alert.messageText = "Couldn’t open during export"
                alert.informativeText = "Try opening the movie again once the export is complete."
            } else if deck.pending != nil {
                alert.messageText = "Choose what to do with this take"
                alert.informativeText = "Keep or discard your current take, then open the movie again."
            } else {
                alert.messageText = "A file dialog was open"
                alert.informativeText = "Please open the movie again."
            }
            alert.addButton(withTitle: "OK")
            busyAlert = alert
            alert.beginSheetModal(for: window) { [weak self] _ in self?.busyAlert = nil }
            return
        }
        if deck.loading { deck.cancelOpen() }
        deck.showGuide = false
        deck.problem = nil
        deck.receiveFiles(urls)
    }

    @objc func willSleep() { deck.stop() }
    @objc func didWake() {
        deck.releaseAll()
        deck.output?.displayFrame()
    }

    /// A click on the red window button or a system quit must never commit or
    /// discard edited regions implicitly. Only Done, Cancel and Esc resolve them.
    private func keepChangedDraft() -> Bool {
        guard let window, let draft = deck.editor, draft.boxes != deck.areas.map(\.box) else { return false }
        let message =
            draft.boxes.isEmpty
            ? "Add an area, or choose Cancel to discard these changes."
            : "Choose Done to apply your changes or Cancel to discard them."
        deck.editor?.message = message
        if window.isMiniaturized { window.deminiaturize(nil) }
        window.makeKeyAndOrderFront(nil)
        NSAccessibility.post(
            element: window, notification: .announcementRequested,
            userInfo: [.announcement: message, .priority: NSAccessibilityPriorityLevel.high.rawValue])
        return true
    }

    func windowShouldClose(_ sender: NSWindow) -> Bool {
        if deck.exporting || keepChangedDraft() { return false }
        if deck.editor != nil { deck.endEditing(apply: false) }
        if deck.hasUnsavedTake {
            deck.problem = nil
            deck.request(.quit)
            return false
        }
        return true
    }

    func applicationShouldTerminate(_ sender: NSApplication) -> NSApplication.TerminateReply {
        if deck.quitting { return .terminateNow }
        if deck.exporting || keepChangedDraft() { return .terminateCancel }
        if deck.hasUnsavedTake {
            if deck.editor != nil { deck.endEditing(apply: false) }
            deck.problem = nil
            deck.request(.quit)
            window.makeKeyAndOrderFront(nil)
            return .terminateCancel
        }
        return .terminateNow
    }

    func windowDidEnterFullScreen(_ notification: Notification) {
        deck.fullScreen = true
        setFullScreenTitle("Exit Full Screen")
    }
    func windowDidExitFullScreen(_ notification: Notification) {
        deck.fullScreen = false
        setFullScreenTitle("Enter Full Screen")
    }

    private func setFullScreenTitle(_ title: String) {
        let actions = NSApp.mainMenu?.items.compactMap(\.submenu).flatMap(\.items) ?? []
        actions.first { $0.identifier?.rawValue == "KeyspliceFullScreen" }?.title = title
    }

    func applicationWillResignActive(_ notification: Notification) { deck.releaseAll() }
    func applicationDidHide(_ notification: Notification) { deck.stop() }
    func windowDidResignKey(_ notification: Notification) {
        deck.hover = nil
        deck.releaseAll()
    }
    func windowWillMiniaturize(_ notification: Notification) { deck.stop() }
    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool { true }
    func applicationWillTerminate(_ notification: Notification) {
        deck.cancelOpen()
        deck.cancelExport()
        deck.stop()
    }
}

final class InstrumentWindow: NSWindow {
    weak var deck: Deck?

    override func performKeyEquivalent(with event: NSEvent) -> Bool {
        if let deck, let next = deck.pending, attachedSheet == nil,
            event.modifierFlags.intersection([.command, .shift, .option, .control]) == .command,
            event.charactersIgnoringModifiers?.lowercased() == "d"
        {
            if !event.isARepeat { deck.fulfill(next) }
            return true
        }
        return super.performKeyEquivalent(with: event)
    }

    override func sendEvent(_ event: NSEvent) {
        if attachedSheet == nil && deck?.handle(event) == true { return }
        super.sendEvent(event)
    }
}
