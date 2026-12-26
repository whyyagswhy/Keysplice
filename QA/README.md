# Local checks

Run these from the repository root on a Mac with Xcode. No remote runner, packages or credentials are involved. The optional UI harness also needs a logged-in graphical session and the `timeout` executable from GNU coreutils.

```sh
./script/test.sh
./script/build_and_run.sh --test-ui round-local
./QA/collect.sh round-local
```

The first command uses Xcode to build the XCTest bundle, then runs it with the selected Xcode's xctest. The second builds a Release variant of the real target with `KEYSPLICE_AUDIT` and the separate identifier `studio.keysplice.audit`. It opens and closes app windows and file sheets, including a full screen pass. Allow it to finish before interacting with those windows. Captures, the generated movie, private test fixtures and logs stay under `.work/Checks/round-local`. The last command makes contact sheets and a plain text readout in its Review folder. Repeating a run moves the old folder into `.work/prior`.

## What is exercised

* The app sends events to its own window and invokes menu items. It finds controls by accessibility role and label, exercises the target and checks for a state change. It also checks actual application event dispatch, including repeat suppression.
* The audit uses a private named pasteboard. Another process offers file URLs on it. Readable inputs, corrupt media, a deliberately unreadable new local file, a sparse over-limit file and simultaneous file requests all exercise the normal routing and decoder.
* On Macs with sandbox-exec the round uses a process-only network restriction. It checks that a local TCP bind fails with EPERM. The rest of the Mac is unaffected. Look for the specific offline check in the log.
* The file tests cancel standard panels, drive the real writer to a fresh URL, reopen its result and test collision protection. Confirming the macOS panel buttons is a separate exercise since they belong to a service outside the process. The separate `panels-` scenario creates a private folder containing a generated Transfer.mp4. It accepts only a selection from that folder. Check the Save location and name before confirming, then verify the new movie and the scenario's verified.txt.
* The tests simulate workspace sleep and wake notifications only inside the app. A local flag exercises the same layout and animation choices as Reduce Motion. See [physical checks](../NEEDS_HUMAN.md).
* The app caches its own views to capture UI states. macOS draws some effects and title bar material outside that cache. The window captures in [Evidence](../Documentation/Evidence) complement these images. No screen recording permission is needed to run the internal checks.

To isolate one area, replace `round-local` in the second command with `round-compare`, `round-focus`, `round-editor`, `round-input`, `round-direct`, `round-tricky`, `round-stress` or `round-sizing`. Use `round-sizing-active` to explicitly activate this app and test the pointer on Discard Take. The standard run exercises AXPress on that button so first-mouse protection stays in place. Collect sheets only for a full run. A `bench-local` run skips the UI walkthrough and goes straight to the playback and memory measurements.

## Reading a performance sample

The display probe counts distinct frames reaching the AppKit draw method. It records callback intervals and the intervals between draws. Late means longer than 1.5 times the nominal frame period. This does not measure physical scanout. The idle sample divides the process's CPU seconds by wall time, relative to one core. Memory shows physical footprint and resident size separately. The repeated swap test checks growth after the first pair, then tests for deallocation of the stage and clip data. In-process captures, framework caches and encoders all affect the footprint.

Look for PASS and check the measurements, contact sheets, stderr and the process-specific macOS log. A passing assertion cannot establish that the motion looks good. The reviews, findings and retests are in [ISSUES.md](../ISSUES.md).

## Isolating a system diagnostic

[WriterProbe.swift](WriterProbe.swift) encodes a cleared pixel buffer, cancels ten different partial writes and finishes one 600-frame control. It does not link any app code. Run the following from the project root to compare CoreMedia messages during cancellation with a successful write. Use Console with the printed process ID. The [sample log](../Documentation/Reviews/round-4/WriterProbe.txt) shows the intermittent cancellation messages on this Mac.

```sh
source script/env.sh
timeout 60s xcrun swiftc -swift-version 6 -parse-as-library QA/WriterProbe.swift -o .work/writerProbe
timeout 60s .work/writerProbe
```

## Independent sample check

The optional sample check needs Python 3 with NumPy, FFmpeg and ffprobe. From the repository root, run `timeout 90s python3 -B QA/check_example.py`. It uses the included Delivery movie, exported take and copied cue sheet. It compares sampled RGB data in every output frame with the scheduled source picture in each area and checks that the background stays still. This path uses neither the app's decoder nor its compositor.
