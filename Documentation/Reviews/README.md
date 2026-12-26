# How the checks work

Each numbered folder is a separate launch of the locally built application. The images come from its own live window and drawing surfaces. A second launch uses macOS file services. The desktop and other applications are excluded from capture. Read the round-by-round critique and corrections in [the issue log](../../ISSUES.md).

| File | What it shows |
| --- | --- |
| Checks.txt | Assertions that actually passed, followed in the log by live resource measurements. The collected copy puts the measurements first. |
| Console.jpg | Launch, performance, source scrub, guides, replay, copy and undo |
| Editing.jpg | Area selection, drag, nudge, rejection, manual drawing and automatic detection |
| Documents.jpg | Guide, unsaved take, empty, loading, file copy, export and drop |
| Inputs.jpg | Still image in a movie, 4K, rotated, sparse, malformed, denied and large inputs |
| Pressure.jpg | Repeats, capacity, simulated wake, Reduce Motion and light appearance |
| Windows.jpg | Large, tall, wide, About, zoom, full screen and return |
| Motion.jpg | Images observed by the stage while actually drawing the original and take |
| Travel.jpg | Time in milliseconds on a small crop of D, including a second strike during release |
| PanelHost.jpg | The app under separate service-owned sheets and the resulting opened and exported states |

## Reproduce

With Xcode installed, use the checked-in project. The diagnostic scripts also use the GNU `timeout` executable. Run these from the repository root.

```sh
./script/test.sh
./script/build_and_run.sh --test-ui round-local
./QA/collect.sh round-local
```

The diagnostic launch opens a real window, briefly enters full screen and quits on completion. Give it a clear display for meaningful frame measurements. Look under `.work/Checks/round-local` for PNGs, a stdout log, stderr and a Review directory. Use a different suffix for another pass. The separate panel-confirmation exercise needs a human or a window-scoped UI driver. The self-contained run opens the sheets, tests cancellation and checks the actual writer with verified destinations. Normal Release builds omit diagnostic routing, assertions and fixtures.

## Boundaries of the measurements

* The diagnostic configuration uses the Release target, a separate bundle identifier and the KEYSPLICE_AUDIT compilation flag. Events target its own window. Standard menu shortcuts can be matched with an exact native receiver in a detached NSMenu so the active application is never the recipient.
* A named pasteboard supplied by a second process exercises the app's file-drop handler. Timing copies use that same isolated board. A new unreadable test inode exercises file denial without changing anyone's preferences.
* The diagnostic process launches under a temporary network restriction when sandbox-exec is installed. A local bind assertion verifies isolation. No system-wide network changes are made.
* Sleep and wake are NSWorkspace notifications posted inside the test process. Reduce Motion uses an app-only override merged with the actual system setting. These do not substitute for physically sleeping the Mac, using a second display or listening with VoiceOver.
* The motion count is the number of distinct frame indices observed by draw. It is possible to draw a frame without the display scanning it out. A late tick is a display-link interval longer than 1.5 frame durations. Image samples are saved after the timed playback. Key motion captures are a separate pass that includes rasterization cost.
* Idle is CPU time divided by elapsed wall time as a percentage of one core. Memory is task_vm_info physical footprint and resident size. AppKit, media, IOSurfaces, caches and diagnostic backing images all contribute. The paired swaps check for monotonic increases. Two weak tile references and a weak view reference check actual object release.
