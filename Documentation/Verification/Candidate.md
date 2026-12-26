# Checking Keysplice 1.0.1

I built [the candidate](../Changes-1.0.1.md) from a clean public checkout of `564fe5b` on an Apple M4 Mac. The checked app is version 1.0.1, build 2. The disk image contained the same app I built. Both architectures passed a strict signature check. The signature is ad hoc and Apple hasn't notarized the app.

I opened the copy from the disk image on Apple silicon and under Rosetta. On both I switched between the demos, opened How to Play and used the Got It button. On Apple silicon I recorded D, S, A in File Copy, stepped back to a cue and pressed B twice. At frame 64, the checkmark changed to the original arrow and back. The counter stayed at 1,067 ms. Both launches quit normally. This check doesn't tell us whether Gatekeeper will admit a download on someone else's Mac.

## Window checks

The first full run with all six changes passed 48 unit tests, 535 checks in a window and 48 checks of the guide. The guide changed with the clip, including when I redrew the boxes. The window test drew 168 of 168 frames in the original, 109 of 109 in the take and 168 of 168 after ten demo switches. No display callback ran more than half a frame late. I measured draws in AppKit. I couldn't check the physical display.

## When a file stops arriving

Keysplice has no account or network service. I blocked IP traffic for each test process. Both the Apple silicon and Intel builds rejected 66 bad inputs or destinations apiece. I cut off reads halfway through a clip, fed the decoder more than it could store and slowed down reads. The slow reads still returned 158 frames with the same three cues. All six completed exports reopened at 116 frames each. Six cancelled writes left no partial movie.

These [tests](../../QA/Hunt/README.md) use temporary copies. The Intel run used Rosetta. The [remaining checks](../../NEEDS_HUMAN.md) need a person or another Mac.

## How long an export takes

I measured the time to assemble the take and the time to write a silent MP4 separately. The write includes assembling frames, encoding the movie and finishing the file. A fast frame doesn't guarantee a fast export.

I used the painter from `e630809` and the candidate painter with the same decoded input. I alternated which painter went first, reversed the order of the clips on the second run, then repeated the original order. The [paired timings](../../QA/Hunt/candidate-exports.csv) include all three runs. Each movie has 18 pairs for frame assembly and 12 pairs for export. Here are the median elapsed times in milliseconds.

| Movie | Assemble before → after | Write MP4 before → after | Faster writes |
| --- | ---: | ---: | ---: |
| File Copy (`Delivery`) | 53.2 → 57.8 | 303.2 → 331.3 | 6 of 12 |
| Kinetic | 260.2 → 244.2 | 680.3 → 417.4 | 6 of 12 |
| Long pauses (`holds`) | 238.1 → 9.9 | 1,669.6 → 1,793.5 | 5 of 12 |
| Continuous motion (`dense`) | 984.6 → 1,024.5 | 1,163.9 → 1,158.9 | 7 of 12 |

With long pauses, assembling the take got faster in all 18 pairs. Process CPU time for the export fell from 705 to 390 ms, but the median wait grew by 124 ms. On continuous motion the first four pairs took 18% longer to write. Across all twelve pairs the difference shrank to 5 ms in the other direction. Other work was running on this Mac. I wouldn't promise a shorter wait for the MP4 on any of these clips.

I checked the duration of all 96 files. Each was within half a frame of the expected length. The separate check of the pictures before encoding matched all 3,900 image buffers across the three runs.

### Repeat the comparison

Run these commands at the root of a full checkout with FFmpeg installed.

```sh
clips=$(QA/Hunt/fixtures.sh)
EXPORTS=1 QA/measure-takes.sh e630809 "$clips/holds.mp4" "$clips/dense.mp4"
```

The script prints the folder containing `compare`. Run that program twice more with `EXPORTS=1` under the same [offline profile](../../QA/no-internet.sb). Pass the four movie paths in reverse order on the second run and in the original order on the third. The two demos live in `Keysplice/Resources`. The [probe](../../QA/TakeProbe.swift) skips the warmup for assembly. In the CSV, `TAKE` counts CPU time on the calling thread and `EXPORT` counts it across the process. The elapsed columns measure the wait in both cases.
