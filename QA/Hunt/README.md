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
| `load` | Open until the requested clip is ready with a stage, polling every 2 ms. Choose inputs with different consecutive names. Kinetic already starts loaded. |
| `idle` | Idle, playback and idle CPU as a fraction of one core. |
| `swaps` | Five alternating pairs of bundled clips, then close. |
| `snapshots` | Save the window's own content in dark and light modes at fixed checkpoints. Fails on any PNG byte difference, including metadata. Inspect nonidentical files separately. |

For `edit` and `paint`, the summary takes the median of per-trial **mean main-thread CPU per call**, in microseconds. Each run also records the median and p95 elapsed time. These loops exclude event delivery and subsequent redraws. The checksum compares controller state. Use the individual branch probes for full pixel or energy trace comparisons. SwiftUI rendering costs can show up outside the calling thread. For whole-playback comparisons use `source`, including its playback interval. AppKit may coalesce draws.

`BACKGROUND=1` launches only the measured programs at background priority with niceness 12. It is a scheduling test. `HUNT_ARCH=x86_64` selects a translated Intel build on an Apple silicon machine that already has Rosetta. Both differ from using an older physical Mac. Compare the Intel build with elapsed time. The summary suppresses CPU counters for that architecture because the measured thread clock disagreed with elapsed time under translation.

## Input loss and backpressure

`resilience.sh` compiles only Core and Media from a selected revision. Its child checks the IP sandbox with a denied loopback bind before any tests. It rejects remote URLs and missing, truncated, overlong and oversized inputs, then times three exports and their reimports. It cancels three other writes and verifies that no temporary output remains. It cancels active decodes, truncates fresh copies of a generated pattern during reading and checks the decoded data limit. Finally, it delays synchronous callbacks by 15 ms in alternating trials. This injects local backpressure without changing system network or power settings. The test never truncates the supplied source.
