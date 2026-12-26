# Keysplice 1.0.1

This is a release candidate for macOS 14 or later. [Build it from source](../README.md#build-from-source) to try it. The [published download](https://github.com/whyyagswhy/keysplice/releases/tag/v1.0.0) is still 1.0.0.

## Try the checkmark first

Press ⌘2 for File Copy, then ⌘/ for How to Play. Close the guide and tap D. Wait for the green checkmark before you tap S to start the progress bar. Press Space to finish the take.

<img src="./Screenshots/FileCopyGuide.png" width="580" alt="How to Play lists A, S and D for File Copy and suggests starting the checkmark before the progress bar.">

Open the guide again. The first line now tells you how to compare your take with the original. Close the guide, step through the take with the arrow keys and press B. The checkmark switches back to an arrow if you catch it before the copy finishes.

## What changed

- Moving a large box in Areas takes less work. Keysplice remembers where pixels changed when you opened the clip.
- Step through a recording where just the pointer moves and Keysplice can redraw that patch of the picture. In File Copy, stepping back and forth between two frames took 97 µs of main-thread CPU per step, down from 1,880 µs.
- A pause in a recording still lasts just as long. Keysplice can reuse the picture during that pause, including when you replay a take or export a silent MP4.
- The playhead can move without rebuilding every bar on the timeline. This matters most when you get close to the limit of 128 taps.
- How to Play shows the assigned keys. In File Copy that's A, S and D. If you redraw the demo's areas, the guide stops suggesting the original key order.
- Import errors tell you what to try next. The timing sheet and the on-screen counter both count from frame zero.

The biggest gains came from clips with a steady background and long pauses. A clip where every pixel changes can take just as much time or longer. [See the measurements and tradeoffs](../10WH.md) or [check the candidate and its exports](Verification/Candidate.md).

Keysplice still works offline. It keeps takes in memory, so export a take before you close the clip. [File limits and privacy](Guide.md#limits-and-privacy)
