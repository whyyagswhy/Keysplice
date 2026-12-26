# Timing a drag in Areas

When the user changes a rectangle, `Deck.editor` asks `MotionField.movement(in:)` to find the first and last frames and to rebuild the energy trace. This probe times that lookup alone. It does not include decoding, mouse delivery, SwiftUI or drawing a window.

## Repeat the measurement

Run from the repository root with Xcode, Git and GNU `timeout` installed. The bundled movies work offline.

```sh
QA/measure-motion.sh 06d0f2a
```

The script compiles the same probe twice using Swift 6 with optimization and whole-module optimization. It reads the four baseline source files from a local Git commit and the candidate files from the checkout. It leaves the raw logs in the printed directory under `.work`. Additional local MP4 paths go after the revision. The following optional FFmpeg commands generate the stress inputs used here. They do not overwrite existing files.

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

Each build warms the decoder once per clip. Each of three subsequent decodes gets 85 measured queries after four warm-ups for each rectangle size. Rectangle widths and heights are 88%, 40% and 9% of the working frame. The position changes for every query. The probe consumes the start, end and every energy value outside the timed interval. A nonzero exit from the checksum comparison indicates disagreement. Unit tests also compare directly against scalar sums across crop edges, low amplitudes and 16-bit wrap boundaries.

## Memory bound

The index stores no table for a frame with zero energy. For each other frame, it stores one 16-bit summed value per cell inside the smallest rectangle containing all changed cells. Even a full-frame change needs at most 120 × 120 cells. Across 480 frames the table data fits within 13,824,000 bytes, plus a descriptor and allocation overhead per frame. There is no padded row or column. The decoder temporarily holds one frame’s original grid during conversion.

A prefix can wrap. The four-corner difference stays exact modulo 65,536. The actual sum of each queried band is at most 65,535 because the band height is limited by the largest row sum. If even one row exceeds the limit, the grid uses one-row pieces sized by the largest cell instead. Larger rectangles add those exact subtotals as native integers. This avoids doubling storage for dense recordings.

`heapDelta` reports the process’s live malloc bytes just after a decode minus its pre-decode value. This includes the movie tiles and framework allocations. Resident set size and peak physical memory are separate measurements.

## Measurement on 26 December 2026

Apple M4, macOS 27.3, Xcode 27.3, base `06d0f2a` and candidate `c2c3f7e`. The first table uses 88% of the width and height. Each entry is the median of the three runs for that statistic. Speedup divides the two median query times. All 45 paired checksums agreed.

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

The largest saving was about 3.25 ms per large selection update in the sparse 480-frame clip. Small selections cost microseconds even on the baseline. Full-frame changes use nearly the original heap, with an extra 0.05 MiB in this measurement. A discarded 32-bit design instead added about 15 MiB on that case.

Decode CPU is the entire read, including the codec and frame storage. These samples ran on a shared machine. The demos used more decode CPU in this run, while the three generated clips used less. This benchmark supports a claim about selection lookup time only.

I also checked the cost of building the index separately. In a local diagnostic I alternated which version of `MotionField.append` ran first on each identical decoded frame. Across four passes, median thread CPU time for all appends was 108.1 → 106.0 ms for File Copy and 272.9 → 275.5 ms for Kinetic. Both implementations returned exactly the same suggestions and energy arrays. This isolates the changed analysis code from the codec.

A separate stress run compared 1,200 rectangles across five synthetic sequences against the original scalar implementation. Every movement matched, including absent movements. In the extreme sequence that inverted every pixel between black and white on every frame, the median lookup improved only 1.74× and building the index cost about 4.8% more CPU. Each row then needs several separate 16-bit sums. Neither the largest observed speedup nor the timings of the sparse example should be generalized to arbitrary video.
