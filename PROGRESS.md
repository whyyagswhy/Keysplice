# Work log

Read newest entries last. Times in UTC, 26 December 2026 unless marked.

## 02:17 · Preflight tools
Started in an empty project directory. Initialized a separate local Git repository here. macOS 27.3 arm64. 412 GiB available. Swift 6.4.4 and macOS 27.3 SDK respond. Xcode 27.3 (27C47) works with a per-command DEVELOPER_DIR since the active developer path selects Command Line Tools. XcodeGen 2.49.1 installed. No global settings changed. Peekaboo reports neither Accessibility nor Screen Recording. Skydive not on PATH. Next, exercise a small self-contained AppKit app and check web access.

## 02:18 · Preflight complete
Web search returned the requested [Skydive repository](https://github.com/PallavAg/skydive-mac-cli) and usage page. No external agent or account needed. The referenced scour-the-web file was absent from the local skill folders. Used its archived skill text from the skill lookup for discovery and source checks. A Swift 6 AppKit probe compiled, signed locally, launched with open and exited. One attached screen. A real NSButton received a window-local down/up pair and Return through NSApplication's event queue (2/2). Opened the [780 × 384 capture](Research/Preflight/Window.png) from the running window and confirmed its count. This avoids global automation or screen permissions. The first Swift pass needed explicit Swift 6 main actor semantics. Next, generate ideas and search for equivalents.

## 02:21 · Divergence
[42 raw ideas and six hypotheses](Research/Ideas.md) recorded before the market scan. Next, search for behavior, tools and substitutes, keeping an auditable log. Known constraint is a single physical display.
