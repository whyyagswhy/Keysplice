# Timing a drag in Areas

Every time you move a box, Keysplice has to find the first and last moving frames again and update the trace on the key. On a sparse 480-frame recording, one large box used to take about 3.25 ms to look up. A small box already took only a few microseconds.

This test times `MotionField.movement(in:)`, the lookup `Deck.editor` calls as you drag. Decoding, mouse events, SwiftUI and drawing all happen outside that timer.

## Repeat the measurement

Run from the repository root with Xcode, Git and GNU `timeout` installed. The bundled movies work offline.

```sh
QA/measure-motion.sh 06d0f2a
```

The script builds the same Swift 6 probe twice with whole-module optimization. It takes four source files from the local Git commit for the old build and uses your checkout for the new one. Look for the printed directory under `.work` to find the raw logs.

You can pass local MP4 paths after the revision. To recreate the three stress clips, run these FFmpeg commands. They leave existing files alone.

```sh
mkdir -p .work
make_motion_fixture() {
  timeout 60s ffmpeg -nostdin -v error -threads 1 -filter_threads 1 -f lavfi -i "$2" \
    -c:v libx264 -threads 1 -pix_fmt yuv420p -preset veryfast -crf 14 -g 60 \
    -movflags +faststart -n ".work/$1.mp4"
}
make_motion_fixture sparse-square 'color=c=0x405260:s=1200x1200:r=60:d=8,drawbox=x=220:y=700:w=160:h=80:color=0x55bbfd:t=fill:enable=between(t\,1\,1.35),drawbox=x=930:y=180:w=90:h=36:color=0xd4b2c8:t=fill:enable=between(t\,4\,4.8),drawbox=x=640:y=410:w=90:h=36:color=0xb98c7a:t=fill:enable=between(t\,6.3\,7.5)'
make_motion_fixture dense 'testsrc2=size=1600x900:rate=60:duration=3'
make_motion_fixture full 'color=c=0x777777:s=1200x1200:r=60:d=8,drawbox=x=0:y=0:w=1200:h=1200:color=0x858585:t=fill:enable=mod(n\,2)'
QA/measure-motion.sh 06d0f2a .work/sparse-square.mp4 .work/dense.mp4 .work/full.mp4
```

Each build decodes the movie once to warm up, then three more times for the test. On every decode it tries boxes that span 88%, 40% and 9% of the working width and height. For each size it moves the box four times to warm up, then times 85 more positions.

The probe reads the start, end and every value in the trace after the timer stops. If the checksums differ, the comparison exits with a nonzero status. The unit tests also compare with direct sums at crop edges, faint changes and 16-bit wrap boundaries.

## What the index costs

A still frame needs no table. For a frame with movement, Keysplice finds the smallest rectangle that covers the changed cells and stores one 16-bit running total per cell inside it. A full frame needs at most 120 × 120 cells. Over 480 frames that caps the table data at 13,824,000 bytes, plus a descriptor and allocation overhead for each frame. There's no extra row or column for padding. During conversion the decoder also holds one original grid.

A running total can wrap. Subtracting the four corners still gives the right result modulo 65,536. To keep each actual sum at or below 65,535, the code uses the largest row sum to decide how many rows it can add at once. If one row is already too large, the largest cell sets the width of the pieces. Keysplice adds those exact subtotals as native integers. This keeps dense clips from needing twice the storage.

`heapDelta` subtracts live malloc bytes before a decode from the reading just after it. That includes movie tiles and memory the frameworks allocated. Measure resident size and peak physical memory separately.

## Measurements on 26 December 2026

I compared `06d0f2a` and `c2c3f7e` on an Apple M4 with macOS 27.3 and Xcode 27.3. The first table uses boxes covering 88% of each dimension. Each figure is the median of three runs for that statistic. I divided the old median query time by the new one for the speedup. All 45 pairs of checksums matched.

| Clip | Median µs before → after | Median speedup | p95 µs before → after | Live heap MiB before → after |
| --- | ---: | ---: | ---: | ---: |
| File Copy | 365.084 → 0.666 | 548.2× | 375.542 → 0.750 | 10.00 → 8.22 |
| Kinetic | 311.792 → 1.000 | 311.8× | 374.208 → 1.333 | 98.92 → 97.53 |
| Three changing controls | 3,253.417 → 1.625 | 2,002.1× | 4,457.042 → 2.792 | 17.13 → 2.18 |
| Dense test pattern | 793.709 → 9.167 | 86.6× | 1,047.291 → 27.292 | 80.38 → 80.19 |
| Full-frame change | 3,565.167 → 79.375 | 44.9× | 4,812.166 → 219.833 | 72.47 → 72.52 |

| Clip | 40% median µs before → after | 9% median µs before → after | Decode CPU ms before → after |
| --- | ---: | ---: | ---: |
| File Copy | 77.833 → 0.750 | 5.667 → 0.542 | 158.7 → 231.5 |
| Kinetic | 68.125 → 1.000 | 4.958 → 0.833 | 559.2 → 609.6 |
| Three changing controls | 695.500 → 2.333 | 42.209 → 1.541 | 1084.5 → 1019.9 |
| Dense test pattern | 206.500 → 4.875 | 9.875 → 2.041 | 607.8 → 507.6 |
| Full-frame change | 718.291 → 23.709 | 42.834 → 7.333 | 1319.5 → 1192.5 |

## Where the gain shrinks

The sparse 480-frame clip saved about 3.25 ms on a large selection. For small boxes even the old code took microseconds. On a full-frame change the new table used 0.05 MiB more heap. I dropped an earlier 32-bit design that added about 15 MiB on that same clip.

Both demos used more CPU to decode in this run. The three generated clips used less. Those readings cover the entire read on a shared Mac, including the codec and frame storage. These runs tell me little about how long a clip will take to open.

To measure the cost of building the index, I gave both versions of `MotionField.append` the same decoded frame and alternated which one ran first. Over four passes, median thread CPU time for all appends went from 108.1 to 106.0 ms on File Copy and from 272.9 to 275.5 ms on Kinetic. Both produced exactly the same suggestions and trace values.

I tried 1,200 rectangles across five synthetic sequences against the original direct sums. Every result matched, including boxes with no movement. When every pixel alternated between black and white, each row needed several 16-bit sums. Median lookup improved only 1.74× and building the index cost about 4.8% more CPU. The pattern of motion matters as much as the size of the box.
