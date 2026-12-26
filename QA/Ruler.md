# How long does it take to build the timeline bars?

With 128 taps, Keysplice used to work out the same bars 252 times during one replay. Now it does that twice. The bars stay put while the playhead moves.

The table measures the cost of building the bars once. The [window test](#what-changed-during-playback) counts how often that happens.

## Run it locally

The script makes a temporary copy of the app sources and calls `Score.segments` directly in an optimized build. It opens Kinetic and plays the four keys in rotation over three seconds. It measures takes with 4, 32 and 128 taps. The clock starts after recording stops.

```sh
QA/measure-ruler.sh 06d0f2a
QA/measure-ruler.sh
CONSTRAINED=1 QA/measure-ruler.sh
CONSTRAINED=1 QA/measure-ruler.sh 06d0f2a
./script/test.sh
```

## One call to `Score.segments`

I ran one warm-up batch on an Apple M4, then timed seven batches of 1,024 calls each. The table shows median thread CPU time in nanoseconds per call. That includes reading the property, building the bars and reading a different bar each time for the checksum. Decoding, SwiftUI updates and drawing happen outside the timer.

| Hits | Before | After | Speedup | Checksum on both |
| ---: | ---: | ---: | ---: | ---: |
| 4 | 808 | 213 | 3.8× | 1,579,008 |
| 32 | 11,238 | 567 | 19.8× | 1,660,672 |
| 128 | 138,866 | 1,704 | 81.5× | 1,534,656 |

`CONSTRAINED=1` gives the probe background priority and blocks IP networking on the same Mac. The first baseline process stopped before it printed a time. I still don't know why. I added setup diagnostics and ran it again. The checksums matched. For 128 hits the cost went from 252,587 ns per call to 3,696 ns (68.3×).

## What changed during playback

Run `QA/Hunt/pair.sh e630809 HEAD score` to measure a full replay in the app with all five changes. The [window test guide](Hunt/README.md) explains the clocks. The numbers below are from the original test of the ruler change alone.

I also tried each build in a separate offline window test, in A, B, B, A order. The old build called the getter 207 times for 4 hits, 246 times for 32 hits and 252 times for 128 hits. The new one called it twice in each case. Every expected frame appeared.

At 128 hits I measured four playbacks per build. Median thread CPU time for preparing the bars fell from 55.996 ms to 0.009 ms. Across the whole process, CPU time fell from 1,285.38 to 1,128.08 ms. **Short takes were different.** With 4 hits, whole-process CPU time rose from 855.68 to 878.34 ms. The 81.5× in the table is for building the bars once.

## Did the bars change?

Four fresh launches produced identical PNGs at all 15 checkpoints. I checked dark mode, a 730 × 526 light window, undo and redo.

`TimingTests.testRulerBarsMatchNextHitRuleThroughoutRecording` checks every bar after every accepted tap up to the 128-hit limit. For each of the 8,256 results it looks up the next strictly later hit on that key. It covers an empty take, chords, duplicate presses, early retriggers, rests and a movement that lasts one frame.
