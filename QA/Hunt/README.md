# Window and failure tests

These tests answer two questions. How long do you wait for a change in a real window? What happens to the take if a read or write stops halfway through?

Use a logged-in Mac with Xcode, Git, Python 3, GNU `timeout` and macOS `sandbox-exec`. To generate the test movies you'll also need FFmpeg with libx264. Start at the root of a full clone. The scripts compile and run Swift from the revisions you choose, so use only commits you trust. They install nothing and keep the inputs and output on your Mac. Each run gets a new folder in `.work`.

The window test reads two commits with `git archive`, builds an optimized app from each and runs four new processes in A, B, B, A order. Only those processes have IP access blocked. You'll see the windows briefly as the test drives Keysplice's controller. Each command can keep the main thread busy. Let one run finish before you start the next.

```sh
clips=$(QA/Hunt/fixtures.sh)
QA/Hunt/pair.sh e630809 HEAD edit "$clips/sparse-square.mp4" Keysplice/Resources/Delivery.mp4
QA/Hunt/pair.sh e630809 HEAD paint
QA/Hunt/pair.sh e630809 HEAD source "$clips/holds.mp4"
QA/Hunt/pair.sh e630809 HEAD score
QA/Hunt/pair.sh 2c13be4 e4972f0 lifetime Keysplice/Resources/{Kinetic,Delivery}.mp4 "$clips"/{holds,dense}.mp4
QA/Hunt/resilience.sh HEAD "$clips"
```

The first command makes a sparse 480-frame square movie, a 16:9 movie with long pauses, a 4K version of the demo, a dense pattern and a high-entropy clip. Use that same folder for both revisions so they read identical input. If the new build has the motion index, the second command checks its sums too.

### Rebuild the original experiment

The commands above compare the app with the edited copy on `e630809` against your current commit. To reproduce the earlier run, use the commands below. `combined.sh` needs Git 2.38 or later and all five measured commits. It works from fixed commit IDs without switching or moving branches, fetching or pushing.

The script creates unreferenced local commits. Their IDs vary with time, so it compares the source and test trees with the ones in the combined release build. It prints the final ID only if both match.

```sh
combined=$(QA/Hunt/combined.sh)
QA/Hunt/pair.sh 06d0f2a "$combined" take Keysplice/Resources/Kinetic.mp4 Keysplice/Resources/Delivery.mp4 "$clips/holds.mp4"
QA/Hunt/pair.sh 06d0f2a "$combined" snapshots
QA/Hunt/resilience.sh "$combined" "$clips"
```

## What the timers mean

| Run | Work measured |
| --- | --- |
| `edit` | Move a box 150 times per trial, with three trials per box type and process. Check the selected box after the editor updates its movement. |
| `paint` | Send the stage 96 requests per mode per process. Repeat a seek, step a frame, jump or compare at the same time. |
| `source` | Play the original, check every 18 ms for idle and wait another 100 ms. Record process CPU, elapsed time, display callbacks and distinct frames drawn. |
| `take` | Play a take with the keys in reverse order, 26 frames apart. Include the same waits as `source`. |
| `score` | Play Kinetic with 4, 32 and 128 taps, then reverse the order. Count bar rebuilds and time them separately from the whole replay. |
| `load` | Poll every 2 ms from Open until the clip and stage are ready. Kinetic is already loaded. Avoid two clips with the same name in a row. |
| `idle` | Measure CPU as a fraction of a core before, during and after playback. |
| `swaps` | Switch between the demos five times in each direction, then close the clip. |
| `lifetime` | Play all the supplied movies and close the last one. Repeat three times. Check the stage and its last tile after 360 ms and 2.5 seconds. |
| `snapshots` | Save the window in light and dark modes at fixed points. Inspect any mismatched PNGs. Even a difference in metadata fails this check. |

For `edit` and `paint`, first take the **mean main-thread CPU time per call** in each trial. The summary gives the median of those means in microseconds. Each run also records median and 95th percentile elapsed time. The timer excludes event delivery and the redraw that follows. SwiftUI can do more work on other threads.

The checksum tells you whether the controller ended up in the same state. Use the tests on each PR branch to compare every pixel or trace value. Use `source` for the whole playback, including the time it takes to watch the movie. AppKit may combine draws.

In a `lifetime` log, `view true tile true` means both weak references have cleared. The test fails if either object survives for 2.5 seconds or if the deck still holds a clip or an output. `HEAP` reports the bytes still in use across malloc zones. The process footprint also includes memory that macOS and the allocator may keep after those objects go away. For eight cycles per process, set `KS_LONG_LIFETIME=1` before the command.

Set `BACKGROUND=1` to run only the programs under test at background priority with niceness 12. On an Apple silicon Mac that already has Rosetta, `HUNT_ARCH=x86_64` runs an Intel build under translation. Use elapsed time for that comparison. The summary leaves out Intel CPU readings because the translated thread clock disagreed with elapsed time. Neither option tells you how an older Mac will perform.

## Slow reads and interrupted files

`resilience.sh` builds Core and Media from the revision you choose. The child process first tries to bind a loopback socket. That has to fail before the tests proceed.

It tries remote URLs and missing, truncated, overlong and oversized files. It times three exports and reopens them, then cancels three more writes and looks for leftover files. During import it cancels a decode, cuts short fresh copies of a test movie while reading and checks the decoded data limit. The original movie stays intact.

On alternate trials it delays synchronous callbacks by 15 ms to make the reader wait. This leaves the Mac's network and power settings alone.

## How to read the samples

The [current window results](integrated.csv) compare `e630809` (A) with all five changes together at `e5bdb3b` (B). Each row records one trial across four separate launches, in order. Use both A columns and all trials for one task and measurement to get the median before. Use both B columns for the median after. For example, each launch played the 128-hit take twice. The two `score,hits-128.replay-cpu-ms` rows give four values per build. Timing columns ending in `-us` use microseconds. Those ending in `-ms` use milliseconds.

To verify the [ranked PRs](../../10WH.md) against the [first five changes](samples.csv) and the [partial-frame test](deltas.csv), run `python3 -B QA/Hunt/rank.py`. It pairs the samples, recalculates the ratios at full precision, checks the rounding in the table and reads the risk ratings. It doesn't write any files. The [frame test instructions](../SourceDeltaProbe.md) explain how to repeat the 140 pairs in `deltas.csv`.

In the original `samples.csv`, A is the original and B is the revision. In the window experiments each row holds one measurement for one process. The numbered columns are trials inside that process. A blank means there were fewer than three trials. Take the median of the filled values for one experiment, operation, unit and revision. For edits and commands a trial is already the mean of 150 edits or 96 commands.

During playback `drawn` counts distinct frames that reached AppKit and `ticks` counts display callbacks. The `revision` column names the code I tested. A branch can have newer documentation. Both the scratch build and the Git merge simulation use the source from my local combined worktree at `412a6e0`. The simulation checked both tree IDs. Use `combined.sh` to get the same source.

| Experiment | Work | Process order |
| --- | --- | --- |
| edit-archive | Move or grow an area, native builds from Git archives | A B B A |
| edit-intel | Same archives compiled for Intel under Rosetta | A B B A |
| live-move | Native editor, longer movie list | A B B A |
| live-play | Original and take commands, one 96-command trial each | A B B A |
| live-view | Original playback of four clips | A B B A |
| view-recording | Original playback of the screen recording alone | B A A B B A |
| live-score | Play Kinetic takes of 4, 32, 128, 128, 32 and 4 hits | A B B A |
| live-holds | Open seven clips per launch | A B B A B A A B |
| combined-replay | Four retimed takes with all changes | A B B A B A A B B A A B |
| combined-source | Original playback with all five measured commits | A B B A |
| combined-edit | Edit benchmark on the same executable pair as combined-source | A B B A |
| source-first-median, source-median | Earlier and default fixture runs of the original painter probe | Each value is the median of four timings per side in A B B A A B B A order |
| take-assembly, movie-export | Uncompressed take frames and finished MP4 writes | Six and four pairs respectively, alternating order |
| profile-writer | Independent instrumentation of the hold export | Three writes per build |
| ruler-getter | CPU nanoseconds per bar construction | Seven batches of 1,024 calls per build |
| decoder | Uninstrumented import | Six pairs, alternating order |
| sample-processing | Motion and tile stages in the decoder | Four pairs, alternating order |

For the last six rows a numbered run means one measurement or batch. Only `Amed` and `Bmed` combine runs. The playback test prints medians, so the individual calls that went into them aren't available. Everything else is an original sample. The stage p50 covers one frame. The whole import includes many more steps. Scheduling affects both, and to tell how two changes work together you'll need to time the whole job again.

In the score test I cycled through four keys over three seconds. I waited 160 ms before playback and 95 ms after it. In temporary copies of both builds, `pair.sh` puts a thread timer at the start of `Score.segments` and records it just before returning. The table counts calls and adds up those times. Process CPU covers playback, drawing, instrumentation and waits. The [ruler test](../Ruler.md) times a single construction of the bars in a separate loop.

For Recording I used 330 frames of Keysplice's own window at 1152 × 758. The capture stayed local. I used no personal recordings. Pass a local path to the driver to try another clip. Use the generated movies above for the main sparse and long-hold comparisons.

## Repeating the new painter tests

The [window runs](partial-windows.csv) compare `2c13be4` with `e4972f0`. They use the same columns as `integrated.csv`. I reused two optimized builds and launched a fresh process for each run. To try the same tasks with fresh builds, generate the clips once and run these commands from the project folder.

```sh
clips=$(QA/Hunt/fixtures.sh)
demos=(Keysplice/Resources/{Kinetic,Delivery}.mp4)
QA/Hunt/pair.sh 2c13be4 e4972f0 paint "${demos[@]}" "$clips"/{sparse-square,holds,dense,ui4k}.mp4
QA/Hunt/pair.sh 2c13be4 e4972f0 snapshots
QA/Hunt/pair.sh 2c13be4 e4972f0 source "${demos[@]}" "$clips"/{holds,dense}.mp4
QA/Hunt/pair.sh 2c13be4 e4972f0 take "${demos[@]}" "$clips/holds.mp4"
QA/Hunt/pair.sh 2c13be4 e4972f0 lifetime "${demos[@]}" "$clips"/{holds,dense}.mp4
```

The runs above used A, B, B, A order. I repeated `take` and `source` three times with just the two demos. The rows ending in `-1` and `-3` used B, A, A, B order. The rows ending in `-2` used A, B, B, A. To reverse the order in the commands, swap the two commits and switch the labels when you read the results. Use all eight values per build to get the demo medians.

For the [separate take timings](take-direct.csv), run `QA/measure-takes.sh 2c13be4 "$clips/holds.mp4" "$clips/dense.mp4"` from the new painter branch. It adds the two bundled demos. Each pair times the full take on the calling thread and measures elapsed time. The [take test](../TakeProbe.md) excludes the first pass and compares every pixel outside the timer.

The [longer memory run](lifetime.csv) uses the same movies in the same order as `lifetime` above. Run the command with `KS_LONG_LIFETIME=1`. The CSV gives one row per check. A1 and A2 are the combined build, B1 and B2 add partial redraws. The `view-released` and `tile-released` columns come from the two weak references. For the reported medians keep the rows with a delay of 2,500 ms.
