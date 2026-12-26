# Keysplice 1.0.0

[Download for macOS](https://github.com/whyyagswhy/Keysplice/releases/tag/v1.0.0) · [Play your first clip](Guide.md) · [Build locally](../README.md#build-from-source)

The download includes Apple silicon and Intel builds for macOS 14 or later.

Keysplice has an ad hoc signature. Without a Developer ID signature and Apple notarization, macOS may prevent it from opening. You can [build it on your Mac](../README.md#build-from-source) with Swift 6 without changing your security settings. [How Apple checks downloaded apps](https://support.apple.com/en-us/102445)

## Install the disk image

1. Download `Keysplice-1.0.0-universal.dmg` from the release page.
2. Open it, drag Keysplice onto the Applications shortcut and eject the disk image.
3. Open Keysplice from Applications. Press D to twist the blue plates.

![Keysplice on the left and the Applications shortcut on the right in Finder](Install.webp)

To check the download, save the matching `.dmg.sha256` file next to the disk image. Run this command in that folder.

```sh
shasum -a 256 -c Keysplice-1.0.0-universal.dmg.sha256
```

`OK` means the file matches the published checksum. The checksum doesn't tell you who signed the app.

## What's in 1.0.0

Start with either demo or open a clip from Finder. Keysplice finds up to four movements in the picture. Play them together or tap a key again to restart just that part. If Keysplice groups two movements together, draw separate boxes in Areas. You can undo a change or press B to see how your take compares with the original.

The app works offline and opens one movie at a time. **Export before you close the clip.** You can save a silent H.264 movie or copy a timing sheet. There's no project file or autosave. [Limits and privacy](Guide.md#limits-and-privacy)

The [16-second walkthrough](https://github.com/whyyagswhy/Keysplice/releases/download/v1.0.0/Keysplice-Preview.mp4) and [artwork kit](https://github.com/whyyagswhy/Keysplice/releases/download/v1.0.0/Keysplice-Artwork.zip) are separate downloads. The shorter preview in the README plays once. With Reduce Motion on, you'll see a still image.

## What I tested

I played both demos on an M4 Mac running macOS 27.3. I tried the Xcode build, the standalone Command Line Tools build and the Intel version under Rosetta. [Checks that still need another Mac or a person](../NEEDS_HUMAN.md)

All 36 tests passed. With network access blocked, a separate test build passed 519 checks in the app window. Those included opening a movie, moving a box, replaying a take, undoing edits and checking an exported movie.

I mounted the finished disk image read-only to take the Finder screenshot. The packaging script checked both architectures and the local signature. The app inside matched the build byte for byte.

The [performance study](https://github.com/whyyagswhy/Keysplice/blob/10wh/results/10WH.md) measures changes on five separate branches. Version 1.0.0 doesn't include them.

## Packaging from source

You only need Python for the disk image. I used Python 3.15, GNU timeout, Xcode 27.3 and the disk tools in macOS 27.3. Start in a clean checkout where you can create a `.work` folder.

```sh
./script/build_and_run.sh --universal
python3 -m venv .work/packaging
.work/packaging/bin/python -m pip install ds-store==1.3.4 mac-alias==2.2.4
PYTHON="$PWD/.work/packaging/bin/python" ./script/disk-image.sh
```

The script mounts a temporary volume under `.work`. It checks the Finder layout and scans the uncompressed files for local build paths. It then mounts the finished image read-only, compares the extracted app with the build and checks the signatures and checksum. The last line gives you the path to the disk image. Nothing goes into Applications.
