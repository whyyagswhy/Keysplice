import AppKit
import Observation

@MainActor protocol StageOutput: AnyObject {
    func displayFrame()
    func playbackChanged()
}

@MainActor @Observable final class Playhead {
    var frame = 0
}

@MainActor @Observable final class Deck {
    enum Activity { case idle, live, original, replay }
    enum Channel { case source, take }
    private(set) var clip: Clip?
    private(set) var history = History(areas: [])
    private(set) var activity = Activity.idle
    private(set) var channel = Channel.source
    private(set) var comparison: Comparison?
    var showingEnd: Bool { comparison.map { $0.requested >= total } ?? false }
    var channelLabel: String { channel == .source ? "Original" : "Take" }
    private(set) var loading = false
    private(set) var progress = 0.0
    private(set) var liveTake = Take()
    private(set) var pressed: Set<Int> = []
    var editor: AreaDraft? {
        didSet {
            guard oldValue?.boxes != editor?.boxes else { return }
            let old = draftMovements
            draftMovements = (editor?.boxes ?? []).map { box in
                if let cached = old.first(where: { $0?.box == box }) { return cached }
                return clip?.field.movement(in: box)
            }
        }
    }
    private(set) var draftMovements: [Movement?] = []
    @ObservationIgnored private var priorPosition: (Channel, Int)?
    var problem: String? {
        didSet { if problem == nil { failedFilename = nil } }
    }
    private(set) var failedFilename: String?
    var problemTitle = "Couldn’t open clip"
    var exporting = false
    var exportProgress = 0.0
    var pending: Request?
    var exported: Arrangement?
    var showGuide = false
    var banner: String?
    enum Notice: String {
        case success = "checkmark.circle.fill"
        case cancelled = "xmark.circle"
        case failure = "exclamationmark.triangle"
    }
    var notice = Notice.success
    var fullScreen = false
    var quitting = false
    var draggedOver = false
    @ObservationIgnored weak var window: NSWindow?
    @ObservationIgnored var exportNumber = 0
    @ObservationIgnored var exportTask: Task<Void, Never>?
    @ObservationIgnored var messageTask: Task<Void, Never>?
    #if KEYSPLICE_AUDIT
    var auditReduceMotion = false
    var auditDirectory: URL?
    @ObservationIgnored weak var auditPanel: NSSavePanel?
    var targetPasteboard = NSPasteboard(name: .init("studio.keysplice.test-" + UUID().uuidString))
    #else
    var targetPasteboard: NSPasteboard { .general }
    #endif
    var hover: Int?
    var showGuides = true
    let head = Playhead()

    @ObservationIgnored weak var output: StageOutput?
    @ObservationIgnored private var held = Set<Int>()
    @ObservationIgnored private var flashes: [Int: Task<Void, Never>] = [:]
    @ObservationIgnored private var started = 0.0
    @ObservationIgnored private var playback = PlaybackCursor()
    @ObservationIgnored private var loadNumber: Int = 0
    @ObservationIgnored private var loadTask: Task<Void, Never>?
    @ObservationIgnored private var deadline: Task<Void, Never>?

    func reduceMotion(_ preference: Bool) -> Bool {
        #if KEYSPLICE_AUDIT
        preference || auditReduceMotion
        #else
        preference
        #endif
    }

    var rate: Int { clip?.rate ?? 60 }
    var areas: [Movement] { history.value.areas }
    var take: Take { activity == .live ? liveTake : history.value.take }
    var state: Arrangement { Arrangement(areas: areas, take: take) }
    var available: Bool { !loading && !exporting && problem == nil && pending == nil && !showGuide && editor == nil }
    var ready: Bool { clip != nil && available }
    var hasTake: Bool { !take.isEmpty }
    var total: Int {
        channel == .source ? clip?.frames.count ?? 0 : take.end(areas, rate: rate)
    }

    var cues: [Hit] {
        if channel == .take { return take.hits }
        return areas.enumerated().map { Hit(area: $0.offset, frame: $0.element.first) }
    }

    func cue(_ direction: CueDirection) -> Int? {
        guard ready, activity != .live else { return nil }
        return direction.target(from: head.frame, among: cues)
    }

    func jump(_ direction: CueDirection) {
        guard let frame = cue(direction) else { return }
        banner = nil
        seek(frame)
    }

    /// A negative age denotes a region still waiting for its first cue.
    func age(of key: Int, movement: Movement) -> Int {
        let position = head.frame
        if channel == .source { return position - movement.first }
        guard let strike = take.lastEvent(for: key, at: position) else { return -1 }
        return position - strike
    }

    func openDemo(_ name: String = "Kinetic") {
        guard let url = Bundle.main.url(forResource: name, withExtension: "mp4") else {
            problem = ClipError.missingExample.localizedDescription
            return
        }
        request(.load(url))
    }

    func open(_ url: URL) {
        stop()
        cancelOpen()
        problem = nil
        problemTitle = "Couldn’t open clip"
        banner = nil
        hover = nil
        loading = true
        progress = 0
        let number = loadNumber
        let worker = Task.detached(priority: .userInitiated) { [weak self] in
            do {
                let movie = try await Decoder.read(url) { [weak self] value in
                    Task { @MainActor in
                        if let self, self.loadNumber == number { self.progress = value }
                    }
                }
                try Task.checkCancellation()
                await self?.install(movie, number: number)
            } catch {
                guard !Task.isCancelled else { return }
                let description = (error as? ClipError ?? .unreadable).localizedDescription
                await self?.fail(description, url: url, number: number)
            }
        }
        loadTask = worker
        deadline = Task { [weak self] in
            do { try await Task.sleep(for: .seconds(32)) } catch { return }
            self?.fail(ClipError.timeout.localizedDescription, url: url, number: number)
        }
    }

    func cancelOpen() {
        loadNumber += 1
        loadTask?.cancel()
        loadTask = nil
        deadline?.cancel()
        deadline = nil
        loading = false
    }

    private func install(_ movie: Clip, number: Int) {
        guard number == loadNumber else { return }
        cancelOpen()
        clip = movie
        exported = nil
        history = History(areas: movie.suggestions)
        channel = .source
        head.frame = 0
        output?.displayFrame()
    }

    private func fail(_ message: String, url: URL, number: Int) {
        guard loadNumber == number else { return }
        cancelOpen()
        failedFilename = url.lastPathComponent
        problem = message
    }

    func closeClip() {
        cancelOpen()
        stop()
        hover = nil
        banner = nil
        clip = nil
        exported = nil
        history = History(areas: [])
        problem = nil
        channel = .source
        head.frame = 0
        output?.displayFrame()
    }

    func strike(_ key: Int, at time: Double = ProcessInfo.processInfo.systemUptime, fromKeyboard: Bool = false) {
        guard ready, areas.indices.contains(key) else { return }
        banner = nil
        if activity == .live { advance(time) }
        if activity == .live, ((time - started) * Double(rate)).rounded() >= Double(Take.timeLimit * rate) {
            stop()
        }
        if activity != .live || liveTake.hits.count == Take.maxCount {
            stop()
            activity = .live
            channel = .take
            liveTake = Take()
            started = time
            head.frame = 0
        }
        let position = max(0, Int(((time - started) * Double(rate)).rounded()))
        liveTake.strike(key, frame: position, rate: rate)
        head.frame = position
        flash(key, held: fromKeyboard)
        output?.displayFrame()
        output?.playbackChanged()
    }

    func keyUp(_ index: Int) {
        held.remove(index)
        if flashes[index] == nil { pressed.remove(index) }
    }

    func releaseAll() {
        held.removeAll()
        pressed.removeAll()
        for task in flashes.values { task.cancel() }
        flashes.removeAll()
    }

    private func flash(_ key: Int, held isKeyDown: Bool) {
        if isKeyDown { held.insert(key) }
        pressed.insert(key)
        flashes[key]?.cancel()
        flashes[key] = Task { [weak self] in
            do { try await Task.sleep(for: .milliseconds(95)) } catch { return }
            guard let self else { return }
            if !self.held.contains(key) { self.pressed.remove(key) }
            self.flashes[key] = nil
        }
    }

    func play(_ requested: Channel) {
        guard ready else { return }
        banner = nil
        let toggling = activity == .original && requested == .source || activity == .replay && requested == .take
        stop()
        if toggling || (requested == .take && !hasTake) { return }
        channel = requested
        activity = requested == .source ? .original : .replay
        head.frame = 0
        playback = PlaybackCursor()
        output?.displayFrame()
        output?.playbackChanged()
    }

    /// Compare at a common elapsed time. Play starts from the top as usual.
    func compare() {
        guard permits(.compare) else { return }
        let position = comparison ?? Comparison(head.frame)
        if activity != .idle { stop() }
        banner = nil
        comparison = position
        channel = channel == .take ? .source : .take
        head.frame = position.frame(in: total)
        output?.displayFrame()
    }

    func space() {
        if activity != .idle { stop() } else { play(hasTake ? .take : .source) }
    }

    func stop(discard: Bool = false) {
        comparison = nil
        if activity == .live {
            if !discard { history.replace(state) }
            channel = history.value.take.isEmpty ? .source : .take
        }
        activity = .idle
        liveTake = Take()
        head.frame = min(head.frame, max(0, total - 1))
        if discard { head.frame = 0 }
        releaseAll()
        output?.displayFrame()
        output?.playbackChanged()
    }

    func advance(_ now: Double, presentation: Double? = nil) {
        guard activity != .idle else { return }
        let frame: Int
        if activity == .live {
            let elapsed = max(0, now - started)
            frame = Int(elapsed * Double(rate))
            if frame >= total + rate || elapsed >= Double(Take.timeLimit) {
                head.frame = max(0, total - 1)
                stop()
                return
            }
        } else {
            frame = playback.frame(for: presentation ?? now, rate: rate)
            if frame >= total {
                head.frame = max(0, total - 1)
                stop()
                return
            }
        }
        let next = min(max(0, total - 1), frame)
        if next != head.frame {
            head.frame = next
            output?.displayFrame()
        }
    }

    func seek(_ frame: Int) {
        guard activity != .live, ready || editor != nil else { return }
        if activity != .idle { stop() }
        comparison = nil
        head.frame = min(max(0, frame), max(0, total - 1))
        output?.displayFrame()
    }

    func reset() {
        banner = nil
        stop()
        history.replace(Arrangement(areas: areas))
        channel = .source
        seek(0)
    }

    func undo() {
        if activity == .live {
            stop(discard: true)
            return
        }
        stop()
        history.undo()
        channel = hasTake ? .take : .source
        seek(0)
    }

    func redo() {
        stop()
        history.redo()
        channel = hasTake ? .take : .source
        seek(0)
    }
}

extension Deck {
    func beginEditing() {
        guard let clip, ready else { return }
        stop()
        hover = nil
        priorPosition = (channel, head.frame)
        editor = AreaDraft(size: clip.size, boxes: areas.map(\.box))
        if channel == .take { head.frame = 0 }
        channel = .source
        output?.displayFrame()
    }

    func clearAreas() {
        guard let clip, editor != nil else { return }
        editor = AreaDraft(size: clip.size, boxes: [])
    }

    func autoAreas() {
        guard let clip, editor != nil else { return }
        editor = AreaDraft(size: clip.size, boxes: clip.suggestions.map(\.box))
        if clip.suggestions.isEmpty {
            editor?.message = "No distinct motion found. Draw an area around a moving detail."
        }
    }

    var editorDescription: String {
        guard let draft = editor, let box = draft.selectedBox, let i = draft.selected else { return "No area selected" }
        return "\(Keys.names[i])   x \(box.x)   y \(box.y)    \(box.width) × \(box.height) px"
    }

    func endEditing(apply: Bool) {
        guard clip != nil, let draft = editor else { return }
        if apply && draft.boxes != areas.map(\.box) {
            guard !draft.boxes.isEmpty else { return }
            var changes: [Movement] = []
            for i in draft.boxes.indices {
                guard draftMovements.indices.contains(i), let movement = draftMovements[i] else {
                    editor?.selected = i
                    editor?.message = "No motion in \(Keys.names[i]). Expand that area or remove it."
                    return
                }
                changes.append(movement)
            }
            history.replace(Arrangement(areas: changes))
            channel = .source
            head.frame = 0
        } else if let priorPosition {
            channel = priorPosition.0
            head.frame = priorPosition.1
        }
        priorPosition = nil
        editor = nil
        output?.displayFrame()
    }
}
