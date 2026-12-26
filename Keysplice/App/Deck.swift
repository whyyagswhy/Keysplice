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
    private(set) var loading = false
    private(set) var progress = 0.0
    private(set) var liveTake = Take()
    private(set) var pressed: Set<Int> = []
    var problem: String?
    var hover: Int?
    var showGuides = true
    let head = Playhead()

    @ObservationIgnored weak var output: StageOutput?
    @ObservationIgnored private var held = Set<Int>()
    @ObservationIgnored private var flashes: [Int: Task<Void, Never>] = [:]
    @ObservationIgnored private var started = 0.0
    @ObservationIgnored private var loadNumber: Int = 0
    @ObservationIgnored private var loadTask: Task<Void, Never>?
    @ObservationIgnored private var deadline: Task<Void, Never>?
    @ObservationIgnored private var sleeper: Task<Void, Never>?

    var rate: Int { clip?.rate ?? 60 }
    var areas: [Movement] { history.value.areas }
    var take: Take { activity == .live ? liveTake : history.value.take }
    var state: Arrangement { Arrangement(areas: areas, take: take) }
    var ready: Bool { clip != nil && !loading && problem == nil }
    var hasTake: Bool { !take.isEmpty }
    var total: Int {
        channel == .source ? clip?.frames.count ?? 0 : take.end(areas, rate: rate)
    }

    func openDemo(_ name: String = "Kinetic") {
        guard let url = Bundle.main.url(forResource: name, withExtension: "mp4") else {
            problem = ClipError.missingExample.localizedDescription
            return
        }
        open(url)
    }

    func open(_ url: URL) {
        stop()
        cancelOpen()
        problem = nil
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
            } catch is CancellationError {
                return
            } catch {
                let description = (error as? ClipError ?? .unreadable).localizedDescription
                await self?.fail(description, number: number)
            }
        }
        loadTask = worker
        deadline = Task { [weak self] in
            do { try await Task.sleep(for: .seconds(32)) } catch { return }
            self?.fail(ClipError.timeout.localizedDescription, number: number)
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
        history = History(areas: movie.suggestions)
        channel = .source
        head.frame = 0
        output?.displayFrame()
    }

    private func fail(_ message: String, number: Int) {
        guard loadNumber == number else { return }
        cancelOpen()
        problem = message
    }

    func closeClip() {
        cancelOpen()
        stop()
        clip = nil
        history = History(areas: [])
        problem = nil
        channel = .source
        head.frame = 0
        output?.displayFrame()
    }

    func strike(_ key: Int, at time: Double = ProcessInfo.processInfo.systemUptime, fromKeyboard: Bool = false) {
        guard ready, areas.indices.contains(key) else { return }
        if activity == .live { advance(time) }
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
        let toggling = activity == .original && requested == .source || activity == .replay && requested == .take
        stop()
        if toggling || (requested == .take && !hasTake) { return }
        channel = requested
        activity = requested == .source ? .original : .replay
        head.frame = 0
        started = ProcessInfo.processInfo.systemUptime
        output?.displayFrame()
        output?.playbackChanged()
    }

    func space() {
        if activity != .idle { stop() } else { play(hasTake ? .take : .source) }
    }

    func stop(discard: Bool = false) {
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

    func advance(_ now: Double) {
        guard activity != .idle else { return }
        let elapsed = max(0, now - started)
        let frame = Int(elapsed * Double(rate))
        if activity == .live {
            if frame >= total + rate || elapsed >= Double(Take.timeLimit) {
                head.frame = max(0, total - 1)
                stop()
                return
            }
        } else if frame >= total {
            head.frame = max(0, total - 1)
            stop()
            return
        }
        let next = min(max(0, total - 1), frame)
        if next != head.frame {
            head.frame = next
            output?.displayFrame()
        }
    }

    func seek(_ frame: Int) {
        guard ready else { return }
        if activity != .idle { stop() }
        head.frame = min(max(0, frame), max(0, total - 1))
        output?.displayFrame()
    }

    func reset() {
        stop()
        history.replace(Arrangement(areas: areas))
        channel = .source
        seek(0)
    }

    func undo() {
        if activity == .live { stop(discard: true); return }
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
