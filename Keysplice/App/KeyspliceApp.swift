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
        window.title = "Keysplice"
        window.titleVisibility = .hidden
        window.titlebarAppearsTransparent = true
        window.titlebarSeparatorStyle = .none
        let bar = NSToolbar(identifier: "Console")
        bar.displayMode = .iconOnly
        window.toolbar = bar
        window.toolbarStyle = .unified
        window.isReleasedWhenClosed = false
        window.isMovableByWindowBackground = true
        window.collectionBehavior = [.fullScreenPrimary]
        window.minSize = NSSize(width: 730, height: 526)
        window.isRestorable = false
        let host = NSHostingView(rootView: Console(deck: deck))
        host.sizingOptions = []
        window.contentView = host
        window.delegate = self
        window.center()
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

    func windowDidResignKey(_ notification: Notification) { deck.releaseAll() }
    func windowWillMiniaturize(_ notification: Notification) { deck.stop() }
    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool { true }
    func applicationWillTerminate(_ notification: Notification) { deck.cancelOpen(); deck.stop() }
}

final class InstrumentWindow: NSWindow {
    weak var deck: Deck?

    override func sendEvent(_ event: NSEvent) {
        if let deck, attachedSheet == nil, event.type == .keyDown || event.type == .keyUp,
           event.modifierFlags.intersection([.command, .option, .control]).isEmpty,
           let name = event.charactersIgnoringModifiers?.uppercased() {
            if let key = Keys.names.firstIndex(of: name) {
                if event.type == .keyUp { deck.keyUp(key) }
                else if !event.isARepeat { deck.strike(key, at: event.timestamp, fromKeyboard: true) }
                return
            }
            if event.type == .keyDown && !event.isARepeat && deck.ready {
                switch name {
                case " ": deck.space(); return
                case "O": deck.play(.source); return
                case "R": deck.reset(); return
                default: break
                }
            }
        }
        super.sendEvent(event)
    }
}
