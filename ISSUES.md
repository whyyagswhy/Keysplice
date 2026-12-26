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

## First instrument window

* S01. LaunchServices rejected the app with status -10810 twice when opening with two long output-redirection paths. Its ad hoc signature verified. Normal open with only our audit argument immediately launched and made seven captures. Subsequent tracing narrowed the problem to pre-existing files in Documents. In-process file opening also blocked on an existing audit log. Keep fresh per-run destinations with no pre-created files. With those paths the normal redirected launch worked and produced all seven images, an empty stderr log and PASS. No permission or machine setting changes. Audit code is excluded from normal builds.
* S02. A guide landed 8 points below its neighbors and the demo text tag was missing. Use one baseline per aligned row and compare resource folder paths rather than URL metadata.
* S03. First Xcode logs warned about a destination with two architectures and an unused App Intents metadata pass. Specify the build host architecture and remove that unused generation step.
* S04. The standard traffic lights were far above the product title on the first run. Test a unified native titlebar.
* S02/S04 retest. A native unified toolbar moves the actual traffic lights into the header. The light and dark captures show the demo tag and an aligned row of key letters.
* S03 retest. Selecting the host architecture eliminated the duplicate-destination warning. Guessed opt-out build settings did not stop Xcode's extractor and were removed. Explicitly linking Apple's AppIntents framework let the extractor run cleanly with no shortcuts registered. Release build succeeded with zero warnings.
* S05. First drag host build used override on a SwiftUI required initializer. Added required and repeated the build and smoke run successfully.

## Control study

* C01. In the first control pass an apparent area drag and score drag sent through the app queue did nothing. Neither spacing five events over 150 ms nor disabling background window movement by itself fixed it. Replaced both gestures with an NSView receiving mouseDown, mouseDragged and mouseUp. Use the down timestamp on the keys too. On the repeat, key S fired once, A moved from (30,91) to (13,64), and the score scrubbed to frame 74. Captures show both changes. Added assertions and reran.
* C02. The accessible score and editor initially exposed AXUnknown. Added a slider representation, a named image, area description and associated actions. Reread the tree. It now reports AXSlider, AXImage, four AXButton keys with durations and named toolbar items.
* C03. The first raw menu dump appeared to list Full Screen twice. Removing it lost the command, removing its key equivalent lost the shortcut. Logged each item's modifiers and visibility. AppKit was adding a visible Globe-F version while preserving the hidden Control-Command-F equivalent. Restored both, confirmed one visible entry. Other injected system alternates should also be counted by visibility.
* C04. The initial audit value reader had ambiguous Swift dynamic dispatch. Scope the selector call to objects responding to accessibilityValue in our own tree. The captured timing text came from a unique test pasteboard.

* C05. While playing the original with a take available, the Take button showed Play but only stopped the original. Split the timer shortcut from that button's action. It now requests the take directly. Also expire transient notices at new playback or reset. Exercise the switch through both buttons in the full test.
* C06. A tap rounded up in the last half-frame of the ten-second live limit could be silently rejected. End the previous take first when the rounded cue would land past the allowable interval. Add a boundary test.
* C07. A snapshot made while the pointer occupied the last stage area correctly highlights F even on a background key window. Gate hover feedback on active window state for background windows and releases.

* C08. The first interface renderer chose an invalid bitmap color-space constant. Changed the cache target to device RGB. The running copy view produced a 158-frame recording and a byte-identical new fixture copy. The decoder separated 3 movements at 9, 29 and 104.
* C09. The audit exited before the first minimum-window capture. Retried the launched bundle and sampled our process. Its system state-restoration prompt blocked the new audit before applicationDidFinishLaunching. Stopped only that test instance. An isolated direct launch and LLDB run traced the original trap to the audit's forced bitmap unwrap at Audit.swift:40. Replaced capture unwraps with explanatory thrown failures, opted test instances out of state restoration for that process and added an explicit minimum-size check. No system preference was changed.

* C10. Confirmed the hosted window minimum had become zero despite the launch setting. Moving that assignment later didn't fix it. Specified minimum sizes on the root SwiftUI content and used NSHostingSizingOptions.minSize. Two repeated runs report an effective minimum window of 730 × 578, including AppKit's titlebar. Both captured successfully. C05 retested by clicking Take during Original. C07 retested on inactive windows.
* C11. Minimum width wrapped the product name. Use a one-line title, shorter Open label and omit the redundant mark in narrow windows. The Delivery bar's key guide was higher than its neighbors. Align the guides for vertically intersecting areas. Rechecked both at 730, 1080 and 1498 points in the running app.

* C12. A successful build copied the ICNS but the generated Info.plist omitted CFBundleIconFile. NSWorkspace returned the macOS generic icon. An explicit input plist fixed metadata. The previous location still returned its cached generic grid. Verified the standard icon lookup at a fresh project-local path and opened the resulting 256 pixel image. The four keys are visible. Did not disturb the system icon cache.

## Core tests

* U01. The sparse- and portrait-clip probes identified a rotated motion in the top left. Reference decode of the display matrix places it bottom right. The first XCTest run confirmed all four color samples and both coordinate assertions failed. AVFoundation's track and Core Image's image use opposite Y directions. Conjugate the transform, normalize the origin, preserve the already-decoded BGRA values and verify again.
* U02. The IDE-launched runner stalled opening the test bundle in Documents. A one-second stack sample showed the wait inside opendir while loading NSBundle. Interrupted only this xcodebuild test, checked the runner exited and used xcrun xctest directly against the same bundle. That completed in 5.4 s. The project test command now uses build-for-testing plus xctest, avoiding the launch wait and an internal IDE diagnostics warning.

* U01 retest. All six portrait assertions passed in the 19-test run. The four quadrants and the location of the motion now agree with the independent reference frame.

* U03. In the first 26-test run the orientation of the exported file was right, but green was 150 instead of 128 and red was 231 instead of 255. ffprobe showed an untagged matrix, transfer function and primaries. Supplied explicit Rec. 709 settings to AVAssetWriter. ffprobe now reports all three tags as bt709. Reran the failing test without changing the tolerance. It passed.

## Native file service

* N01. The programmatic driver saw a visible NSRemoteView but no selected file after simulated arrows, accessibility lookup, assigning the name or typing the prefix. Invoking NSSavePanel.ok from the audit raised NSGenericException inside AppKit. Removed that route entirely. Closed the affected test process only. The separate, already-authorized Cua driver found the exact Transfer.mp4 element under the app window and AXOpen dismissed the sheet. Although the driver returned an AX error, observed a new app capture labeled Transfer and a Save panel later, so did not repeat the Open.
* N02. The service reported an unverified press on the Save panel. The requested file did not exist in the isolated folder. The audit code limits file callbacks to test paths only. Added traces to check the destination against that folder both before and after the service acts.

* N02 diagnosis. In a fresh app instance the sheet reported the requested directory but its URL and visible Where field both used the home folder. A visible project folder, changing the order of configuration, reassigning the directory and typing to the remote surface didn't fix the default. The confined callback correctly refuses a file outside the isolated test location. Selecting each known directory component in the Save sheet's navigation column and checking the displayed Where field after each step worked. The target reached the isolated Panel folder, and the location and suggested filename passed both checks. Confirmed using the actual Export control. The movie decoded to 87 frames at 60 fps, matching the take. [Save sheet](Documentation/Evidence/SavePanel.png) and [output](Documentation/Evidence/Transfer.mp4). The OS chooses the initial location. The app only writes on confirmation.

## Walkthrough calibration

* H01. Swift 6.4 warnings-as-errors flagged unmutated local weak references in the memory test. Used a pair of small weak-reference holders. Compiled successfully.
* H02. Undo after simulated Redo showed two actual undo steps in the history. Inserting a pause did not help. The test first used two lowercase characters and then two uppercase ones. Probed NSEvent from a local Core Graphics key event. For Command-Shift-Z, the actual pair is z and Z. Generate test shortcut events from virtual key codes inside the process. No system keyboard events are posted.
* H03. The first query for the loaded accessibility tree occasionally returned fewer than four keys while all four were already rendered. Await the expected nodes for up to 960 ms, log the actual names, and fail if any are missing.
* H04. Observed stale timing tracks in the area editor after clearing its boxes. The editor should show cues for the current draft.

* H02 retest. Real shifted key characters fixed Undo and Redo. The stronger assertion requires canUndo and an empty redo branch after the reset is redone. Both shortcut and menu paths passed.
* H05. Command-Question Mark did not fire from the virtual slash key. Neither a literal question mark nor Shift + slash as the menu equivalent matched it here. An independent NSMenu probe matched Command-Slash, as well as shifted and unshifted Z and W. Use Command-Slash for the guide.

* H04 retest. After clearing, no colored track remained. A two-box draft showed two cues. Both assertions passed in round-editor2.
* H05 retest. Command-Slash opened the guide in round-files3 and round-files5. Return and Escape both dismissed it.
* H06. In the inactive audit window, a simulated click on Discard Take after cancelling Quit left the confirmation visible. Both choices were the same color. A longer delay before pressing did not resolve it. Checking AppKit activation, destructive role and accessibility behavior separately.
* H07. Repeated stderr sandbox extension diagnostics accompanied simulated drops via a private NSPasteboard. The import, rejection and recovery assertions all passed. Check bookmark creation and reading separately.

* H06 follow-up. Kept the destructive role. Highlighted the safe choice in ivory and gave the destructive choice a separate outline and coral ink. AXPress on Discard Take worked in the inactive window, clearing only the in-memory clip. A real foreground press still needs checking.
* H07 resolved. A minimal command-line probe outside the app reproduced the error before any file read, including with an NSPasteboardItem instead of NSURL, with and without security-scoped access, and even on reading a string. A pasteboard produced by a different process worked cleanly. The test now supplies URLs from a child process to its own named board. round-input3 passed with zero sandbox errors. Production drop handling and security-scoped reads are unchanged.
* H08. The separate thumbnail utility crashed once in AppKit text layout when drawing captions before NSApplication. Replaced NSString drawing with a Core Text line and explicit font. Three successful sheets including all 14 stress/layout captures.
* H09. The About panel captured a generic grid icon. A fresh bundle had already passed an NSWorkspace icon check, but an old development path still showed a stale icon. Test an explicit NSApplication icon at launch, leaving the system icon cache unchanged.

* H06 retest. A window-only external AXPress reached the empty state on round-confirm1. round-trial1 also confirmed AXPress to replace a clip and Command-D to close. Return and Escape retain a take. Keep the native destructive role and do not bypass macOS first-click behavior. Check actual pointer delivery separately.
* H09 resolved. Setting the NSApplication icon fixed the running app icon but the About panel still showed a grid on round-window2. Passing the application's actual NSImage to the standard About panel resolved it in round-window3. NSWorkspace returned the drawn mark on the rebuilt audit path too.
* H10. macOS logged automatic AppIntents registration error 4097, a denied PerfPowerServices Core Media donation and a libxpc assertion. [FrameworkProbe](QA/FrameworkProbe.swift) imports only AppKit and AVFoundation and reproduced all three. otool confirmed that the probe does not link AppIntents directly. No Apple account or permissions changed. A BaseBoard port lookup also appeared at a sheet transition. An intentionally corrupt movie logged FFR error -12848 at the precise read time. Some CoreMedia messages have private contents and cannot be further interpreted here. No crash or lost state followed.
* H07 follow-up. Unified logs for the rehearsal still contained CFPasteboard sandbox cache misses (-9) with the named board and short-lived supplier process. No file URL was lost. Keep checking separately from stderr.

* H11. The first press animated both the movement of the key and the replacement of the cue label. At 111 ms the old 1133 ms cue and the new 0 ms cue appeared superimposed. Animate the physical movement separately from the typography and verify via the key strip.

## Round 1 · What a key means

[366 checks](Documentation/Reviews/round-1/Checks.txt) · [All eight contact sheets and host windows](Documentation/Reviews/round-1)

Reviewed the 67 instrument windows, 23 played frames, 21 key samples and four host images of a fresh panel run. The panels themselves are separate macOS services. The named source was selected via Accessibility and the save filename and exact containing folder were verified before and after submission. ffprobe measured 87 silent H.264 frames, 1536 × 576 at 60 fps. In the instrument, 168/168 original, 110/110 retimed and 168/168 warm frames reached draw, no late ticks. Idle was 0.041–0.059% of one core. The first and last warm pairs were 514.0 and 521.2 MiB physical footprint. The larger-than-baseline working set includes the entire UI walkthrough, captures, full-screen backing and test data. Output and tile references released. Monitor this again. Added observations in unified logging included two OS CoreAnalytics drops of VTPixelTransferSessionPerBuild due to a NaN in Apple's payload. No app analytics are included. Existing OS diagnostics described above recurred. No stderr other than the test isolation notice, no crash.

### Designer review, in priority order

1. R1.1. A frozen pose does not tell me whose timing I am looking at. The switch between playback buttons resets the time, so a one-frame comparison is impossible.
2. R1.2. In [Travel](Documentation/Reviews/round-1/Travel.jpg) at 74–105 ms the numerals of the old and new cues crossfade into an unreadable jumble. See H11.
3. R1.3. The round orange standby light reads like a recording indicator. Even a copied timing sheet looks like a recording.
4. R1.4. The first instruction tells me to tap keys, without saying what plays. At one area it still uses the plural.
5. R1.5. The [drop target](Documentation/Reviews/round-1/Documents.jpg) doubles up with the heading underneath. The dashed rule crosses the window controls.
6. R1.6. An oversized file gets a memory warning. A file over 800 MB is refused regardless of working memory.
7. R1.7. The four muted area tags almost disappear on the dark stage. Red is particularly hard to read when scaled.
8. R1.8. A 4K original is silently described as 1600 × 900. This is the working resolution and needs to be identified.
9. R1.9. The no-motion state has a tall blank screen, two buttons and no guidance on the kind of clip that works.
10. R1.10. The header's copy glyph could mean a duplicate or a movie frame. The timing sheet is too well hidden.

### First opening, without the guide

D is the first thing I want to press. The stack moves as expected. I hit A and F and get a rhythm. Space stops and a second Space plays. I want to hold the picture and see the original at this moment. Original starts over. This is the main gap. I would also hesitate to drop a full-length recording when the length rule is hidden. The controls need to explain the sample, eight-second limit, and what can be shared by text.

### Follow-up between rounds

* R1.1–2. Same-time comparisons through B, the ruler and Performance menu matched the two clocks, including freezing replay and a jump back to 2.700 s from a shorter take. The new 21-frame strip showed a clean cue change. Under load the button tint showed too late. Apply key-down immediately, and keep a spring on the way up. Rechecked on Delivery, where the very next sample was down.
* R1.11. During a busy capture, rasterizing a key took longer than the target interval. The sampling loop no longer suspended and starved main-thread animation until nearly the final image. Always yield between samples and include two later images as a check on the return spring. Playback measurements remain separate.
* R1.12. Testing the installed Exit Full Screen item with Control-Command-F in a detached NSMenu failed even though the menu action worked and its title switched correctly. AppKit had installed a visible Globe-F item and a hidden Control-Command-F item. A small probe showed a function key modifier is only supported on a system-provided menu item. Test both with the original menu and a bound window.

* R1.12 resolved. Using the installed View menu with the test window as receiver, the visible Globe-F equivalent entered a 1512 × 949 full-screen Space. The hidden Control-Command-F equivalent left it and restored 1080 × 710. The Exit title was visible between the two actions.

## Round 2 · Fit and comparison

[381 checks](Documentation/Reviews/round-2/Checks.txt) · [Window and motion sheets](Documentation/Reviews/round-2)

All 27 tests passed. A clean app launch rejected the network bind, survived the full stress run and exited through Quit. The next process accepted Transfer.mp4 from Open, then wrote and decoded a silent 87-frame MP4 through Save. The shortcut to go to a folder did not reach the service in background delivery. Used the AX file browser, checking the displayed folder at every step. The separate service test again wrote only into its own Panel folder.

Reviewed 70 windows, 23 key positions, 23 movement frames and the second process's four host images. [07a and 07b](Documentation/Reviews/round-2/Console.jpg) show exactly 0.617 s in both pictures with different poses. 07c retains the way back to 2.700 s. The key now moves on the first press sample with no overlapping cue, returns before a retrigger and settles after it. The standby keyboard, size limit, singular instruction, solid drop surface, higher-contrast guide letters, visible Copy Timing action, Scaled label, no-motion suggestion and exact 800 MB error all appeared. R1.1 through R1.12 passed those retests.

168/168, 109/109 and 168/168 distinct draws. One 29.63 ms display callback on the cold original, none late on replay or warm original. 95th percentile 16.69 ms or better. Idle 0.035–0.057% of one core. Five swaps settled to 516.5–518.7 MiB physical and ended 2 MiB higher than the first. Both probes and the stage released. The framework messages from H10 continued, including opaque CoreMedia entries. The short-lived provider still produced eight pairs of file URL errors in the unified log. A small second-process experiment kept the provider alive through consumption, then the same four reads had no logged errors. Integrate and check.

### Designer review, in priority order

1. R2.1. The guide layout aligns a row by its lowest member. A tall movement beside two stacked ones can drag both letters to the same point. Reproduce it visually.
2. R2.2. The idle Space symbol looks like an accidental horizontal rule, particularly in the [tall window](Documentation/Reviews/round-2/Windows.jpg).
3. R2.3. A pressed key tints its small gray cue. In the four-key capture the cue needs more contrast against pale gold.
4. R2.4. “Held” can mean a physical key or a region that never plays. Use distinct language for an omitted region.
5. R2.5. No spoken element in the first accessibility tree describes the movie. Key values identify timings but do not locate the movement.
6. R2.6. In live recording the ruler advertises scrubbing and shows the double-ended cursor even though dragging is ignored.
7. R2.7. The comparison target is small and “B to switch back” does not say which picture comes next.
8. R2.8. Success and failure feedback both use the same check mark. A failed copy should say so visually too.
9. R2.9. I can see how to drop a clip into the window. I cannot use a movie as the starting point by opening it with Keysplice in Finder. That is a gap in a Mac file tool.
10. R2.10. In testing fast combinations, consider the transition from a bare key to a Command shortcut. The modifier filter is ahead of key release. Test whether the light actually sticks.

### First opening from a file

The demo teaches the keys. The first useful thing I want to do with my own file is open it directly from Finder. In the app, the stronger tags make a portrait change easy to find. At first I read “Held” as a hint to keep a key down. I can match the two pictures now, though the two-way arrow deserves a larger target and a more specific hint.

* R2.1 and R2.10 confirmed. In round-tricky2, placing two regions over the fan and a third tall one over the spring hid A directly beneath S. Holding Command when releasing S left the cap down 290 ms later and failed the new assertion. Added Control to the same check. The new layout searches beside a region when space below it is occupied and reserves space around every letter. Release now runs before modifier filtering.
* R2.11. The first Swift 6 build with a live pasteboard provider stopped on a nonisolated callback risk. Isolate both the owning board and its reader closure on the main actor. The second build passed and reached the suspected input failure.

* R2.12. Splitting the button face to address a compiler type-check timeout left a reference to its local width test on the outer view. The follow-up build stopped on that expression. Read the outer geometry directly. Release built without warnings.
* R2.1–8, 10–12 retest. All 30 tests passed. The crowded layout now shows A above the fan, S below it, D under the spring and F separate. Both modifier cases released. The running comparison reported an AXImage named “Screen recording” and a left-hand position for A. The status and ruler switch together. Reviewed 05 and 07b from round-compare2. The file regression passed. Only two file URL error pairs remained, coincident with the unreadable and missing files. Give the unsupported file an actual inode and exercise the unreadable one as a direct Open as well.

* R2.9. Added alternate movie handling, an early-launch URL queue, one-file validation, draft protection and a guard for repeated open requests. Verified LaunchServices [opened Steps](Documentation/Evidence/Finder.png) and advertised Keysplice without selecting it as the MP4 default. The direct open study also preserved the old take on cancellation.
* R2.13. The view cache of a native busy sheet omitted its material and button title. The actual window image showed a labeled OK button. The text was too generic. Specify the action in the way and how to finish it. Use the [window capture](Documentation/Evidence/Busy.png) to judge that sheet.
* R2.14. A standalone driver test succeeded through the busy sheet and then failed during a test-only open of a second fixture in Documents. The 32 s watchdog kept the previous movie. Sampled the process during the wait. CoreMedia's URLAssetWorkQueue sat in __open with the main thread free. There is no proof of why the OS blocked that file. The exact load switch passed twice from the local test runner. Limit the external launch test to the URL macOS hands to it and resources inside the bundle. Also check for cancellation before metadata work, report unexpected reader errors instead of assuming cancellation, and expose the actual failure to the test log.

* R2.13–14 retest. Used two fresh LaunchServices processes. [Portrait](Documentation/Evidence/FinderPortrait.png) opened as one movement when supplied as a document. The updated sheet offered OK in the native window. Pressed it by accessibility role, saw 20e and verified that the app completed its rapid load switch, marker and exit. The separate process with network disabled also opened Steps, Portrait and Kinetic in order and passed the latest-request check.

* R2.15. New 814, 815, 939 and 940 pt captures found an actual title loss. One point after compact mode ended, the mark, Open Clip and Copy Timing labels returned together and Kinetic became a single ellipsis. Reintroduce the mark at 790 and full controls at 900. Test both sides of each change and inspect the original 815 pt case.

* R2.16. Asking to open a movie when another sheet is attached now has its own real test. Verified queuing behind the cancelled Open panel, retaining a pending choice and completing an export despite the second request in round-files3. A named panel is checked with its title and an enabled OK button. This run passed 280 checks. One pasteboard permission error remained exactly at the deliberately unreadable test file. Its recovery panel worked. No file URL errors appeared for readable or unsupported files.

* R2.15 verified. All seven transition widths passed both button containment and title width. The 815 pt capture now shows “Kinetic”. NSApplication dispatch recognized one long S and ignored seven repeats. Checked the ruler focus ring and forward and reverse stepping.
* R2.17. Window capture of a request received during export revealed a stale present tense. The underlying status already read “Movie exported” while the alert still said “Export in progress”. Describe what happened at the time of opening. Retest with a short export and the alert left on screen.

* R2.17 resolved. Repeated all three native interruptions through separate window-level confirmations. The [replacement alert](Documentation/Evidence/22a-busy.png), [file dialog alert](Documentation/Evidence/23a-busy.png) and [export alert](Documentation/Evidence/28a-busy.png) show the reason and the next action. The last now explains the past event even after “Movie exported” appears. The app reopened, decoded and checked the finished file.

## Round 3 · Reading an unfamiliar recording

[433 checks](Documentation/Reviews/round-3/Checks.txt) · [Contact sheets](Documentation/Reviews/round-3) · [Native panel hosts](Documentation/Reviews/round-3/PanelHost.jpg)

30/30 tests. Opened and inspected 86 window captures, 23 key renders, 23 movie samples and the four native panel hosts. The new checks covered keyboard focus, delivery via NSApplication, all three interruptions plus an active draft, rapid file changes and seven header widths. The project-only file selection and export both succeeded in the second launch. ffprobe saw H.264, 1536 × 576, 60 fps and 87 frames with no audio stream. The separate window service moved between Spaces during testing. Waited until its tree was available. A full tree timed out and an older selection went stale. A shallow read confirmed both the exact name and folder before using a fresh Export button.

One late interval on each original pass, 29.62 ms and 29.60 ms. Each drew 167 of 168 frames. The take drew all 109. Idle was 0.744% of one CPU after leaving full screen, then 0.066% and 0.108%. The first warmed pair used 576.2 MiB, the fifth 573.6. The view and tile lifetime checks passed. The footprint after all the captures remains much higher than in a new process. Look at that independently. No crash. The same framework messages as round two, including the known negative-input messages and the one unreadable file URL. No unexpected stderr from Keysplice.

### Designer review in priority order

1. R3.1. [37-portrait](Documentation/Reviews/round-3/Inputs.jpg) puts A on the static blue quadrant above the moving black one. Use the free space at the right of the narrow movie, level with the actual movement.
2. R3.2. Labels look like little keys. Clicking a label should play that area, even outside its bounds. Check this directly.
3. R3.3. On Delivery, the progress bar's S is noticeably higher than its neighbors. The bar and the adjacent icons are different heights yet form a row. Keep their labels together, with the protection for stacked areas.
4. R3.4. Two original playbacks each missed a frame. Log the exact index, then check how elapsed time is sampled against the display callbacks.
5. R3.5. The ruler uses the number of frames for the colored notes and one fewer for its pointer. That is almost a frame of visual drift at the far end. Use a shared mapping for the playhead, bars and pointer.
6. R3.6. In Areas the feedback tells me about a corner. It never suggests how to move it precisely from the keyboard. Make the arrow and Option shortcuts visible and keep the minimum width legible.
7. R3.7. The Open Clip errors look alike, even when the header is naming the previous movie. Identify the failed file by its last component.
8. R3.8. Empty-state format guidance omits M4V. Give it the same list as drag feedback. “Move apart” suggests motion away from the other object, when the important thing is a gap between the movements.
9. R3.9. The Original control shows a stop square during playback but keeps its Play help. Reflect the action that a click will take.
10. R3.10. The guide letters stay unchanged when I point at the corresponding key, even when the associated movie area is too small to spot. Carry hover across the key, area and label.

### First use, without the guide

I could immediately swap the order of the four objects. On the sparse grid, where nothing moves at the start, I reached for one of the little floating letters first. The connection is less clear once the movie is tall and the A floats over the wrong quadrant. The file copy example made the purpose clear. After pressing D I wanted to know whether I could change just S's rectangle by one pixel. I found the corner but needed to guess how to do that without the mouse.

* R3.11. In 28-rendering the new interruption sheet dimmed a host that had already reached “Movie exported”. Move the render capture earlier and assert the visible progress indicator. Keep the sheet test as a separate moment.
* R3.12. An accessibility read of an expanded Save sheet can exhaust the time budget on nested controls. Use a shallow traversal of the current dialog for the last directory, name and Export verification.

* R3.1–3, 10. The first click on A left an empty take in round-tags1. All four label taps then passed in round-tags2. The hidden letter generated no hit. The simultaneous highlight of the spring, S letter and S key is visible in the hover capture. This check set the hover value through the deck. The tap checks used real mouse events in the window. The new layout identifies a single row with a common vertical band and gives a narrow movie a margin for labels.
* R3.4. The four isolated playbacks of the original missed indices 38 and 3 on passes one and three. These matched the two 29.6 ms stalls. Other passes included one late callback without a skipped frame. Align the preview to presentation targets, absorb at most a single frame at 50–60 fps, and catch up on a longer stall. Keep the recorded taps on their event timestamps. The export already renders every frame by index.

* R3.4–5. The [four-pass retest](Documentation/Reviews/round-3/DisplayRetest.txt) drew 168/168 frames on all four passes. The first and third contained 29.67 and 29.64 ms late callbacks. The clock change did not remove system scheduling delays. The sampled pictures no longer skipped. Added tests at 24, 25, 30, 50 and 60 fps, skipped updates and a round trip through every frame of seven timeline lengths. Center the pointer in the same interval used by the colored bars and scrub hit target.
* R3.6 clarification. The editor did show the arrow hint before making a take. It disappeared when editing a take because the undo notice replaced it. Keep both. R3.7–9 now identify the failed filename, cover all three input types and describe the stop action. A focused writer test will check the progress state and save a timing sheet from the test-only clipboard alongside the exported example.

* R3.6–9, 11 retest. Inspected the arrows and undo note together at 1080 pt with a take. The file tests checked each failed filename, dismissal and restoration of Sparse. In the portrait render A now sits beside the right column. The three Delivery letters share their baseline. In the writer test “Rendering your take” and Cancel were present before the app received the second open request. The one-key movie had 87 video frames at 60 fps. The sheet said 1450 ms. The cue delta wording could be misread as measured from frame zero. Specify which start the delta uses and put exact frame numbers beside the rounded milliseconds.

## Round 4 · Can I reproduce that exact moment?

[454 checks](Documentation/Reviews/round-4/Checks.txt) · [All sheets](Documentation/Reviews/round-4) · [Panel hosts](Documentation/Reviews/round-4/PanelHost.jpg) · [Fresh process](Documentation/Reviews/round-4/FreshProcess.txt) · [Sample](Documentation/Example)

34/34 tests. Reviewed 88 window states, 23 key samples, 23 drawing samples and four host captures from a separate real Open and Save pass. Its movie reopened in Keysplice and ffprobe identified 87 video frames at 60 fps with no audio. Separately, the app's three-key export and text were used by the independent checker to compare every frame against the source, including the idle background. The largest per-region, per-frame mean error among the samples was 1.372 on the 255 scale.

Preview drew all 168, 109 and 168 frames in the three passes. A late tick on take frame 56 lasted 29.65 ms. The cold source draw gap reached 32.35 ms. CPU in the first 1.65 s after full screen was 1.291% of one core. It was 0.045% and 0.217% in the two idle periods after playback. The first and fifth warmed movie pairs used 475.0 and 472.9 MiB. The stage and tile checks passed. In a fresh process without the window captures those pairs used 309.7 and 316.6 MiB, then 96.5 MiB after unloading. All 446 preview frames drew in that run. Its three idle measurements were 0.053%, 0.072% and 0.112%. The largest draw gap was still 34.15 ms. These are calls to draw, not physical presentation measurements.

No crash. The earlier system messages recurred, including the deliberately unreadable and malformed inputs. FFW_QT/ISO also logged -12780 in the vicinity of the new cancellation test. Isolate it with timestamps before drawing a conclusion.

### Designer review in priority order

1. R4.1. After pressing G, passing over the movie can still draw a tinted rectangle. The user needs an unmarked frame for comparison.
2. R4.2. Close and Quit can drop a changed area draft. Preserve the draft and explain how to finish or discard it.
3. R4.3. The bars mark exactly when a cue starts, but the mouse has to land on a tiny interval. Let the keyboard jump between those starts, including repeated taps.
4. R4.4. The copied sheet counts frames from zero. The playhead's spoken value counts from one. Identify the same frame consistently.
5. R4.5. No visible indication of the exact frame index for a developer comparing the image to the sheet. Include it with the clock without shifting the ruler.
6. R4.6. The draft's coordinate line, keyboard hint and take warning compete for space. Inspect all three at the minimum width with an existing take.
7. R4.7. The ruler tooltip suggests the arrow keys scrub in Areas, where they actually edit the rectangle.
8. R4.8. Help has room for the clean view and precise navigation. Escape is worth teaching because it lets me try a performance without losing my previous one.
9. R4.9. The comparison legend changes its line height when it becomes a button. Keep its baseline in place.
10. R4.10. The timing sheet's long heading spans far past the last field. Make a short, aligned cue table and define its delta separately.

### First use, without the guide

I get the instrument immediately and tried a short chord. The real file copy was more interesting. I wanted to see the original on the exact frame that the bar starts in my take. B did the switch, but even with the clock visible I went back and forth across that frame. After trying a manual boundary I reached for Close to get out and discovered that Cancel and closing the window can mean the same thing. I would expect a choice before losing work.

* R4.1–2. The earlier captures show a yellow S outline with guides off and Close returning to the player with a modified rectangle lost. In round-tags4 hover still highlighted S on its key without marking the image. In round-editor6 Close and Quit preserved the edited rectangles, with an instruction that fit at 730 pt. Dismissing and applying were both retested, as was quitting after changing a fresh clip with no take. The first build of the new guard required an explicit window unwrap for the accessibility announcement. Fixed it and built cleanly.
* R4.4, 6. At 730 pt all three lines fit with an existing take. Retained them and added brief keyboard help to Cancel and Done. Directly performed AXIncrement and AXDecrement on the SwiftUI slider in round-focus3. Each changed the picture by one frame. A previous test group had stopped at the expected draft failure and left a stale focus log. Checked timestamps and reran explicitly before counting it.

* R4.11. Two of three repeat tests produced -12780 near the long render's cancellation. FigAssetWriter also logged -12785 in two runs including an earlier trial. [A separate 600-frame control and ten partial writes](Documentation/Reviews/round-4/WriterProbe.txt) using AVAssetWriter directly produced -12780 five times within cancelWriting and never in the control. Marking the input as finished first still gave cancellation diagnostics. Kept the normal cancellation API. The code now checks cancellation before starting the writer and after waiting for an available buffer. It holds the Quit guard through cleanup and acknowledges the actual outcome. In round-writer9, repeated Esc, Cancel by mouse, immediate Quit during cleanup, successful decode on retry and subsequent overwrite refusal all passed. The new acknowledgement was visible. All intermediate files were gone when the guard lifted. The OS diagnostic can still recur when asking an active encoder to stop.

* R4.3–5, 7–9. The first new clock returned AXUnknown on the real window. Combined its children as static text. In round-compare7 the value was “00:00.000 of 00:02.800. Frame 0.”. The application menu accepted both Option arrows. The keyboard and menu landed on the first and second original cues, then on both recorded starts, including A and F together at frame 20. I checked the clock and the colors against the stopped images. B held the comparison at the right frame. Stepping back returned to the first cue without editing. Disabled these commands for live recording and area editing. Matched the label line height, clarified the tooltip and expanded the guide.

* R4.10. The sheet now names the reference point once and aligns four columns, including negative and positive changes and chords. The corresponding unit test compares the actual widths and field values. Round-editor7 retained Option resizing. Round-sizing5 passed the seven tight widths. I inspected the new help at minimum size and the two-line clock in a light, stopped take.

## Round 5 · Precision and discoverability

[490 checks](Documentation/Reviews/round-5/Checks.txt) · [Contact sheets](Documentation/Reviews/round-5) · [Panel hosts](Documentation/Reviews/round-5/PanelHost.jpg) · [Current example](Documentation/Example)

35/35 tests. Opened all sheets, including 96 window states, 23 key poses and 23 movie samples. In addition to the 490 assertions, a separate system panel run selected the exact test file, confirmed the project output location, exported 87 silent H.264 frames and reopened the result. The new sample on disk is the three-key performance from this round. A second decoder read all 116 frames at 60 fps and compared them to the cue table. The worst mean per-region error was 1.372. D at 0, S at 29 and A at 61 agree with the text.

The original, take and warmed playback drew 168/168, 109/109 and 168/168. One 29.64 ms late callback on original frame 103. Maximum draw gap 33.17 ms on warmed playback. The first idle observation includes the return from full screen and measured 1.626% of one CPU. Subsequent idle observations were 0.063% and 0.083%. Warmed footprint 468.2 to 468.3 MiB. The release checks passed. No crash, application stderr or writer error. The recurring AppIntents, BaseBoard, pasteboard and framework messages were present, including the rejected file. Five CoreMedia entries were redacted during the swap test. Their contents are unknown. All ten opens succeeded.

### Designer review in priority order

1. R5.1. The new small cue letters inherited colors meant for bars. Computed contrast with the background was 4.33 for dark A, 4.31 and 4.49 for light S and F. Give small lettering a separate palette.
2. R5.2. The file copy is the best reason to come back, yet is a menu item behind a generic Demo label. Show both example choices where the label is now.
3. R5.3. The word Delivery could suggest sending something. Call the example File Copy on screen.
4. R5.4. The top of the full-screen window reserves a gap for three invisible traffic lights. Align the instrument mark to the screen edge there.
5. R5.5. Cancel and success both use a tick. Use a different symbol for the interrupted export.
6. R5.6. Pausing with B gives an exact cue, yet at small widths the return shortcut is hidden. The clock button and the menu keep the control available. Check the narrow case on a long-to-short comparison.
7. R5.7. The key traces look a little like audio in isolation. Describe visual motion in their help.
8. R5.8. The time ruler positions are clear but the stop action on a playing Original or Take can be missed by a listener. Check the button values, including playback.
9. R5.9. The draft warning that changes clear a take remains on a single line at 730 pt in the screenshot. Check a four-digit coordinate and four-digit dimensions in the same strip.
10. R5.10. A second key press interrupts the return spring cleanly in the sequence. The cadence of cached screenshots is irregular. Keep those samples separate from the display probe and review both again.

### First use, without the guide

I tried D, then all four keys, then paused on the frame that starts two of them. The colors at the clock reflected the same pair as the picture. The second example made me want to try an actual interface. I had to look through File to find it. I also wondered about the waveforms until I watched their ink follow the turn of the blue stack.

* R5.1. Added a test that resolves the actual SwiftUI colors to sRGB. It failed on exactly the three caption combinations above. Changed only the letters, retaining the trace and ruler colors. The new focused test passed. Verify the inks on the running instrument.

* R5.2–3, 6. File Copy and Kinetic are now visible side by side on both studies. The first 730 pt pass opened File Copy, protected the take on a switch to Kinetic and retained the take on cancel. An inactive mouse press on the destructive action did not discard. This also arose in H06. Check the actual active-window pointer path separately. The keyboard and AXPress paths were both successful during the fifth walkthrough. The comparison return time and live Finish hint fit at the smallest width.
* R5.4–5, 7–9. The full-screen title moved into the traffic-light margin and returned to its normal position after exit. Looked at both the full-screen and new export cancellation renders. AX reported the Stop action on Original and Take. F at x 1322, the arrow hint and undo warning all fit at the constrained size. Actual clicks on that width kept the selected areas. Added visual-change help to the large keys.

* H06 and R5.2 retest. [Active choice at 730 pt](Documentation/Reviews/round-5/ActiveChoice.png). Confirmed both NSApp.isActive and window.isKeyWindow before posting a mouse down and up to the destructive button. This cleared the generated take and loaded Kinetic. Kept the system protection in inactive windows. Nine widths all showed non-overlapping demo choices and toolbar buttons, including each side of the width thresholds. The stop-on-cue capture in light appearance had a legible D at frame 36.

## Round 6 · Final instrument review

[519 checks](Documentation/Reviews/round-6/Checks.txt) · [All sheets](Documentation/Reviews/round-6) · [Copied cues](Documentation/Reviews/round-6/Timing.txt) · [Independent readback](Documentation/Reviews/round-6/ExportCheck.txt)

36/36 tests. Reviewed 103 captured window states and both 23-image sequences. The three playbacks drew 168/168, 109/109 and 168/168 frames. No late callbacks. The longest interval between draws was 25.50 ms. Median display intervals were 16.67 ms. This counts frames at the view boundary. No claim about scanout. No display link remained running while idle. The three idle observations measured 0.317%, 0.047% and 0.062% of one core. The warmed footprint changed from 399.2 to 401.6 MiB across five pairs, with a 330.9 MiB unloaded footprint. Verified deallocation of both the view and a weakly tracked tile.

No crash or unexpected application stderr. The system log still had the framework diagnostics identified earlier, including cancellation -12780, the intentionally malformed media -12848, one private CoreMedia record and the failed pasteboard extension pair for an unreadable URL. The latest three-key movie was 117 silent frames. A second decoder verified the sampled pixels at every frame against the exported cue sheet. The sample linked in the main guide remains the 116-frame performance from round 5.

### Designer review of the ten remaining pressure points

1. The new demo switch is smaller than the performance controls. Both choices still read as a single control. At 730 pt the active example and Open remain separated. Keep it.
2. The opened movie's long Unicode title still needs middle truncation in a narrow header. Its suffix and full tooltip remain available and the actions stay in bounds. Keep the buttons stable.
3. The key-to-letter relationship is easiest to lose on the portrait clip. The tag sits in the right margin beside the changing quadrant. Check passed.
4. Small red letters on graphite and yellow on ivory were the weakest new ink combinations. The new contrast test and cue captures pass. The design still carries a letter in addition to color.
5. The time label can look as if it has moved when flipping versions of different lengths. The actual seconds and zero-based frame stay aligned with the same leading edge. The short-side hint gives a return time even at minimum width.
6. The editing strip has the least spare space. The corner handle, selection ring, nudge hint, explanation of cleared takes and four-digit x coordinate all remain distinct.
7. The clean view suppresses the letter and highlight over the picture. The physical key still highlights. Keep that confirmation below the image.
8. Fast retriggers are the hardest transition to read. D depressed immediately at each sampled strike, started the trace over on the second press and returned to its original height. This capture also shows hover, which outlasts a press.
9. The file copy appears much brighter than the dark shell. Its untouched white backing belongs to the input. In both appearances the labels stay outside the bar and away from the check mark.
10. The regular title bar leaves room for the traffic lights. The mark moved to the edge in full screen and came back without crowding a button.

### First use, without the guide

I saw four objects above the same four letters. D moved the plates alone. File Copy was visible before opening a menu. That example made the inversion legible in a single action. The check could appear before anything had progressed. Finishing and comparing both taught their own next keys. Dragging and the arrow keys covered precise timing. An area correction made me watch for a lost take. The warning and one undo step handled it. This is a walkthrough from a first-use perspective, not a separate participant study.

A [separate panel run](Documentation/Reviews/round-6/PanelHost.jpg) opened the generated Transfer.mp4 and confirmed both the save folder and filename before export. It reopened the silent, 87-frame result. FFprobe reported H.264 at 1536 × 576 and 60 fps.

No new functional failure or visual defect warranting a change in this pass. The physical checks in [NEEDS_HUMAN.md](NEEDS_HUMAN.md) remain outside this shared session.

## Release verification

* A normal clean Release launch at 556bcde logged a failed system SQLite open of /private/var/db/DetachedSignatures on this host. The project does not use SQLite. Kept the system unchanged. Checked the signature with codesign and tested launches separately. The earlier AppIntents and power-service messages were present as well. After about five minutes an idle ps reading was 0.0% CPU, 124720 KiB resident. This single reading complements the interval measurements above.
* The external driver's sequential keys arrived too slowly to form a chord. A small local helper first checked existing event and screen access and restricted itself to the exact app path, identifier, PID and window ID. No global events. The production app showed A and F on frame 8 and both sides of the comparison on frame 21. Replayed the File Copy cues on frames 0, 29 and 61 of a 116-frame take, then checked B on frames 29 and 71.
* The first attempt to record just the production window for a short local preview failed in CGS_REQUIRE_INIT inside the separate recorder. The target remained open. Initialized AppKit in the helper before constructing the ScreenCaptureKit stream. This recording code is outside the app.
* The initialized helper recorded the selected window. The first remux preserved 874 variable-rate frames with distinct presentation times, but decoding to a fixed-time-base null sink warned of coincident timestamps. Made a constant 60 fps walkthrough using the source timestamps. Full decode completed without warnings. Inspected 24 evenly spaced frames. The file is 16 seconds, 1,728 × 1,136 pixels, one H.264 stream, no audio. This is a demonstration of the app and is separate from its own export.

## 10WH follow-up on 06d0f2a

The [measurement log](10WH.md) distinguishes controller time, drawing and whole-operation time. The performance fixes live on separate branches for review. The installed release and main remain unchanged.

| Observed problem | Action and check |
| --- | --- |
| The original was repeatedly unpacked during holds and comparisons. | Keep one additional image per painter. Verify full buffers, forward playback, backward seeks and skipped changes. Retained memory and continuously moving footage remain tradeoffs. |
| Large area edits rescanned every covered cell on every frame. | Use exact cropped sums. Rejected the initial 32-bit index after it added about 15 MiB to a dense case. The 16-bit version matched direct arithmetic for 153,600 rectangles. |
| The first import prototype scanned a whole image twice when only its bottom edge changed. | Compare contiguous tile rows and skip unchanged bands. The bottom-only microbenchmark had regressed from 75.1 to 88.3 ms for 64 samples with the whole-image comparison. In a second series the original took 58.4 ms and the selected band variant took 41.0 ms. |
| Even a stationary set of timeline bars was rebuilt on each tick. | Separate moving views and trim a retrigger's previous bar directly. All 15 fixed-state window images matched across four launches, including a 128-hit take. |
| Retimed playback copied unchanged areas even when every covered pixel came from the same immutable tiles. | Check only tiles touched by those boxes. Checked complete image bytes and output durations. Compression can dominate the full write. |
| The first background runner used an empty Bash array under nounset. | Use an explicit command in both paths. Re-ran the comparisons and checked process completion and checksums. |
| Under Rosetta the thread CPU clock disagreed with elapsed time by about 42×. | Excluded those counters, replayed the same archived binaries' logs through the corrected summary and checked the native results separately. |
| The first low-priority ruler baseline trapped before returning metrics. | Excluded that attempt. The probe now prints setup failures. The constrained rerun completed with matching checksums at every hit count. The initial cause is unknown. |
| The first release validation command used a bad grep pattern and an absolute path refused by the launch helper. | Inspected both success markers with a valid pattern, retained the project-relative guard and launched the packaged app three times with six successful demo switches. |
