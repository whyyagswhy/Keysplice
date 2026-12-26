# Measuring a retimed take

The take preview and the MP4 writer call `Painter.composite` for each requested frame. The compositor starts with a still, then copies in each played region from its own source time. Moving the playhead can change several source times without changing any of the tiles that supply those regions.

## Repeat the comparison

Run from the repository root using Xcode, Git and GNU `timeout`. The two bundled movies need no downloads. The script reads the original Painter from a trusted Git revision, renames the type in a temporary copy and compiles both versions in one optimized Swift 6 program. Both see identical frame objects. The process has IP access denied. It keeps its build products and timing log in a new directory under `.work`.

```sh
QA/measure-takes.sh 06d0f2a
```

Optional FFmpeg inputs recreate a long hold, a dense counterexample and a brightness change. Set `EXPORTS=1` to measure complete silent MP4 writes as well. Only the benchmark's own temporary movies are removed.

```sh
mkdir -p .work
timeout 90s ffmpeg -nostdin -v error -threads 1 -filter_threads 1 -f lavfi \
  -i "color=c=0x242427:s=1600x900:r=60:d=8" \
  -vf "drawbox=x=120:y=380:w=120:h=72:color=red:t=fill:enable='between(n,60,209)',drawbox=x=400:y=400:w=720:h=32:color=cyan:t=fill:enable='between(n,110,410)',drawbox=x=1350:y=350:w=94:h=100:color=orange:t=fill:enable='between(n,290,448)'" \
  -c:v libx264 -crf 11 -threads 1 -preset veryfast -pix_fmt yuv420p -n .work/holds.mp4
timeout 90s ffmpeg -nostdin -v error -threads 1 -filter_threads 1 -f lavfi \
  -i 'testsrc2=size=1600x900:rate=60:duration=3' -c:v libx264 -threads 1 \
  -pix_fmt yuv420p -preset veryfast -crf 14 -g 60 -movflags +faststart -n .work/dense.mp4
timeout 90s ffmpeg -nostdin -v error -threads 1 -filter_threads 1 -f lavfi \
  -i 'color=c=0x999999:s=1200x1200:r=60:d=8,drawbox=x=0:y=0:w=1200:h=1200:color=black@0.3:t=fill:enable=lt(mod(t\,0.8)\,0.4)' \
  -c:v libx264 -threads 1 -pix_fmt yuv420p -preset veryfast -crf 14 -g 60 \
  -movflags +faststart -n .work/dim-flash.mp4
EXPORTS=1 QA/measure-takes.sh 06d0f2a .work/holds.mp4 .work/dense.mp4 .work/dim-flash.mp4
```

Each clip plays its suggested areas in reverse order with 26 frames between strikes. One warm-up pair precedes six pairs, alternating order. A new painter starts each pass. The timed loop measures a whole take from frame zero to the end, excluding painter construction, decoding, screen presentation and encoding. `reused` counts consecutive requests returning the same image object. Every frame is still requested. A separate pass compares all bytes of every output frame, then 128 random seeks across reordered areas, simultaneous keys and retriggers.

The optional export comparison uses two copies of the same writer, each calling its respective compositor. It alternates order across four pairs and checks every file's duration. `cpuMS` measures the rendering thread for the take and the entire process for the asynchronous export. The wall clock covers the same work in each pair.

## Baseline and correctness

In five standalone passes of the original compositor, the 342-frame take reused its previous image 12 times. The median pass took 112.93 ms. The 448-frame stepped brightness take also reused its previous image 12 times and required 1,713.70 ms. Repeating the comparison harness on two identical implementations of File Copy gave a 0.99× CPU ratio and 241 matching images. The machine was shared. Use the paired measurements below for speed comparisons.

The old path reused only when every area's box and selected frame stayed the same. The new check also accepts a changed frame when every intersecting tile is the same immutable object as in the cached composite. It visits all covered rows, including partly covered tiles. A tile change outside an area but inside its last tile can still trigger a redraw. This conservative miss protects edge pixels.

Changed area order or geometry, an overlay starting or stopping, a missing tile or an invalid new index takes the ordinary composition path. Seeking compares against the source of the cached image. No earlier or later frame is assumed to match. Storage remains one last composite. The writer still receives each frame at its original presentation time.

## Matched measurements

Apple M4, macOS 27.3 and Xcode 27.3, comparing the checkout to `06d0f2a`. Values are medians in milliseconds. The ratio divides the before median by the after median. A ratio under one means the change was slower in this pass.

### Prepare a take for playback

| Input | Frames | Image reuses | CPU ms | CPU ratio | Elapsed ms | Elapsed ratio |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| Long holds | 342 | 12 → 325 | 199.98 → 7.40 | 27.03× | 226.90 → 9.27 | 24.47× |
| File Copy | 113 | 16 → 16 | 41.80 → 42.79 | 0.98× | 42.92 → 44.09 | 0.97× |
| Kinetic | 141 | 12 → 12 | 164.09 → 156.10 | 1.05× | 175.26 → 165.07 | 1.06× |
| Square controls | 116 | 13 → 103 | 29.90 → 3.92 | 7.62× | 31.69 → 4.25 | 7.45× |
| Dense test pattern | 192 | 12 → 12 | 639.68 → 677.24 | 0.94× | 662.49 → 700.19 | 0.95× |
| Stepped brightness | 448 | 12 → 428 | 1,992.42 → 100.76 | 19.77× | 2,155.00 → 115.40 | 18.67× |
| Window recording | 390 | 12 → 12 | 298.88 → 284.62 | 1.05× | 575.88 → 467.05 | 1.23× |
| 4K File Copy | 113 | 16 → 16 | 70.17 → 71.79 | 0.98× | 119.12 → 122.45 | 0.97× |

### Write the complete movie

| Input | CPU ms | CPU ratio | Elapsed ms | Elapsed ratio |
| --- | ---: | ---: | ---: | ---: |
| Long holds | 712.71 → 344.05 | 2.07× | 2,178.22 → 2,060.13 | 1.06× |
| File Copy | 120.63 → 126.14 | 0.96× | 259.49 → 260.97 | 0.99× |
| Kinetic | 376.77 → 392.38 | 0.96× | 1,197.30 → 1,022.13 | 1.17× |
| Square controls | 209.56 → 143.54 | 1.46× | 449.56 → 517.87 | 0.87× |
| Dense test pattern | 851.17 → 852.22 | 1.00× | 828.94 → 834.56 | 0.99× |
| Stepped brightness | 2,926.52 → 524.96 | 5.57× | 6,704.10 → 3,460.82 | 1.94× |
| Window recording | 624.73 → 627.43 | 1.00× | 1,925.25 → 2,371.18 | 0.81× |
| 4K File Copy | 240.39 → 234.73 | 1.02× | 754.44 → 757.11 | 1.00× |

Matched 2,879 complete image buffers. Verified all 64 exported durations.

The square fixture shows three controls changing during an eight-second, 1200 × 1200 recording. The stepped brightness case dims the entire square for 0.4 s every 0.8 s. The window recording is a 330-frame recording of Keysplice itself. The 4K input scales and pads File Copy to 3840 × 2160 before import. Those extra fixtures were local.

## Where this helps

Long holds benefit most. The change avoids full image copies while the timeline advances through identical tiles. Stepped brightness also benefits. Continuous animation gets no additional image reuse in these comparisons. Dense take assembly cost 5.9% more CPU in this pass. Writing the window recording took 23% longer by the wall clock, while process CPU stayed within 0.5%. The writer can wait on the encoder, so assembly timings alone cannot predict export latency.

A separate randomized check compared partial tiles and overlapping boxes at widths from 32 to 196 pixels, plus short tile lists, invalid frame indices and changing hit sequences. The original and new compositor matched across 15,487 nonempty image buffers and 1,793 cases returning no image. The 37-test Xcode suite passed, including the new four-tile boundary and invalidation checks.

## Stress checks

An 824-frame take used the full 128-hit budget, cycling through the three long-hold areas every four frames. Six pairs gave median thread CPU of 434.27 → 163.77 ms (2.65×) and elapsed time of 470.18 → 170.87 ms. The 952 full-buffer comparisons agreed.

A worst-case miss changed just the bottom-right pixel on every new frame of a 1600 × 900 full-screen region. This requires checking every intersecting tile before redrawing. Across six pairs the 86-frame take used 672.73 → 678.49 ms of CPU (0.99×). All 214 comparisons agreed.

A second comparison at background priority (`taskpolicy -b` and `nice -n 12`) measured 320.38 → 14.30 ms of CPU on long holds (22.41×). The dense test took 1,234.20 → 1,327.59 ms (0.93×). Another 1,549 buffers matched. This checks scheduling pressure on the same Mac. No older machine was available.

To check the dense slowdown, a local instrumented run alternated the two implementations on each individual frame, reversing order on alternate trials. Six passes gave 533.45 → 537.17 ms of CPU on dense motion. The new check used 0.084 ms across 178 calls. File Copy measured 40.40 → 40.46 ms, the window recording 168.80 → 168.97 ms and long holds 124.88 → 5.70 ms (21.90×). These extra runs used separate local harnesses. The paired tables above remain the primary measurements. Allow for some cost on footage with continuous change.
