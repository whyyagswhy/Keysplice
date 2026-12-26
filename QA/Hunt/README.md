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

Each CSV row groups one operation in one process. A denotes the release, B the candidate. Numbered trials on the same row ran within that process. Empty columns mean there were fewer than three trials. Take the median across populated trials for a given experiment, operation, unit and revision. In rows measured in microseconds, a trial is the mean over 150 edits or 96 commands. Milliseconds cover the operation once. `drawn` counts distinct frame indices observed by the stage, while `calls` counts preparations of the timeline bars.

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

In the score run, strikes cycle through the four keys over three seconds. Each playback starts after 160 ms of settling and ends with a 95 ms wait. Both snapshots were instrumented in temporary source copies with a thread clock immediately inside the `Score.segments` getter and a deferred record before returning. The table counts calls and sums these intervals. Process CPU includes the playback, drawing, instrumentation and waits. The probe in the ruler PR measures just one construction of the bars in a separate loop.

The Recording input was a 330-frame, 1152 × 758 excerpt of our own Keysplice window. The test did not use personal recordings. The actual capture is local. To test another clip, pass its path to the driver. For the main sparse and hold comparisons use the generated inputs above.
