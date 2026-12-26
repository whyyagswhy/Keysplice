# Window and failure tests

Use this reporting branch from the repository root. Run only trusted Git revisions. The harness compiles and executes the Swift in each revision with the same driver, without installing it. Inputs stay local. Output goes to fresh folders under `.work`. Use a logged-in Mac with Xcode, Git, Python 3, GNU `timeout` and the local macOS `sandbox-exec`. Generating test clips requires FFmpeg with libx264. No hosted runner.

The window test reads two commits with `git archive`, builds optimized app bundles and runs fresh processes in A B B A order with IP networking denied just for those processes. It drives Keysplice's controller directly. Expect the windows to appear briefly. The repeated test commands can occupy the main thread. Let one run complete before starting the next.

```sh
clips=$(QA/Hunt/fixtures.sh)
QA/Hunt/pair.sh 06d0f2a origin/10wh/motion edit "$clips/sparse-square.mp4" Keysplice/Resources/Delivery.mp4
QA/Hunt/pair.sh 06d0f2a origin/10wh/playback paint
QA/Hunt/pair.sh 06d0f2a origin/10wh/playback source "$clips/holds.mp4"
QA/Hunt/resilience.sh 06d0f2a "$clips"
```

The first command renders a sparse 480-frame square clip, a slowly changing 16:9 clip, an upscaled 4K demo, a dense pattern and high-entropy input. Supply the same folder when comparing revisions. The second also verifies motion sums if the candidate has the new index.

### Check all five together

From `10wh/results` in a full clone with the five PR tips present, the following also runs locally. `combined.sh` uses Git 2.38 or later to compute merge trees from the fixed commit IDs without checking out or moving any branches. It creates unreferenced local commit objects. Their IDs vary with time. It returns the final ID only if the source and test trees exactly match the combined release build. No fetch or push occurs.

```sh
combined=$(QA/Hunt/combined.sh)
QA/Hunt/pair.sh 06d0f2a "$combined" take Keysplice/Resources/Kinetic.mp4 Keysplice/Resources/Delivery.mp4 "$clips/holds.mp4"
QA/Hunt/pair.sh 06d0f2a "$combined" snapshots
QA/Hunt/resilience.sh "$combined" "$clips"
```

## What the timers mean

| Run | Work measured |
| --- | --- |
| `edit` | Three trials of 150 proposals per area type and process. Each position changes. The actual editor recomputes its movements. The test checks the selected rectangle and samples the result. |
| `paint` | 96 requests per mode per process, covering repeats while seeking, adjacent-frame steps, jumps and same-position comparisons. Uses the actual stage. |
| `source` | Entire original playback until idle plus 100 ms, sampled by an 18 ms wait. Reports process CPU, wall time, display callbacks and distinct indices seen in AppKit draws. |
| `take` | Replay a retimed performance, with keys in reverse order at 26-frame intervals. Times include the same waits as `source`. |
| `load` | Open until the requested clip is ready with a stage, polling every 2 ms. Choose inputs with different consecutive names. Kinetic already starts loaded. |
| `idle` | Idle, playback and idle CPU as a fraction of one core. |
| `swaps` | Five alternating pairs of bundled clips, then close. |
| `snapshots` | Save the window's own content in dark and light modes at fixed checkpoints. Fails on any PNG byte difference, including metadata. Inspect nonidentical files separately. |

For `edit` and `paint`, the summary takes the median of per-trial **mean main-thread CPU per call**, in microseconds. Each run also records the median and p95 elapsed time. These loops exclude event delivery and subsequent redraws. The checksum compares controller state. Use the individual branch probes for full pixel or energy trace comparisons. SwiftUI rendering costs can show up outside the calling thread. For whole-playback comparisons use `source`, including its playback interval. AppKit may coalesce draws.

`BACKGROUND=1` launches only the measured programs at background priority with niceness 12. It is a scheduling test. `HUNT_ARCH=x86_64` selects a translated Intel build on an Apple silicon machine that already has Rosetta. Both differ from using an older physical Mac. Compare the Intel build with elapsed time. The summary suppresses CPU counters for that architecture because the measured thread clock disagreed with elapsed time under translation.

## Input loss and backpressure

`resilience.sh` compiles only Core and Media from a selected revision. Its child checks the IP sandbox with a denied loopback bind before any tests. It rejects remote URLs and missing, truncated, overlong and oversized inputs, then times three exports and their reimports. It cancels three other writes and verifies that no temporary output remains. It cancels active decodes, truncates fresh copies of a generated pattern during reading and checks the decoded data limit. Finally, it delays synchronous callbacks by 15 ms in alternating trials. This injects local backpressure without changing system network or power settings. The test never truncates the supplied source.

## How to read the samples

Run `python3 -B QA/Hunt/rank.py` to check [the measurements](samples.csv) against the [ranked PRs](../../10WH.md). It checks paired samples, redoes the arithmetic at full precision, verifies the rounded table and reads the human risk assessments. This only reads files.

A denotes the original, B the revision. For window experiments each row is one metric per process. Numbered trials in columns ran within that process. Empty columns mean there were fewer than three trials. Take the median across populated values for an experiment, operation, unit and revision. For edits and commands, a trial is the mean over 150 edits or 96 commands. For playback `drawn` counts distinct frame indices observed in AppKit and `ticks` counts display callbacks. The column `revision` names the tested code, which can predate documentation on the same branch. The combined worktree was local at `412a6e0`. Both the scratch build and the later Git merge simulation are identified by that source revision. The merge simulation checked both tree IDs. Recreate the same source with `combined.sh`.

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
| combined-source | Original playback with all five PR tips | A B B A |
| combined-edit | Edit benchmark on the same executable pair as combined-source | A B B A |
| source-first-median, source-median | Earlier and default fixture runs of the original painter probe | Each value is the median of four timings per side in A B B A A B B A order |
| take-assembly, movie-export | Uncompressed take frames and finished MP4 writes | Six and four pairs respectively, alternating order |
| profile-writer | Independent instrumentation of the hold export | Three writes per build |
| ruler-getter | CPU nanoseconds per bar construction | Seven batches of 1,024 calls per build |
| decoder | Uninstrumented import | Six pairs, alternating order |
| sample-processing | Motion and tile stages in the decoder | Four pairs, alternating order |

For the last six table rows a numbered run is one measurement or batch. `Amed` and `Bmed` are the only aggregate records. The playback probe prints medians, so individual calls within those medians are unavailable. All other values are the original reported samples. The stage p50 is a per-frame statistic, separate from the total for a whole import. Times vary with scheduling. A trial checks a specific operation, and two optimizations in a row need a separate end-to-end comparison.

In the score run, strikes cycle through the four keys over three seconds. Each playback starts after 160 ms of settling and ends with a 95 ms wait. Both snapshots were instrumented in temporary source copies with a thread clock immediately inside the `Score.segments` getter and a deferred record before returning. The table counts calls and sums these intervals. Process CPU includes the playback, drawing, instrumentation and waits. The probe in the ruler PR measures just one construction of the bars in a separate loop.

The Recording input was a 330-frame, 1152 × 758 excerpt of our own Keysplice window. The test did not use personal recordings. The actual capture is local. To test another clip, pass its path to the driver. For the main sparse and hold comparisons use the generated inputs above.
