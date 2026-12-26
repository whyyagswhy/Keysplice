# Decisions

* The project directory started empty and inherited a Git root outside the allowed folder. Use an independent Git repository in this folder. Keep work files, fixtures, build products and captures here. Build and test on this Mac.
* No user input or approval is expected in the design process. Make each phase reviewable in Git and keep going. Never grant permissions, send input to another app or capture the desktop. Use scoped window capture or AppKit rendering. Use a per-process Xcode selection.
* Drop the motion-to-curve idea after finding two versions. Drop the scrollable video after finding an exact click-to-time canvas. Reject the screenshot proof even though a native implementation could have been faster. An obscure part of SlimSnap already does the central comparison. Explore a different question, the timing relationships among multiple parts of one screen, without generating animation code.
* Chose Keysplice, the keyboard timing experiment. Keep it silent and local. The source movie is a flattened recording, including the bundled example. Do not smuggle layer information into the example. Get the same result with the same analysis as an import. A take should be something another person can see and implement.
* Cap build parallelism at two, avoid broad process termination, keep test windows self-closing and use window-local events. The Mac is shared with other active work.
* The only approved external destination is the requested private personal GitHub repository. Keep Actions disabled. Include sources, the Xcode project, documentation, original fixtures, selected evidence and screenshots in Git. Keep caches, local runs, and the ad hoc built app in the project folder.
* Sequence buried the movie. Folio buried the keys. Choose Console. Keep keyboard, stage and timing evidence one gesture apart. Use the Mac keyboard and normal app focus, never global event capture.
* A move can be replayed by hitting its key again. Other areas wait. Preserve the first frame underneath. Work in short, bounded studies with a static viewpoint. A whole camera move, scrolling text and overlapping effects cannot be decomposed reliably. Allow correcting the detected areas.
* Use Swift 6 and target macOS 14 or later. Keep the runtime free of third-party frameworks. The one-off mesh generator is a standalone C++ artist tool that writes frames through a local encoder. The app reads its output in AVFoundation. A 192 MiB ceiling on unique compressed video data, an eight-second clip limit and a working raster of at most 1.44 megapixels bound the study. Use exact 64 × 64 pixel tile reuse for fixed-background recordings.

* Add one everyday example beside the kinetic objects. The Delivery view copies only the generated Kinetic fixture in a separate design tool, checks the destination bytes and records the interface as it updates. The app ships the resulting movie. Replaying the file copy in Keysplice does no file work, and uses no preset zones.
* Keep click and drag sampling in AppKit. Measure the pointer's down time, then keep actions, captions and focus in SwiftUI. Preserve the real window controls and system full-screen shortcut. Verify sizes after hosting, including the titlebar allowance.

## After the first complete walkthrough
On the first try I could play a surprising chord but could only compare it with the original by remembering two separate playbacks. That was good for the first minute and weak for someone reviewing the same transition next week. Keep the four keys. Rework the ruler into a same-time comparison. B should freeze playback and switch pictures at that exact elapsed time. If the second movie ends sooner, hold its last frame, say so and remember the starting time for the return trip. No extra editing mode or second timeline. Make the source of each number explicit and fix the misleading red standby light.

## After the second walkthrough
A creator starting with a movie should be able to go straight from Finder. Register as an alternate viewer for MOV, MP4 and M4V. Do not request default status. Share the file checks and unsaved take guard with dropping a movie. When another file arrives during area editing, an export or a pending choice, preserve that work and decline the new file with an explanation. A newer request during a load can safely supersede the earlier read.

## After the third walkthrough
The guide labels now play their areas and disappear as click targets when G hides them. For a narrow clip a letter can sit in the empty margin level with the movement. Maintain a shared baseline for one row, even when a short progress bar is next to a tall icon.

The event time of a strike and the presentation time of a recorded frame serve different purposes. Keep the incoming event's timestamp for the performance. Use the display link's target during preview, with one frame of tolerance for a missed refresh at 50–60 fps. On a longer stall return to the scheduled frame. Never change the contents of the take to hide a display delay. MP4 output uses the frame indices directly.

A developer should be able to reproduce the same timing even when a millisecond value has been rounded. Include zero-based frame numbers in the copied sheet. Use the original raster for area coordinates and the working rate for take indices. Provide a real exported pair as a sample.

## After the fourth walkthrough
A timing sheet is most useful if I can go straight to the same frame on screen. Start the counter at zero everywhere. Use Option and the horizontal arrows to stop once per distinct cue on the visible timeline. No wrapping and no extra stops at uncued endpoints. During manual area editing those keys still resize the current rectangle. Name a cue beside the clock only on a stationary picture so nothing flashes at playback speed.

Keep the movie clean when the guides are off, including on hover. Closing or quitting with a changed draft leaves the area editor open and explains how to finish. Esc and Cancel still discard it explicitly. During export keep Quit guarded until any cancelled intermediate is gone. A small standalone writer reproduced the system's intermittent cancellation message with an empty buffer and a successful control. Keep using AVAssetWriter's normal cancellation API.

## After the fifth walkthrough
The kinetic objects explain the keys. File Copy explains why to bother. Expose both in the title bar when looking at a demo, in the space formerly occupied by the example name. Use the same unsaved take check as File → Open. Return that space to filenames when the user loads a movie. Keep the example movie named Delivery.mp4 on disk so existing paths continue to work.

Use a separate small-text ink for stopped cues, tested against both window finishes. Keep the trace inks unchanged. Retain comparison and finish instructions at small sizes, give cancelled exports their own signal and use the titlebar margin for content when full screen hides the traffic lights.

## Release

Keep the app focused on timing. The sixth walkthrough supported keeping the two visible examples and the comparison on B. Reopening an exported take was the most useful final test. The app found the check, bar and file again on the exact frames of the timing sheet, allowing a second performance. The [recorded example](Documentation/Verification/README.md) shows why this works where the moving regions are distinct.

Keep generated binaries, the extra window recording and raw local test runs off GitHub. Commit the source, small example export, original design studies, screenshots and review sheets to the private repository. Leave GitHub Actions disabled. Package a locally signed Apple silicon build and a ZIP for this machine without asking for a signing identity or publishing a release.

## How I compared the performance changes

I kept each change on its own branch so I could compare it with the same original app. I ranked each PR on the operation it changed and labeled the clock and units. A faster area lookup tells me little about the time to write a movie. In the import test, one short stage crossed 10× only when I divided the medians. I chose the whole sparse decode for the ranking. Playback still has to take the recorded amount of time.

There are no accounts, database or remote downloads in Keysplice. I tested large local files, interruptions and offline use. I also tried background priority and an Intel build under Rosetta without changing system settings. I kept the 4.3% increase in File Copy replay CPU, the mixed results with moving footage and the failed first low-priority run in [the report](10WH.md). We need those results to judge the tradeoffs.

The five PRs are still separate. The [report branch](QA/Hunt/README.md) leaves the production Swift files alone. I kept a combined preview in `dist/10WH` on the build Mac so I could compare it with the original release without replacing it.
