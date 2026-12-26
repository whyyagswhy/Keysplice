# Keysplice 1.0.0

[Download for macOS](https://github.com/whyyagswhy/Keysplice/releases/tag/v1.0.0) · [Play your first clip](Guide.md) · [Build locally](../README.md#build-from-source)

Keysplice runs on macOS 14 or later. The same disk image contains code for Apple silicon and Intel. The app is ad hoc signed. It has no Developer ID signature or Apple notarization. A Mac can refuse to open that download. In that case, [build from the source](../README.md#build-from-source) with a Swift 6 toolchain. [Apple explains its checks here](https://support.apple.com/en-us/102445).

## Install the disk image

1. Download `Keysplice-1.0.0-universal.dmg` from this repository’s release page.
2. Open the disk image and drag the app onto the Applications shortcut. Eject the volume.
3. Open Keysplice from Applications. Tap **D** to move the blue plates.

![The real disk image in Finder, showing Keysplice and the Applications shortcut](Install.webp)

To compare the downloaded file with the release checksum, save the matching `.dmg.sha256` beside it. From that folder run

```sh
shasum -a 256 -c Keysplice-1.0.0-universal.dmg.sha256
```

An `OK` result means the bytes match the checksum. It cannot tell you who signed the app.

## What is included

* Two example movies. The app analyzes them in exactly the same way as a movie from Finder.
* Up to four independent movements per clip, repeatable keys, chords, keyboard navigation, adjustable areas, undo, original and take comparison, a timing sheet and silent H.264 export.
* A separate [walkthrough](https://github.com/whyyagswhy/Keysplice/releases/download/v1.0.0/Keysplice-Preview.mp4) and [artwork kit](https://github.com/whyyagswhy/Keysplice/releases/download/v1.0.0/Keysplice-Artwork.zip) in the release downloads. The clip shown in the README plays once and has a still alternative for Reduce Motion.

The app works offline. It opens one movie at a time. Save your work by exporting a movie or copying timing before closing a clip. There is no project file or autosave. [Limits and privacy](Guide.md#limits-and-privacy)

## What was tested

On an Apple M4 with macOS 27.3, the build with Command Line Tools opened both example movies. The Xcode build passed 36 tests. A separate instrumented build passed 519 UI checks with network access blocked, including importing, changing an area, replaying, undoing edits and checking an exported take. The packaging check verified both slices, compared the extracted bundle byte for byte with the build and verified its local signature. The installer screenshot is from a read-only mount.

The release comes from the stable branch. The [performance study](https://github.com/whyyagswhy/Keysplice/blob/10wh/results/10WH.md) compares separate proposals. Its reported speedups do not describe this release. [Hardware checks still open](../NEEDS_HUMAN.md)

## Packaging from source

Only the disk image step needs the Python packages below. We used Python 3.15, GNU timeout, Xcode 27.3 and the macOS 27.3 disk tools. Run from a clean checkout in a folder where the build can create `.work`.

```sh
./script/build_and_run.sh --universal
python3 -m venv .work/packaging
.work/packaging/bin/python -m pip install ds-store==1.3.4 mac-alias==2.2.4
PYTHON="$PWD/.work/packaging/bin/python" ./script/disk-image.sh
```

The script creates its own volume under `.work`, checks the Finder layout and uncompressed files for build paths, and mounts the result read-only. It compares the extracted bundle and verifies signatures and the checksum before printing the final path. It never writes to Applications. Building the app with Xcode or the Command Line Tools requires none of these Python packages.
