# Release check on 26 December 2026

## Can a finished take become a new instrument?

I opened the [116-frame MP4](../Example/Delivery-Take.mp4) through macOS Open With in the packaged app. It contains one H.264 video stream. I kept its [timing sheet](../Example/Timing.txt) for comparison. Keysplice only received the movie.

The app found the three areas again. It landed on the exact three starts in the sheet. These are captures from the new window after opening and after each press of ⌥→.

| Expected start | App’s frame readout | Capture |
| --- | --- | --- |
| D at 0 ms | 0 | [Arrow](DistFile.png) |
| S at 483 ms | 29 | [Check, bar starting](DistCueS.png) |
| A at 1,017 ms | 61 | [File still visible](DistCueA.png) |

I tapped A first this time, S at 217 ms and D at 783 ms, stopped the take and pressed B. Both clocks read 850 ms, frame 51. At left, the file is still out and the check is already complete. At right, the file has gone in and the check is just appearing.

| Reopened export | Second performance |
| --- | --- |
| ![First take reopened as the new source](ReopenedSame.png) | ![Retimed a second time from the exported pixels](Reperformed.png) |

This result applies to a recording with clear gaps between movements. A softer edge, a repeated hit or compression can change detection. The movie has no saved edit history.

## What was checked

* Source and UI tests match revision `556bcde`. A separate clean local clone of `f7cd31e` included the review and screenshot updates. Used Xcode 27.3, Swift 6.4.4, macOS 27.3 and two local build jobs on Apple silicon. Release build and Debug test build produced zero compiler warnings. All 36 tests passed with zero unexpected failures. Git status was clean before and after.
* Checked the app identifier, Info.plist, arm64 executable, icon and both movie resources. Verified the local ad hoc signature before packaging and after expanding the ZIP. The extracted app matched the delivered bundle. Inspected the icon returned by NSWorkspace.
* Started the packaged app at its exact path. Checked the initial frame, then D, an A and F chord, S, Space and B. The picture switched at frame 22. Quit with ⌘Q. Launched again with the exported clip for the test above.
* Repeated [the independent readback](../../QA/check_example.py) using FFmpeg and NumPy. All 116 frames matched the [stored result](../Example/Check.txt) at the stated sampling density. Compression changes individual pixels.
* The [sixth walkthrough](../Reviews/round-6/Checks.txt) passed 519 checks. In three measured passes, AppKit drew 445 of 445 frame indices. This counts drawing callbacks. It cannot establish what a particular display physically showed. [Review and incident log](../../ISSUES.md) · [Physical checks still open](../../NEEDS_HUMAN.md).
* Verified the private GitHub branch at the clean checkout revision. Actions were disabled with zero runs. No build products are tracked. The machine-local bundle, ZIP, walkthrough and final verification receipt are in `dist/`.
