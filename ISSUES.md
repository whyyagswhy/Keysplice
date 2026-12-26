# Issue ledger

## Preflight

* P01. Default developer path cannot run xcodebuild. Selected the installed Xcode only for project subprocesses. Verified version and SDK.
* P02. The shell's automation utility has no Accessibility or Screen Recording grant. No prompts requested. Used a signed project-owned probe, targeted NSApplication's own queue and captured its live view tree. Observed both inputs and verified pixels. No other window captured.
* P03. The initial probe compiled in older language mode rejected its actor-isolated delegate. Enabled Swift 6 explicitly. Rebuilt and launched successfully.

## Prototype

* T01. A single compression outlier started two motion strips at frame 1. Require multiple changed pixels in the same strip. Observed first changes 12, 38 and 63 with the same fixture design. Verified D, A, S with fresh window captures in that order.
* T02. The first timed run took 2.86 s to read the MP4. A later trial reached the external launch wait limit, then finished independently after 148.79 s in the read phase. No active process remained when sampled. Cause not established. Bundled the demo, added a process deadline and phase timing. Reran at 0.138 s. The release design must include cancellable local opens and time limits.
* T03. The trial launcher first printed new-SDK deprecation warnings. Specified the intended compatible target and handled thrown tasks. Both prototypes compile with warnings as errors. The chart only measures the cached view pixels. That uncertainty helped disqualify B.
* M01. The full-scale matte surfaces exceeded the 192 MiB payload guard under whole-frame LZ4. Split frames into lossless tiles, sharing identical ones across time. The same movie now fits in 87.29 MiB of unique payload. Retain the guard for footage with little spatial coherence. This is a payload measurement, not a process footprint.
* M02. Visual inspection of the first mesh render showed the fan and gear near their boundaries and the spring undersized. Reduced orthographic magnification, lengthened the spring and reviewed six frames of the encoded movie. The composition has wider gutters and each component separates automatically.
