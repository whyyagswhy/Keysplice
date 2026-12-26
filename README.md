# Keysplice

Turn the separate movements in a flat screen recording into keys you can play to try out new timing.

## Try it in ten seconds

Press **D**. Only the blue plates twist. Tap **A** and **F** together, then **D** again. Press **Space** to finish while the red light is on, then **Space** to replay. If recording has already ended, Space plays your take.

For the more practical trick, press **⌘2**, discard the demo take if asked, and press **D** before **S**. The success check appears before the progress bar moves. All three areas came from the same movie. Keysplice found them from the pixels when it opened.

## Use your own recording

Drop **one local MOV, MP4 or M4V** on the window, choose **Open With → Keysplice** in Finder, or use **⌘O**. Pick a steady view, eight seconds or less. A switch, a spinner and a badge with space between them are a good test. A scrolling page, moving pointer crossing several controls or camera pan can turn into one large area.

| Action | Control |
| --- | --- |
| Start any of the four regions | A, S, D, F, or click the picture or key |
| Restart just one region | Strike that key again |
| End a performance or play it back | Space |
| Abandon the current live attempt | Esc |
| Play the original from the start | O |
| Compare original and take at the same instant | B, or click the timeline name with ⇄ |
| Step the visible timeline | ← or →, with Shift for ten frames |
| Move to a particular frame | Drag the colored ruler |
| Show or hide letters over the picture | G |
| Correct the detected areas | ⌘R |
| Clear, undo or redo | R, ⌘Z, ⇧⌘Z |
| Copy a timing sheet | ⌘C |
| Export a silent H.264 MP4 | ⌘E |
| Return to the kinetic or file copy study | ⌘1 or ⌘2 |
| Close the clip or window | ⇧⌘W or ⌘W |
| How to play | ⌘/ |

**Compare** freezes the current picture and shows the other version at that same time. If it ends earlier, Keysplice shows its last frame. Press B again to return to your exact position. Scrubbing or stepping sets a new position.

The trace on each key measures **visual change**. The number is the first cue in milliseconds. A region you leave out stays on the very first picture. After a move it holds its final pose. Taps land on whole frames. The take ends automatically a second after the final hold, at ten seconds of input, or on the next strike past 128 taps. The last movement can finish beyond the input limit. A later performance replaces the current take and can be undone.

In **Areas**, drag to draw or move a rectangle. Pull the lower right dot to resize. A, S, D and F select regions. Arrows move them, Option and arrows resize, and Shift changes the step to ten pixels. N adds, Delete removes, Return applies and Esc cancels. The areas cannot overlap. Changing them starts a clean take. Undo restores the earlier layout and timing.

Use **Copy Timing** to give someone the source coordinates, cue order, first and repeated starts, and timing differences. It works well as context for a developer or a coding assistant. Export creates a new silent movie at the displayed working size and rate. Pick a fresh filename. Your source file is never edited.

## Build locally

Use Xcode with Swift 6, the macOS SDK and macOS 14 or later. This checkout includes the Xcode project, shared Keysplice scheme, example movies and icon. Open `Keysplice.xcodeproj` and run the Keysplice scheme on My Mac. No Swift packages or signing account are required.

From the project directory you can also run

```sh
./script/build_and_run.sh --build
./script/test.sh
./script/build_and_run.sh
```

The scripts use Xcode in Applications unless DEVELOPER_DIR is already set and keep build products in `.work`. The Release product is `.work/Build/Build/Products/Release/Keysplice.app`. Signing is local and ad hoc. There is no notarized installer.

XcodeGen is optional for recreating the checked-in project from `project.yml`. FFmpeg was used to make the example movies and test fixtures. Neither tool is needed to build or run the app.

## What works well and what breaks down

A timing decision that usually needs the original design file or another build can be tried by feel. Keysplice works from a flattened movie, including for both examples. Everything runs locally. It has no model download, analytics, account, key, microphone, camera, display monitoring or global key hook. It does not record your screen.

The hardest constraint is spatial separation. Keysplice detects changes in fixed rectangles. It cannot reconstruct hidden layers or separate things moving across each other. Very small or faint changes may disappear. The manual editor can often rescue a poor grouping. A still image cannot provide a movement.

The app accepts up to 800 MB on disk and dimensions from 32 through 5,120 pixels per axis. It decodes one video track, works at up to 60 fps and fits to at most 1,800 pixels on the long side and 1.44 megapixels. Very dense changes can exhaust the 192 MiB compressed tile budget earlier. Audio is ignored. Export uses the working raster, so keep the source for full-resolution finishing. Takes and undo history are in memory only.

[How the idea was chosen](UNIQUENESS.md) · [Design brief](DESIGN.md) · [Decisions](DECISIONS.md) · [Testing and fixes](ISSUES.md) · [Work log](PROGRESS.md)
