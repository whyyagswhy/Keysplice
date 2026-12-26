# Playing a recording

[Get Keysplice](../README.md#install) · [Screenshot gallery](Screenshots/README.md) · [Release notes](https://github.com/whyyagswhy/Keysplice/releases/latest)

## Try it in ten seconds

Press **D**. Only the blue plates twist. Tap **A** and **F** together, then **D** again. Press **Space** to finish while the red light is on, then **Space** to replay. If recording has already ended, Space plays your take.

Choose **File Copy** in the title bar or press **⌘2**. Discard the demo take if asked, then press **D** before **S**. The success check appears before the progress bar moves. All three areas came from the same movie. Keysplice found them from the pixels when it opened.

Compare the [original file copy](../Keysplice/Resources/Delivery.mp4) with [a 116-frame take](Example/Delivery-Take.mp4). In this take D starts immediately, S at 483 ms and A at 1,017 ms. The [copied timing sheet](Example/Timing.txt) and [independent frame check](Example/Check.txt) use that exact movie.

| Original at 483 ms | Your take at 483 ms |
| --- | --- |
| ![An arrow and an empty progress bar](Screenshots/BeforeCheck.png) | ![The arrow has already become a check while the bar is still empty](Screenshots/EarlyCheck.png) |

The progress bar starts on the same frame in both versions. Only the two other starts moved. Try making the check land just as the bar fills. You can even [reopen the export and play it again](Verification/README.md).

## Use your own recording

Drop **one local MOV, MP4 or M4V** on the window, choose **Open With → Keysplice** in Finder, or use **⌘O**. Pick a steady view, eight seconds or less. A switch, a spinner and a badge with space between them are a good test. A scrolling page, moving pointer crossing several controls or camera pan can turn into one large area.

| Action | Control |
| --- | --- |
| Start any of the four regions | A, S, D, F, or click a movement, its letter or its key |
| Restart just one region | Strike that key again |
| End a performance or play it back | Space |
| Abandon the current live attempt | Esc |
| Play the original from the start | O |
| Compare original and take at the same instant | B, or click the timeline name with ⇄ |
| Step the visible timeline | ← or →, with Shift for ten frames |
| Jump to the previous or next cue | ⌥← or ⌥→ |
| Move to a particular frame | Drag the colored ruler |
| Show or hide guides over the picture | G |
| Correct the detected areas | ⌘R |
| Clear, undo or redo | R, ⌘Z, ⇧⌘Z |
| Copy a timing sheet | ⌘C |
| Export a silent H.264 MP4 | ⌘E |
| Return to the Kinetic or File Copy demo | ⌘1 or ⌘2 |
| Close the clip or window | ⇧⌘W or ⌘W |
| How to play | ⌘/ |

**Compare** freezes the current picture and shows the other version at that same time. If it ends earlier, Keysplice shows its last frame. Press B again to return to your exact position. Scrubbing, stepping or jumping to a cue sets a new position.

**For an exact comparison**, press ⌥→ until you land on the start you want, then press B. The frame number beneath the clock starts at zero, just as it does on the timing sheet. Simultaneous hits share one stop. A repeated key gets a fresh stop.

The trace on each key measures **visual change**. Taller lines mean more of the picture changed. The number is the first cue in milliseconds on the visible timeline. “No cue” means the movement was left out. A region you leave out stays on the very first picture. After a move it holds its final pose. Taps land on whole frames. The take ends automatically a second after the final hold, at ten seconds of input, or on the next strike past 128 taps. The last movement can finish beyond the input limit. A later performance replaces the current take and can be undone.

In **Areas**, drag to draw or move a rectangle. Pull the lower right dot to resize. A, S, D and F select regions. Arrows move them, Option and arrows resize, and Shift changes the step to ten pixels. N adds, Delete removes, Return applies and Esc cancels. The areas cannot overlap. Changing them starts a clean take. Undo restores the earlier layout and timing.

![Correcting the motion boxes in Areas](Screenshots/Areas.png)

Use **Copy Timing** to give someone the source coordinates, cue order, exact frame numbers, repeated starts and timing differences. It works well as context for a developer or a coding assistant. Export creates a new silent movie at the displayed working size and rate. Pick a fresh filename. Your source file is never edited.

## How the Mac plays a recording

AVFoundation decodes the movie. Keysplice compares the pixels over time to find up to four separate areas of motion. AppKit delivers key presses and keeps the picture in step with the window's display. Each strike restarts one area inside the original frame. The SwiftUI controls show which movements are playing and when each one started. A clip dropped from Finder goes through the same analysis as the two demos.

## Limits and privacy

A timing decision that usually needs the original design file or another build can be tried by feel. Keysplice works from a flattened movie, including for both examples. Everything runs locally. It has no model download, analytics, account, key, microphone, camera, display monitoring or global key hook. It does not record your screen.

The hardest constraint is spatial separation. Keysplice detects changes in fixed rectangles. It cannot reconstruct hidden layers or separate things moving across each other. Very small or faint changes may disappear. The manual editor can often rescue a poor grouping. A still image cannot provide a movement.

The app accepts up to 800 MB on disk and dimensions from 32 through 5,120 pixels per axis. It decodes one video track, works at up to 60 fps and fits to at most 1,800 pixels on the long side and 1.44 megapixels. Very dense changes can exhaust the 192 MiB compressed tile budget earlier. Audio is ignored. Export uses the working raster, so keep the source for full-resolution finishing. Takes and undo history are in memory only.

[Back to Keysplice](../README.md)
