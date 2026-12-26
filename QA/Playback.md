# Playback image reuse

Run `./QA/playback-bench.sh` from a clone containing `06d0f2a`. Xcode builds the old and current painters into one optimized Swift process. FFmpeg makes two local fixtures, one with three controls that change intermittently over eight seconds, the other a 4K copy of File Copy. The other two inputs are the original demo movies. To skip FFmpeg and supply local clips directly, use `./QA/playback-bench.sh Tests/Fixtures/Sparse.mp4`.

The probe decodes each clip once. For each workload it compares the dimensions, row stride and every output byte from both painters. It then times four fresh instances per version, alternating old/new/new/old twice. Each line gives the median total elapsed time and calling thread CPU time in milliseconds. The four workloads are a complete forward pass, 80 seeks by a stride of 23, 80 slow scrub requests spanning ten source indices, and 80 switches between original and take at a common time.

These are picture preparation measurements. Decode, painter initialization, the controls, Core Graphics drawing and display presentation are outside the timer. The clip still plays at its original speed.

## Correctness and cost

The last source frame and its image belong to one painter. Returning to frame zero releases any separately cached source image. A seek compares the requested picture's immutable tile identities against the actual cached picture, since the immediately preceding frame in the file may never have played. Repeated timestamps can also share an entire picture with a nonzero byte count. The composite cache stays separate.

At most one extra source raster survives when displaying a take, up to 5,760,000 bytes of pixels at the working size limit. While playing the original, the stage already holds the current image. The stage can avoid requesting another draw when the image identity stays the same. The display link still advances, and any AppKit redraw still draws the current picture. A draw trace can therefore contain fewer indices than the source has frames. The probe compares every index separately, including the ones omitted from redraws.

## Measurements

Apple M4, macOS 27.3, Swift 6.4.4. An initial run used the two generated files, the two demos, and the sparse variable-rate fixture. All 2,207 comparisons passed. The synthetic hold clip had 465 identical transitions in 479. The 4K input had none. These are times for the full sequence of requests on each row.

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

Seek order and content matter. Repeated source requests can reuse one image, including when alternating between source and take. Continuously changing footage generally requires a fresh reconstruction. The initial run had slower full passes on both File Copy inputs.

Running the default command with freshly generated fixtures passed another 1,924 byte comparisons. The 480-frame pass measured 2,128.64 → 58.39 ms elapsed (36.45×) and 1,988.25 → 57.01 ms CPU (34.87×). The preparation speedups for alternating comparisons on Kinetic, File Copy and 4K File Copy were 22.11×, 32.30× and 34.54× respectively. Their ordinary forward passes measured 0.93×, 1.03× and 1.01×. This second run confirms the advantage on holds and comparisons. The two runs do not establish a consistent speedup on continuous motion.

The pixel budget above excludes allocator rounding and image metadata. A separate optimized probe sampled process-wide `malloc_zone_statistics` bytes in use after painter creation, then after 99 and 249 source requests and a return to frame zero. The hold clip's deltas were about 7.21 MB, 7.21 MB and 320 bytes. None of those values represent whole-app physical memory. A separate CPU timer around 300 passes over adjacent tile comparisons averaged 0.23 to 0.99 µs per comparison on the three continuous clips and 2.33 µs on the 480-frame hold clip.
