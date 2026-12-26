# Ruler segment cost

The optimized probe builds a temporary copy of the app sources and calls the production `Score.segments` getter directly. It decodes the bundled Kinetic movie, then records 4, 32 and 128 strikes across three seconds with the four keys in rotation. Timing starts after recording stops.

```sh
QA/measure-ruler.sh 06d0f2a
QA/measure-ruler.sh
CONSTRAINED=1 QA/measure-ruler.sh
CONSTRAINED=1 QA/measure-ruler.sh 06d0f2a
./script/test.sh
```

On an Apple M4, these are median thread CPU nanoseconds per call over seven batches of 1,024 calls after one warm-up batch. The probe rotates through the bars when calculating the checksum. The timing includes getter access, bar construction and the checksum read. It excludes clip decoding, SwiftUI updates and drawing.

| Hits | Before | After | Speedup | Checksum on both |
| ---: | ---: | ---: | ---: | ---: |
| 4 | 808 | 213 | 3.8× | 1,579,008 |
| 32 | 11,238 | 567 | 19.8× | 1,660,672 |
| 128 | 138,866 | 1,704 | 81.5× | 1,534,656 |

`CONSTRAINED=1` runs the probe at background priority with IP networking denied on the same Mac. The first constrained baseline process trapped without printing timings. After adding setup diagnostics, the rerun completed with matching checksums. At 128 hits the baseline took 252,587 ns per call and the revision took 3,696 ns (68.3×). The cause of the first failure remains unknown.

An independent offline window test compared the baseline and revised builds in A, B, B, A order. The 4, 32 and 128-hit takes called the getter 207, 246 and 252 times before, and twice each after. All expected frames appeared.

For 128 hits, the four playbacks per build had median thread CPU times of 55.996 ms before and 0.009 ms after for preparing bars. Whole-process CPU fell from 1,285.38 to 1,128.08 ms. For 4 hits, whole-process CPU increased from 855.68 to 878.34 ms. The speedups in the table apply only to this getter.

Four fresh launches produced identical PNGs at all 15 checkpoints, including dark mode, the 730 × 526 light window, undo and redo.

`TimingTests.testRulerBarsMatchNextHitRuleThroughoutRecording` checks every bar after every accepted strike up to the 128-hit limit. It compares all 8,256 results against a search for the next strictly later hit in that area. Cases include an empty take, simultaneous keys, duplicate presses, early retriggers, rests and a single-frame movement.
