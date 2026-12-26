<h1 align="center">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="./Design/Brand/Keysplice-Ivory.svg">
    <img src="./Design/Brand/Keysplice-Ink.svg" width="285" alt="Keysplice">
  </picture>
</h1>

<p align="center">Play a screen recording like an instrument.</p>

<p align="center">
  <a href="https://github.com/whyyagswhy/Keysplice/releases/latest"><strong>Get Keysplice for Mac</strong></a> ·
  <a href="#build-from-source">Build from source</a> ·
  <a href="./Documentation/Guide.md">Guide</a> ·
  <a href="https://github.com/whyyagswhy/Keysplice/releases/download/v1.0.0/Keysplice-Preview.mp4">16-second demo</a>
</p>

<p align="center">
  <a href="./Documentation/Screenshots/README.md">
    <picture>
      <source media="(prefers-reduced-motion: reduce)" srcset="./Documentation/Screenshots/Play.png">
      <img src="./Documentation/Preview.webp" width="100%" alt="Keysplice playing four movements from one movie. The A, S, D and F keys trigger an orange fan, a yellow spring, blue plates and a green gear.">
    </picture>
  </a>
</p>

Drop in a short screen recording. Keysplice finds up to four moving parts and puts each on a key. Tap them in a different order, play two at once or leave one out. Export a silent MP4 or copy the exact frame timings into a bug report.

## Try it in ten seconds

Press <kbd>D</kbd> to twist the blue plates. Tap <kbd>A</kbd> and <kbd>F</kbd> together. Press <kbd>Space</kbd> to finish recording, then again to replay. Press <kbd>B</kbd> to compare your take with the original at the same instant.

For a stranger result, open **File Copy** with <kbd>⌘</kbd> <kbd>2</kbd>. Press <kbd>D</kbd> before <kbd>S</kbd>. The success check appears before the progress bar moves.

| Original at 483 ms | Retimed at 483 ms |
| --- | --- |
| ![At frame 29 the progress bar is empty and the arrow still points down.](Documentation/Screenshots/BeforeCheck.png) | ![At the same frame the empty bar is already accompanied by a green check.](Documentation/Screenshots/EarlyCheck.png) |

Both versions use [the same flat recording](Keysplice/Resources/Delivery.mp4). See the [finished take](Documentation/Example/Delivery-Take.mp4), [timing sheet](Documentation/Example/Timing.txt) and [keyboard guide](Documentation/Guide.md).

## Install

**macOS 14 or later · Apple silicon and Intel**

[Download Keysplice 1.0.0 for Mac](https://github.com/whyyagswhy/Keysplice/releases/download/v1.0.0/Keysplice-1.0.0-universal.dmg) or [check the release and checksum](https://github.com/whyyagswhy/Keysplice/releases/tag/v1.0.0). Open the disk image and drag Keysplice to Applications.

The download is **ad hoc signed and not notarized**. macOS may block it. You can [build it locally](#build-from-source) without changing security settings. See [Apple’s guide to opening downloaded apps](https://support.apple.com/en-us/102445).

## What works best

Use a steady MOV, MP4 or M4V up to eight seconds long. A button, a spinner and a toast separated by a little space work well. Scrolling or overlapping elements can look like a single movement. Use **Areas** (<kbd>⌘</kbd> <kbd>R</kbd>) to redraw the boxes.

Everything runs on your Mac. Keysplice reads a movie you choose. It never records your screen or changes the original file. Export before closing the clip. Takes and undo history live in memory. Large recordings are scaled for playback and export. [Input and output limits](Documentation/Guide.md#limits-and-privacy)

## Build from source

Use a Mac with Swift 6 and the Apple Command Line Tools or Xcode. The app has no package dependencies. From the repository root, run

```sh
app=$(./script/build-local.sh) && open "$app"
```

This creates a locally signed app for your Mac under `.work`. With Xcode, open `Keysplice.xcodeproj` and run the **Keysplice** scheme on **My Mac**. To build both architectures or run the tests, see the [build and testing guide](CONTRIBUTING.md).

<details>
<summary>Release verification and remaining hardware checks</summary>

The 1.0.0 candidate passed 36 automated tests and 519 checks in a running window. The [release guide](Documentation/Release.md) covers packaging and verification.

Keysplice runs without an account or a system permission prompt. The following checks still need a person or another Mac.

* Move a playing window between Retina and non-Retina displays. Only one display was attached.
* Sleep and wake the Mac during a take. The tests sent the app sleep and wake notifications.
* Listen with VoiceOver and try system-wide Reduce Motion. The tests checked the accessibility tree, actions, keyboard paths and an app-local motion override.
* Drag a clip from Finder, scrub with a trackpad and try a protected folder. The tests used another process, a private file pasteboard and an unreadable fixture.
* Check an older Mac, a physical Intel Mac, another keyboard layout and first launch on a different machine. Release testing used macOS 27.3 on Apple silicon. The app targets macOS 14 and uses ad hoc signing.

</details>

## Behind the keys

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="./Design/Brand/Four-Keys-Dark.webp">
  <img src="./Design/Brand/Four-Keys-Light.webp" width="100%" alt="Four keycaps with the fan, spring, plates and gear suspended above them. Release illustration.">
</picture>

The two demos are ordinary movies. AVFoundation decodes the frames, Keysplice measures where the pixels change, and AppKit keeps playback in step with the display. The same process runs on your own clips.

[Design](DESIGN.md) · [Screenshots](Documentation/Screenshots/README.md) · [Logos and artwork](Design/Brand/README.md) · [Report a problem](https://github.com/whyyagswhy/Keysplice/issues/new/choose)
