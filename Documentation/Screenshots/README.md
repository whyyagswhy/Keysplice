# Keysplice in pictures

## The file that finished copying early

Open [File Copy](FileCopy.png). It looks like a folder, a progress bar and a status icon, but it's [one MP4](../../Keysplice/Resources/Delivery.mp4). D controls the checkmark, S the bar and A the file.

For the take on the right, I played D straight away, S on frame 29 and A on frame 61. Pressing B switches between the two columns without moving the clock.

| Original | Take |
| --- | --- |
| ![At frame 29 the arrow still points down.](BeforeCheck.png) | ![At frame 29 the checkmark is already green.](EarlyCheck.png) |
| ![At frame 71 the file is inside the folder.](CopyOriginal.png) | ![At frame 71 the file is still on its way in.](CopyTake.png) |

Watch the bar. At 483 ms it's just starting in both versions. At 1,183 ms both bars have filled by the same amount. The checkmark starts over a second early and the file starts late, but the bar hasn't moved by a single frame. [Watch the export](../Example/Delivery-Take.mp4) or [read the timing sheet](../Example/Timing.txt).

## Kinetic in light and dark mode

| Graphite | Ivory |
| --- | --- |
| ![Kinetic when it first opens in dark mode](Start.png) | ![Kinetic when it first opens in light mode](Light.png) |
| ![The green F key is down 700 ms into a take.](Play.png) | ![The green F key is down 650 ms into another take.](Ivory.png) |

## Two keys on the same frame

I played D first, pressed A and F together on frame 8, then pressed S on frame 15. You can jump to [the two keys together](Chord.png) with ⌥← or ⌥→. Step to frame 21 and press B.

| Original at 350 ms | Take at 350 ms |
| --- | --- |
| ![Only the fan has started to fold.](Original.png) | ![The spring compresses, the plates twist and the gear turns as the fan folds.](Take.png) |

## Moving a box

| Areas with S selected | How to Play |
| --- | --- |
| ![Shift and the right arrow moved the box around the spring ten pixels.](Areas.png) | ![The keyboard guide inside Keysplice](Help.png) |

I took these screenshots in a Release build from a clean checkout of `556bcde`. Each shows a 1,080 × 710 point window at 2× resolution. I set light mode for one launch. The shipping app has no test or capture controls.

[Build and controls](../../README.md) · [Loading, empty windows and error messages from the sixth test run](../Reviews/round-6)
