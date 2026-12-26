# Work log

Read newest entries last. Times in UTC, 26 December 2026 unless marked.

## 02:17 · Preflight tools
Started in an empty project directory. Initialized a separate local Git repository here. macOS 27.3 arm64. 412 GiB available. Swift 6.4.4 and macOS 27.3 SDK respond. Xcode 27.3 (27C47) works with a per-command DEVELOPER_DIR since the active developer path selects Command Line Tools. XcodeGen 2.49.1 installed. No global settings changed. Peekaboo reports neither Accessibility nor Screen Recording. Skydive not on PATH. Next, exercise a small self-contained AppKit app and check web access.

## 02:18 · Preflight complete
Web search returned the requested [Skydive repository](https://github.com/PallavAg/skydive-mac-cli) and usage page. No external agent or account needed. The referenced scour-the-web file was absent from the local skill folders. Used its archived skill text from the skill lookup for discovery and source checks. A Swift 6 AppKit probe compiled, signed locally, launched with open and exited. One attached screen. A real NSButton received a window-local down/up pair and Return through NSApplication's event queue (2/2). Opened the [780 × 384 capture](Research/Preflight/Window.png) from the running window and confirmed its count. This avoids global automation or screen permissions. The first Swift pass needed explicit Swift 6 main actor semantics. Next, generate ideas and search for equivalents.

## 02:21 · Divergence
[42 raw ideas and six hypotheses](Research/Ideas.md) recorded before the market scan. Next, search for behavior, tools and substitutes, keeping an auditable log. Known constraint is a single physical display.

## 02:26 · First disproof pass
Logged six sets of ten distinct web queries, six independent Product Hunt queries and follow-ups on optical measurement, icon recognition and proofing. Exact behavioral hits rule out A, C, D, F and the tempting E. SlimSnap's browser proof actually runs OCR twice, which its main product page alone did not reveal. More than one source per promising idea matters. B survives narrowly. Now checking alternatives about changes across space and time. [Query register](Research/Searches.md).

## 02:30 · Narrowed to two
Completed [prior-art comparisons](UNIQUENESS.md). Extended the search to 172 web searches plus 11 Product Hunt queries. A passive signal inspector, masked time shift and ordinary video sampler each have precedent. The second finalist turns separate movements in one flattened clip into keys for performing a new interaction rhythm. Next, test actual material sampling and actual motion separation with keyboard input in running prototypes.

## 02:40 · Phase 1 complete
Ran both AppKit trials and opened the six window captures. Fixed premature motion starts and addressed a slow open with a bundled clip and watchdog. [Results](Research/Trials/Result.txt). The selected app is Keysplice. See the bottom of [UNIQUENESS.md](UNIQUENESS.md). Next, render three distinct visual directions and choose the instrument that makes this interaction immediately readable. Use two compilation jobs at most and keep focus local to our windows.

## 02:43 · Private project
The user requested a private GitHub repository and local-only CI. Verified personal ownership and private visibility for [whyyagswhy/Keysplice](https://github.com/whyyagswhy/Keysplice). Disabled GitHub Actions and verified enabled=false on the empty repository before the first push. Build, tests and temporary capture data stay local. Next, the three visual studies.

## 02:44 · Design criteria
[Design brief](DESIGN.md) started. First private push verified against local SHA 96efab0, with zero Actions runs. Three candidate compositions in progress. Known constraint from the trial is long media preparation under contention. Plan a bounded worker and a bundled start.

## 02:48 · Phase 2 studies compared
Rendered and visually inspected [Sequence](Design/Studies/Sequence.png), [Console](Design/Studies/Console.png), [Folio](Design/Studies/Folio.png). Chose Console for the physical mapping and clear invitation to play. Next, make a flattened kinetic example and prove the full key-to-picture path before adding secondary actions.

## 02:54 · Physical study and decoder
Implemented an offline [mesh renderer](Design/Kinetic/Sculptures.cpp) and generated a 1728 × 576, 60 fps, 168-frame [movie](Keysplice/Resources/Kinetic.mp4). Inspected pose and frame sheets, corrected the breathing room and spring scale. Replaced per-frame compression with shared 64-pixel tiles. The command-line probe read the movie in 0.658 s (87.29 MiB compressed payload), found four separate regions with first frames 9, 37, 68, 97 and expanded all 168 frames. The independent prototype clip gave three regions at 11, 37, 62. Next, connect inputs and layered playback in the real app.

## 03:00 · Signature moment first
The real Xcode target launched from .work/Audit/Build/Products/Release/Keysplice.app. The audit build dispatches window-local NSEvents and caches only its own rendered window. Observed the blue plates in isolation then a fan/gear chord, yellow spring and blue retrigger, followed by replay, undo, redo and a window-only light appearance. Opened all seven captures. Logged launch, title and alignment problems. Next, check fixes and expand the interaction into an editing and sharing loop.

## 03:03 · First verified instrument
A second run in its own folder passed with D, A+F, S+D and two undo states. New destinations avoid a blocked open on a pre-existing test log. Reviewed titlebar, labels and corrected spacing. Release build succeeds with no warning lines locally. No credentialed services. Next, import, area correction, timing copy, export, and app commands.

## 03:06 · Export engine
Implemented shared playback/export composition, timing text, file choice and a temporary-file writer. QA/ExportProbe.swift used a repeated key and a two-key chord. The MP4 decoded to the expected 109 frames at 60 fps. Worst frame mean absolute RGB error was 1.352 out of 255 on every seventeenth pixel. A second write to the same path was refused. Next, integrate the area editor, score and commands into the UI, then retest these paths through actual user controls.

## 03:10 · Editing and commands build
Hooked up the drag destination, macOS menu routing, area editing, frame stepping, source/take score, copy/export controls, guard against losing takes, cancellation, idle/sleep handling and status panels. A fresh build and the seven-scene smoke sequence passed again. Integration is not yet verification of individual controls. Next, exercise every control against its observed window geometry, verify shortcuts and test an independent UI recording, not only the kinetic demo.

## 03:16 · Control study
Captured the actual menu list and accessibility tree, timing sheet on an isolated pasteboard, area controls, help, close confirmation, empty and loading states. First mouse-driven pass hit the right key and toolbar commands. The area move and score drag had no effect in this test. Changing event spacing and window movement didn't help. The rebuilt native pointer surface is next. Corrected two unknown accessibility roles and verified them as AXSlider and AXImage.

## 03:17 · Pointer interactions verified
Two passes with actual AppKit events moved an area and scrubbed the original. Added explicit checks for down, copy, editor, movement and playhead events. Confirmed only one of the system's two Full Screen entries was visible. No warnings or stderr output in the retest. Next, strengthen the playing feedback, then build a second test from a realistic interface motion.

## 03:19 · Traces and readouts
Inspected the new playing traces, matched guide lighting, real millisecond cues and the smaller drop and replay hints. The live chord showed separate blue, orange and green progress with S held. The score uses darker inks in the light appearance. Next, add the independent interface clip, check window extremes and retest the transport fixes with assertions.

## 03:24 · Second movie and window sizing
The copy study generated and verified a real local file copy from the project's own fixture. Its recorded UI occupies 109 KiB. Viewed four frames and measured three automatic areas in 0.242 s. The small-window study found an audit crash, then a real issue. NSHostingView set the minimum to (0,0) after installing the content despite the window's requested minimum. The harness now diagnoses that instead of trapping. Next, test a view-declared minimum, the alternate demo and switching directly from the original to a take.

## 03:26 · Layout study complete
Replayed the interface in order D S A and watched the green check before any progress. Switched from original to replay with two clicks. Opened all ten captures including light, dark, minimum, large, help and editing. Fixed a wrapping name and guide alignment and verified the retest. Next, draw and package the Dock icon, then build the automated correctness suite and scripted acceptance passes.

## 03:29 · Icon and build
Drew four Dock concepts and four refinements. Compared at 340 and 64 px. Chose a dark recess in an ivory key. Generated the 1024 master and ten ICNS representations. Fixed missing icon metadata found by a real NSWorkspace probe. The clean path draws the correct icon. Ad hoc signature checked. Release build succeeded, no warnings. Next, automate the geometry, signal, decode, timing, media and export invariants. CPU usage and all user-facing interactions still need full-round checks.

## 03:34 · Automated correctness
Generated tiny, local fixtures with known geometry, motion and duration. The first 16 tests failed six assertions in the portrait case only. Compared the four colored corners independently. After converting the display transform and adding tile and signal coverage, 19 tests pass in 5.35 s, including the original failed assertions. Xcode's IDE test runner could not read the project bundle here. The same bundle runs directly with xcrun xctest. Next, verify compositing against pixel truth, export safety and round trips.

## 03:36 · Decode, composition, export
The full suite now has 26 tests. Added every-pixel checks for waiting, simultaneous, restarted and held regions, protection of pre-existing files, actual cancellation, bad input, silence and timing-sheet delivery. Found and fixed a color-matrix mismatch on a small rotated MP4. All 26 passed in 8.83 s. Next, test the native Mac panels and background-safe window actions before repeating them in the full acceptance runs.

## 03:39 · System sheets
Verified the actual Open and Export sheets opened by keyboard and buttons. Their Cancel actions kept the same clip and take. Standard panels use NSRemoteView. Three selection paths did not expose a selected URL before dismissal. The suspected foreign Save path was refused. Added extra project-only checks at the audit callbacks and will test the system OK actions. A thumbnail tool now assembles only project-window captures for visual inspection.

## 03:52 · Verified native Open and Save
An existing, authorized Cua driver had Accessibility and display access even though the shell's automation tool did not. Used only the window-bound session. External AX selected the generated Transfer.mp4 inside the panel. The Save sheet's initial visible destination differed from the requested one. Navigated its folder browser to the isolated project test folder and checked each selection. Confirmed the proposed URL and displayed name before pressing Export. Decoded the new file in the app, verified the matching count and inspected 87 frames / 60 fps / 1536 × 576 / no audio with ffprobe. Opened the actual native sheet and post-export window captures. The Cua session has ended. Next, build repeatable real-window tests for all remaining controls, stress, frame pacing and the five rounds.

## 03:54 · Display link and idle baseline
The in-window playback test saw 168/168 source frames, 110/110 take frames and 168/168 after five clip swaps. All hit draw(). The 95th percentile callback interval was 16.69 ms on this run. Idle CPU was 0.049, 0.073 and 0.052% of one core. The display link stopped each time. Five warm reload pairs used 300.8, 305.2, 307.7, 303.5 and 302.9 MiB physical footprint. After unloading, 235.7 MiB remained, including test and framework caches. Check actual tile lifetime next. Inspected the [23 sampled frames](Documentation/Evidence/Playback.jpg). Further work covers the comprehensive UI harness and testing under load.

## 03:57 · Walkthrough instrumentation
Named in-window controls and menu dispatch now supply a repeatable performance and editing path. Added region placement at normalized positions, control-role checks, scoped URL pasteboards and weak frame references for the next memory pass. Swift 6.4 objected to unmutated local weak variables under warnings-as-errors. Used two weak observation objects instead. This is harness calibration, not a counted round.

## 04:01 · Editor and keyboard measurements
The independent editor path passed, including actual moves, corner resize, reversed drag, tiny and overlapping boxes, motionless region rejection, undo, redo and re-detection. Keyboard generation fixed the observed Redo problem. Reviewed all 9 editor captures. Changing draft areas left old cues on the ruler. Implemented a reusable draft analysis and added checks. Also changed the Help binding to match the keyboard's shifted slash. Retesting.

## 04:06 · Import, export and timing
The editor now immediately shows a changed draft, verified with an empty score and a two-region manual score. The writer round trip passed. Cancel, export progress, silent size and duration, overwrite rejection and recovery all worked. Reviewed the drop zone and 17 further file captures, including oversized, rotated, unreadable, variable-frame-rate and Unicode cases. Their content centered correctly. Still investigating the confirmation click in a background window and sandbox diagnostics during test drops. Next, test rapid input, cancellation and sizing.

## 04:11 · Stress and windows
Held keys, auto-repeat suppression, 32 rapid clicks, 128-hit overflow recovery, ten-second wrap, background cancellation, simulated workspace sleep and wake, and an in-process Reduce Motion override passed. Reviewed every layout from 730 × 578 to 1960 × 905 points. About, Zoom, Minimize, restore, Hide and actual macOS full screen and return worked. The standard About icon was stale. Testing an explicit application icon. AXPress reached the destructive button. Import retest with a cross-process file board produced no extension errors. Weak probes released both edge tiles and the display surface after five clip pairs. No counted rounds yet. Next, more keyboard and pointer checks.

## 04:15 · Rehearsal passed
The combined trial finished normally, with 363 logged checks and 67 window images. All 168 source frames, 109 remixed frames and 168 warmed frames were observed in draw. Explicit About options fixed the missing icon. Verified Discard with an external, window-only Accessibility press, with internal AXPress and with the new Command-D. Return and Escape preserve the take. Checked unified logs. A standalone AppKit/AVFoundation program reproduced the automatic connection, power statistics and libxpc messages on this host. A cross-process pasteboard resolved the stderr extension issue but unified logging still has some file URL diagnostics. Next, add offline and animation measurements and test the native service handoff in formal rounds.

## 04:18 · Network denial and key travel
Saved and pushed c9b81f7 after verifying the private repo still had Actions disabled. The test-only profile denied a local socket bind with EPERM, without changing network or system settings. Imports, including the failure list, passed under that profile. Added a 21-image sequence centered on the third key and inspected it. Two strikes interrupted the spring, both arrived, and Escape restored the previous state. The overlay revealed a brief first-cue crossfade. Next, include these checks in round 1 and fix it.

## 04:19 · Acceptance 1 started
All 26 core tests passed in 18.68 seconds. The fresh running app also verified the process-only bind restriction. File panels and all the bad-input recovery paths have passed so far. Collecting first-run, editor, file, stress, transport, draw and physical key samples as separate contact sheets for review. Known issue is the moving cue label.

## 04:24 · Round 1 observed and reviewed
The app logged 366 checks. The next launch opened and exported the independent copy through real macOS file panels. Verified 87 video frames and silence. Inspected every capture, recorded ten design issues and the no-instructions walk in ISSUES.md. The live gesture is fun but comparing exact timing was too hard. Redesign the ruler and retest, including time differences between two unequal-length movies. [First review](Documentation/Reviews/round-1).

## 04:26 · First redesign
The ruler now identifies what it is measuring and can flip between a take and its source. Wrote a boundary test and a running interaction that freezes a replay, crosses to the short end and restores the initial time. Also separated the cue type from the spring, added a recording-only red indicator, strengthened guide tags, named Copy Timing and improved the drop, scale, no-motion and over-limit messages. Checking the rendered changes.

## 04:31 · Gesture and native shortcuts
The comparison study and its boundary and replay checks passed. The new immediate press is visible in the next key crop. The menu-item checks for Command-W, Command-Q with an unsaved take, Command-M and Command-H succeeded. The full-screen shortcut probe identified a system-modified menu item. Checking the actual menu with the audit window as receiver. Improved key capture scheduling under load. Prepared the first README and physical verification list.

## 04:31 · Native screen retest
Using the real View menu confirmed Globe-F entered full screen and Control-Command-F exited. Title and geometry matched both states. The next run repeats the full walkthrough including the new comparison and key-release checks.

## 04:33 · Acceptance 2
The 27-test suite, including the new comparison test, passed in 39.48 s during a busy period. The live run passed the same-time menu, button, B shortcut, shorter-side hold and longer-side restoration. The observed shortcuts now go through the real full-screen menu and targeted copies of standard command items. Watching the remaining checks and measuring draw calls independently.

## 04:38 · Round 2 observed and reviewed
Reviewed all 116 captures plus the four panel host windows. Both native equivalents worked, the independent service export contained 87 video frames, and no measured frame was missing. One late display callback while the Mac was busy. The 10-part critique and independent first-use walkthrough are in ISSUES.md. Next, reproduce two suspected bugs, improve contrast and accessibility, and support starting from a Finder movie.

## 04:40 · Stacked regions and keyboard regression
Reproduced both suspected bugs in the running app. Captured the missing A tag and the S key still pressed 290 ms after release. Added position, edge and dense-layout tests, revised spoken descriptions, protected smaller cue text, fixed modifier handling and disabled the scrub cursor while recording. Rechecking those exact cases. Also changed the audit pasteboard writer to remain available during consumption.

## 04:44 · Crowded layout verified
The two failing cases now pass. Checked both release modifiers, the four visible tags, spoken movie and key labels, idle and recording symbols, ruler, and comparison direction. All 30 tests passed in 11.39 s. File inputs passed through the second process with no errors for ordinary files. Next, add the direct movie opening path and test blocked and cold launch behavior.

## 04:46 · Open With
The native app cold-launched with Tests/Fixtures/Steps.mp4, reported four regions, showed the expected file, and exited. It is newly listed as a viewer and is not the MP4 default. A separate run passed unsaved take, active area draft, repeated open, multi-selection, guide and during-load behavior. The cached view image of a native NSAlert misses its material and button label. Check it through the window server before accepting.

## 04:49 · Direct-open regressions complete
Verified the sheet through the window server. A test-only read of an additional file inside Documents timed out in CoreMedia's open call. Rechecked with the document passed explicitly through LaunchServices and a separate bundled supersession test. Both passed. The ordinary offline run with both local fixtures passed too. No global permission changes. Next, extend checks for active dialogs, keyboard focus and breakpoint sizes, clean up the early probes, then run the third full round.

## 04:52 · Breakpoint inspection
At 815 pt Kinetic disappeared into an ellipsis while the smaller 814 pt window showed the whole name. Separated the return of the brand mark and the longer control labels. Added a width assertion and three more visual probes. Native guards during pending choices, dialogs and export passed. The focus ring appeared around the timeline, and arrows stepped as expected. Removed two early layout diagnostics superseded by named-control tests.

## 04:54 · Keyboard and modal confirmations
The seven boundary widths, active key event dispatch and actual three native alert buttons passed in fresh processes. Captured a stale “Export in progress” after the status had already changed to success in the dimmed window. Next, change the wording to remain true throughout and inspect it on a real short export. Keep the application code and exercise code easy to navigate.

## 04:55 · Acceptance 3
Inspected the three real system alerts after the wording fix and confirmed the export by decoding it. Formatted Swift sources and described the local walkthrough and performance measures in QA/README.md. Release audit built without warnings. All 30 automated tests passed in 14.82 s. Starting the third full run on this build, including all seven header widths. The private remote was last checked at 5f7c71c with Actions disabled.

## 05:01 · Round 3 observed and reviewed
All 433 live assertions passed, plus the second native panel launch, fresh 87-frame export and round trip. Opened all contact sheets. Both original passes lost one frame in a 29.6 ms callback. The take was complete. Logged 10 priorities, first-use observations and two harness concerns in ISSUES.md. Next, reproduce guide clicks and inspect display timing. Three complete rounds are archived. At least two full rounds remain.

## 05:03 · Two targeted reproductions
In round-tags1 a pointer press directly on A went to the empty host. Added tests for all four letters, their hidden state, and a hover render. In a separate four-pass playback test the first movie missed frame 38 and the third missed frame 3. Both match late callbacks. The second had one late callback yet drew every frame. Test presentation time separately from event receipt time. Started the fixes for label targeting, portrait margins and the short progress bar.

## 05:06 · Clock and controller retest
The first guide-click test failed, the second hit each marked movement once and ignored clicks when hidden. Inspected the shared hover and actual pressed letter. All four display-clock runs drew 168/168 frames, including two runs with late callbacks. All 34 tests passed in 25.05 s. The core build is clean. Checking visible renderer progress and the timing sheet against the file-copy export, then retesting the input and editing states.

## 05:08 · File and editing retests
Separate Release runs passed rendering, timing-copy, collision handling, unreadable and malformed input recovery, rapid editor commands and gestures. Opened the visible render progress, export, portrait, failed file and editor screenshots. The private repository is verified through 38a75e1. Next, clarify the developer handoff and cover Cancel by mouse on a long export before acceptance 4.

## 05:09 · Export interruption
The additional mouse click on Cancel stopped a nine-second take. No final or temporary file remained. Undo brought back the previous timing. The next attempt exposed a real AXProgressIndicator, exported, decoded, copied the timing including total frame count and withstood an attempted overwrite. Running core tests again before round 4.

## 05:10 · Acceptance 4
All 34 tests passed in 16.43 s. Started the full offline process at 9b26ab7. In this run look at actual control positions across window sizes, accessibility, key and movie images, the new progress and failure states, source pacing, and the paired timing and MP4 outputs. No active known blocker.

## 05:15 · Round 4 review
The offline pass completed 454 checks. Read the eight image sheets, the logs, and a closer view of the opening, small editor and guide. A separate Open and Save service run selected the generated project movie, wrote the requested filename inside its test folder, reopened it and checked all 87 frames. FFprobe confirmed one 60 fps video track. Added an example export and an independent decoder check. Reconstructed the expected pictures from the copied cue times and compared samples on every one of 117 frames. No discrepancy above a mean of 1.38 levels per region on a 0 to 255 scale. Next, isolate the writer diagnostic, inspect memory in a fresh process and improve precision and draft handling.

## 05:18 · Targeted checks
In round-tags3 the S rectangle remained visible with G off. In round-editor5 Close ended the area editor and discarded a changed rectangle, as suspected. The minimum size with a take still showed all three captions. Comparing the focus log by its modification date caught a previously run test name. Used round-focus3 to confirm the new direct accessibility increment and decrement each moved one frame. Two writer runs logged a CoreMedia message within milliseconds of clicking Cancel. Added a minimal writer experiment for comparison. The first build of the draft guard rejected an optional window in the accessibility post. Unwrapped the window and rebuilding.

## 05:19 · Draft guard and hidden guides
Both original failures passed after fixes. Checked the new dismissal message with a take at 730 pt, unchanged key feedback over a clean movie, cancellation of changed boxes, Done and Quit without a take. A standalone writer experiment reproduced -12780 between cancelWriting entry and return using only an empty buffer. The normal 600-frame control had no such diagnostic. The export guard is being tested through temporary file removal.

## 05:20 · Export guard retest
Round-writer9 passed with the new interruption guard. Verified the cancellation acknowledgement by eye, the absence of a partial file, the retry's decoded duration and collision protection. Added the independent AVAssetWriter experiment and a filtered log. Next, connect exact cue navigation to the visible and copied frame number.

## 05:22 · Keyboard precision
Added previous and next cue menu items and Option arrows for distinct start times. Added a zero-based readout, shorter timing sheet table and help rows. The first instrumented comparison raised AXUnknown for the readout. Changed its role, added a value assertion, and launched the retest. Playback and editor shortcuts will be checked again before the fifth walkthrough.

## 05:23 · Precision retest
Round-compare7 passed. Both menu shortcuts matched, the cue readout showed A and F together at frame 20, and the time element returned AXStaticText with an explicit frame zero. Jumping, comparing, stepping, playing from the top and interrupting with an earlier cue all passed. Checking the editor, widths, help and updated test bundle.

## 05:24 · Acceptance 5
35/35 tests passed in 25.14 s. The editor and size passes succeeded, including the full guide in the smallest window. All internal Markdown links and the physical checks list matched. Starting the fifth complete offline walkthrough. Verify the new timing sheet against a fresh three-key export, review every contact sheet and repeat the macOS panel exercise.

## 05:25 · Fifth walkthrough in progress
Private main verified through 0ae7110 with Actions still disabled. Checked the small caption colors against the shell. The first version of the cue label used the bar colors, leaving the dark red and the light yellow and green below a 4.5 to 1 target. Prepare a palette regression test and use separate inks for those letters. The fifth run has reached its macOS window checks.

## 05:29 · Round 5 reviewed
Inspected 96 windows, 46 sequence images, all logs and the four panel hosts. 490 checks passed. The additional native panels confirmed the exact project location for Open and Save. Verified 87 silent frames. The current three-key sample from round 5 contains 116 frames and the new table. Its independent comparison passed. A new palette test failed on three small caption combinations, then passed after the lettering change. Next, make the practical example visible on arrival, check narrow and full-screen surfaces, retest the colors and run another full pass.

## 05:30 · Visibility refinements
Added direct demo switching to the title bar, revised menu wording, separate playback values for accessibility, visual-change help and a narrower comparison hint. Added a full-screen alignment check, a four-digit coordinate check and tests for switching demos with a take in progress. Running targeted builds before the next full acceptance.

## 05:31 · Narrow and full-screen retests
Round-compare8, round-editor8, round-screen4 and round-writer10 passed. Checked the stopped time, cancellation symbol, four-digit positions, full-screen margin, and live finish hint by eye. An inactive mouse click on the destructive action in the demo switch did not activate it. Running a separate scoped confirmation with the window active. No user files involved.

## 05:32 · Active-window discard verified
The app and target window reported active and key. A pointer click on Discard Take worked and switched examples. All nine widths passed and the light cue went to frame 36. The test avoids changing macOS first-mouse behavior. Next, run the complete test bundle and sixth acceptance walkthrough from this build.

## 05:32 · Acceptance 6
36/36 tests passed in 11.43 s. The server's Git ref matches 556bcde, the repository is private, Actions are off, run count zero. The commits API initially returned the previous ref right after pushing. Confirmed with ls-remote. Started the sixth offline walkthrough, sheet collection and independent movie check.

## 05:33 · Clean build preparation
The sixth instrumented run has passed the basic, comparison, editor and file stages. Its independent movie check will use the actual three starts from the run. A clean local clone at 556bcde is queued after the display measurement so the compiler does not affect frame pacing. It will build the uninstrumented application for the production gallery.

## 05:35 · Sixth walkthrough
519 checks passed. Compared 103 windows, 23 actual key poses and 23 movie samples. 445/445 frame indices reached AppKit draw with no late display callbacks. The largest draw gap measured 25.50 ms. Measured 0.047% and 0.062% of one CPU in the last two idle samples. The warmed pair footprint changed by 2.4 MiB. Both release checks passed. The independent reader checked 117 frames of the latest export. The clean clone at 556bcde built Release without warnings and passed local code signature and movie comparisons. Completing the sixth separate file-service run and release gallery.

## 05:36 · Native service and critique complete
The sixth service run saved a silent 87-frame H.264 movie and reopened it. Confirmed the project folder, filename and stream with a separate reader. Completed the ten-part design review and first-use walkthrough. The sixth pass found no new functional or visual blocker. Next, launch the normal app from the clean checkout to verify the production window and gather the final screenshots.

## 05:43 · Production captures
Launched the actual arm64 Release at its exact path in the clean checkout. Captured its active window in graphite, then relaunched with a process-local light appearance. Both quits succeeded. Verified an A and F chord on frame 8, both versions on frame 21, and File Copy with the same timing as the 116-frame sample. Captured the held F key and keyboard edits to S. The screenshot and key-post preflights on the local helper returned true without a settings change. First attempt at an optional movie of that one window failed in graphics initialization in the separate helper. Initializing AppKit there and checking the second attempt.

## 05:46 · Production gallery
Reviewed all 14 window screenshots and the 24-frame contact sheet for the silent demonstration. Both the before and after pairs have matching frame clocks. Verified the 960-frame constant-rate local preview by full decode. Quit the production process with Command-Q. Linked the gallery, export and test results from the README. Next, verify the tracked documents and build, test, package and launch again from a clean checkout.

## 05:47 · Packaged release
Clean clone f7cd31e built Release and passed 36/36 tests in 8.9 s of test time. Both builds were warning-free. Git status stayed clean. The local bundle passed strict signature verification before and after ZIP extraction. The archive test and recursive comparison passed. Checked the rendered NSWorkspace icon. Launched dist/Keysplice.app, confirmed four areas, played a chord and compared frame 22. Reset and quit. Verified 116 frames with the independent decoder. GitHub private main matched, Actions off with zero runs.

## 05:48 · Reopen and final delivery audit
Reopened the sample MP4 from macOS in the packaged app. Three fresh regions. Option-Right advanced from D on frame 0 to S on 29 to A on 61. Retimed it again, compared frame 51 in the real window and quit. [Receipt and screenshots](Documentation/Verification/README.md). No new app issue. README includes the outstanding physical checks. The only changes since the clean build are this documentation and evidence. The last build, test, package and launch with the receipt included are logged beside the local app in dist/VERIFY.txt so the commit being checked stays unchanged.

## 06:07 · 10WH baseline and worktrees
On 06d0f2a, measured loading, source image assembly, comparisons, memory retention and area queries. Timings and sizes in [the win hunt](10WH.md). Separate survey agents use the unchanged source and serialize timed work. A focused agent owns the motion branch. The next checks use actual Deck commands and a production window offline. The earlier review’s missing physical hardware is still unavailable. Final PRs will target main individually. No changes to the delivered app or remote CI.

## 06:14 · Baseline coverage
Found independent costs during repeated-frame import, playback and area editing. Separate implementations are underway on 10wh/holds, 10wh/playback and 10wh/motion. The first playback trial compared 480 source frames byte for byte and reused 465 images. Also measured a screen recording of this app, multiple 128-hit performances, three process launches and offline load and export under disruption. [Measurements and limits](10WH.md). No network or account operation warrants a change. The branch for the ruler is reserved for a separate trial. Next check baseline/candidate pairs in the running window and review memory bounds.

## 06:17 · PR 1
[Reuse exact source images](https://github.com/whyyagswhy/Keysplice/pull/1) targets main at 071abb9 on 10wh/playback. 38 tests, 4,131 complete image buffers compared. A 480-frame source preparation pass measured 2,129 → 58 ms on the second run. Repeated comparisons improved on the demos. Continuous motion varied from 0.93× to 1.03×. One extra retained source image is the tradeoff. Updated [running rank](10WH.md). The private repository reports the PR open and mergeable with the requested first line and zero Actions runs. Next, measure the actual controllers and display cadence against the release side by side.

## 06:26 · Playback and scheduling checks
Ran two full A B B A comparisons of 06d0f2a and [#1](https://github.com/whyyagswhy/Keysplice/pull/1), one driving 96-command trials and another playing original clips through the actual window. Each full run drew 1,136 distinct expected frame positions across four clips. CPU savings on holds were 61.5%. Recording cost 10% more CPU in this pair, so a separate one-clip run is queued. The background-priority selection test matched checksums and reduced the large sparse drag step from 7.27 ms to 10.35 µs. Checked 153,600 rectangular sums against direct arithmetic with zero mismatches. The new ruler probe and a separate take-render worktree are active. Next finish the fresh Git archive comparison and recheck adverse input handling.

## 06:27 · PR 2
[Area editing](https://github.com/whyyagswhy/Keysplice/pull/2) is open at 304be4e. Six trials of 150 synchronous updates on each build measured 3,324.9 → 7.197 µs of main-thread CPU per large selection on the 480-frame square fixture. File Copy's largest suggestion took 69.68 → 3.99 µs. Full open times varied, with the sparse archive test slower by 67 ms. 40 tests passed on the branch. Both PRs display the [running rank](10WH.md). Tested a fresh copy of the window runner and two independent scalar comparisons. Next check translated Intel performance and input loss. Installed Rosetta already runs x86_64 tools. This does not establish results on an older Mac.

## 06:31 · Fault reproduction
The second local offline suite verified denial before each of four phases on the baseline. All three exports reimported with 116 frames, all three truncated reads failed and all three cancelled writes cleaned up. A synthetic file just above the size ceiling was rejected in 0.022 ms median. Regeneration reproduced both UI clips, 4K and dense inputs byte for byte. Random noise differs across generations, so reuse the same generated file across paired runs. The ruler's initial window test went from 252 segment preparations per 128-hit play to two with all 251 positions drawn. The repeated comparison, window-image check and integrated stress run are next.

## 06:35 · Architecture and visual checks
Repeated the 480-frame comparison with both archives compiled as Intel binaries and executed with Rosetta. 3,503.94 → 8.314 µs elapsed per update. All 153,600 sums matched again. Excluded translated CPU readings because the timing discrepancy was about 42×. The summary tool now reports elapsed time alongside native CPU and suppresses Intel CPU readings. Fixed-state window capture produced identical PNG bytes at all 15 checkpoints in four launches against fda15ac, including a 128-hit take. Inspected dense dark and minimum-size light windows side by side. All five candidate source and test patches applied cleanly to an isolated local integration checkout at 412a6e0. Next, full build, launch and integrated fault testing, plus review of the remaining branches.

## 06:40 · Take and export comparisons
The separate take probe at 3bc2adc reported 2,879 matching uncompressed images, 64 duration checks and 37 passing tests. Long holds took 226.9 → 9.27 ms to assemble. Median elapsed MP4 export for that clip moved only 2,178 → 2,060 ms, while a full-screen brightness change took 6,704 → 3,461 ms. Dense imagery and recording export time can regress. Repeating with separate instrumentation. Verified both current PRs against the private origin with exact headers, branch heads and ranks, main still at 06d0f2a and Actions disabled. Added replay timing for an end-to-end check of the five changes before the final verdict.

## 06:46 · Integrated logic and input loss
All 46 tests passed with the five production patches together. Compared patch fingerprints with the checkouts. All matched. Combined replay tests under process-only IP denial opened and exported three clips and reimported all 116 frames per output, failed on truncated files, rejected all three high-entropy inputs at the payload guard and preserved every cue under 520 ms of injected delays. Logged the potential 5.8% CPU regression on continuous moving footage in [measurements](10WH.md) and the discarded prototypes in [issues](ISSUES.md). The full offline UI round is exercising keyboard, panels, file handling and memory. The benchmark-only background run of the old ruler trapped before a result, so diagnostics are being added and that sample is excluded.

## 06:48 · UI pass and ruler timing
The native offline integration round passed 519 checks. All 445 frame positions reached AppKit across three replays, with zero late display ticks. Physical footprint after five demo-switch pairs was 0.5 MiB below the first warmed pair. Verified weak-reference release and stopped display links. No build warnings or runtime errors in the audit log. Inspected the 128-hit and sparse film windows. The interleaved ruler comparison found 12.2% less process CPU at 128 hits and 2.6% more at four. Next finish constrained comparisons, inspect contact sheets, check the packaged integrated binary in a separate directory and update ranks. The private reporting branch has no workflows.

## 06:52 · Third PR and integrated playback
Opened [#3](https://github.com/whyyagswhy/Keysplice/pull/3) at b1ada6c and refreshed all three PR rankings. Measured the encoder wait separately. Logged the moving recording's 570 byte-for-byte comparisons and the timing tradeoffs. The release build from 412a6e0 succeeded without warnings. The new take-mode driver measured all 986 expected positions per launch in A B B A order. CPU increased 5–9% for three moving inputs in this short run, so a longer comparison is underway. Next inspect the UI sheets, finish the ruler and import reviews and launch the separate preview.

The first preview harness command used an absolute path, which its safety check rejected, and an invalid grep pattern. Rechecked the three successful Xcode log markers directly. A byte-identical copy at the permitted relative path dist/10WH/Keysplice.app passed strict signature verification and all three launches and six demo switches. Median window 309 ms and playable 871 ms, measured separately from the original build.

## 06:54 · Fourth PR and pixel comparisons
Opened [#4](https://github.com/whyyagswhy/Keysplice/pull/4) at de0c444 and synchronized the ranked list in all four descriptions. The constrained rerun produced 68.3× at the hit limit and matched all checksums. Logged the unresolved first probe trap. Checked all eight UI contact sheets including the two frame sequences. Compared the original and integrated builds at 15 fixed checkpoints with identical PNG bytes. Next finish the 8-launch open and 12-launch replay comparisons, and verify the branch tips against the local release.

## 06:55 · Five private reviews
Opened [#5](https://github.com/whyyagswhy/Keysplice/pull/5) at 8be10ef. Its 38 tests and 16 movie digests passed. The 480-frame sparse decoder improved 2.44× and the separate open-to-ready run improved 2.10× across eight launches. All five private PRs now carry the same table and exact first line. Verified a local merge simulation of the five code patches in both orders without changing main. Next publish sanitized measurements, include the longer replay sample and verify every final commit and Actions status.

## 06:59 · Reproducible comparison
All 48 retimed playbacks drew 11,832 of 11,832 positions. The 12-launch medians include every run. File Copy remained 4.3% higher in process CPU. Recorded the first four and extended outcomes. Packaged the signed local preview with its verification record under dist/10WH. Added the paired sample file, offline rank checker and a branch-free way to reproduce the five PR sources. The checker matched every entry of the risk and gain table to 1,664 measurement rows. The first attempt while the last window was playing correctly rejected the incomplete log. Next finish the source playback comparison from a clean assembly of the five published PRs and verify remote state.

## 07:01 · Fresh five-tip comparison
Reconstructed the published PR commits and confirmed exact source and test trees. All 4,544 positions appeared over 16 original plays. Process CPU during long holds went from 3,513 to 1,023 ms. Four additional processes repeated the editor checks and matched every checksum. A large area proposal used 3,573.3 → 5.135 µs CPU with all five changes, and 69.91 → 4.09 µs for the File Copy suggestion. Kept the isolated PR medians in the ranking. The 1,728-row data file reproduced all five ranks. Four negative checks rejected wrong position, missing PR, stale gain and stale timing. Next verify the complete remote results and signatures again.

## 07:02 · Performance delivery
Verified the five open, mergeable PRs, exact 10WH headings, feature branch heads and synchronized ranking bodies through GitHub. Matched the report, CSV, checker and combination script against the remote Git object IDs. The repository is private, its original main is still 06d0f2a, Actions are disabled and there are zero runs. Verified both app signatures, checked all worktrees and matched all five source patches with the preview. No merge or publish step is pending. The remaining limits are hardware coverage, workload-dependent timing and one excluded ruler probe failure as described in [10WH.md](10WH.md).
