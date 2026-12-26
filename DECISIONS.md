# Why Keysplice works this way

## What survived the prototypes

I wanted to change the timing of something I'd seen on screen without asking for the design file or waiting for a new build.

Two other products already turned recorded motion into curves. Another tool let you click a spot on a stitched page to jump to the right time in the video. SlimSnap even had the screenshot comparison I thought might be worth building. A faster native version would still have done the same job. The [research notes](UNIQUENESS.md) cover those near misses.

That left a different experiment. Take one movie, give each moving part a key and see whether you can play a better version by hand. It had to work on a clip from Finder. That ruled out giving the demos hidden layers, saved boxes or a head start on detection.

Of the [three window studies](DESIGN.md), Sequence left too little room for the movie and Folio made the keys easy to miss. Console put the keys right under the picture. I kept it.

## What a key does

The first frame stays underneath the moving parts. Press a key to start one part, or press it again to start that part over. Everything else keeps its own time. The app stays silent so you can judge the timing by eye.

A fixed background makes this possible. Scrolling text, a moving camera and objects that cross paths can all confuse the detector. You can redraw the boxes, but no rectangle can recover pixels hidden behind another object.

I used AppKit for the instant a mouse button goes down and for dragging. Waiting for a click to finish would put the movement behind your hand. SwiftUI handles the controls, labels and focus. The window keeps the usual Mac buttons and full-screen shortcut. I checked its size after AppKit installed the title bar because that changed how much room was left.

## What fits in memory

Keysplice uses Swift 6 and the frameworks that ship with macOS 14 or later. AVFoundation reads the frames. A clip can run for eight seconds. The working image tops out at 1.44 megapixels, and the app allows 192 MiB for unique compressed video data. When a 64 × 64 tile stays exactly the same, the next frame points to the existing tile. A steady background saves a lot of space.

The [C++ renderer](Design/Kinetic/Sculptures.cpp) makes the Kinetic frames and sends them to a local encoder. A separate [AppKit tool](Design/Delivery/Delivery.swift) copies that generated movie, checks the bytes at the destination and records the progress of the copy. The app ships both finished movies. Playing File Copy never copies a file.

## What changed after each walkthrough

### 1. Compare at the same time

On the first try I could play two movements together, but I had to remember a pose from one playback while watching the other. That made it hard to judge a small change twice.

B now pauses playback and swaps pictures at the same elapsed time. If one movie ends earlier, Keysplice holds its last frame and says which version ended. Pressing B again restores the time you left. One ruler is enough. I also labeled the numbers by version and reserved the red light for recording.

### 2. Open a clip from Finder

Someone who already has a movie shouldn't have to launch Keysplice first. It registers as an alternate viewer for MOV, MP4 and M4V without taking over as the default.

Finder and drag and drop share the same file checks and warning about an unexported take. A new clip can replace a read that's still in progress. If you're editing an area, exporting or answering a dialog, the app explains what to finish before trying again.

### 3. Make every letter playable

People could press a letter on the keyboard, so it made sense to click the same letter in the picture. G hides both the letters and their click targets. On a tall clip the empty side margin can hold a letter level with its movement. A folder and a thin progress bar in one row still share a baseline.

A tap and a display refresh tell us two different things. The event timestamp records when you played. The display link's target time tells the preview which frame to show. At 50 to 60 fps the player gives one missed frame a chance to appear. After a longer stall it catches up. A slow display never rewrites a take, and export reads the frame indices directly.

Rounded milliseconds can point to the wrong frame. Copy Timing now includes frame numbers starting at zero, with coordinates in the original movie's pixels and frame indices at the working rate. There's a [movie and timing sheet](Documentation/Example) to try together.

### 4. Find a cue again

Option and the arrow keys now stop once per distinct cue. Two keys on the same frame count as one stop. The arrows don't wrap or stop at a blank endpoint. In Areas, the same keys still resize the selected box.

The clock starts at frame 0. Cue letters appear beside it only when the picture stops because they're unreadable at playback speed. With the guides off, moving the pointer over the movie leaves the picture alone.

Closing the window or quitting with a changed draft leaves Areas open and explains how to finish. Esc and Cancel explicitly discard the draft. After cancelling an export, Quit waits for the writer to remove its temporary file. I kept AVAssetWriter's normal cancellation call after a [standalone test](QA/WriterProbe.swift) reproduced the same intermittent system message with an empty buffer. The 600-frame control finished cleanly.

### 5. Put File Copy beside Kinetic

Kinetic taught me which finger to use. File Copy let me decide whether a checkmark was early. Hiding the latter in a menu meant people could miss the more useful example.

Both demos now appear in the title bar. Switching checks for an unsaved take just as File → Open Clip does. Open your own movie and the filename takes that space. The bundled file is still called `Delivery.mp4` so existing paths work.

The small cue letters needed more contrast than the wider bars in both appearances. I gave them a separate color and left the bars alone. I also kept the finish and compare hints visible at small sizes, gave cancelled exports a distinct symbol and reclaimed the title bar margin when full screen hides the window buttons.

### 6. Play an export again

The most useful test was [opening a finished take](Documentation/Verification/README.md). Keysplice found the checkmark, bar and file on the exact frames listed on the timing sheet, so I could play the same clip a second time. The gaps between those three parts matter. I wouldn't count on the same result with overlapping movements.

## Working on a shared Mac

The empty project folder sat inside a larger Git checkout. I gave Keysplice its own repository and kept the builds, fixtures and captures inside it. I recorded decisions and checkpoints in Git as I went. The Mac had other work running, so I selected Xcode per process, limited builds to two jobs and closed only the test apps I launched.

The tests target their own windows. They use AppKit rendering or capture one window at a time. They don't take over the desktop, grant permissions or send keystrokes to unrelated apps. Keysplice itself handles keys only while it has focus.

## Release

The first delivery was private. The repository held the source, Xcode project, demo files, design studies and selected screenshots and test reports. The locally signed Apple silicon app, ZIP, walkthrough and raw test output stayed in the project folder.

When the project went public, I reviewed the history for private information and published a universal build from main. The five performance proposals stayed open. Their [measurements](https://github.com/whyyagswhy/Keysplice/blob/10wh/results/10WH.md) apply to those branches. GitHub Actions stayed off.

I borrowed the order of the [T3 Code README](https://github.com/pingdotgg/t3code#readme) so visitors could find the download and see the app before reading build instructions. The artwork is Keysplice's own. I left the choice of license to the owner.

This Mac had no Developer ID Application identity. The download has an ad hoc signature and Apple hasn't notarized it. I tested the [local build](README.md#build-from-source) so people can run it without changing security settings.

## What changed after 1.0.0

I revised the instructions, the words in the app and the timing sheet on main. The example still uses the original File Copy export. I replayed the same taps at frames 0, 29 and 61 to get its new sheet and checked every number against the old one.

The 1.0.0 download and tag stay as tested. Some labels in that build and in the screenshots use the earlier wording. I kept the original test output, research queries, artwork prompts and measurements so readers can check what actually ran.

## How I compared the performance changes

I kept each change on its own branch so I could compare it with the same original app. I ranked each PR on the operation it changed and labeled the clock and units. A faster area lookup tells me little about the time to write a movie. In the import test, one short stage crossed 10× only when I divided the medians. I chose the whole sparse decode for the ranking. Playback still has to take the recorded amount of time.

There are no accounts, database or remote downloads in Keysplice. I tested large local files, interruptions and offline use. I also tried background priority and an Intel build under Rosetta without changing system settings. I kept the 4.3% increase in File Copy replay CPU, the mixed results with moving footage and the failed first low-priority run in [the report](10WH.md). We need those results to judge the tradeoffs.

I brought the five branches up to date with the in-app text on `e630809` and combined them for a second round of checks. Each branch still shows just its own change against that commit. The [test scripts](QA/Hunt/README.md) can also rebuild the exact combination used in the original report. I kept 1.0.0 intact so a download and its checksum still refer to the same build.
