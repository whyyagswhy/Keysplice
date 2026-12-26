# Measuring a retimed take

The clock can advance while every part of the picture stays still. In a 342-frame take with long pauses, the old painter recognized that 12 times. The new one recognized it 325 times. Preparing the frames took 9.27 ms instead of 226.90 ms. Saving the whole MP4 was a much closer race because the writer also had to wait for the encoder.

Both preview and export call `Painter.composite` for each frame. It starts with a still picture and fills in each area from the point you've reached on that key. Two different times can point to exactly the same tiles.

## Repeat the comparison

Start in the project folder with Xcode, Git and GNU `timeout`. The bundled movies work offline. The script copies Painter from a trusted Git revision, renames the type in a temporary file and compiles both versions into one optimized Swift 6 program. That way both painters see the same decoded frames. The process runs with IP access blocked. Look under `.work` for a fresh folder with the builds and timing log.

```sh
QA/measure-takes.sh 06d0f2a
```

Use these optional FFmpeg commands for long pauses, dense motion and a change in brightness. Set `EXPORTS=1` to time the entire silent MP4 export too. The script removes only its own temporary movies.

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

For each clip I played the suggested areas in reverse order, 26 frames apart. After one warm-up pair I ran six pairs, alternating which version went first. Each pass used a new painter. The timer started at frame zero and ran through the end of the take. It left out setup, decoding, display and encoding.

The probe requests every frame. `reused` counts how often two requests in a row return the same image object. A separate pass checks every byte of each frame and then tries 128 random seeks with the areas out of order, two keys at once and repeated taps.

The optional export test uses two copies of the same writer, one for each painter. It alternates their order over four pairs and checks the duration of every file. For take assembly, `cpuMS` counts only the rendering thread. For asynchronous export it counts the whole process. The elapsed timer covers the same work within each pair.

## Baseline and correctness

In five runs of the old painter alone, the 342-frame take reused the previous image 12 times and took a median of 112.93 ms. A 448-frame take with steps in brightness also had 12 reuses and took 1,713.70 ms. As a control, I compared identical implementations on File Copy. The CPU ratio was 0.99× and all 241 images matched. This Mac was shared, so I used the paired runs below to judge the change.

The old painter reused a picture only if every box and selected frame matched. Now the selected frame can change as long as every tile touching the box is the same immutable object as before. The check visits each row, including tiles that cross a boundary. A change just outside the box can make the painter redraw a tile anyway. That extra work keeps the edge pixels right.

Reordering or moving boxes, starting or stopping an overlay, a missing tile or an invalid new index sends the request through the usual drawing code. On a seek the painter compares with the source of the image it actually has. It still keeps only the last composite and sends every frame to the writer at its original presentation time.

## Matched measurements

I compared this checkout with `06d0f2a` on an Apple M4 running macOS 27.3 and Xcode 27.3. Times are medians in milliseconds. I divided the old median by the new one. A ratio below one means the change took longer.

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

All 2,879 image buffers matched and all 64 exported movies had the expected duration.

I made the extra clips locally. The square movie shows three controls changing over eight seconds at 1200 × 1200. The brightness test dims that whole square for 0.4 s every 0.8 s. The 330-frame recording shows Keysplice's own window. I scaled and padded File Copy to 3840 × 2160 before import for the 4K case.

## Where this helps

Pauses and brightness steps give the painter long stretches of identical tiles. Continuous animation gave it no more pictures to reuse. Assembling the dense take cost 5.9% more CPU in this run. Writing the window recording took 23% longer even though process CPU time stayed within 0.5%. The writer spends part of its time waiting on the encoder. Timing the painter alone misses that wait.

I also tried random partial tiles, overlapping boxes at widths from 32 to 196 pixels, short tile lists, invalid frame numbers and changing hit sequences. The two painters agreed on 15,487 nonempty buffers and 1,793 cases where neither returned an image. All 37 Xcode tests passed, including the new checks for changes along a four-tile boundary and when to drop the old image.

## Stress checks

**A full take.** I used all 128 hits over 824 frames, cycling through three areas with long holds every four frames. Across six pairs, median thread CPU time fell from 434.27 to 163.77 ms (2.65×) and elapsed time from 470.18 to 170.87 ms. All 952 buffer comparisons matched.

**A change in the last tile.** I changed just the bottom-right pixel of a 1600 × 900 box on every new frame. The painter had to check every tile and then draw anyway. Across six pairs the 86-frame take went from 672.73 to 678.49 ms of CPU time (0.99×). All 214 comparisons matched.

**Background priority.** I ran both builds with `taskpolicy -b` and `nice -n 12`. On long holds CPU time fell from 320.38 to 14.30 ms (22.41×). The dense test rose from 1,234.20 to 1,327.59 ms (0.93×). Another 1,549 buffers matched. I could vary scheduling pressure on this Mac. I didn't have an older machine to try.

**A closer look at dense motion.** I ran both painters on each frame and reversed their order on alternate trials. Over six passes CPU time on dense motion went from 533.45 to 537.17 ms. The new check itself took 0.084 ms over 178 calls. File Copy went from 40.40 to 40.46 ms, the window recording from 168.80 to 168.97 ms and long holds from 124.88 to 5.70 ms (21.90×). These last runs used separate local tests. I'd rely on the paired tables above and allow for extra work when the picture changes constantly.
