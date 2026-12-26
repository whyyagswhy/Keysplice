import AppKit
import SwiftUI

@main @MainActor
final class KeyspliceApp: NSObject, NSApplicationDelegate, NSWindowDelegate {
    let deck = Deck()
    var window: InstrumentWindow!

    static func main() {
        let app = NSApplication.shared
        app.setActivationPolicy(.regular)
        let delegate = KeyspliceApp()
        app.delegate = delegate
        withExtendedLifetime(delegate) { app.run() }
    }

    func applicationDidFinishLaunching(_ notification: Notification) {
        let frame = NSRect(x: 0, y: 0, width: 1080, height: 710)
        window = InstrumentWindow(contentRect: frame, styleMask: [.titled, .closable, .miniaturizable, .resizable, .fullSizeContentView],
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
        NSWorkspace.shared.notificationCenter.addObserver(self, selector: #selector(willSleep),
            name: NSWorkspace.willSleepNotification, object: nil)
        NSWorkspace.shared.notificationCenter.addObserver(self, selector: #selector(didWake),
            name: NSWorkspace.didWakeNotification, object: nil)
        deck.openDemo()
        #if KEYSPLICE_AUDIT
        if let base = CommandLine.arguments.firstIndex(of: "--audit"), CommandLine.arguments.indices.contains(base+1) {
            window.orderFront(nil)
            Audit.run(self, path: CommandLine.arguments[base+1])
            return
        }
        #endif
        window.makeKeyAndOrderFront(nil)
        NSApp.activate()
    }

    @objc func willSleep() { deck.stop() }
    @objc func didWake() { deck.releaseAll(); deck.output?.displayFrame() }

    func windowShouldClose(_ sender: NSWindow) -> Bool {
        if deck.exporting { return false }
        if deck.editor != nil { deck.endEditing(apply: false); return false }
        if deck.hasUnsavedTake {
            deck.problem = nil
            deck.request(.quit)
            return false
        }
        return true
    }

    func applicationShouldTerminate(_ sender: NSApplication) -> NSApplication.TerminateReply {
        if deck.quitting { return .terminateNow }
        if deck.exporting { return .terminateCancel }
        if deck.hasUnsavedTake {
            if deck.editor != nil { deck.endEditing(apply: false) }
            deck.problem = nil
            deck.request(.quit)
            window.makeKeyAndOrderFront(nil)
            return .terminateCancel
        }
        return .terminateNow
    }

    func applicationWillResignActive(_ notification: Notification) { deck.releaseAll() }
    func applicationDidHide(_ notification: Notification) { deck.stop() }
    func windowDidResignKey(_ notification: Notification) {
        deck.hover = nil
        deck.releaseAll()
    }
    func windowWillMiniaturize(_ notification: Notification) { deck.stop() }
    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool { true }
    func applicationWillTerminate(_ notification: Notification) { deck.cancelOpen(); deck.cancelExport(); deck.stop() }
}

final class InstrumentWindow: NSWindow {
    weak var deck: Deck?

    override func sendEvent(_ event: NSEvent) {
        if attachedSheet == nil && deck?.handle(event) == true { return }
        super.sendEvent(event)
    }
}
