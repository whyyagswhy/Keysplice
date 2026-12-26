# Building Keysplice

These notes run from the first idea to the public release and later edits. All times are UTC on 26 December 2026. [Issues and retests](ISSUES.md) has the details when something went wrong.

## 02:17 · What works on this Mac

I started with an empty directory and a new Git repo. This Mac runs macOS 27.3 on arm64 and had 412 GiB free. I found Swift 6.4.4, the macOS 27.3 SDK and XcodeGen 2.49.1. The default developer path pointed to the Command Line Tools. Setting `DEVELOPER_DIR` per command gave me Xcode 27.3 (27C47) without changing the system. Peekaboo had neither Accessibility nor Screen Recording access and I couldn't find Skydive on PATH. I needed a way to try clicks, keys and screenshots inside a test app. I also had to check web access.

## 02:18 · A window I could test

Web search found the [Skydive repository](https://github.com/PallavAg/skydive-mac-cli) and its usage page. I didn't need an account or an external agent. The local skill folders lacked scour-the-web, so I used the archived text from the skill lookup to find and check sources.

My first AppKit build needed Swift 6's main actor rules. I compiled it, signed it locally and launched it with `open`. One screen was attached. An NSButton received both a window-local mouse press and release and a Return key through NSApplication's event queue (2/2). I opened the [780 × 384 capture](Research/Preflight/Window.png) and saw the count before the probe exited. That gave me a way to test an app without global automation or screen permissions. Time to come up with ideas.

## 02:21 · The shortlist

I wrote down [42 ideas and six to investigate](Research/Ideas.md) before looking at other products. With only one display I couldn't count on testing anything that needed two. I started looking for apps that already did each job, whatever they called it.

## 02:26 · Five ideas fell through

I logged [ten web searches for each idea](Research/Searches.md), six separate Product Hunt searches and follow-ups on optical measurement, icon recognition and proofing. A, C, D and F already existed. I liked E, but SlimSnap's browser proof actually runs OCR twice. Its product page alone wouldn't have told me that. B was still in the running, just. I tried a few more ideas around changes in different parts of the screen at different times.

## 02:30 · Two worth building

After [172 web searches and 11 Product Hunt queries](UNIQUENESS.md), I found precedents for a passive signal inspector, masked time shifts and video samplers. My second finalist would put separate movements from a single flat clip on different keys. I wanted to try playing them out of order. Both finalists needed working prototypes, one for sampling materials and one for separating motion.

## 02:40 · I picked Keysplice

I ran both AppKit trials and inspected six window captures. I corrected the early motion starts and added a bundled clip and a watchdog after one slow open. The [results](Research/Trials/Result.txt) and [comparison](UNIQUENESS.md) explain why I chose Keysplice. I wanted three designs that made it obvious what to press. I limited compilation to two jobs and kept input inside the test windows.

## 02:43 · The private repo

I checked ownership and private visibility for [whyyagswhy/Keysplice](https://github.com/whyyagswhy/Keysplice). Before the first push I disabled GitHub Actions on the empty repo and read back `enabled=false`. Builds, tests and temporary captures would stay on this Mac. I went back to the three designs.

## 02:44 · What the first screen had to do

I started the [design brief](DESIGN.md) and checked that the first private push matched `96efab0`. GitHub showed zero Actions runs. While I worked on three layouts I kept that slow clip in mind. I wanted a bundled first movie and a time limit on preparation.

## 02:48 · Console

I rendered [Sequence](Design/Studies/Sequence.png), [Console](Design/Studies/Console.png) and [Folio](Design/Studies/Folio.png). Console put the keys where I'd expect them under the moving parts. The next test was to flatten the scene into one movie and see whether a key could still move just its own part.

## 02:54 · Four moving parts in one movie

I wrote an offline [mesh renderer](Design/Kinetic/Sculptures.cpp) and made a [168-frame movie](Keysplice/Resources/Kinetic.mp4) at 1728 × 576 and 60 fps. After looking through the poses and frames I moved the parts farther apart and made the spring bigger.

I switched from compressing full frames to sharing 64-pixel tiles. The command-line probe read the movie in 0.658 s, stored 87.29 MiB of compressed pixels and expanded all 168 frames. It found four areas starting at frames 9, 37, 68 and 97. On the separate prototype clip it found three at 11, 37 and 62. I could now connect those areas to the keys.

## 03:00 · The first chord

I launched `.work/Audit/Build/Products/Release/Keysplice.app` from the Xcode build. This version sends window-local NSEvents and captures just its own window. I watched the blue plates move alone, played the fan and gear together, then tried the yellow spring and restarted the plates. I replayed the take, tried undo and redo and switched just that window to light mode. The seven captures turned up problems with the launch, title and alignment to fix before I added editing.

## 03:03 · Playing it twice

I ran it again in a fresh folder so an existing test log wouldn't block the launch. D, A+F, S+D and two undo states passed. I checked the title bar, labels and spacing. Release built without warnings and needed no service credentials. The next pieces were Open, area edits, Copy Timing, export and menus.

## 03:06 · Could I export the same take?

Playback and export now use the same drawing code. I added the timing sheet, a file picker and a writer that works in a temporary file. `QA/ExportProbe.swift` played a repeat and a chord. The MP4 decoded to the expected 109 frames at 60 fps. Sampling every seventeenth pixel gave a worst frame mean absolute RGB error of 1.352 out of 255. The writer refused a second export to that path. I still had to exercise export, the ruler and area edits through the window.

## 03:10 · Controls in the window

I wired up drag and drop, menus, area edits, frame stepping, the original and take timelines, copying and export. I also added take protection, cancellation, idle and sleep handling and status panels. A fresh build got through the seven scenes again. I needed to try each button and shortcut where it actually appeared, then repeat the test with a recording of an interface.

## 03:16 · Two drags did nothing

I captured the menus, accessibility tree, timing sheet on a private pasteboard, editing controls, Help, close warning, empty window and loading state. Clicks reached the key and toolbar. Dragging an area and scrubbing the ruler both failed. Changing the event spacing and moving the window didn't help. I replaced the pointer surface with a native view and fixed two unknown accessibility roles. They now read AXSlider and AXImage. The drags still needed a retest.

## 03:17 · Both drags worked

In two runs, AppKit events moved a box and scrubbed the original. I added checks for key down, copy, editor, movement and playhead events. Only one of the system's two Full Screen entries was visible. The retest had no warnings or stderr output. I wanted clearer feedback while playing and a second clip from a real interface.

## 03:19 · Watching a chord

The blue, orange and green traces advanced independently while S held still. I checked the matching guide lights, millisecond cues and the smaller drop and replay hints. In light mode the ruler uses darker colors. I was ready to try the second clip, the smallest and largest windows and the playback switches.

## 03:24 · A real file copy

I recorded a local copy of a test file from this project and verified the copy. The movie took 109 KiB. I inspected four frames. Keysplice found three areas in 0.242 s.

Shrinking the window first crashed the test, then exposed a bug. After I installed the content, NSHostingView reset the minimum to (0,0). The test now reports that instead of crashing. I wanted to set the minimum on the view, try the other demo and switch straight from original to take.

## 03:26 · The checkmark came first

I played D, S, A and watched the green checkmark appear before the bar moved. Two clicks took me from the original to the replay. I reviewed ten captures including light, dark, minimum, large, Help and editing. A name wrapped and a guide was off. Both looked right on the retest. I turned to the Dock icon and the automated tests.

## 03:29 · The Dock icon at 64 pixels

I drew four icons and four variations and compared them at 340 and 64 px. I picked the dark recess in an ivory key, made the 1024 master and generated ten ICNS sizes. An NSWorkspace probe caught missing icon metadata. With that fixed, a clean launch showed the right icon. The ad hoc signature checked out and Release built without warnings. I still needed tests for geometry, motion, decoding, timing and export, then full runs to check CPU use and the controls.

## 03:34 · Six failures, all in portrait

I made small clips with known positions, movement and duration. Of the first 16 tests, only the portrait case failed, on six assertions. I compared the four colored corners independently, converted the display transform and added tile and motion tests. All 19 tests passed in 5.35 s, including those six assertions. Xcode's IDE runner couldn't read the project bundle here. I ran the same bundle directly with `xcrun xctest`. I still wanted to check the composite pixel by pixel and reopen the export.

## 03:36 · Every pixel

I checked what happens to waiting, simultaneous, restarted and held areas at every pixel. The file tests covered existing destinations, cancellation, bad input, silence and delivery of the timing sheet. A small rotated MP4 exposed a color matrix mismatch. After the fix, all 26 tests passed in 8.83 s. The Mac file panels and background window actions needed a separate pass.

## 03:39 · The panels opened, but what did they select?

I opened the standard Open and Export sheets with both buttons and shortcuts. Cancel kept the clip and take. The panels use NSRemoteView. I tried three ways to select a file and couldn't see a selected URL before dismissal. The test refused a Save path that appeared to be outside the project. I added another path check in the callbacks before trying OK. I also made a thumbnail tool for reviewing just the test windows.

## 03:52 · Open and Save in macOS

An existing Cua driver had Accessibility and display access. I used it only on the test windows. I selected the generated Transfer.mp4. Save initially showed a different folder than the one I'd requested. I stepped through the folder browser to the project's test folder, checking each choice, then verified the proposed URL and visible name before pressing Export.

Keysplice decoded the result and the count matched. I confirmed 87 frames at 60 fps, 1536 × 576 and no audio with ffprobe, looked at the sheet and result captures and ended the Cua session. The remaining controls, stress tests and frame measurements needed to be repeatable over at least five rounds.

## 03:54 · Idle and playback measurements

The view drew 168/168 source frames, 110/110 take frames and 168/168 after five clip swaps. The 95th percentile callback interval was 16.69 ms. The display link stopped each time. Idle CPU measured 0.049, 0.073 and 0.052% of one core.

Five warm reload pairs used 300.8, 305.2, 307.7, 303.5 and 302.9 MiB. After unloading, 235.7 MiB remained, including test and framework caches. I inspected [23 sampled frames](Documentation/Evidence/Playback.jpg). To see whether the app was holding on to tiles, I'd need to track a tile directly during the next window test.

## 03:57 · Making the walkthrough repeatable

The test can now find controls by name and run menu commands. I added box placement by relative position, role checks, private URL pasteboards and weak references to frames. Swift 6.4 warned about local weak variables that never changed, which stopped the build under warnings-as-errors. Two small objects now hold the weak references. I was still setting up the tests, so I left this run out of the round count.

## 04:01 · Old cues under a new box

The editor test moved and resized a box, dragged backwards, tried tiny and overlapping boxes, rejected a still area and checked undo, redo and automatic detection. Correcting how the test sent keys fixed Redo. When I opened all 9 editor captures I spotted old cues on the ruler after a box changed. I gave the draft its own reusable analysis and added checks. I also changed Help to match Shift and slash on the keyboard. Both needed a retest.

## 04:06 · Export and recovery

An empty ruler and a two-area manual layout both reflected edits immediately. I cancelled a write, watched progress, checked the silent movie's dimensions and duration, tried to overwrite it and recovered. I reviewed the drop target and 17 more file captures, including oversized, rotated, unreadable, variable-frame-rate and Unicode cases. The content stayed centered. I was still looking into a confirmation click in a background window and sandbox messages on drops. Rapid input, cancellation and sizing came next.

## 04:11 · Testing the limits

I held keys, checked repeat suppression, clicked 32 times quickly, ran past 128 taps and hit the ten-second limit. Background cancellation, simulated workspace sleep and wake and an in-process Reduce Motion override passed. I checked layouts from 730 × 578 to 1960 × 905 points and tried About, Zoom, Minimize, restore, Hide and a trip into and out of full screen. About showed an old icon. I'd try setting it explicitly.

AXPress reached Discard. Drops from a second process left no extension errors on stderr. After five clip pairs the weak references to both edge tiles and the display surface cleared. I still had keyboard and pointer checks to do before counting a round.

## 04:15 · Rehearsal

The rehearsal finished with 363 checks and 67 window images. I counted all 168 source frames, 109 retimed frames and 168 warm frames at draw. Passing the icon to About fixed it. Discard worked through an external Accessibility press on the window, an internal AXPress and the new Command-D. Return and Escape kept the take.

A separate AppKit and AVFoundation program reproduced the automatic connection, power statistics and libxpc messages on this Mac. The second pasteboard process cleared the stderr error, though file URL messages remained in the system log. Before the first full run I wanted to test without networking, capture key travel and repeat the handoff to the file service.

## 04:18 · Network access and key travel

I verified Actions was still off in the private repo and pushed `c9b81f7`. A profile limited to the test process denied a local socket bind with EPERM. The Mac's network and system settings stayed as they were. The import tests passed, including the bad files.

I looked at 21 images centered on the third key. Both taps registered when I interrupted the spring, and Escape brought the old state back. For a moment the first cue faded through the next one. I put that on the list for round 1.

## 04:19 · Round 1 begins

All 26 tests passed in 18.68 seconds. The running app confirmed the socket restriction. The panels and bad file recovery cases had passed so far. I was making separate sheets for the first launch, editor, files, stress tests, playback controls, movie frames and key travel. I knew to look for the moving cue label.

## 04:24 · The first comparison was too hard

In [round 1](Documentation/Reviews/round-1) the app logged 366 checks. A second launch opened and exported the separate copy study through the macOS panels. I checked for 87 video frames and silence. After looking through every capture, I wrote down ten design issues and a first-use walkthrough in ISSUES.md. Playing the keys was fun. Getting back to the same instant in both movies was hard. I wanted to try a new ruler with two movies of different lengths.

## 04:26 · A ruler for comparing two frames

The ruler now tells you whose timing you're looking at. You can flip between the take and the source. I wrote a boundary test and a window test that freezes playback, goes to the shorter end and gets back to the starting time. I separated the cue text from the spring, kept the red light for recording, brightened the letters, named Copy Timing and rewrote the messages for drops, scaling, still clips and files over the limit. I needed to see it all in the window.

## 04:31 · Key presses and Mac shortcuts

The timing comparison passed at the boundary and during replay. The next crop of the key showed the immediate press. The menu checks passed for Command-W, Command-Q with an unsaved take, Command-M and Command-H. AppKit had changed a full-screen item, so I needed to try the installed menu with the test window as its target. I also changed the key capture schedule under load and wrote the first README and hands-on checklist.

## 04:31 · Entering and leaving full screen

On the actual View menu, Globe-F entered full screen and Control-Command-F left it. The title and window size matched each state. I added the comparison and key release checks to the next walkthrough.

## 04:33 · Round 2 begins

All 27 tests passed in 39.48 s on a busy Mac. The button, menu and B shortcut kept the same time. I could hold at the end of the shorter clip and get back to the right place in the longer one. The shortcut tests use the installed full-screen menu and copies of standard command items aimed at the test window. I counted draws separately as the rest of the walkthrough ran.

## 04:38 · Two suspicions after round 2

I inspected 116 captures and four windows behind the panels. Both full-screen shortcuts worked. The separate file service test exported 87 video frames. One display callback ran late but every measured frame reached the view. The ten design notes and the first-use walkthrough are in ISSUES.md. I wanted to try a crowded layout and a key release with a modifier down. Contrast, spoken descriptions and opening a movie from Finder also needed work.

## 04:40 · A disappeared and S stuck

I got both failures in the running app. A vanished under another label and S was still down 290 ms after release. I added tests for placement, edges and crowded layouts. I revised the spoken descriptions, made the small cues easier to read, fixed modifier handling and removed the scrub cursor during recording. The pasteboard writer now stays alive until the test finishes reading. I ran the two failures again.

## 04:44 · Four letters back in view

Both modifier tests released the key and all four letters were visible. I checked the spoken movie and key labels, idle and recording symbols, ruler and direction of the comparison. All 30 tests passed in 11.39 s. Ordinary files from the second process left no errors. I could move on to opening a movie from Finder, both on a cold launch and with something in the way.

## 04:46 · Open With

I launched Keysplice with `Tests/Fixtures/Steps.mp4`. It showed the right file, found four areas and exited. Finder listed Keysplice as a viewer and kept the current MP4 default. A separate run covered an unsaved take, an open area edit, repeat requests, multiple files, the guide and loading. The cached picture of an NSAlert lost its background and button label. I needed to see the window server's version.

## 04:49 · A file stalled in CoreMedia

I checked the sheet through the window server. Opening another test file in Documents timed out inside CoreMedia. I passed the document explicitly through LaunchServices and tested a second request with a bundled clip. Both passed. So did the offline run with both local fixtures. I left permissions alone. I still needed to check attached dialogs, keyboard focus and widths where labels change, and remove two early probes before round 3.

## 04:52 · One point wider, one title shorter

At 814 pt I could read “Kinetic”. At 815 pt I got an ellipsis. I brought the mark and the long button labels back at different widths, added a width check and took three more captures. Open requests during a pending decision, a dialog and an export all left the current work intact. I saw the focus ring on the ruler and stepped with the arrows. The named-control tests now cover what the two early layout probes did, so I removed them.

## 04:54 · An export finished under its own warning

Fresh processes passed the seven width checks, active key dispatch and all three native alert buttons. One window showed “Export in progress” over a dimmed success message. I wanted words that would stay true even if the export finished while I read them. A short export would let me check that.

## 04:55 · Round 3 begins

I checked the three system alerts with the new wording and decoded the export. I formatted the Swift files and documented the local walkthrough and measurements in QA/README.md. The Release audit built without warnings. All 30 tests passed in 14.82 s. The third run included all seven header widths. I last checked the private remote at `5f7c71c` with Actions off.

## 05:01 · One missing frame, twice

All 433 window checks passed. A second launch through the system panels exported and reopened 87 frames. I looked at every contact sheet. Both runs of the original missed one frame during a 29.6 ms callback. The take drew every frame. I recorded 10 priorities, my first-use notes and two test issues in ISSUES.md. With three rounds archived and at least two to go, I tried clicking the guide letters and measuring the display clock directly.

## 05:03 · A click went to the background

In round-tags1 a press right on A landed in the empty host. I added tests for each letter, hidden guides and hover. I started adjusting the click targets, portrait margins and placement around the short progress bar.

In four separate playback runs the first missed frame 38 and the third missed frame 3. Both had late callbacks. The second also had a late callback and still drew every frame. I wanted to test presentation time separately from the time an event arrived.

## 05:06 · The second try hit every letter

After the first failure, each letter played its area exactly once. Hidden letters ignored clicks. I checked the shared highlight and pressed letter. All four display clock tests drew 168/168 frames, including the two with late callbacks. The core built cleanly and all 34 tests passed in 25.05 s. I turned to the progress indicator, File Copy's timing sheet, file errors and area edits.

## 05:08 · Files and edits

In separate Release runs I exported a take, copied its timing and tried an existing destination, unreadable and malformed inputs, rapid editor commands and gestures. I opened the progress, export, portrait, failed file and editor captures. The private repo matched through `38a75e1`. Before round 4 I wanted to make the timing sheet easier to use in a bug report and try the Cancel button on a long export.

## 05:09 · Cancel during a long export

Clicking Cancel stopped a nine-second take. I found neither a finished movie nor a temporary file. Undo restored the previous timing. On the next try I found an AXProgressIndicator, exported and decoded the movie, copied the timing with its total frame count and tried to overwrite the file. Keysplice refused. I ran the core tests again.

## 05:10 · Round 4 begins

All 34 tests passed in 16.43 s. I started the offline walkthrough at `9b26ab7`. I wanted to check the controls at different widths, their accessibility values, key and movie frames, progress and error messages, source pacing and the match between the sheet and the MP4. Nothing was blocking the run.

## 05:15 · Checking the export against the timing sheet

The offline run passed 454 checks. I read the logs and eight image sheets and took a closer look at the first window, narrow editor and guide. In a separate Open and Save run I selected the generated movie, saved it under the requested name in its test folder and checked all 87 frames after reopening it. ffprobe found one 60 fps video track.

I added an example and a separate decoder check. I used the copied cue times to work out what the picture should look like on all 117 frames. No area had a mean difference above 1.38 on a scale of 0 to 255. The next questions were where the writer message came from, how much memory a fresh process used, how to land on a frame and how to keep an unfinished edit.

## 05:18 · Two more failures

In round-tags3 I could still see the S box with G off. In round-editor5, Close discarded a box I'd just changed. All three captions did fit at minimum size with a take. I caught an old focus log by its date and reran the test as round-focus3. Both direct accessibility actions moved the picture by one frame.

Two writer tests logged a CoreMedia message within milliseconds of Cancel. I made a small writer experiment to compare. The first build that protected the draft wouldn't compile because the accessibility announcement needed a window. I unwrapped the optional and rebuilt.

## 05:19 · Keeping an edit and hiding a guide

Both failures passed on the retest. I checked the new message at 730 pt with a take, hovered over a clean movie and saw the key light up. I tried Cancel after changing boxes, then Done and Quit without a take.

The separate writer logged -12780 between entering and returning from cancelWriting with just an empty buffer. The 600-frame control didn't. I needed to check what happened if I tried to quit before the temporary file was gone.

## 05:20 · Quitting during cleanup

Round-writer9 passed. I saw the cancellation message and checked that no partial movie remained. I decoded the next export to check its duration and tried saving over it. The original stayed intact. I added the AVAssetWriter experiment and its filtered log. I wanted the next keyboard jump to land on the exact frame in the timing sheet.

## 05:22 · Jumping between taps

I added previous and next cue commands and Option arrows for distinct starts. The clock now counts frames from zero. I shortened the timing table and added the commands to Help. The first comparison test reported AXUnknown for the clock. I fixed its role, added a check for the value and started a retest. Playback and editor shortcuts still needed another look before round 5.

## 05:23 · Two keys on frame 20

Round-compare7 passed. Both menu shortcuts landed where I expected. The clock showed A and F together at frame 20 and reported AXStaticText with an explicit frame zero. I jumped, compared, stepped, played from the beginning and interrupted playback with an earlier cue. The remaining checks covered editing, widths, Help and the updated tests.

## 05:24 · Round 5 begins

All 35 tests passed in 25.14 s. The editor and sizing checks passed, including the full guide in the smallest window. I checked the internal Markdown links and made sure the hands-on checklist matched the README. I started the fifth offline walkthrough with a fresh three-key export to compare to the sheet, a gallery to inspect and the system file panels to repeat.

## 05:25 · Three letters below the contrast target

Private main matched `0ae7110` with Actions off. The fifth run had reached the Mac window checks. I measured the small cue letters against the case. They used the bar colors, which put red in dark mode and yellow and green in light mode below 4.5 to 1. I wanted a test for those combinations and separate colors for the type.

## 05:29 · The 116-frame example

I reviewed 96 windows, 46 sequence images, the logs and four windows behind the panels. All 490 checks passed. In the extra panel run I confirmed the project folder for both Open and Save and checked 87 silent frames. The three-key example came from this round. Its 116 frames matched the new table in the independent check.

The color test failed on the three combinations I'd measured. It passed after I changed the letters. I wanted one more full pass to see the new colors, put File Copy where people could find it and check the narrowest window and full screen.

## 05:30 · Both demos in the title bar

I put a switch in the title bar, renamed menu items, gave playback controls their own spoken values, explained the motion traces and shortened the comparison hint. The new tests check full-screen alignment, a four-digit coordinate and switching demos partway through a take. I tried those cases on their own first.

## 05:31 · An inactive window ignored Discard

Round-compare8, round-editor8, round-screen4 and round-writer10 passed. I looked at the stopped clock, cancellation symbol, four-digit positions, full-screen margin and live Finish hint. I couldn't discard the test take by clicking in an inactive window. I set up a separate run with just the test window active and no personal files.

## 05:32 · Discard in the active window

I checked that the app was active and the window was key before clicking Discard Take. It worked and switched demos. All nine widths passed and the light appearance showed the cue at frame 36. I left macOS's first-click behavior alone and prepared the full tests and sixth walkthrough.

## 05:32 · Round 6 begins

All 36 tests passed in 11.43 s. The commits API briefly showed the previous commit after the push. I confirmed `556bcde` with ls-remote. The repo was private with Actions off and zero runs. I started the sixth offline walkthrough, contact sheets and independent movie check.

## 05:33 · Keeping the compiler out of the measurement

The sixth run had passed the basic, comparison, editor and file checks. I planned to give the independent reader the three starts from this take. I queued a clean local clone of `556bcde` after the display tests so the compiler wouldn't compete with playback. That build would give me the regular app for the gallery.

## 05:35 · All 445 frames

The sixth run passed 519 checks. I compared 103 windows, 23 key positions and 23 movie samples. All 445/445 frames reached AppKit draw. No display callback ran late and the longest gap between draws was 25.50 ms. The last two idle samples used 0.047% and 0.062% of one core. Warm memory use changed by 2.4 MiB across the pairs. Both release checks passed.

The independent reader checked 117 frames. The clean clone of `556bcde` built Release without warnings, and its local signature and movies checked out. I still had the sixth file service test and the gallery to finish.

## 05:36 · Last panel run and design review

The sixth panel run saved and reopened an 87-frame silent H.264 movie. I checked the project folder and filename and used a separate reader to confirm the stream. I finished the ten design checks and the first-use walkthrough. I found no new bug or visual issue worth changing. I could now launch the regular app from the clean checkout for screenshots.

## 05:43 · Capturing the Release window

I launched the arm64 Release build at its exact path and captured its window in graphite. I quit and relaunched with light mode set only for that process. Both quits worked. I checked the A and F chord on frame 8, both versions on frame 21 and File Copy at the same times as the 116-frame sample. I also captured a held F and keyboard edits to S.

The local helper already had access to take screenshots and post keys. I changed no settings. The separate recorder failed to start its graphics system on my first attempt to film that window. I initialized AppKit in the helper and tried again.

## 05:46 · Gallery and preview

I looked at all 14 screenshots and the 24-frame sheet for the silent preview. Both pairs of comparison shots showed matching clocks. I decoded the whole 960-frame constant-rate preview, quit the app with Command-Q and linked the gallery, export and tests from the README. I still wanted one clean build, test, packaging and launch with the tracked documents in place.

## 05:47 · Opening the packaged copy

A clean clone at `f7cd31e` built Release. All 36 tests passed in 8.9 s. Neither build printed warnings and Git stayed clean. The local app passed strict signature checks before and after ZIP extraction. The archive test and recursive comparison passed too. I checked the icon through NSWorkspace, launched `dist/Keysplice.app`, found four areas, played a chord and compared frame 22. I reset the take and quit. The independent decoder checked 116 frames. Private main matched with Actions off and zero runs.

## 05:48 · Playing the export again

I opened the sample MP4 from macOS in the packaged app. It found three areas from scratch. Option-Right took me from D at frame 0 to S at 29 to A at 61. I changed the timing again, compared frame 51 in the window and quit. I found no new issue. The README lists the hands-on checks that remain.

Only documentation and [verification screenshots](Documentation/Verification/README.md) had changed since the clean build. I kept the final build, test, packaging and launch log beside the app in `dist/VERIFY.txt` so the commit under test wouldn't change.

## 2026-12-26 07:41 UTC · Before making the repo public

I branched from `06d0f2a` and read the [T3 Code README](https://github.com/pingdotgg/t3code#readme) for a sense of how much to put on the front page. I reviewed seven remote branches, 71 commits, 610 file objects, pull requests and comments. Two matches in the text scan turned out to be the system DetachedSignatures path and a Retina filename.

I checked the OCR and contact sheets for 93 stills and sampled all 15 videos, including older versions, plus the local silent walkthrough. The audio-only fixture lasts a quarter second. I found no personal recording or credential. The owner account had admin access. The repo was still private with no workflows or runs. I couldn't find a Developer ID Application identity. My plan was a universal build, release artwork and instructions for building locally that explained the signature.

## 07:44 · Artwork and signing

I generated and inspected two Four Keys illustrations and saved the public copies as WebP without embedded metadata. I drew a four-stroke mark, two single-color versions and custom Keysplice lettering in Swift. I rendered transparent PNGs to check the outlines.

The first universal Xcode build passed both architecture and signature checks without warnings. The Command Line Tools alone couldn't find a SwiftUI macro. Two variations on the attribute failed. An explicit property wrapper and a type alias both type-checked. I wanted to try the alias in the whole app before finishing the gallery, disk image and clean build.

## 07:52 · Two ways to build 1.0.0

I set the public version to 1.0.0. With explicit state storage I could build it using Swift 6.4.4 alone. I launched the app, saw four movements, switched to File Copy and came back. Xcode produced both architectures with a hardened ad hoc signature. All 36 tests and 519 window checks passed. I recorded one late callback and a launch probe timeout in ISSUES.md.

The first disk image failed the raw byte check. I enabled stripping in Xcode, checked that the new image contained zero home paths and launched the extracted app. I still had to open the installer in Finder, finish the guide and rebuild from a clean checkout.

## 07:55 · Finder clipped the last line

The compressed image mounted read-only. I checked the hash, signature and binary, then launched both demos. I opened the Finder window twice to catch and fix the clipped text. I added 1× and 2× installer art, a link preview, a four-second WebP from the release movie and links to the gallery. I moved the long shortcut list into the guide and added a signing note, a local build command and a short problem report form. I left workflows out. I wanted to see the rendered repo page, check the links and build from a clean checkout.

## 08:00 · A clean release candidate

I cloned `07be431` without hard links or build products and built both architectures with two jobs. The stripped executable had no home or compiler paths. I checked the signature, launched the app and switched demos twice. I repeated the checks on a copy extracted from the read-only mount and looked at the final Finder window. All 22 artwork kit entries matched the source files. I put the app, disk image, checksum, preview and kit in `dist/1.0.0`.

I checked GitHub's rendering at 390, 820 and 990 pixels. All the images loaded and the page fit at each width. I checked both appearances and the still preview. All 36 tests passed.

I reviewed the seven remote heads, pull request descriptions, review comments, release notes and release branch again. Only system references, path checks and image size suffixes triggered the scan. Actions was off with zero runs. The remaining steps were the isolated window tests, standalone and translated launches and a comparison of the downloads. Developer ID and the hardware checks were still open.

## 08:03 · Last checks before publication

The clean checkout passed 519 window checks with IP access blocked. I looked at all eight sheets covering 103 window states, 23 movie frames and 23 key samples. The view drew 168/168 original frames with one 29.64 ms callback, 108/108 take frames and 168/168 warm frames with no late callback on that last run. The final idle sample used 0.078% of one core. Neither build printed warnings.

I switched demos in both directions in the standalone Command Line Tools build and the Intel slice of the signed release under Rosetta. I still haven't tried a physical Intel Mac. I updated the repo description and topics. The source for v1.0.0 is `07be431`. Only this log had changed since the test. I planned to check all four downloads in private, make the repo public and try again signed out. I added no workflows or license.

## 08:04 · Checking the downloads in private

I pushed main and the annotated v1.0.0 tag together and published the [release](https://github.com/whyyagswhy/Keysplice/releases/tag/v1.0.0) while the repo was private. I downloaded all four files from the draft and again from the published release. Sizes, digests and contents matched the tested copies. The disk image passed its checksum, mounted read-only and opened with the expected Finder layout. The extracted universal app matched the signed build and switched demos twice. Actions stayed off.

The custom link card is in the [artwork collection](Design/Brand/README.md) and ZIP. The browser was signed out of GitHub settings and the connected tools couldn't set a social image. I kept GitHub's default preview and moved on to the public links and downloads.

## 08:07 · Opening the public repo signed out

[Keysplice](https://github.com/whyyagswhy/Keysplice) is public. Signed out, I saw the wordmark, preview and comparison images. I followed the [1.0.0 download link](https://github.com/whyyagswhy/Keysplice/releases/tag/v1.0.0), checked the tagged build instructions and downloaded all eight README image sources to check their types and contents. The gallery, guide, artwork, prompts and performance study all opened.

I built an anonymous clone with Apple's Command Line Tools, launched it and played both examples. All 233 entries in the tagged source ZIP matched the checkout and the scripts kept their executable permissions. The four public downloads matched byte for byte. I checked the disk image and mounted it read-only. The extracted app opened Kinetic, switched to File Copy and came back. This command-line download and launch on the build Mac left Gatekeeper on a second Mac untested.

Actions was still off with zero runs. All five performance proposals were open and mergeable. The [release guide](Documentation/Release.md) and [README](README.md) explain the distribution and hardware limits.

## 08:13 · Editorial pass, 26 December 2026

The README, the app and the test notes all describe the same two movies, sometimes with different names. I started with the controls and the exported timing sheet so the instructions match what happens on screen. The original searches, prompts, screenshots and test transcripts will stay intact. Next up are the guide, the release instructions and the text you see in Keysplice.

## 08:16 · First run and installation

The README now starts with the green checkmark in File Copy. The guide walks through the same 116-frame take as the timing sheet. It explains what happens when a take ends, when you repeat a key and when you edit a box. I checked the release and contributor instructions against the scripts. The issue form parsed, all 18 Markdown files passed the link check and the hardware checklist matches the README. Next I'll check the words in the app itself.

## 08:21 · Words on screen and in exports

I ran 36 tests and 519 window checks with the revised labels, help and errors. All passed. I read the prompts at the narrowest window size and clarified the eight-pixel minimum for a box. The first live test produced 118 frames, so I replayed the original demo cues at 0, 29 and 61 to make the published example sheet. All 38 numbers stayed the same. The independent check of the 116-frame movie matched the earlier result. The review folders still contain the original transcripts. I'll run the window checks again after the last wording changes.

## 08:21 · Captions and test notes

The screenshot gallery now tells you where to look in each pair of frames. The test guide distinguishes the file-drop checks from the tests for crowded labels and modifier keys. I kept the original illustration prompts verbatim. Next I'll go through the design and research notes, then the dated logs.

## 08:24 · Design and research

I checked the seven-point key press and 180 ms return against the view code. The design notes now explain why I picked Console and how the two demos differ. A comparison with the published files found the same 42 numbered ideas, 172 web searches and 11 Product Hunt lookups. All the original research links and both illustration prompts are still there. Next are the issue and progress logs.

## 08:34 · What the old bug reports caught

I rewrote the six walkthroughs and the build log, keeping the timestamps, evidence links and issue numbers. R2.17 caught a regression in my draft. An alert could say an export was still running after it finished. I changed the words and had the test leave that alert open until the movie finished writing. I also hit a test name that waits for a manual click. I documented it and used an unattended name. All 36 tests and 519 window checks passed, and I read the revised alerts in the captures. Next I'll check the command-line messages and the public performance notes.

## 08:37 · Messages for people building Keysplice

The command-line errors now name the missing setting, expected file or allowed test name. I exercised invalid test names, an unknown build option, a file containing a local build path and a folder that wasn't a mounted installer. The published app passed the path check. I also rewrote the source comments where they could explain a design choice. The scripts parsed and local trial merges found no conflicts with the five performance branches. I still need to check the benchmark notes, public descriptions and a clean build.

## 08:38 · Following the README at the keyboard

The first File Copy exercise now tells you how to jump straight to the start of the bar with Option-Left and compare that frame with B. I checked the cue lookup, recording limit and undo behavior in the code. All 18 Markdown files passed the relative link check and the hands-on list matches the README. I'm testing this revision from a clean clone while reviewing the performance branch notes.

## 08:51 · Clean build and a run through the README

I built `f269dbe` from a fresh clone. All 36 tests and 519 offline window checks passed. The view drew 168/168, 110/110 and 168/168 frames. One callback ran late. Xcode built both architectures without warnings, the signature checked out, and the Command Line Tools also built a working copy. I opened both versions and switched demos both ways.

In the regular app I followed the README from the first chord to File Copy. Option-Left landed on S at frame 30. B switched between the green checkmark and the blue arrow at 500 ms and back again. I checked the discard prompt and How to Play in the same window. I left the edited app in `dist/Edited-f269dbe/Keysplice.app` beside the original release files.

The rendered README fit at 390, 820 and 990 pixels with the expected light, dark and reduced-motion artwork. I checked all 18 Markdown files on main and 301 local links and image references across the edited documents. The 38 timing values and the zero-based frame count match the published example. The 1,728-row performance table still gives the same ranking and all five trial merges were clean. I kept the measured commits and v1.0.0 intact. The last step is to compare the public files and descriptions with these local copies.

## 08:54 · Reading it signed out

I opened the public README, guide, release notes and performance report signed out. Thirteen files from GitHub matched the copies I edited across all seven branches. The five PRs still start with the requested 10WH line, and GitHub's proposed merges matched the local trees. I checked the release tag and the IDs and digests of all four downloads. They hadn't changed. Actions stayed disabled with zero runs. The release still has the signing and hardware limits in the README. I keep the last public clone and launch check beside the local app so that recording it doesn't change the checkout under test.

## 19:02 UTC · Five changes in the same window

I merged the five performance branches into a checkout of `e630809`. All 46 tests passed together. The original 1,728 rows still give the same [ranking](10WH.md). Both the original and the combined app handled interrupted reads, the memory limit, slow reads and cancelled writes with IP access blocked. All three exports on each side reopened at 116 frames. The next checks cover the individual branches, the window and the packaged app.

## 19:09 UTC · Rechecking the five branches

I built and tested the five individual branches in separate worktrees before pushing them. Playback passed 38 tests, area edits 40, takes 37, the ruler 37 and import 38. Each branch contains the updated wording from main. A new test for small color changes between identical frames brought the combined suite to 47 passing tests. The motion probe returned the same checksums for all 45 comparisons.

I added a `score` run to the window tests. It records how often the app rebuilds the timeline during a real replay and how much CPU time it spends doing so. The instrumentation goes into throwaway copies of both apps.

## 19:11 UTC · Backwards seeks and file replacement

The input and comparison runs passed 120 and 133 checks. I compared the visible pixels before and after reloading a movie at the same path, then repeated the check on the old stage. The Take slider moved a frame in each direction. The accessible counter kept the right frame when I switched to Original. These checks read accessibility values inside the app. I haven't listened with VoiceOver.

## 19:15 UTC · Preparing 1.0.1

The candidate uses version 1.0.1 and build 2 in Xcode and the standalone build script. I kept the public 1.0.0 download link in the README. How to Play opens with a short example for the current demo. The new `round-help` test also checks the wording after a take, after reassigning the keys and with the smallest window.

## 19:23 UTC · Playback, edits and the timeline

All nine sets of window tests finished. The two apps produced the same 15 images in all four launches. Both runs of the combined app drew every expected frame in the source and take checks. A 128-hit replay rebuilt the bars twice instead of 252 times. Total CPU for that replay fell 27%. I saved [all 271 rows](QA/Hunt/integrated.csv), including the higher cost of stepping between File Copy frames. Next I'll check that cost, the memory reading after closing a clip and the candidate build.

## 19:29 UTC · Checking the guide on each clip

The first 1.0.1 run passed 47 tests, 40 guide checks and 535 window checks. The window run saved 103 images, 23 playback samples and 23 views of a key in motion. The three playbacks drew 168, 110 and 168 frames with no late callbacks. The stage let go of the clip's tiles when I closed it.

I spotted a fourth key in How to Play on File Copy, where only three keys work. The guide now lists the keys assigned to the open clip. Without a box, it explains how the keys get assigned. I'll run the guide check again on the smallest window, a custom layout and both demos.

## 19:34 UTC · Stepping between two different pictures

I measured the changing frames in File Copy before changing the painter. Each step built a new picture, but 99% of the tile positions stayed the same. In a separate worktree I tried copying the picture and unpacking the few changed tiles. The first two passes matched the old output, so I repeated the test with short edges, jumps, a corrupt tile and a movie made of random noise.

All 48 tests passed. The [frame test](QA/SourceDeltaProbe.md) compared 5,316 frames with full decodes. The new painter took 127 µs per step, down from 2,513 µs. In a window the same step went from 1,880 µs to 97 µs. All 15 captures matched in four launches. Next I'll check how the app lets go of the last clip and retest the release candidate.

## 19:41 UTC · Closing the clip

Twelve passes through four movies finished with the stage and the last tile gone within 360 ms. After 2.5 seconds the process still used a median of 153 MiB with the first five changes and 162 MiB with the sixth. The readings varied a lot. I added a longer test that also samples the bytes in use across malloc zones. I'll compare the two readings and run the demos a few more times.

## 19:41 UTC · The guide and the last picture

The candidate includes the partial-frame change. Its release notes now explain how to see the change in File Copy and how to compare a take at the same frame. I checked the local links in the guide and README. I'll repeat the tests, then package a clean build so I can try those instructions again outside the test app.

## 19:45 UTC · Checking the size of the playback gain

I reran both demos six more times per build. With eight runs on each side the whole-app CPU difference for playing File Copy fell from 42% to 3%. Replaying the take used 9% more. I kept all [210 rows](QA/Hunt/partial-windows.csv) and will check the take compositor separately. I also checked that the ranking rejects missing, repeated, zero, negative and nonnumeric samples as well as a mistyped ratio.

## 19:48 UTC · Playing all six changes together

On 1.0.1, all 48 tests, 48 guide checks and 535 window checks passed. The window drew 168 frames, 109 in the take I recorded during the test and 168 after ten demo changes. No display callback crossed the test's lateness threshold. The [File Copy guide](Documentation/Screenshots/FileCopyGuide.png) comes from that build at the smallest width. I left the original screenshots and 1.0.0 download in place.

The next step is a clean build, followed by a check of the packaged app and the copy built with Command Line Tools.

## 19:51 UTC · Checking replay separately

The isolated take test didn't reproduce the extra CPU cost for File Copy in the window. All 1,300 complete image buffers matched. I saved the [six timing pairs for each movie](QA/Hunt/take-direct.csv) with the window results. The longer memory check is still running.

## 20:02 UTC · Eight playbacks per process

The longer run finished all 32 cycles and 64 checks of the view and last tile. Both builds ended within 0.5 MiB of their initial live allocations after close. The [report](10WH.md#what-stayed-in-memory-after-closing-a-clip) keeps the higher median process footprint separate. I also checked the proposed GitHub merge of each of the eight PRs against its local tree. All matched. The four published 1.0.0 assets still match their local digests.

## 20:05 UTC · Opening the candidate from GitHub

I cloned the public 1.0.1 branch without signing in and opened the published guide image separately. It matched the capture from the app. The README, release notes, timings and in-app guide source matched byte for byte. The independent example check passed all 116 frames.

I tested slow reads, truncated input, cancellation and the memory limit with IP traffic blocked. Both Apple silicon and the Intel build under Rosetta passed. Each rejected 66 invalid requests and reopened three completed movies at 116 frames. Cancelling the other six writes left no files. The first export comparison gave mixed times, so I'll repeat the same tests in reverse order.

## 20:13 UTC · From a disk image to a finished movie

I opened the app from the disk image on Apple silicon and under Rosetta. I switched demos and opened both guides. On Apple silicon I recorded a take, jumped to the previous cue and pressed B twice. The checkmark changed to an arrow and back at frame 64. I also verified the version and both slices of the signature.

All 96 writes in the [export comparison](Documentation/Verification/Candidate.md) had the right duration. All 3,900 pictures matched before encoding. The time to write an MP4 varied across runs, even when the time to assemble a take fell sharply. The CSV includes every pair.

I'll check out this revision from GitHub and run the tests and packaging steps again. I'll keep the results beside the local disk image so the commit I tested stays the same.
