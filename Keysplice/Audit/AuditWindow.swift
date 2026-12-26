#if KEYSPLICE_AUDIT
import AppKit

extension Audit {
    func systemStudy() async throws {
        trace("app and window commands")
        let others = NSApp.windows
        try menuCommand(.about)
        try await pause(540)
        guard let about = NSApp.windows.first(where:{ $0 !== window && $0.isVisible && !others.contains($0) && $0.styleMask.contains(.closable) }) else {
            throw CheckFailure("new About window")
        }
        try snapshot("63-about",of:about)
        about.performClose(nil)
        try await pause(140)
        try expect(!about.isVisible,"close about")
        let start = window.frame.size
        try standard(#selector(NSWindow.performZoom(_:)))
        try await shot("64-zoom",wait:560)
        try expect(start != window.frame.size,"zoom")
        try standard(#selector(NSWindow.performZoom(_:)))
        try await pause(520)
        try expect(abs(window.frame.width-start.width)<2,"zoom back")
        try standard(#selector(NSWindow.performMiniaturize(_:)))
        try await pause(690)
        try expect(window.isMiniaturized,"minimize")
        window.deminiaturize(nil)
        try await pause(740)
        try expect(!window.isMiniaturized && window.isVisible,"restore")
        try standard(#selector(NSApplication.hide(_:)),window:false)
        try await pause(480)
        try expect(NSApp.isHidden,"hide")
        NSApp.unhideWithoutActivation()
        try await pause(400)
        try expect(!NSApp.isHidden && window.isVisible,"unhide")
        try await fullScreenStudy()
        try await resize(1080,710)
    }

    func fullScreenStudy() async throws {
        trace("native full screen")
        guard !window.styleMask.contains(.fullScreen) else { throw CheckFailure("starts windowed") }
        try standard(#selector(NSWindow.toggleFullScreen(_:)))
        for _ in 0..<50 where !window.styleMask.contains(.fullScreen) { try await pause(70) }
        try await pause(1080)
        guard window.styleMask.contains(.fullScreen) else { throw CheckFailure("full screen refused") }
        try snapshot("65-full-screen")
        try standard(#selector(NSWindow.toggleFullScreen(_:)))
        for _ in 0..<50 where window.styleMask.contains(.fullScreen) { try await pause(70) }
        try await pause(990)
        try expect(!window.styleMask.contains(.fullScreen),"exit full screen")
        try snapshot("66-windowed")
    }
}
#endif
