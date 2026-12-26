# Keysplice 1.0.1

This is a release candidate for macOS 14 or later. [Build it from source](../README.md#build-from-source) to try it. The [published download](https://github.com/whyyagswhy/keysplice/releases/tag/v1.0.0) is still 1.0.0.

## Try the checkmark first

Press ⌘2 for File Copy, then ⌘/ for How to Play. Close the guide and tap D. Wait for the green checkmark before you tap S to start the progress bar. Press Space to finish the take.

Now open the guide again. The first line changes to show you how to compare your take with the original. The arrow keys step through frames. B switches between the two versions at the same instant.

## What changed

- Moving a large box in Areas takes less work. Keysplice remembers where pixels changed when you opened the clip.
- A pause in a recording still lasts just as long. Keysplice can reuse the picture during that pause, including when you replay a take or export a silent MP4.
- The playhead can move without rebuilding every bar on the timeline. This matters most when you get close to the limit of 128 taps.
- How to Play gives you a starting point for the clip on screen. If you redraw the demo's areas, the guide stops suggesting the original key order.
- Import errors tell you what to try next. The timing sheet and the on-screen counter both count from frame zero.

The biggest gains came from clips with a steady background and long pauses. A clip where every pixel changes can take just as much time or longer. [See the measurements and tradeoffs](../10WH.md).

Keysplice still works offline. It keeps takes in memory, so export a take before you close the clip. [File limits and privacy](Guide.md#limits-and-privacy)
