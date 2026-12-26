# Keysplice design brief

The first thing I want someone to try is D. The blue plates twist. The fan, spring and gear wait. Press A and F together and two more parts of the same movie start at once.

That should work the first time you open one of your own recordings, too. Put the picture close enough to the keys that you can see which part you're about to play. Once you like the timing, you should be able to send someone the movie or give a developer the exact frame numbers to implement.

## Three ways to lay out the window

I drew all three [studies in AppKit](Design/Studies/Studies.swift) at the same window size. Looking at them at half size made the choice easier.

[Sequence](Design/Studies/Sequence.png) put every start on the same time axis. Delays were easy to measure, but the tracks ate into the picture. It looked like a video editor.

[Folio](Design/Studies/Folio.png) paired a large printed image with a type index. My eye went to the index, and I read the letters as labels for the picture. Nothing suggested I could press them.

[Console](Design/Studies/Console.png) gave the four keys some weight. Even at half size I knew which part I could play with my index finger. I kept the keys, borrowed a narrow ruler from Sequence and put the current instruction in the gap between the keys and the clip. Opening a file, fixing boxes and exporting a take all happen in that window.

## What belongs to a key

A, S, D and F each get a color. The same letter and position connect a part of the picture to its key, so you can follow it without relying on color. Each object in the Kinetic demo also has a different silhouette.

The little bars on a key measure how much the pixels changed in that part of the clip. As it plays, color fills the bars. Tap the key again and the color starts over, even if the key was still on its way back up. The number shows the first time that part moves on the timeline you're viewing.

A key moves down seven points as soon as you press it, and the picture starts that same instant. The next tap can interrupt the 180 ms spring on release. Cue numbers change in one step so you never have to read through two numbers at once. The red light comes on only while Keysplice records your taps. A dashed border shows where to drop a file.

The keys are silent. An extra click could change how early a movement feels. Reduce Motion removes the extra key travel. The movie still plays when you ask it to. Once playback stops, the display clock stops with it.

## Type and color

The controls use SF Pro. Timing uses fixed-width numerals so the clock stays put. The title has a small drawn mark beside it.

A charcoal surface frames the clip in both appearances. The case changes from warm ivory to graphite. Highlights along the front edge of a key and the seam below it show how far the key has moved. The gold and green bars use darker colors against ivory, and the small cue letters get extra contrast. The recorded pixels stay the same.

Narrow the window and the secondary hints disappear first. The keys keep their space. On a demo, the title bar lets you switch between Kinetic and File Copy. Open your own movie and its filename takes that spot.

## Two demos

The fan, spring, plates and gear make it easy to see what each finger does. Their bevels catch the light as they turn. The spring overshoots a little as it recovers. They're all in one silent movie on a fixed background.

In File Copy you can try a tiny change, like shortening the pause between the bar filling up and the checkmark appearing. A separate AppKit tool copied the generated Kinetic movie and recorded the interface as the copy progressed. Playing the demo only plays the resulting video. Neither demo carries hidden layers or preset boxes.

## Compare at the same instant

In the first version I had to remember where a button was in one playback while I watched the next. That's a poor way to judge whether the button responds before a sheet starts moving.

Now I can stop on the frame I care about and press B, or click the timeline name. The ruler says Original or Take. If the other version has already ended, Keysplice holds its last picture and remembers where I came from. Pressing B again takes me back.

The clock counts from frame 0, just like the timing sheet. Option and the arrow keys jump between cues. Stop on a cue and the letters beside the clock tell you which parts start there. During playback I leave that space empty because a letter that flashes for one frame is hard to read.

## Dock icon

[First sketches](Design/Icon/Studies.png) · [Refinements](Design/Icon/Refinements.png) · [Final icon](Design/Icon/Keysplice.png)

I tried a printed mark, bars of decreasing height and raised keys on ivory. At 64 pixels, the clearest version had four colored keys set into a dark recess. I moved the outer keys away from the rim and kept a cream shell so the edge would show up in a dark Dock.

The [drawing code](Design/Icon/Draw.swift) renders at double resolution. The [icon script](Design/Icon/render.sh) makes ten versions at five sizes for standard and Retina displays. The four keys lean at the same angle as the mark beside the app name.

## What the app needs

Keysplice only needs the movie you choose and the keys you press while the app has focus. It works locally without an account or access to your screen, microphone, camera or typing in other apps. Copy Timing gives a developer or a coding assistant enough detail to reproduce your take.
