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
