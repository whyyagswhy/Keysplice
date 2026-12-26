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
      <img src="./Documentation/Preview.webp" width="100%" alt="In Keysplice, A folds the orange fan, S squeezes the spring, D twists the blue plates and F turns the green gear.">
    </picture>
  </a>
</p>

In File Copy, tap **D** and wait a beat before you press **S**. The green checkmark appears before the progress bar moves. The folder, bar and checkmark are all part of [one MP4](Keysplice/Resources/Delivery.mp4).

Drop in your own screen recording and Keysplice maps up to four moving parts to A, S, D and F. Tap the keys in any order, or press two together to make both parts move at once. Save a silent MP4 or copy the frame numbers into a bug report.

## Try it in ten seconds

Keysplice opens on Kinetic. Tap <kbd>D</kbd> to twist the blue plates. While they're still turning, hit <kbd>A</kbd> and <kbd>F</kbd> together. <kbd>Space</kbd> finishes the take. Press it again to watch.

Press <kbd>⌘</kbd><kbd>2</kbd> for File Copy. If you don't need the practice take, choose Discard Take. Tap <kbd>D</kbd>, wait half a second, then tap <kbd>S</kbd>. When recording stops, press <kbd>⌥</kbd><kbd>←</kbd> to jump back to the start of the bar. Press <kbd>B</kbd> to see that frame in the original.

| Original at 483 ms | Take at 483 ms |
| --- | --- |
| ![The progress bar is empty. The arrow still points down.](Documentation/Screenshots/BeforeCheck.png) | ![The bar is still empty, but the arrow has turned into a green checkmark.](Documentation/Screenshots/EarlyCheck.png) |

[Watch the take](Documentation/Example/Delivery-Take.mp4) · [See the exact timing](Documentation/Example/Timing.txt) · [Keyboard guide](Documentation/Guide.md)

## Install

**macOS 14 or later · Apple silicon and Intel**

[Download Keysplice 1.0.0 for Mac](https://github.com/whyyagswhy/Keysplice/releases/download/v1.0.0/Keysplice-1.0.0-universal.dmg), open the disk image and drag Keysplice into Applications. The [release page](https://github.com/whyyagswhy/Keysplice/releases/tag/v1.0.0) has the checksum.

The app has an ad hoc signature and Apple hasn't notarized it. macOS may prevent it from opening. You can [build it on your Mac](#build-from-source) without changing any security settings. [How macOS checks downloaded apps](https://support.apple.com/en-us/102445)

The [1.0.1 release candidate](Documentation/Changes-1.0.1.md) is available [from source](#build-from-source). It speeds up area edits and frame stepping. Press ⌘/ for a tip about the clip you're playing. The download above is still 1.0.0.

## Choosing a clip

Try a MOV, MP4 or M4V up to eight seconds long. A spinner next to a button works well. If the whole page scrolls, Keysplice may see one big movement. Open Areas with <kbd>⌘</kbd><kbd>R</kbd> to draw the boxes yourself.

Keysplice works offline with a movie you choose. It doesn't record your screen or change the original. It scales down large clips for playback and export. [File limits and privacy](Documentation/Guide.md#limits-and-privacy)

**Export before you close the clip.** Your take and undo history live in memory.

## Build from source

You'll need Swift 6 and either Xcode or Apple's Command Line Tools. There are no package dependencies. Run this in the project folder.

```sh
app=$(./script/build-local.sh) && open "$app"
```

The script builds a locally signed copy in `.work`. The `open` command launches it. If you prefer Xcode, open `Keysplice.xcodeproj`, select the Keysplice scheme and run it on My Mac. The [contributor guide](CONTRIBUTING.md) covers tests and universal builds.

<details>
<summary>What I tested in 1.0.0 and 1.0.1</summary>

Version 1.0.0 passed 36 automated tests and 519 checks in a running window. The [release guide](Documentation/Release.md) explains how to check the disk image.

The 1.0.1 candidate passed 48 automated tests, 535 window checks and 48 checks of the guide. I also compared 5,316 frames with full decodes. [See the timing results and slower cases](10WH.md).

Keysplice doesn't ask for an account or screen recording permission. I tried both versions on an Apple silicon Mac running macOS 27.3. These checks still need a person or different hardware.

* Move the window between a Retina display and a non-Retina display during playback. I had one display.
* Put the Mac to sleep halfway through a take, then wake it up. The tests simulated the notifications.
* Listen to the controls with VoiceOver and turn on Reduce Motion in System Settings. The tests checked labels, actions and keyboard navigation, and simulated Reduce Motion inside the app.
* Drag a clip from Finder, scrub with a trackpad and open a file in a protected folder. The tests used a separate process, a private pasteboard and a deliberately unreadable file.
* Try a different keyboard layout and open the download on another Mac. The app targets macOS 14 and uses ad hoc signing. The Intel build ran under Rosetta, but I haven't tried a physical Intel Mac or an older Mac.

</details>

## Behind the keys

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="./Design/Brand/Four-Keys-Dark.webp">
  <img src="./Design/Brand/Four-Keys-Light.webp" width="100%" alt="A fan, a spring, a stack of plates and a gear hover over four keycaps.">
</picture>

Keysplice reads the two demos just as it reads your clips. AVFoundation reads the frames. Keysplice looks for pixels that change together and draws a box around each movement. When you tap a key, AppKit plays just that part of the picture in time with your display.

Screen recordings often sit still between clicks. The latest source reuses those pictures and keeps track of what moved, so dragging a box takes less work. The [performance report](10WH.md) includes the timings, the cases that got slower and [how to repeat the tests](QA/Hunt/README.md).

[Design](DESIGN.md) · [Screenshots](Documentation/Screenshots/README.md) · [Logos and artwork](Design/Brand/README.md) · [Report a problem](https://github.com/whyyagswhy/Keysplice/issues/new/choose)
