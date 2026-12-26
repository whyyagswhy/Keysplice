
private extension Score {
    @inline(never) func sample(at index: Int, count: Int) -> Int {
        let bars = segments
        precondition(bars.count == count)
        let (key, start, end) = bars[index % bars.count]
        return key + start + end
    }
}

/// Compile with QA/measure-ruler.sh. Measures segment construction only, excluding drawing and loading.
@main @MainActor
private enum RulerProbe {
    static func main() async throws {
        let deck = Deck()
        deck.open(URL(fileURLWithPath: "Keysplice/Resources/Kinetic.mp4"))
        while deck.loading { try await Task.sleep(for: .milliseconds(10)) }
        guard deck.ready, deck.areas.count == 4 else {
            print("Kinetic setup failed", deck.problem ?? "Found \(deck.areas.count) areas")
            exit(1)
        }
        let score = Score(deck: deck, palette: Finish(.light))
        for count in [4, 32, Take.maxCount] {
            deck.reset()
            let start = ProcessInfo.processInfo.systemUptime
            for i in 0..<count { deck.strike(i % 4, at: start + Double(i) * 3 / Double(count)) }
            deck.stop()
            guard deck.take.hits.count == count else {
                print("Expected", count, "hits, recorded", deck.take.hits.count)
                exit(1)
            }
            var checksum = 0
            var timings = [Double]()
            let calls = 1_024
            for pass in 0...7 {
                let t = clock_gettime_nsec_np(CLOCK_THREAD_CPUTIME_ID)
                for i in 0..<calls { checksum += score.sample(at: i, count: count) }
                let dt = clock_gettime_nsec_np(CLOCK_THREAD_CPUTIME_ID) - t
                if pass > 0 { timings.append(Double(dt) / Double(calls)) }
            }
            let median = timings.sorted()[timings.count / 2]
            print("hits", count, "ns/call", timings.map { Int($0) }, "median", Int(median), "checksum", checksum)
        }
    }
}
