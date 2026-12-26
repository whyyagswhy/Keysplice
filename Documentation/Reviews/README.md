# Reading the window tests

Each numbered folder comes from a separate launch of Keysplice. Start with [round 6](round-6) to see how the app looked before release. For a specific bug, the [issue log](../../ISSUES.md) explains what changed between runs.

Keysplice captured its own window and drawing surfaces. A second launch tested the file dialogs that macOS manages. The captures leave out the desktop and other apps.

| File | What to look for |
| --- | --- |
| Checks.txt | Measurements first, then the checks that passed |
| Console.jpg | First launch, playing and scrubbing a clip, hiding the letters, replay, copy and undo |
| Editing.jpg | Selecting, moving and drawing boxes, invalid edits and automatic detection |
| Documents.jpg | Help, an unsaved take, an empty window, loading, File Copy, export and a file drop |
| Inputs.jpg | Still, 4K, rotated and sparse movies, bad files, denied access and size limits |
| Pressure.jpg | Repeated taps, the tap limit, simulated wake, Reduce Motion and light mode |
| Windows.jpg | Large, tall and wide windows, About, zoom, full screen and the return to a window |
| Motion.jpg | Frames the app drew while playing the original and the take |
| Travel.jpg | A close-up of D at different times in milliseconds. Watch what happens when you tap again as the key rises. |
| PanelHost.jpg | The app behind the Open and Save dialogs and the results of confirming each one |

## Repeat a run

You'll need Xcode and GNU `timeout`. Run these commands in the project folder.

```sh
./script/test.sh
./script/build_and_run.sh --test-ui round-local
./QA/collect.sh round-local
```

The test opens a window, briefly enters full screen and quits when it finishes. Keep the window visible for the frame measurements. You'll find the PNGs, stdout, stderr and a `Review` folder in `.work/Checks/round-local`. Change the suffix to keep two runs side by side.

The usual run opens and cancels the file dialogs and tests the movie writer in a temporary folder. To confirm the buttons in the macOS service, you'll need a person or a driver that targets just that window. The [test guide](../../QA/README.md) covers that separate run.

## What the numbers mean

A frame counts when AppKit calls `draw` for that frame number. A monitor can still miss a frame the app drew. A late tick means more than 1.5 frame periods passed between display callbacks. The test saves the movie samples after playback so writing images doesn't affect the timer. It captures the keys in a separate pass that includes the time it takes to draw them.

Idle CPU measures how much of one core the app used. The test divides CPU time by elapsed time. The memory report uses `task_vm_info` for physical footprint and resident size. It includes AppKit, media buffers, IOSurfaces, caches and the test images. Swapping clips in pairs makes steady growth easier to spot. Weak references to the view and two tiles tell us whether those objects were released.

## What stays local

The test uses a Release build with a separate bundle ID and the `KEYSPLICE_AUDIT` flag. The ordinary app leaves out the test code and fixtures. Events go to the test window. For standard shortcuts, a detached `NSMenu` can direct a command to a specific receiver without sending it to the frontmost app.

A second process offers files on a private pasteboard. Copy Timing uses the same board. A new file with no read permission lets the app test a denial without changing anyone's preferences.

Where `sandbox-exec` is available, a temporary rule blocks networking for just the test process and its children. The test checks that it can't bind a local socket.

The test sends `NSWorkspace` sleep and wake notifications inside the app. It combines a local Reduce Motion override with the system setting. [Sleeping the Mac, moving between displays and listening with VoiceOver](../../NEEDS_HUMAN.md) still need a hands-on check.
