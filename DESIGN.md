# Keysplice design brief

The first impression should be a small, beautifully made instrument that happens to play pictures. Someone should be reaching for the keyboard before they read a paragraph.

A flat screen recording sits on the stage. A finger presses D and only the third movement happens. The first two are still waiting. Press them together, hear nothing, and see the second version you just made. This is the moment to show a friend. It must also work on a recording the app has never seen.

The main loop is to open a short, steady clip, tap the illuminated keys in any order, then play the take against its source. Leave useful evidence of the timing. No account, microphone, camera, screen recording or system-wide keyboard privileges belong here. A developer can use the movie as an interaction spec or pass timing changes to a coding assistant.

## Visual questions

Does the timing belong on a ruler, on the keys themselves or next to a printed specimen? Try three compositions at the same window size. Read each at half size as well. Prefer the one that makes the relationship between an area, a key and the result unmistakable, and that lets a quiet, ordinary screen recording replace the example.

Use SF Pro for working controls, monospaced numerals for timing and a drawn mark for the product. Color belongs to a movement for its entire life. Duplicate the mapping in letters and position. Use contrast and edge detail to give the keys travel. Support both light and dark surroundings while leaving recorded pixels alone.

Let key travel follow the finger. Start the picture on key down, interrupt a preview on the next strike, keep rests intact, stop clocks when nothing moves. Reduce Motion should remove extra movement of the instrument. Captured motion is the content and only plays on request. Sound is silence. Nothing should compete with the timing of a visible change.

## Three rendered studies

[Sequence](Design/Studies/Sequence.png) puts the measurements on a common time axis, ideal for comparing delays. The rails and editing tracks ate the space needed for the actual picture. It read as a conventional editor. [Folio](Design/Studies/Folio.png) treats the motion as a printed specimen with a typographic index. The index looked like metadata and drew my eye away from the work. [Console](Design/Studies/Console.png) gave the keys enough weight to make me want to press them. At half size, I could still tell which piece belonged to my index finger. All three are design studies, rendered by [this code](Design/Studies/Studies.swift).

Take Console further. Use a charcoal screen inside a warm bone or graphite chassis, its bevels and tiny seams catching light. Give each recorded movement a matching letter and a spectral trace derived from how much it changes, with no invented sound. Carry Sequence's information into a compact playhead and a precise timing handoff. Keep the transient hint where the user's eye travels between instrument and picture. Areas, playback and export should operate on one window. Hide unneeded controls during import and repair.

The demonstration will be an actual silent movie of four original kinetic objects on a stationary background. Each object's silhouette should still be legible with color removed. Push the illustrative study toward physical objects, lighting, bevels, smooth shadows, acceleration and spring recovery. No inherited motion data, specially named layers or pre-cut video channels.

## Dock

[First set](Design/Icon/Studies.png) · [Refinements](Design/Icon/Refinements.png) · [Final master](Design/Icon/Keysplice.png)

I tried a printed mark, a set of decreasing bars, raised keys on ivory and keys in a recessed dark well. At 64 pixels the last was the clearest. Move the outside keys away from the rim. Keep the colored caps, a black interior, a light-catching front edge and a cream shell that separates the shape from a dark Dock. The same diagonal four-key mark appears beside the app name. [The vector source](Design/Icon/Draw.swift) draws at double resolution before building ten representations. Keysplice uses a normal ICNS file.

## Reading the performance

A trace is motion energy from the clip. Its color advances with the local age of the last strike and starts over instantly on a second strike. The number on each key is the time of its first cue on the current timeline. Source and take use separate actual timings. In light mode the score and played trace use deeper inks so the gold and green remain distinct. Narrow widths remove secondary hints before compressing the instrument. The two examples share a small switch beside the title. It gives the file copy a place on the first screen and disappears in favor of the filename on a user recording. The second example copies the generated clip in an AppKit view during production. Only the picture of that interaction is in the app.

## Remember the same instant

Watching the original after a take required remembering a pose and starting another playback. The ruler now states what it is showing. When an original and take are both available, click that name or press B to switch at the same elapsed time. If you reach beyond the shorter version, the player holds its final picture. Flipping back returns to your exact instant. The clock names the same frame as the exported timing sheet. When the picture stops on a cue, the letters beside the frame number identify all movements starting there. During playback that space stays quiet. Option and the horizontal arrows jump directly between starts. This matters for judging whether a button acknowledges a touch before a sheet moves.

The keys follow the physical strike immediately. The release spring can be interrupted. The cue numbers change in a single step so that two timings never occupy the same place. Keep the red light for live recording only. Use a keyboard, play or completion symbol in the other states, and a clear dashed stage for file drops.
