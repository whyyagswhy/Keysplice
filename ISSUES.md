# Issue ledger

## Preflight

* P01. Default developer path cannot run xcodebuild. Selected the installed Xcode only for project subprocesses. Verified version and SDK.
* P02. The shell's automation utility has no Accessibility or Screen Recording grant. No prompts requested. Used a signed project-owned probe, targeted NSApplication's own queue and captured its live view tree. Observed both inputs and verified pixels. No other window captured.
* P03. The initial probe compiled in older language mode rejected its actor-isolated delegate. Enabled Swift 6 explicitly. Rebuilt and launched successfully.
