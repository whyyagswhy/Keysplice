import AVFoundation
import AppKit

/// A minimal app for comparison with framework messages in the unified log.
/// Build with only the system modules imported above and the same SDK.
@main @MainActor final class FrameworkProbe: NSObject, NSApplicationDelegate {
    static func main() {
        let app = NSApplication.shared
        app.setActivationPolicy(.regular)
        let delegate = FrameworkProbe()
        app.delegate = delegate
        withExtendedLifetime(delegate) { app.run() }
    }
    func applicationDidFinishLaunching(_ notification: Notification) {
        print("probe", getpid())
        let asset = AVURLAsset(url: URL(fileURLWithPath: CommandLine.arguments[1]))
        Task { @MainActor in
            let seconds = try? await asset.load(.duration).seconds
            print("clip duration", seconds ?? -1)
            try? await Task.sleep(for: .milliseconds(1300))
            NSApp.terminate(nil)
        }
    }
}
