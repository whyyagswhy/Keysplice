import SwiftUI

/// Capture the actual down time. NSButton and SwiftUI Button normally fire on release.
/// The underlying SwiftUI buttons still supply keyboard focus and accessibility actions.
struct PointerSurface: NSViewRepresentable {
    enum Phase { case began, moved, ended }
    struct Sample {
        let phase: Phase
        let startLocation: CGPoint
        let location: CGPoint
        let timestamp: TimeInterval
        var translation: CGSize {
            .init(width: location.x - startLocation.x, height: location.y - startLocation.y)
        }
    }

    var cursor: NSCursor = .pointingHand
    var onChange: (Sample) -> Void

    func makeNSView(context: Context) -> Tracking {
        let view = Tracking()
        view.setAccessibilityElement(false)
        return view
    }

    func updateNSView(_ view: Tracking, context: Context) {
        if view.cursor != cursor {
            view.cursor = cursor
            view.window?.invalidateCursorRects(for: view)
        }
        view.onChange = onChange
    }

    final class Tracking: NSView {
        var onChange: ((Sample) -> Void)?
        var cursor = NSCursor.pointingHand
        private var origin: CGPoint?
        override var isFlipped: Bool { true }
        override var mouseDownCanMoveWindow: Bool { false }
        override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }
        override func resetCursorRects() { addCursorRect(bounds, cursor: cursor) }

        private func receive(_ event: NSEvent, _ phase: Phase) {
            let point = convert(event.locationInWindow, from: nil)
            if phase == .began { origin = point }
            guard let start = origin else { return }
            onChange?(.init(phase: phase, startLocation: start, location: point, timestamp: event.timestamp))
            if phase == .ended { origin = nil }
        }

        override func mouseDown(with event: NSEvent) { receive(event, .began) }
        override func mouseDragged(with event: NSEvent) { receive(event, .moved) }
        override func mouseUp(with event: NSEvent) { receive(event, .ended) }
    }
}

extension View {
    func triggerOnPress(deck: Deck, key: Int) -> some View {
        overlay {
            PointerSurface { sample in
                if sample.phase == .began { deck.strike(key, at: sample.timestamp) }
            }.accessibilityHidden(true)
        }
        .onHover { over in
            if over && deck.window?.isKeyWindow == true {
                deck.hover = key
            } else if deck.hover == key {
                deck.hover = nil
            }
        }
    }
}
