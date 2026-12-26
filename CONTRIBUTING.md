# Working on Keysplice

For a bug report, start with [a bundled movie](Documentation/Guide.md#try-it-in-ten-seconds) if possible. Include the macOS version, whether the Mac is Intel or Apple silicon, how you opened the movie, and the exact keys you pressed. For example, “In File Copy, I pressed D, S, Space and B. The checkmark moved but the progress bar disappeared.” Include the expected and observed results.

Issues and attachments are public. Leave out personal recordings, customer screens, full paths and unfiltered logs. If an example needs a special input, a short synthetic clip or instructions for generating one are useful.

## Local checks

Open `Keysplice.xcodeproj` in Xcode with Swift 6. Select **Keysplice** and **My Mac**. The command line equivalents are

```sh
./script/build_and_run.sh --build
./script/test.sh
./script/build_and_run.sh
```

The build script uses `/Applications/Xcode.app` unless you set `DEVELOPER_DIR`. Results go under `.work`. The separate [Command Line Tools build](README.md#build-from-source) needs no Xcode project. Use `./script/build_and_run.sh --universal` to produce both Mac architectures with Release symbols stripped for distribution.

Before changing a control, exercise both its shortcut and the matching pointer action. Test keyboard focus, VoiceOver labels and both appearances. Compare a fast tap, a held key, a chord and a retrigger. For work in the decoder or renderer, check the same source timestamps and pixel output before comparing timings. [The local UI guide](QA/README.md) includes the commands for a full run. GitHub Actions are disabled.

## Source map

| Area | Files |
| --- | --- |
| App lifecycle, commands and playback | [Keysplice/App](Keysplice/App) |
| Motion analysis, geometry and takes | [Keysplice/Core](Keysplice/Core) |
| Video input, tile storage, rendering and export | [Keysplice/Media](Keysplice/Media) |
| AppKit stage, SwiftUI controls and keyboard | [Keysplice/UI](Keysplice/UI) |
| Window exercise and XCTest coverage | [Keysplice/Audit](Keysplice/Audit) and [Tests](Tests) |

Keep the checked-in Xcode project and [project.yml](project.yml) aligned. XcodeGen is optional. The demo generators and fixture scripts use FFmpeg. Neither is an app dependency.

[Release checklist](Documentation/Release.md) · [Design](DESIGN.md) · [Decisions](DECISIONS.md) · [Previous issues](ISSUES.md) · [Research](UNIQUENESS.md)

This repository does not currently include an open-source license.
