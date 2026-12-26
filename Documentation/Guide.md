# Playing a recording

[Get Keysplice](../README.md#install) · [Screenshots](Screenshots/README.md) · [Release notes](https://github.com/whyyagswhy/Keysplice/releases/latest)

## Try it in ten seconds

In Kinetic, tap **D**. The plates twist while the other three objects sit still. Tap **A** and **F** together to fold the fan and turn the gear. Tap **D** again, even if the plates are still turning. They start over.

While the red light is on, press **Space** to finish. Once it goes out, Space replays your take.

In 1.0.1, press ⌘/ to see which keys play this clip and what to try first. After you record a take, the tip shows how to compare it with the original. Press Esc to close the guide.

## Make the checkmark arrive early

Export your practice take if you want to keep it. Switch to File Copy in the title bar or press ⌘2. If you're done with the practice take and Keysplice asks, choose Discard Take.

The folder, progress bar and arrow are all in [one movie](../Keysplice/Resources/Delivery.mp4). Normally the arrow turns into a checkmark when the copy finishes. Press D first and you'll see the checkmark beside an empty bar.

To play [this 116-frame take](Example/Delivery-Take.mp4), tap D for the checkmark, S half a second later for the bar, then A for the file. The [timing sheet](Example/Timing.txt) gives the exact starts at 0, 483 and 1,017 ms. You can [check those frames in the export](Example/Check.txt).

| Original at 483 ms | Take at 483 ms |
| --- | --- |
| ![The arrow points down and the progress bar is empty.](Screenshots/BeforeCheck.png) | ![A green checkmark sits beside the empty progress bar.](Screenshots/EarlyCheck.png) |

The bar starts on the same frame in both movies. To try a subtler edit, make the checkmark land just as the bar fills. You can [open the exported MP4 and play it again](Verification/README.md).

## Use your own recording

Drop a local MOV, MP4 or M4V onto the window, press ⌘O or choose Open With → Keysplice in Finder. Open one clip at a time, up to eight seconds long.

A fixed view with some space between the moving parts works best. If the page scrolls or the pointer sweeps across several buttons, Keysplice may group them together. You can [draw the areas yourself](#adjust-the-areas).

## Keyboard guide

| Action | Key or control |
| --- | --- |
| Play a movement | A, S, D or F. You can also click the movement, its letter or its key. |
| Restart a movement | Tap the same key again |
| Finish a take, stop playback or replay | Space |
| Cancel a take while recording | Esc |
| Play the original from the start | O |
| Compare the original and your take | B or click the timeline name beside ⇄ |
| Step one frame, or ten with Shift | ← or → |
| Jump to the previous or next cue | ⌥← or ⌥→ |
| Go to a frame | Drag the colored ruler |
| Show or hide the letters on the clip | G |
| Edit areas | ⌘R |
| Reset the take | R |
| Undo or redo | ⌘Z or ⇧⌘Z |
| Copy the timing sheet | ⌘C |
| Export a silent H.264 MP4 | ⌘E |
| Open Kinetic or File Copy | ⌘1 or ⌘2 |
| Close the clip or the window | ⇧⌘W or ⌘W |
| Open How to Play | ⌘/ |

## Compare two versions

Press ⌥→ to jump to the next cue, the frame where a movement starts. Press **B** to pause and see the other version at the same time. If that version ends earlier, you'll see its last frame. B takes you back to the exact frame you left unless you drag the ruler, step through frames or jump to another cue.

Two keys played on the same frame count as one stop. Play the same key on a later frame and you get another stop. The counter under the clock and the timing sheet both start at frame 0.

## Read the keys

The little graph on each key shows how much its part of the picture changed. Taller lines mean more change. The number tells you when that movement first starts on the timeline you're looking at, in milliseconds.

“No cue” means you didn't play that part. It stays on its first frame. A part you've played holds its last frame until you start it again.

Keysplice rounds each tap to the nearest frame and holds the final picture briefly. It waits another second for a tap before it stops recording. You can also finish with Space.

You have up to ten seconds to play and 128 taps per take. The last movement can play out past ten seconds. Your next tap after either limit starts a new take. Press ⌘Z to get the previous one back.

## Adjust the areas

Open Areas with ⌘R. Drag on the picture to draw a box, drag inside it to move it or pull the dot at the bottom right to resize it. Boxes can't overlap.

A, S, D and F select boxes. Use the arrow keys to move the selected box and Option plus an arrow to resize it. Hold Shift for ten pixels at a time. N adds a box and Delete removes one.

Press Return to apply changes or Esc to cancel. Changing the boxes clears your take. Undo brings back both the old boxes and the timing.

![The S box around the spring, with a handle at the bottom right](Screenshots/Areas.png)

## Keep or share a take

Choose Copy Timing to paste the source coordinates and frame numbers into a bug report. The sheet lists every tap in order, including repeats, and shows how early or late it was relative to the original.

Export writes a silent MP4 at the size and frame rate shown in the window. Choose a new filename. Keysplice leaves the original alone. Export before closing the clip because the take and undo history only live in memory.

## How the Mac plays a recording

AVFoundation reads the frames. Keysplice looks for groups of pixels that change over time and assigns up to four areas to the keys. When you press one, AppKit replays that rectangle inside the original picture and keeps time with the display. The SwiftUI controls show which parts are moving and when they started. The demos go through the same process as a clip from Finder.

## Limits and privacy

Keysplice can only play what the recording shows. If a window covers a button, there's no way to recover the hidden pixels. A faint change can slip through, and two objects that cross paths can be hard to separate even by hand. A still picture has nothing to play.

* The file can be up to 800 MB. Both dimensions must fall between 32 and 5,120 pixels.
* Keysplice reads the first video track and ignores audio. It works at up to 60 fps and scales large frames to fit both limits, 1,800 pixels on the long side and 1.44 megapixels in total.
* A clip with a lot of movement can fill the 192 MiB available for compressed image tiles even if the file itself is small. Try a shorter section.
* Export uses the working size. Keep the original if you'll need the full resolution later.

Everything runs on your Mac. Keysplice doesn't record your screen, use the microphone or camera, or listen for keys in other apps. It collects no analytics and needs no account, API key or model download.

[Back to Keysplice](../README.md)
