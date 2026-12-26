import AppKit
import SwiftUI

/// Draw frames here so SwiftUI can leave the rest of the console alone during playback.
struct Stage: NSViewRepresentable {
    let deck: Deck
    let clip: Clip

    func makeNSView(context: Context) -> StageView {
        StageView(deck: deck, movie: clip)
    }

    func updateNSView(_ view: StageView, context: Context) {
        view.replaceIfNeeded(clip)
    }

    static func dismantleNSView(_ view: StageView, coordinator: ()) {
        view.disconnect()
    }
}

@MainActor final class StageView: NSView, StageOutput {
    private weak var deck: Deck?
    private var clip: Clip
    private var painter: Painter
    private var picture: CGImage?
    private var link: CADisplayLink?
    #if KEYSPLICE_AUDIT
    var probe: FrameProbe?
    var ticking: Bool { link != nil }
    var displayedPicture: CGImage? { picture }
    #endif

    init(deck: Deck, movie: Clip) {
        self.deck = deck
        clip = movie
        painter = Painter(movie)
        super.init(frame: .zero)
        deck.output = self
        setAccessibilityElement(false)
        displayFrame()
    }

    required init?(coder: NSCoder) { nil }

    func replaceIfNeeded(_ movie: Clip) {
        guard clip.url != movie.url || clip.frames.first?.tiles.first !== movie.frames.first?.tiles.first else {
            return
        }
        clip = movie
        painter = Painter(movie)
        displayFrame()
    }

    func disconnect() {
        link?.invalidate()
        link = nil
        if deck?.output === self { deck?.output = nil }
    }

    override func viewDidMoveToWindow() {
        super.viewDidMoveToWindow()
        playbackChanged()
    }

    func playbackChanged() {
        let running = window != nil && deck != nil && deck?.activity != .idle
        if running, link == nil {
            let displayLink = self.displayLink(target: self, selector: #selector(step(_:)))
            displayLink.preferredFrameRateRange = CAFrameRateRange(minimum: 15, maximum: 60, preferred: 60)
            displayLink.add(to: .main, forMode: .common)
            link = displayLink
        } else if !running {
            link?.invalidate()
            link = nil
        }
    }

    @objc private func step(_ link: CADisplayLink) {
        let now = ProcessInfo.processInfo.systemUptime
        #if KEYSPLICE_AUDIT
        probe?.ticks.append(now)
        #endif
        deck?.advance(now, presentation: link.targetTimestamp)
    }

    func displayFrame() {
        guard let deck, let current = deck.clip, current.url == clip.url else { return }
        let next =
            deck.channel == .source
            ? painter.source(at: deck.head.frame)
            : painter.composite(deck.state, at: deck.head.frame)
        // A held picture during source playback needs no extra invalidation. Keep the
        // clock running and leave AppKit's own redraws (including resizes) intact.
        if deck.activity == .original && deck.head.frame > 0 && next === picture { return }
        picture = next
        needsDisplay = true
    }

    override func draw(_ dirtyRect: NSRect) {
        guard let picture, let ctx = NSGraphicsContext.current?.cgContext else { return }
        ctx.interpolationQuality = .medium
        ctx.draw(picture, in: clip.size.fit(in: bounds))
        #if KEYSPLICE_AUDIT
        if let deck, let probe { probe.observe(picture, frame: deck.head.frame) }
        #endif
    }

    override func hitTest(_ point: NSPoint) -> NSView? { nil }
}
