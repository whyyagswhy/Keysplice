# Bugs, fixes and retests

I kept the original issue numbers so you can follow a fix through the [test runs](Documentation/Reviews/README.md). The early entries cover the prototypes and the tools I used to test them. The [first walkthrough](Documentation/Reviews/round-1) starts with a question about how to compare two paused frames.

## Preflight

* P01. The default developer directory couldn't run `xcodebuild`. I selected the installed Xcode for the project's child processes and checked the version and SDK.
* P02. The shell automation tool didn't have Accessibility or Screen Recording permission. A signed probe sent clicks and keystrokes to its own NSApplication queue and captured its own views. I checked the inputs and the resulting pixels without requesting permission or capturing any other window.
* P03. The probe wouldn't compile in the older Swift language mode because its delegate was actor-isolated. Selecting Swift 6 fixed the build and the probe launched.

## Prototypes

* T01. One stray pixel from video compression started two strips on frame 1. Requiring several changed pixels in a strip put the starts at 12, 38 and 63 with the same test design. Fresh window captures showed the strips playing in the order I pressed D, A and S.
* T02. The first MP4 read took 2.86 s. A later read ran past the launcher's deadline and finished on its own after 148.79 s. The process had exited by the time I tried to sample it, so I still don't know why. I bundled the demo, timed each phase and put a deadline on the process. The next run took 0.138 s. The app needed a way to cancel long reads.
* T03. The new SDK flagged deprecated calls in the prototype launcher. I set the intended deployment target and handled errors from throwing tasks. Both prototypes then compiled with warnings treated as errors. The material test could only measure pixels in the cached view, one reason I dropped prototype B.
* M01. Compressing whole frames with LZ4 pushed the rendered movie past the 192 MiB limit. Sharing identical lossless tiles between frames brought the unique compressed data down to 87.29 MiB. That measures the video data alone. The limit still matters for footage where most pixels change.
* M02. In the first render the fan and gear nearly touched the edges, while the spring looked small. I reduced the orthographic magnification and lengthened the spring. Six frames from the encoded movie showed wider gaps. The app could pick out all four parts on its own.

## The first window

* S01. LaunchServices returned -10810 twice when I redirected output to two long paths. The ad hoc signature checked out. Passing only the test argument gave me seven captures right away. An existing log in Documents also blocked an in-process file open, which pointed to pre-existing files. With fresh paths for every run, redirection worked and I got seven images, empty stderr and `PASS`. I changed no permissions or system settings. The shipping app leaves out the test code.
* S02 and S04. One letter sat 8 points below its neighbors, the demo label was missing and the window buttons floated above the title. I aligned the letters by row, compared resource folder paths instead of URL metadata and used a unified AppKit toolbar. Both light and dark captures showed the label, aligned letters and window buttons in the header.
* S03. Naming the host architecture cleared Xcode's duplicate destination warning. Attempts to skip the App Intents extractor had no effect, so I removed those settings. Linking Apple's AppIntents framework explicitly let the extractor run without registering shortcuts. The Release build finished without warnings.
* S05. The SwiftUI drag host needed a `required` initializer where I'd used `override`. The build and smoke test passed after the change.

## Controls and window size

* C01. Dragging a box or the ruler through the event queue did nothing. Spacing five events over 150 ms didn't help. Disabling background window dragging didn't help either. I switched both gestures to an NSView that receives `mouseDown`, `mouseDragged` and `mouseUp`, and used the down timestamp on the keys too. On the next run S fired once, A moved from (30, 91) to (13, 64) and the ruler reached frame 74. I checked the captures, added assertions and ran them again.
* C02. The ruler and editor appeared as `AXUnknown`. I gave the ruler a slider representation and added a named image, area descriptions and actions. The accessibility tree then showed AXSlider, AXImage, four AXButton keys with durations and named toolbar controls.
* C03. A menu dump listed Full Screen twice. Removing an entry lost the command, and removing its key equivalent lost the shortcut. Once I logged modifiers and visibility I could see why. AppKit showed Globe-F and kept Control-Command-F hidden. I restored both and verified that only one entry appeared. Other system menu alternatives need the same visibility check.
* C04. Swift couldn't resolve the test reader's dynamic call to `accessibilityValue`. I limited it to objects in the app's own tree that respond to that selector. Timing text came from a separate test pasteboard.
* C05. During Original playback the Take button showed a play symbol but only stopped the original. I separated its action from the Space shortcut so it starts the take directly. New playback and Reset now clear old notices. I clicked Take during Original to check the switch.
* C06. A tap in the last half-frame of the ten-second limit could round out of bounds and disappear. Keysplice now ends the previous take first when rounding would put a cue beyond the limit. I added a boundary test.
* C07. A screenshot showed F lit up because the pointer was over the last area in a background window. Hover feedback now checks whether the window is active. I retested it in inactive windows.
* C08. The File Copy renderer used an invalid bitmap color space. With device RGB, the view produced a 158-frame recording and a byte-for-byte copy of the test file. The decoder found three starts at frames 9, 29 and 104.
* C09. The first minimum-size capture crashed the test. On relaunch a state restoration prompt stalled it before `applicationDidFinishLaunching`. I stopped that instance and used a direct launch and LLDB to trace the crash to a forced bitmap unwrap at `Audit.swift:40`. Capture errors now explain what failed. The test checks minimum size and skips state restoration for that process only.
* C10. The hosted view reset the window minimum to zero. Setting it later didn't help. I set minimum dimensions on the root SwiftUI view and used `NSHostingSizingOptions.minSize`. Two runs measured 730 × 578 including the title bar, and both produced captures.
* C11. At minimum width the app name wrapped. The title now stays on one line, Open Clip becomes Open and the mark disappears. I also aligned the File Copy bar's letter with the taller items beside it by grouping areas that intersect vertically. I checked both fixes at 730, 1080 and 1498 points.
* C12. Xcode copied the ICNS but left `CFBundleIconFile` out of Info.plist, so NSWorkspace returned a generic icon. An explicit input plist fixed the metadata. The old path still had a cached grid. At a fresh project path the 256-pixel icon showed all four keys. I left the system icon cache alone.

## Core tests

* U01. The portrait and sparse clip tests placed the moving patch at the top left. The reference decode put it at the bottom right. All four color samples and both coordinate assertions failed. AVFoundation and Core Image count Y in opposite directions. I reflected the transform, normalized the origin and kept the decoded BGRA values. All six assertions passed in the 19-test run. The four quadrants and motion now matched the reference.
* U02. The IDE runner stalled opening the test bundle in Documents. A one-second stack sample put it in `opendir` while loading NSBundle. I stopped just that test and confirmed that the runner exited. Running `xcrun xctest` on the same bundle took 5.4 s. The project now uses `build-for-testing` and then `xctest`, which also cleared an internal IDE diagnostic warning.
* U03. In the first 26-test run the exported picture was upright, but green measured 150 instead of 128 and red measured 231 instead of 255. `ffprobe` found no tags for the matrix, transfer function or primaries. I set Rec. 709 explicitly in AVAssetWriter. All three tags then read `bt709` and the test passed with its original tolerance.

## Native file dialogs

* N01. The test could see NSRemoteView but couldn't select a file with the arrows, accessibility lookup, name assignment or a typed prefix. Calling `NSSavePanel.ok` raised NSGenericException in AppKit. I removed that path and closed just the affected process. The authorized Cua driver found Transfer.mp4 in the app's window. AXOpen reported an error, but the sheet closed, the app showed Transfer and the Save panel appeared. I didn't repeat the Open.
* N02. The driver couldn't confirm the Save press and no file appeared in the test folder. I checked the destination before and after the service acted. The sheet reported the requested directory, but its URL and visible Where field pointed home. A visible project folder, different setup order, reassigning the directory and typing into the remote view all failed. The test callback refused the unexpected location.

For N02 I navigated one folder at a time in the Save sheet and read Where after each selection. Once it showed the isolated Panel folder, both the location and suggested filename passed the checks. I clicked Export. The [movie](Documentation/Evidence/Transfer.mp4) decoded to 87 frames at 60 fps, matching the take. The [Save sheet](Documentation/Evidence/SavePanel.png) shows the destination. macOS chooses the starting folder. Keysplice waits for confirmation before writing.

## Getting the walkthrough to test the right things

* H01. Swift 6.4 flagged two local weak references that never changed. With warnings treated as errors the build failed. Two small objects now hold those references, and the memory test compiles.
* H02. The simulated Redo was undoing a second edit. A pause made no difference. I tried two lowercase characters and then two uppercase ones. A local Core Graphics probe showed that Command-Shift-Z needs the pair z and Z. The tests now build events from virtual key codes inside the process. I checked that redoing Reset leaves `canUndo` true and the redo branch empty. Both menu and shortcut paths passed.
* H03. Sometimes the first accessibility query returned fewer than four keys even though all four were visible. The test now waits up to 960 ms, logs the names it finds and fails if a key is still missing.
* H04. Clearing all the boxes left the old colored tracks in the editor. The tracks now follow the draft. In `round-editor2` clearing removed them all, and drawing two boxes produced two cues.
* H05. Neither a question mark nor Shift plus slash opened the guide here. A separate NSMenu probe matched Command-Slash, plus shifted and unshifted Z and W. Command-Slash opened the guide in `round-files3` and `round-files5`. Return and Esc both closed it.
* H06. In an inactive window a click on Discard Take after cancelling Quit left the warning open. Waiting longer didn't help. The two choices also looked alike. I kept the destructive role, gave Discard Take a coral outline and text, and used ivory for Keep Take. AXPress discarded just the in-memory clip. A window-specific AXPress reached the empty state in `round-confirm1`. In `round-trial1` I checked AXPress on replacement, Command-D on close and Return and Esc to keep the take. I left macOS's protection against a destructive first click intact and checked pointer input separately.
* H07. Simulated drops worked but filled stderr with sandbox extension errors. A command-line test reproduced them before any file read, even with an NSPasteboardItem instead of NSURL, with or without scoped access and even with a string. A second process supplying the pasteboard worked. A child now puts URLs on the test's named board. In `round-input3` stderr had no sandbox errors. Unified logs still showed CFPasteboard cache misses (-9) with a short-lived provider. Every file URL arrived. Production drops and scoped reads stayed as they were.
* H08. The thumbnail tool crashed once drawing NSString captions before NSApplication started. Switching to a Core Text line with an explicit font produced three sheets, including all 14 stress and layout captures.
* H09. The About panel showed a grid even though NSWorkspace had returned the correct icon for a fresh bundle. Setting the NSApplication icon fixed the running app but left the About grid in `round-window2`. Passing the same NSImage to the standard About panel fixed it in `round-window3`. NSWorkspace also returned the right mark for the rebuilt test bundle.
* H10. macOS logged AppIntents registration error 4097, a denied PerfPowerServices Core Media donation and a libxpc assertion. [FrameworkProbe](QA/FrameworkProbe.swift) reproduced all three with just AppKit and AVFoundation. `otool` confirmed it didn't link AppIntents directly. I left accounts and permissions alone. A BaseBoard port lookup appeared during a sheet transition. The deliberately corrupt movie produced FFR error -12848 at read time. Some CoreMedia details were private, so I couldn't interpret those messages. The app kept its state and didn't crash.
* H11. At 111 ms into a press I could read both 1133 ms and 0 ms on the same key. The animation had caught the label as well as the key. I separated the two and checked the release frame by frame.

## Round 1 · What a key means

[366 checks](Documentation/Reviews/round-1/Checks.txt) · [All eight contact sheets and host windows](Documentation/Reviews/round-1)

I went through 67 window captures, 23 frames of playback, 21 samples of a key press and four images of the window behind the file panels. macOS runs the panels in separate processes. I used Accessibility to select the source by name and checked the filename and folder on both sides of Save. ffprobe counted 87 silent H.264 frames at 1536 × 576 and 60 fps.

The app drew 168/168 original frames, 110/110 retimed frames and 168/168 on the warm replay. No tick ran late. At idle it used 0.041–0.059% of one core. Physical memory went from 514.0 MiB for the first warm pair to 521.2 MiB for the last. That includes the walkthrough, captures, full-screen buffers and test data. The app released its output and tile references. I wanted to see whether the memory increase would repeat.

Two new CoreAnalytics messages said the OS dropped VTPixelTransferSessionPerBuild because Apple's payload contained a NaN. Keysplice has no analytics. The earlier OS messages recurred. Only the test isolation notice reached stderr. There was no crash.

### Designer review, in priority order

1. R1.1. Pause on a frame. Whose timing is this? Both play buttons take me back to the start before I can compare.
2. R1.2. At 74–105 ms in [Travel](Documentation/Reviews/round-1/Travel.jpg), the old and new numbers overlap. I can't read either one. See H11.
3. R1.3. The round orange light looks like it's recording, even when I've just copied a timing sheet.
4. R1.4. The opening line tells me to tap keys. What will play? It still says “keys” when there's only one.
5. R1.5. On the [drop target](Documentation/Reviews/round-1/Documents.jpg) I can see two headings, and the dashed line runs through the window controls.
6. R1.6. A file over 800 MB gets a memory warning. No amount of free memory would let me open it.
7. R1.7. All four area labels fade into the dark stage. The red one is hardest to read at small sizes.
8. R1.8. A 4K clip says 1600 × 900. Label that as the working resolution.
9. R1.9. If nothing moves, I'm left with two buttons and a tall blank space. What kind of clip should I try next?
10. R1.10. The copy icon could duplicate the clip or copy a frame. I'd never guess there's a timing sheet behind it.

### First opening, without the guide

I pressed D first. The stack moved. A and F gave me a rhythm, and I worked out that Space stops and a second Space plays. Then I tried to check a pose against the source. Original started the whole thing over. That's where I got stuck. Before I'd drop a recording here I'd want to know I'm looking at a sample, that the limit is eight seconds, and what I can send someone as text.

### What happened when I tried it again

* R1.1–2. B, the ruler and the Performance menu all let me compare the same instant. I could freeze a replay, switch to a shorter take and get back to 2.700 s. In a new strip of 21 samples the numbers changed cleanly. Under load the key still lit up late. I made it light up on contact and kept the spring for the return. In Delivery the next sample showed the key down.
* R1.11. Capturing a key sometimes took longer than the interval between samples. The loop stopped yielding and blocked the animation on the main thread until nearly the last image. It now yields every time and takes two later samples to catch the spring on the way up. I measure playback separately.
* R1.12. Control-Command-F failed in a detached NSMenu. The action itself worked and the title changed to Exit Full Screen. AppKit had installed a visible Globe-F item and a hidden Control-Command-F item. A small probe showed why the copy failed. Only a system menu item supports that function key modifier.
* R1.12 retest. I used the installed View menu with the test window as its target. Globe-F entered a 1512 × 949 full-screen Space. I saw the Exit title, then Control-Command-F brought the window back to 1080 × 710.

## Round 2 · Fit and comparison

[381 checks](Documentation/Reviews/round-2/Checks.txt) · [Window and motion sheets](Documentation/Reviews/round-2)

All 27 tests passed. On a fresh launch the app couldn't bind a network socket. It got through the stress test and exited through Quit. In a second process I opened Transfer.mp4, saved a silent 87-frame MP4, then decoded it. The Go to Folder shortcut never reached the file service in the background. I used the Accessibility file browser and checked the folder at every step. The test wrote only to its own Panel folder.

I looked through 70 windows, 23 key positions, 23 frames of movement and four captures from the second process. In [07a and 07b](Documentation/Reviews/round-2/Console.jpg) the clock says 0.617 s in both pictures, but the poses differ. In 07c I could still get back to 2.700 s. The key went down on the first sample, came up before the next tap and settled after it. The numbers stayed legible.

I checked the idle keyboard, size limit, wording for one key, solid drop target, brighter guide letters and the new Copy Timing label. I also saw “Scaled”, a suggestion for a clip with no movement and an error that gave the 800 MB limit. That covered R1.1 through R1.12.

The three runs drew 168/168, 109/109 and 168/168 distinct frames. One display callback on the cold original took 29.63 ms. None ran late on replay or the warm original. The 95th percentile was at most 16.69 ms. Idle use was 0.035–0.057% of one core. Across five swaps, physical memory settled at 516.5–518.7 MiB and ended 2 MiB above the first reading. Both probes and the stage released their references.

The framework messages from H10 continued, including CoreMedia entries I couldn't interpret. The short-lived pasteboard provider still produced eight pairs of file URL errors. In a second process I kept the provider alive until the reader finished. The same four reads left no errors in the log. I tried that in the app next.

### Designer review, in priority order

1. R2.1. A tall box beside two stacked boxes might put both of their letters in the same place. I need a picture of that.
2. R2.2. The Space symbol looks like a stray rule, especially in the [tall window](Documentation/Reviews/round-2/Windows.jpg).
3. R2.3. When all four keys are down, their small gray numbers are hard to read against the gold.
4. R2.4. “Held” could mean I have a finger on the key. Here it means the area never plays.
5. R2.5. In the accessibility tree I hear the times. What movie is this? Which part of it will move?
6. R2.6. While I'm recording, the ruler offers a drag cursor and says I can scrub. Dragging does nothing.
7. R2.7. The comparison button is small. “B to switch back” leaves me guessing which picture I'll see.
8. R2.8. A failed copy gets the same check mark as a successful one.
9. R2.9. I can drop a movie into the window. I'd also like to open it from Finder.
10. R2.10. What happens if I press S, hold Command and let go of S? The modifier check runs before key release. Does the light stay on?

### First opening from a file

I learned the keys from the demo and went straight to Finder for my own movie. Once I got it into the app, the brighter letters made it easy to spot the change in a portrait clip. I took “Held” as an instruction to keep my finger down. I could compare the pictures this time, though I had to aim carefully at that little arrow.

### Fixes and retests

* R2.1 and R2.10. Both guesses were right. In round-tricky2, two boxes over the fan and a tall one over the spring put A directly under S. With Command down, S was still lit 290 ms after release. I added a Control test too. The layout now leaves space around each letter and looks beside the box when the space below is taken. Key release runs before the modifier check.
* R2.11. Swift 6 flagged a callback that could leave the main actor when I kept the pasteboard provider alive. I put both the board and its reader closure on the main actor. The build passed and the test reached the stuck key.
* R2.12. I split the button face to help the compiler type-check it, then left a reference to a local width test in the outer view. Reading the outer geometry there fixed the build. Release compiled without warnings.
* R2.1–8 and R2.10–12. All 30 tests passed. I could see A above the fan, S below it, D under the spring and F on its own. Both modifier tests released the key. The running app reported an AXImage named “Screen recording” and put A on the left. I checked 05 and 07b in round-compare2. The status and ruler changed together. The file test passed. The two remaining pairs of URL errors coincided with the unreadable and missing files. For the next test I wanted a real file with an unsupported extension and a direct Open of the unreadable file.
* R2.9. Keysplice now accepts one movie from Finder, queues URLs during launch, protects the current draft and handles repeated requests. LaunchServices [opened Steps](Documentation/Evidence/Finder.png) and listed Keysplice as an option without changing the MP4 default. Cancelling kept the old take.
* R2.13. The view cache left out the busy sheet's background material and button title. In the [actual window](Documentation/Evidence/Busy.png) the button said OK. The message still needed to tell me what was in the way and how to finish.
* R2.14. A separate driver got through the sheet, then stalled opening a second test file in Documents. The 32 s watchdog kept the previous movie. A sample showed CoreMedia's URLAssetWorkQueue in `__open` with the main thread free. I couldn't establish why the OS blocked that file. The same switch passed twice in the local runner. I limited the external launch test to the URL macOS supplied and files in the bundle. The reader now checks for cancellation before reading metadata and logs unexpected errors instead of treating them as cancellations.
* R2.13–14 retest. I launched twice through LaunchServices. [Portrait](Documentation/Evidence/FinderPortrait.png) opened as a document with one movement. I pressed OK by accessibility role, checked 20e and saw the quick file switch, completion marker and exit. A separate offline process opened Steps, Portrait and Kinetic in order. The last request won.
* R2.15. I captured widths of 814, 815, 939 and 940 pt. At 815 pt the mark, Open Clip and Copy Timing came back together and squeezed “Kinetic” down to an ellipsis. I brought the mark back at 790 and the full controls at 900. At all seven test widths, both buttons and title fit. The 815 pt capture read “Kinetic”. NSApplication registered one long S and ignored seven repeats. I also checked the ruler's focus ring and stepped both ways.
* R2.16. In round-files3 I tried to open a movie with another sheet up. The alert waited for Open to cancel. The app kept a pending choice in one case and finished exporting in another. I checked each panel by title and looked for an enabled OK button. All 280 checks passed. One pasteboard permission error coincided with the deliberately unreadable file. Its recovery panel worked. Readable and unsupported files left no URL errors.
* R2.17. The alert said “Export in progress” above a window that already said “Movie exported”. A short export finished while I was reading. I changed the alert to explain what happened when I opened the file.
* R2.17 retest. I triggered all three interruptions and checked the [replacement alert](Documentation/Evidence/22a-busy.png), [file dialog alert](Documentation/Evidence/23a-busy.png) and [export alert](Documentation/Evidence/28a-busy.png) in their own windows. Each explained what happened and how to retry. The last still made sense after “Movie exported” appeared. The app reopened and decoded the finished file.

## Round 3 · Reading an unfamiliar recording

[433 checks](Documentation/Reviews/round-3/Checks.txt) · [Contact sheets](Documentation/Reviews/round-3) · [Native panel hosts](Documentation/Reviews/round-3/PanelHost.jpg)

All 30 tests passed. I inspected 86 window captures, 23 images of the keys, 23 movie frames and four windows behind the file panels. This round covered keyboard focus, events through NSApplication, three interruptions, an open draft, rapid file changes and seven header widths.

On the second launch I chose a file in the project and exported back into the project. The panel service moved between Spaces. I waited for its controls, but reading the whole tree timed out and an earlier selection went stale. A shallow read let me verify the name and folder, then find the current Export button. ffprobe reported H.264 at 1536 × 576, 60 fps, 87 frames and no audio stream.

Each run of the original drew 167 of 168 frames. The late intervals were 29.62 ms and 29.60 ms. The take drew all 109 frames. Idle use fell from 0.744% of one core just after leaving full screen to 0.066%, then 0.108%. The first warm pair used 576.2 MiB and the fifth used 573.6 MiB. The view and tile lifetime checks passed. The process still used considerably more memory after all the captures than a fresh launch, so I planned a separate measurement.

I saw the same framework messages as in round two, including the errors from the bad inputs and one unreadable file URL. Keysplice wrote nothing unexpected to stderr and didn't crash.

### Designer review, in priority order

1. R3.1. In [37-portrait](Documentation/Reviews/round-3/Inputs.jpg), A sits on the still blue square above the moving black one. There's room to its right, level with the movement.
2. R3.2. The letters look like keys. Can I click one even when it sits outside the box?
3. R3.3. In Delivery, S sits higher than its neighbors. The bar and the icons have different heights, but I'd read their letters as one row. Keep the fix for stacked boxes.
4. R3.4. Both runs of the original missed a frame. Which one? Check the clock against the display callbacks.
5. R3.5. The ruler divides by the frame count for the bars and by one less for the pointer. By the end they're almost a frame apart. The playhead, bars and pointer should agree.
6. R3.6. I know which corner I've selected in Areas. How do I move it by one pixel? Make room for the arrow and Option hints, even in the narrowest window.
7. R3.7. After a failed Open, the header still names my last movie. Give me the filename that failed.
8. R3.8. The drop target mentions M4V. The empty window leaves it out. “Move apart” also sounds like the objects have to travel in opposite directions. They just need space between them.
9. R3.9. The Original button shows a stop square while its help still says Play.
10. R3.10. If a movement is small, I need a way to find it. Pointing at a key should light up the letter and the box too.

### First use, without the guide

I could change the order of the four objects right away. On the sparse grid, nothing moved at first, so I clicked a floating letter. A over the wrong square in the tall movie threw me off. File Copy made sense as soon as I pressed D. Then I wanted to move the edge of S by one pixel. I found the corner but had to guess the shortcut.

### Fixes and retests

* R3.11. In 28-rendering the sheet dimmed a window that already said “Movie exported”. I moved the capture earlier, checked for a visible progress indicator and tested the sheet separately.
* R3.12. Reading all the nested controls in an expanded Save sheet can take longer than the test allows. The last check now looks only far enough into the current dialog to verify the folder, name and Export button.
* R3.1–3 and R3.10. My first click on A in round-tags1 left the take empty. In round-tags2 all four letters responded. Clicking a hidden letter did nothing. The hover capture shows the spring, S label and S key lit together. I set hover through the deck and tested clicks with mouse events in the window. The new layout looks for a band the boxes share and leaves a margin beside a narrow movie.
* R3.4. In four isolated runs, the first missed frame 38 and the third missed frame 3. Both lined up with 29.6 ms stalls. One other callback was late without losing a frame. The preview now uses the display's target presentation time. At 50–60 fps it can absorb one frame of delay and catches up after longer stalls. Taps keep their event timestamps. Export already drew every frame by index.
* R3.4–5. The [four-pass retest](Documentation/Reviews/round-3/DisplayRetest.txt) drew 168/168 frames every time. Passes one and three still had late callbacks of 29.67 and 29.64 ms. This time I saw every picture. I added tests for 24, 25, 30, 50 and 60 fps, missed updates and a round trip through every frame of seven timeline lengths. The pointer now sits in the center of the same interval the bars and scrub target use.
* R3.6–9. I found the arrow hint. The undo notice replaced it only when I had a take. I kept both, added the failed filename, listed all three input types and gave Stop its own help. I set up a writer test to capture progress and save the timing sheet from the test clipboard beside the movie.
* R3.6–9 and R3.11 retest. At 1080 pt with a take, the arrow hint and undo note fit together. I checked each failed filename, dismissed the error and got Sparse back. A sat beside the right column of the portrait movie. All three Delivery letters lined up. “Rendering your take” and Cancel appeared before the second open request. The one-key export had 87 frames at 60 fps and the sheet said 1450 ms. I still couldn't tell if the difference on the sheet was relative to frame zero. I wanted it to name the start it used and put exact frame numbers beside rounded milliseconds.

## Round 4 · Can I reproduce that exact moment?

[454 checks](Documentation/Reviews/round-4/Checks.txt) · [All sheets](Documentation/Reviews/round-4) · [Panel hosts](Documentation/Reviews/round-4/PanelHost.jpg) · [Fresh process](Documentation/Reviews/round-4/FreshProcess.txt) · [Sample](Documentation/Example)

All 34 tests passed. I reviewed 88 window states, 23 samples of the keys, 23 samples of the movie and four windows from a separate Open and Save test. Keysplice reopened that export. ffprobe found 87 video frames at 60 fps and no audio. I gave a separate checker the three-key export and its timing sheet. It compared every frame to the source, right down to the still background. Across all areas and frames, the largest mean error was 1.372 on a scale of 255.

The three preview runs drew all 168, 109 and 168 frames. A tick on frame 56 of the take lasted 29.65 ms. The longest gap between draws of the cold source was 32.35 ms. In the first 1.65 s after full screen, CPU use was 1.291% of one core. The two idle periods after playback measured 0.045% and 0.217%. The first and fifth warm movie pairs used 475.0 and 472.9 MiB. The stage and tile lifetime checks passed.

I ran a fresh process without any window captures. The same pairs used 309.7 and 316.6 MiB, dropping to 96.5 MiB after I unloaded the clip. It drew all 446 preview frames. Idle use measured 0.053%, 0.072% and 0.112%. The longest gap was still 34.15 ms. These counts tell me when the app called draw. They can't tell me when the display showed each frame.

The app didn't crash. I saw the earlier system messages, including those from the unreadable and malformed inputs. FFW_QT/ISO also logged -12780 around the time of the new cancellation test. I needed timestamps and a control for that one.

### Designer review, in priority order

1. R4.1. I pressed G for a clean frame. Moving the pointer over it still brought up a tinted box.
2. R4.2. Close and Quit can throw away a box I just edited. Keep the edit until I choose what to do with it.
3. R4.3. I can see where a tap starts on the ruler, but landing there with the mouse is fiddly. Let me jump between starts from the keyboard, including repeat taps.
4. R4.4. The timing sheet calls the first frame zero. The playhead reads it aloud as one.
5. R4.5. I want to see the frame number beside the clock as I check the sheet. The ruler should stay put.
6. R4.6. Will the coordinates, keyboard hint and take warning fit together at minimum width?
7. R4.7. In Areas, the ruler tooltip says the arrow keys scrub. They move the box.
8. R4.8. There's room in Help for a clean view, precise jumps and Escape. I'd try more takes if I knew Escape would bring back the last one.
9. R4.9. The comparison label shifts when it becomes a button. Give both the same line height.
10. R4.10. The timing sheet's heading runs well past the last field. Shorten the columns and explain the difference in start times once.

### First use, without the guide

I tried a short chord, then switched to File Copy. I wanted to see the original on the very frame the bar started in my take. B switched pictures but I kept overshooting the frame, even with the clock in front of me. I also tried moving a boundary and closing the window. Close threw the change away just like Cancel. I'd expect a choice there.

### Fixes and retests

* R4.1–2. I saw the yellow S outline with guides off and lost an edited box on Close. In round-tags4, pointing still lit the S key and left the image clean. In round-editor6, Close and Quit kept the edits and the instruction fit at 730 pt. I tried both dismissing and applying, then quitting after editing a fresh clip with no take. The first build needed an explicit window unwrap for the accessibility announcement. The next built cleanly.
* R4.4 and R4.6. With a take at 730 pt, all three lines fit. I kept them and added keyboard help to Cancel and Done. In round-focus3 I sent AXIncrement and AXDecrement directly to the SwiftUI slider. Each moved the picture one frame. An earlier run had stopped at the expected draft failure, leaving an old focus log. I checked the timestamps and ran it again before counting the result.
* R4.11. Two of three repeats logged -12780 near cancellation of the long render. FigAssetWriter also logged -12785 twice, counting an earlier run. I tried [one 600-frame control and ten partial writes](Documentation/Reviews/round-4/WriterProbe.txt) directly in AVAssetWriter. I saw -12780 five times inside cancelWriting and never in the control. Marking the input finished first still produced cancellation messages.
* R4.11 retest. I kept the standard cancellation API. The app checks for cancellation before starting the writer and again after waiting for a free buffer. It blocks Quit through cleanup and reports what happened. In round-writer9 I tried repeated Esc, the Cancel button and Quit during cleanup. I saw the confirmation, decoded the retry and checked that a later export refused to overwrite it. All temporary files were gone before Quit worked again. The OS can still log that message when an encoder stops mid-write.
* R4.3–5 and R4.7–9. The new clock first reported AXUnknown in the window. I combined its children as static text. In round-compare7 I got “00:00.000 of 00:02.800. Frame 0.” The menu accepted both Option arrows. Keyboard and menu reached the first two original cues and both recorded starts, including A and F together at frame 20. The clock and colors matched the paused pictures. B kept the frame and stepping back took me to the first cue without editing. The commands stay off while recording or editing areas. I also lined up the comparison label, fixed the tooltip and expanded the guide.
* R4.10. The sheet names its reference point once. Its four columns line up for earlier taps, later taps and chords. A unit test checks widths and values. Option still resized boxes in round-editor7. All seven narrow widths passed in round-sizing5. I checked Help at minimum size and the two-line clock on a paused take in light mode.

## Round 5 · Precision and discoverability

[490 checks](Documentation/Reviews/round-5/Checks.txt) · [Contact sheets](Documentation/Reviews/round-5) · [Panel hosts](Documentation/Reviews/round-5/PanelHost.jpg) · [Current example](Documentation/Example)

All 35 tests passed. I looked through all the sheets, covering 96 window states, 23 key positions and 23 movie frames. Alongside the 490 checks I ran a separate test of the system panels. I picked the exact test file, checked the destination inside the project, exported 87 silent H.264 frames and reopened the movie.

The sample in the repo is the three-key take from this round. A second decoder read all 116 frames at 60 fps and compared them to the cue table. The largest mean error for any area was 1.372. D at frame 0, S at 29 and A at 61 matched the sheet.

The original, take and warm replay drew 168/168, 109/109 and 168/168 frames. A callback on original frame 103 took 29.64 ms. The longest gap between draws was 33.17 ms on warm replay. The first idle reading included the return from full screen and measured 1.626% of one core. The next two were 0.063% and 0.083%. Warm memory use went from 468.2 to 468.3 MiB. The release checks passed.

The app didn't crash or write to stderr. The writer reported no error. AppIntents, BaseBoard, the pasteboard and the frameworks logged the familiar messages, including the rejected file. The system hid the contents of five CoreMedia entries during the swap test. I can't tell what they said. All ten files opened.

### Designer review, in priority order

1. R5.1. The little cue letters picked up the bar colors. The contrast ratios were 4.33 for A in dark mode and 4.31 and 4.49 for S and F in light mode. Give the type its own colors.
2. R5.2. File Copy is the example I'd come back for. I had to look in a menu behind “Demo” to find it. Put both choices in the window.
3. R5.3. “Delivery” sounds like I'm sending something. Call it File Copy.
4. R5.4. Full screen leaves a gap for three invisible window buttons. Move the mark over.
5. R5.5. Cancellation and success both get a tick. Let me tell them apart.
6. R5.6. In a narrow window, B pauses on the right cue but the shortcut back disappears. The clock button and menu still work. Try going from a long original to a short take.
7. R5.7. The traces on the keys look like audio. Say what they're measuring in the help.
8. R5.8. I can see where I am on the ruler. Can I hear that Original and Take now stop playback?
9. R5.9. The warning about clearing a take fits at 730 pt. Try a four-digit coordinate and four-digit dimensions on the same line.
10. R5.10. A second press catches the key partway up cleanly. The cached images come at uneven intervals. Review them separately from the display measurements.

### First use, without the guide

I tried D, then all four keys, then paused on the frame where two of them start. The colors at the clock matched the pair I could see moving. I wanted to try a real interface and had to hunt through File for the second example. I wondered about the waveforms until I saw the line follow the turn of the blue stack.

### Fixes and retests

* R5.1. I resolved the SwiftUI colors to sRGB in a test. It failed on those same three combinations. I changed only the letters, keeping the original traces and bars. The test passed. I still wanted to see the result in the app.
* R5.2–3 and R5.6. File Copy and Kinetic now sit side by side in both demos. At 730 pt I opened File Copy, tried to switch to Kinetic and cancelled. My take stayed put. Clicking Discard in an inactive window did nothing, just as in H06. Keyboard and AXPress both worked in the fifth walkthrough. I could see the return time and the live Finish hint at the smallest width.
* R5.4–5 and R5.7–9. I checked the new cancellation symbol and watched the title use the space left by the window buttons in full screen, then move back on exit. Accessibility reported Stop for both Original and Take. F at x 1322, the arrow hint and the undo warning all fit. Clicks at that width kept the selected areas. The large keys now explain that the traces follow visual changes.
* H06 and R5.2 retest. In the [active window at 730 pt](Documentation/Reviews/round-5/ActiveChoice.png) I checked NSApp.isActive and window.isKeyWindow before sending a mouse down and up to Discard. It cleared the test take and loaded Kinetic. I kept the system's protection for inactive windows. The demo buttons and toolbar fit at all nine widths, including both sides of each threshold. I could read the D at frame 36 in the light appearance capture.

## Round 6 · Final instrument review

[519 checks](Documentation/Reviews/round-6/Checks.txt) · [All sheets](Documentation/Reviews/round-6) · [Copied cues](Documentation/Reviews/round-6/Timing.txt) · [Independent readback](Documentation/Reviews/round-6/ExportCheck.txt)

All 36 tests passed. I looked through 103 window captures and both sequences of 23 images. The three runs drew 168/168, 109/109 and 168/168 frames, with no late callbacks. The longest gap between draws was 25.50 ms and the median display interval was 16.67 ms. I can count what the view drew. I can't measure scanout here.

The display link stopped at idle. CPU use was 0.317%, 0.047% and 0.062% of one core. Across five warm pairs, physical memory went from 399.2 to 401.6 MiB. After unloading it was 330.9 MiB. Weak references confirmed that the view and a tile had both gone away.

There was no crash or unexpected output on stderr. The system log included -12780 on cancellation, -12848 on the deliberately malformed movie, one private CoreMedia entry and two messages from the failed pasteboard extension for the unreadable URL. The new three-key take had 117 silent frames. A second decoder checked the sample pixels in every frame against the timing sheet. The guide still links to the 116-frame take from round 5.

### Ten details I checked again

1. The demo switch is smaller than the keys. It reads as one control, and even at 730 pt there's space between the selected demo and Open.
2. At narrow widths the middle of a long Unicode title disappears. I can still see the extension and read the whole name in the tooltip. The buttons stay put.
3. In the portrait clip the letter sits in the right margin, level with the square that moves.
4. Red on graphite and yellow on ivory were the hardest letters to read. Both passed the contrast test and I could read them in the captures. The letters also tell the cues apart if the colors look similar.
5. The time can appear to shift when I compare clips of different lengths. The seconds and zero-based frame line up on the left. The shorter side still shows the time I can return to, even at minimum width.
6. The editing strip has the least room. I can pick out the corner handle, selection ring, nudge hint, warning about clearing a take and four-digit x coordinate.
7. With guides off the picture stays clean. The key below still lights up, so I know where the pointer landed.
8. I pressed D twice before it came back up. It went down at once both times, restarted its trace on the second press and came back to its original height. The hover color lasted longer than the press.
9. File Copy is bright in the dark window. That white background is in the movie. In both appearances the letters kept clear of the progress bar and checkmark.
10. The mark moves into the space for the window buttons in full screen and fits beside them again when I come back.

### First use, without the guide

Four objects, four letters. D turned just the plates. I could see File Copy without opening a menu, and one tap there made the point. I could get the green checkmark before the progress bar moved. The instructions changed when I finished a take and when I compared it. Dragging got me close to the moment I wanted and the arrows got me to the frame. When I corrected a box, the warning told me I'd lose the take. One undo brought it back.

This was my own walkthrough. I didn't recruit another tester.

In a [separate panel run](Documentation/Reviews/round-6/PanelHost.jpg) I opened the generated Transfer.mp4 and checked the destination folder and filename before export. Keysplice reopened the silent 87-frame result. ffprobe reported H.264 at 1536 × 576 and 60 fps.

I found no new bug or visual detail I'd change in this round. The [hands-on checks](NEEDS_HUMAN.md) still need the equipment or system settings listed there.

## Release verification

* A clean Release launch at `556bcde` logged a failed system SQLite open of `/private/var/db/DetachedSignatures`. Keysplice doesn't use SQLite. I left the system alone, checked the signature with codesign and tested launches separately. The earlier AppIntents and power service messages also appeared. After about five minutes, one idle reading from ps showed 0.0% CPU and 124720 KiB resident. The earlier interval readings give more context.
* The external driver sent keys too far apart for a chord. A local helper checked existing event and screen access and matched the app path, bundle ID, process ID and window ID before sending events to that app alone. The production build showed A and F together on frame 8 and both sides of the comparison at frame 21. I replayed File Copy at frames 0, 29 and 61 of a 116-frame take and checked B on frames 29 and 71.
* My first attempt to record the production window failed inside the separate recorder at CGS_REQUIRE_INIT. Keysplice stayed open. I started AppKit in the helper before creating the ScreenCaptureKit stream. The recorder lives outside the app.
* The helper then recorded just that window. The first remux kept 874 frames at distinct times, but a fixed-time-base null sink reported overlapping timestamps on decode. I used the original timestamps to make a constant 60 fps walkthrough. It decoded without warnings. I inspected 24 evenly spaced frames. The result shows 16 seconds of the app at 1,728 × 1,136 pixels, with one H.264 stream and no audio. Keysplice's own export contains only the movie.

## 1.0.0 distribution checks

* On macOS 27.3 the standalone Command Line Tools couldn't expand two `@State` macros. Neither generic arguments nor initializers helped. A private alias for SwiftUI.State selected the built-in property wrapper. With just the Command Line Tools I built the app, opened it, switched demos and checked the controls. In the Xcode build I drew, selected, dragged and resized an area, then tried Done, Cancel and Undo.
* A plain strings listing missed local build paths in the universal executable's Mach-O symbol table. I found 90 occurrences in the raw bytes. Stripping the Release build before signing reduced the test executable from 3,706,544 to 1,541,648 bytes. Packaging now scans the executable, resources and uncompressed disk image. It rejected the first image and accepted the stripped one.
* The installed verification tool took one architecture per call. The older disk utility rejected a format argument on a blank image. The script now checks each architecture separately, creates a fresh volume, reads it back as a compressed image, checks the Finder metadata and compares the extracted app with the signed build.
* One launch took longer than the original eight-second polling limit on this busy Mac. With a longer limit and less frequent polling, three launches were ready in 2.7–4.1 seconds. The extracted app opened both demos. On the first audit a display callback ran late during source playback. The view still drew all 168 positions.
* Checking the Finder layout gave me both icon centers and missed a clipped instruction when the path bar was on. I opened the mounted image in Finder and captured just its window. After I moved the instruction up and shortened the wells, both labels and the whole line fit on the next read-only mount. [See the final Finder window](Documentation/Install.webp).

## Text changes after 1.0.0

* E01. While revising R2.17, I noticed that my draft said “Your take is still exporting”. It could already be finished by the time someone read the alert. It now says “Couldn’t open the clip during export”. The window test waits for the export to finish before checking and dismissing the alert. In round-copy-retry I checked the message, the completed take and the reopened file.
* E02. I named a run round-copy-alert. The runner treats any name containing `-alert` as a request to wait for an external click. That run timed out at “sheet dismissed”. I documented the special names in the [test guide](QA/README.md). Under round-copy-retry all 519 checks passed unattended.

## Performance checks against 06d0f2a

The [measurements](10WH.md) separate time in the controller, drawing and the entire operation. I put each fix on its own branch and kept the original release and main out of the experiment.

| What went wrong | What I tried and how I checked it |
| --- | --- |
| The original picture kept getting unpacked on long holds and repeated comparisons. | I kept one extra source image per painter and compared full buffers during forward play, backward seeks and jumps over changes. The tradeoffs are memory and a possible CPU cost on moving footage. |
| Each edit rescanned every cell under the box on every frame. | A 32-bit index added about 15 MiB on a dense clip. I switched to 16-bit sums for just the changed rectangle. They matched direct sums for 153,600 rectangles. |
| Early import code scanned the image twice when only its bottom edge changed. | With 64 samples the whole-image comparison slowed from 75.1 to 88.3 ms. I tried comparing bands of rows and skipping bands that matched. In the second series the original took 58.4 ms and the new version 41.0 ms. |
| The playhead rebuilt the bars on every tick even when the bars stayed put. | I gave the moving parts separate views. A new tap now trims just the previous bar on that key. All 15 window captures matched across four launches, including a 128-hit take. |
| The painter copied unchanged areas as the take played. | I checked just the tiles touching each box. The image bytes and output durations matched. The encoder can still account for most of the wait. |
| The first background script tried to use an empty Bash array with nounset on. | I used an explicit command in each path, repeated the comparisons and checked the exit status and checksums. |
| Under Rosetta, the thread CPU reading disagreed with elapsed time by about 42×. | I left the translated counters out, ran the original binary logs through the revised summary and checked native results separately. |
| The first low-priority ruler test stopped before reporting a time. | I excluded that run and added messages for setup failures. On the rerun, checksums matched for every hit count. I still don't know why the first attempt stopped. |
| I passed the launcher an absolute path and used an invalid grep pattern when checking the release. | I kept the relative path check, read both success markers with the corrected pattern and launched the packaged app three times. All six demo switches worked. |

## Checking the five changes together

* I opened a landscape movie and replaced the test file with a portrait movie at the same path. My first test required SwiftUI to keep the original view. It rebuilt the view while loading, so that check failed before it looked at the image. The revised test checks the visible pixels and also sends the replacement to the original view. Both showed the first portrait frame. The take, comparison and resize checks passed on the same run.
* The combined build spent 6% more CPU stepping between two changing frames in File Copy. It also used more memory in one of four measurements shortly after closing a clip. I kept all the [paired results](QA/Hunt/integrated.csv), including the slower cases. Replaying a long pause and editing a large area both cost less.

## When only part of a frame changes

* Stepping forwards and backwards in File Copy kept unpacking unchanged tiles. Copying the last good picture and replacing the changed tiles brought main-thread CPU per step from 1,880 to 97 µs. A clip made of random noise is a poor case for reuse. In that test the painter falls back to unpacking the full image and used up to 3% more CPU.
* The first draft of the memory check failed to compile with warnings treated as errors. Swift warned about two local weak variables. I moved them onto a small object that observes the view and a tile without holding either one alive.

* The File Copy take went from 523 to 570 ms of process CPU in the window. Timing just the take painter gave 66.9 and 61.2 ms on the calling thread. The pictures matched. I couldn't reproduce the increase in the painter itself, so I left the slower result in the report.

The [longer check](QA/Hunt/lifetime.csv) found a higher median process footprint after closing a clip, 264 MiB against 234 MiB. Live allocations stayed near 23 MiB in both builds. All 32 closes released the stage and last tile within 360 ms. Both builds ended near the same footprint after the eighth close. I haven't traced the rest of that memory to a particular owner.

## 1.0.1 guide

The File Copy tip described the checkmark correctly, but the row below it still listed F. File Copy uses A, S and D. I made the list follow the active boxes and added a check for the key names at each stop in the guide.

The revised guide passed 48 checks across eight states. I looked at the smallest window with File Copy open, then a clip with a single box. The first showed A, S and D. The second showed only A. Esc closed the guide without changing the take or moving a box.

On the first packaging check, my script passed both architecture names to a form of `lipo` that rejected the arguments. I read the list with `lipo -archs`, checked the signature of each slice and launched both. My first Intel launch check also gave up before it could confirm the app's identity. I replaced the fixed wait with a check for the running bundle and its executable. Both demo switches and both guides then passed on Apple silicon and under Rosetta.
