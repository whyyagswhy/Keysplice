# Working on Keysplice

## Report a problem

If you can reproduce a bug in [Kinetic or File Copy](Documentation/Guide.md#try-it-in-ten-seconds), start there. A few keystrokes can be enough to pinpoint a bug. For example, "I opened File Copy with ⌘2. I pressed D, then S, then Space. When I pressed B, I expected to see the original at the same frame. The clock jumped back to zero."

[Open an issue](https://github.com/whyyagswhy/Keysplice/issues/new/choose) with your Keysplice and macOS versions, whether your Mac uses Apple silicon or Intel, and how you opened the clip. Tell us what you expected and what you saw instead.

Anyone can read an issue and download its attachments. Leave out personal clips, customer screens, full file paths and raw logs. If the bug only happens with a certain kind of clip, a small example made for the report or instructions for making one will help.

## Build and test

Open `Keysplice.xcodeproj` in Xcode with Swift 6. Select the Keysplice scheme and My Mac. To build, run the tests and open the app from Terminal, use these commands in the project folder.

```sh
./script/build_and_run.sh --build
./script/test.sh
./script/build_and_run.sh
```

The scripts look for Xcode in `/Applications/Xcode.app` unless you set `DEVELOPER_DIR`. Build products go in `.work`. You can also [build the app with just the Command Line Tools](README.md#build-from-source).

For a universal Release build, run `./script/build_and_run.sh --universal`. It builds for Apple silicon and Intel and strips symbols before signing.

## Check a change

For a control, try the shortcut and click the control itself. Check where keyboard focus lands, what VoiceOver reads and how the control looks in light and dark mode. A quick tap can work even when holding a key, pressing two keys together or repeating a movement fails.

Before timing a change to the decoder or renderer, compare the timestamps and pixels to make sure you haven't skipped a frame. The [test guide](QA/README.md) explains how to run the window checks locally. GitHub Actions is off.

## Where the code lives

| What you're changing | Where to look |
| --- | --- |
| App startup, commands and playback | [Keysplice/App](Keysplice/App) |
| Motion detection, geometry and takes | [Keysplice/Core](Keysplice/Core) |
| Reading movies, storing tiles, drawing and exporting frames | [Keysplice/Media](Keysplice/Media) |
| AppKit views, SwiftUI controls and keyboard input | [Keysplice/UI](Keysplice/UI) |
| Window checks and XCTest cases | [Keysplice/Audit](Keysplice/Audit) and [Tests](Tests) |

If you change the Xcode project, update [project.yml](project.yml) too. XcodeGen is optional. The scripts that make the demos and test clips use FFmpeg. The app itself needs neither tool.

[Release guide](Documentation/Release.md) · [Design](DESIGN.md) · [Decisions](DECISIONS.md) · [Known issues and fixes](ISSUES.md) · [Research](UNIQUENESS.md)

This repository has no open-source license.
