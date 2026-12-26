# Playing an exported take a second time

On December 26, 2026, I opened the [116-frame File Copy take](../Example/Delivery-Take.mp4) in the packaged app using Open With in Finder. The MP4 has one H.264 video track and no edit history. I kept the [timing sheet](../Example/Timing.txt) beside me to check the results. Keysplice only got the movie.

The checkmark now came first, the progress bar second and the file last. Keysplice found all three starts again, down to the frame. The first capture shows the clip as it opened. Each press of ⌥→ took me to the next row.

| Start on the timing sheet | Frame in Keysplice | Screenshot |
| --- | --- | --- |
| D at 0 ms | 0 | [Arrow](DistFile.png) |
| S at 483 ms | 29 | [Checkmark and the start of the bar](DistCueS.png) |
| A at 1,017 ms | 61 | [File still visible](DistCueA.png) |

This time I played A first, S at 217 ms and D at 783 ms. I stopped and pressed B. Both clocks read 850 ms, frame 51.

| Reopened export | Second take |
| --- | --- |
| ![The file is still outside the folder and the checkmark is complete.](ReopenedSame.png) | ![The file has gone in and the checkmark is just appearing.](Reperformed.png) |

The gaps between the three movements help here. Compression, a softer edge or another tap on the same key could change which frames Keysplice detects.

## How I checked the build

The source and window tests match `556bcde`. I also built a clean clone of `f7cd31e` with the updated screenshots and review notes. I used two local build jobs on Apple silicon, macOS 27.3, Xcode 27.3 and Swift 6.4.4. Both Release and Debug test builds compiled without warnings. All 36 tests passed and the checkout stayed clean.

I checked the app identifier, Info.plist, arm64 executable, both movies and the icon that NSWorkspace returned. The ad hoc signature verified before and after I unpacked the ZIP. The extracted app matched the packaged copy.

I launched that copy by path and checked the first frame. I played D, then A and F together, then S. Space stopped the take. B switched versions at frame 22. I quit with ⌘Q and reopened the exported movie for the comparison above.

The [independent check](../../QA/check_example.py) uses FFmpeg and NumPy. It samples every third pixel along each axis. All 116 frames matched the [recorded results](../Example/Check.txt) at that sampling rate. Compression still changes individual pixels.

The [sixth walkthrough](../Reviews/round-6/Checks.txt) passed 519 checks. Across three playbacks, AppKit drew all 445 expected frames. A drawing callback can't tell us whether the monitor showed that frame. [Issues and fixes](../../ISSUES.md) · [Checks that still need a person](../../NEEDS_HUMAN.md)

At the time, the GitHub repository was private. Its branch matched the clean checkout. Actions was off and had run zero jobs. The build, ZIP, walkthrough and verification notes stayed in the local `dist/` folder, outside Git.
