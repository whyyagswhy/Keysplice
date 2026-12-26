# Reusing a picture while the clock keeps moving

In the eight-second test movie, 465 of the 479 transitions land on exactly the same picture. Keysplice used to put the tiles back together on every one of those frames. Saving the last source image cut the time to prepare all 480 frames from 2,128.64 to 58.39 ms on the second run. The movie still takes eight seconds to watch.

## Run the comparison

Run `./QA/playback-bench.sh` in a clone that includes `06d0f2a`. Xcode compiles both versions of the painter into one optimized Swift process. FFmpeg makes two movies locally. One shows three controls that move now and then over eight seconds. The other is a 4K copy of File Copy. The script also uses the two bundled demos.

To use your own files and skip FFmpeg, pass paths to the script. For example, `./QA/playback-bench.sh Tests/Fixtures/Sparse.mp4` runs the sparse clip.

For each clip the probe decodes once, then compares the dimensions, row stride and every byte from both painters. It times four fresh instances per version, in old/new/new/old order twice. Each line gives median elapsed time and calling thread CPU time in milliseconds for the entire sequence.

* Play forward once.
* Seek 80 times in steps of 23 frames.
* Scrub slowly with 80 requests across ten source positions.
* Switch 80 times between the original and the take at one instant.

The clock runs only while preparing pictures. It leaves out decoding, painter setup, controls, Core Graphics drawing and presentation on the display.

## Correctness and cost

Each painter keeps its last source frame and image separate from the take. Rewinding to frame zero releases the extra source image. A seek can jump over a change, so checking for zero new bytes since the preceding frame would give a wrong answer. The painter compares immutable tiles against the picture it actually has. Two timestamps can also share a picture whose byte count is nonzero.

While a take is visible the painter can keep one extra source image, up to 5,760,000 bytes of pixels at the working size limit. During original playback the stage already holds that image. If it gets the same image back, the clock advances without asking AppKit to redraw. AppKit can still repaint the window after a resize. That means a draw log can have fewer entries than there are frames. The probe checks every index, including those that need no redraw.

## Measurements

I used an Apple M4 running macOS 27.3 and Swift 6.4.4. On the first run I tried the two generated clips, the two demos and the sparse variable-rate fixture. All 2,207 comparisons passed. The 4K movie had no identical transitions.

| Clip | Requests | Wall ms before → after | CPU ms before → after | Wall ratio |
| --- | --- | --- | --- | --- |
| Hold clip | 480 frames | 2,534.51 → 101.93 | 2,068.84 → 60.66 | 24.86× |
| Hold clip | 80 seeks | 434.27 → 203.28 | 350.57 → 132.81 | 2.14× |
| Sparse VFR fixture | 43 frames | 5.45 → 0.25 | 5.40 → 0.25 | 21.83× |
| Kinetic | 168 frames | 317.46 → 306.80 | 310.82 → 303.72 | 1.03× |
| Kinetic | 80 scrub requests | 163.08 → 20.22 | 154.39 → 19.57 | 8.06× |
| Kinetic | 80 comparisons | 77.23 → 3.96 | 76.05 → 3.90 | 19.50× |
| File Copy | 158 frames | 307.11 → 326.93 | 302.07 → 310.21 | 0.94× |
| File Copy | 80 seeks | 177.05 → 189.00 | 168.34 → 180.27 | 0.94× |
| File Copy | 80 comparisons | 170.84 → 5.26 | 108.30 → 4.07 | 32.48× |
| 4K File Copy | 158 frames | 795.19 → 819.46 | 744.87 → 765.08 | 0.97× |
| 4K File Copy | 80 comparisons | 178.03 → 5.06 | 175.09 → 5.00 | 35.21× |

Both File Copy movies took longer to play through in this first test. Switching back and forth at one instant was much cheaper because the painter could keep the original picture.

I ran the default command again with fresh fixtures. Another 1,924 byte comparisons passed. For all 480 frames the elapsed time fell from 2,128.64 to 58.39 ms (36.45×) and CPU time from 1,988.25 to 57.01 ms (34.87×). For the comparison test the gains were 22.11× on Kinetic, 32.30× on File Copy and 34.54× on 4K File Copy. The corresponding forward passes measured 0.93×, 1.03× and 1.01×. I wouldn't count on a gain when the picture changes continuously.

## How much memory stayed in use?

The pixel count above leaves out image metadata and allocator rounding. A separate optimized probe read process-wide `malloc_zone_statistics` after creating the painter. On the hold clip the extra bytes in use were about 7.21 MB after 99 requests, 7.21 MB after 249 and 320 bytes on returning to frame zero. This measures heap allocations. It doesn't tell us the app's physical footprint.

I timed the tile comparisons separately over 300 passes through adjacent frames. They averaged 0.23 to 0.99 µs of CPU time each on the three continuous clips and 2.33 µs on the 480-frame hold clip.
