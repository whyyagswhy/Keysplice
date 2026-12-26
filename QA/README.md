# Testing Keysplice on your Mac

Open Terminal in the project folder. You'll need Xcode. The window tests also need a logged-in Mac desktop and GNU coreutils' `timeout` command. You can run everything locally without an account or a remote runner.

```sh
./script/test.sh
./script/build_and_run.sh --test-ui round-local
./QA/collect.sh round-local
```

The first command builds the XCTest bundle and runs it with the selected Xcode's `xctest`. Stop there if you only want the unit tests.

The second command opens Keysplice and runs through the controls. It opens file dialogs and briefly enters full screen. Leave those windows alone until the app quits. It uses a Release build with `KEYSPLICE_AUDIT` enabled and its own bundle ID, `studio.keysplice.audit`.

The third command puts contact sheets and a text report in `.work/Checks/round-local/Review`. The captures, test clips, export and logs live one level up. Running the same test name again moves the old folder to `.work/prior`.

Start with `PASS` in the log, then look at the contact sheets, measurements, stderr and Console messages for that process. Watch the key as it comes back up. A passing click test won't catch a sticky-looking release. See the [review notes and fixes](../ISSUES.md).

## What the window tests cover

**Controls.** The tests find a control by its accessibility role and label, use it and check what changed. They also send events through the app and its menus. Holding a key, for example, should play its part once even if macOS sends repeated key presses.

**Clips and file dialogs.** A second process puts file URLs on a private pasteboard. The tests open ordinary clips and try corrupt media, an unreadable file, a sparse file over the size limit and multiple files at once. They cancel the standard dialogs, write to a fresh path, reopen the export and check that a second export can't overwrite it.

macOS runs the Open and Save buttons in a separate service. To check those buttons, use a name that starts with `panels-` instead of `round-local`. That run makes a private folder with `Transfer.mp4` in it and accepts files only there. Check the name and destination before confirming Save, then check the movie and `verified.txt`.

**Offline use.** On a Mac with `sandbox-exec`, the test process checks that binding a local TCP socket fails with `EPERM`. Look for that check in the log. The restriction applies only to the test process and its children.

**System behavior.** The tests send sleep and wake notifications inside the app and use a local setting to try the Reduce Motion layout and animation paths. See [what still needs a person](../NEEDS_HUMAN.md).

Keysplice captures its own views without screen recording permission. Some title bar materials and effects come from macOS and don't appear in those captures. The [window screenshots](../Documentation/Evidence) show the difference.

## Run just one part

For the full unattended run, stick with `round-local`. The runner looks for keywords anywhere in the name. A name containing `-alert` or `-dialogs` makes it wait for someone to click OK, even if it starts with `round-local`.

For a shorter test, replace `round-local` in the second command with one of these names. Only use the contact sheet command after a full run.

| Run | What to look at |
| --- | --- |
| `round-compare` | Switching between the original and a take |
| `round-help` | The tip and assigned keys in How to Play for both demos, a small window, a recorded take, redrawn areas, a single movement, a still and an empty window |
| `round-focus` | Keyboard focus |
| `round-editor` | Drawing and moving areas |
| `round-input` | File drops, unusual formats and unreadable clips |
| `round-direct` | Opening a movie from outside the app |
| `round-tricky` | Crowded labels and key releases with Command or Control held down |
| `round-stress` | Rapid input and interruptions |
| `round-sizing` | Controls at different window widths |
| `round-sizing-active` | Bring Keysplice to the front and click Discard Take |
| `bench-local` | Measure playback and memory without the walkthrough |

The full run uses `AXPress` on Discard Take. The app still ignores a first click on that button when its window is in the background.

## Read a performance sample

Start with the [running rankings](../10WH.md). To compare memory, playback or editing across builds, use the [window tests](Hunt/README.md). The [frame test](SourceDeltaProbe.md) also checks the pixels on every seek against a fresh decode.

A frame counts when it reaches AppKit's draw method. The test records the time between callbacks and between draws. A tick counts as late if it takes more than 1.5 frame periods. These numbers can't tell you which frames the display physically showed.

Idle CPU is the process's CPU time divided by elapsed time, as a percentage of one core. The report lists physical footprint and resident memory separately. Captures, framework caches and encoders all contribute. The repeated swap test measures growth after the first pair of clips and checks that the stage and clip data go away when you close the clip.

## Check a CoreMedia message

On this Mac, cancelling a movie export sometimes produced a CoreMedia message. [WriterProbe.swift](WriterProbe.swift) reproduces it without linking Keysplice. It encodes a blank buffer, cancels ten writes at different points, then finishes a 600-frame movie for comparison.

Run these commands in the project folder. Filter Console by the process ID the program prints and compare the messages with the [sample log](../Documentation/Reviews/round-4/WriterProbe.txt).

```sh
source script/env.sh
timeout 60s xcrun swiftc -swift-version 6 -parse-as-library QA/WriterProbe.swift -o .work/writerProbe
timeout 60s .work/writerProbe
```

## Check the example export independently

With Python 3, NumPy, FFmpeg and ffprobe installed, run `timeout 90s python3 -B QA/check_example.py` from the project folder. The script reads the original File Copy movie, the exported take and its timing sheet. For each output frame, it compares RGB samples inside every area with the expected source frame and checks that the background stays still. This check doesn't use Keysplice's decoder or compositor.
