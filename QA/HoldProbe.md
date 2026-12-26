# Opening a movie with long pauses

The Holds movie has 480 frames but needs only 15 lists of tiles. The old decoder made 480 lists. Sharing a list when nothing changed saved 1,395,000 bytes of references on this Mac and kept every frame in its place.

## Run the decoder test

Start in the project folder on a Mac with Xcode, FFmpeg (libx264) and GNU timeout. The probe compiles the decoder from the base commit and the one in your checkout with the same settings. It reads only synthetic and bundled test movies. You'll find the files it makes in `.work`.

```bash
set -euo pipefail
source script/env.sh
work=$(mktemp -d "$PWD/.work/holds.XXXXXX")
mkdir "$work/base"
for source_file in Core/Geometry.swift Core/Motion.swift Media/Frames.swift Media/Decoder.swift; do
    timeout 10s git show "06d0f2a:Keysplice/$source_file" > "$work/base/${source_file##*/}"
done
build_probe() {
    output=$1
    shift
    timeout 120s xcrun swiftc -swift-version 6 -O -whole-module-optimization -j 2 \
        -target "$(uname -m)-apple-macos14.0" -warnings-as-errors -parse-as-library \
        "$@" QA/HoldProbe.swift -o "$work/$output"
}
build_probe before "$work/base"/*.swift
build_probe after Keysplice/Core/{Geometry,Motion}.swift Keysplice/Media/{Frames,Decoder}.swift
timeout 60s ffmpeg -nostdin -v error -n -threads 1 -filter_threads 1 \
    -f lavfi -i 'color=c=0x242427:s=1600x900:r=60:d=8' \
    -vf "drawbox=x=120:y=380:w=120:h=72:color=red:t=fill:enable='between(n,60,209)',drawbox=x=400:y=400:w=720:h=32:color=cyan:t=fill:enable='between(n,110,410)',drawbox=x=1350:y=350:w=94:h=100:color=orange:t=fill:enable='between(n,290,448)'" \
    -c:v libx264 -crf 11 -threads 1 -preset veryfast -pix_fmt yuv420p "$work/holds.mp4"
inputs=("$work/holds.mp4" Keysplice/Resources/{Delivery,Kinetic}.mp4 Tests/Fixtures/{Still,Steps,Sparse,Portrait,Cinema}.mp4)
for exe in before after; do
    VERIFY=1 timeout 90s "$work/$exe" "${inputs[@]}" | tee "$work/$exe.txt"
    cut -d ' ' -f 1,4,6- "$work/$exe.txt" > "$work/$exe.digest"
done
diff -u "$work/before.digest" "$work/after.digest"
for exe in before after after before before after after before before after after before; do
    echo "$exe"
    timeout 90s "$work/$exe" "${inputs[@]}"
done
```

The first two times are elapsed and process CPU milliseconds for `Decoder.read`, including AVFoundation. Next comes the number of different arrays of tile references the clip keeps. Their size excludes compressed data, motion grids, decoded pixels and memory the frameworks allocate. `payload` adds up the byte counts for each picture. A gap in a variable-rate clip can count a picture more than once.

Check that `digest` matches across the two verification runs. It covers working size, frame rate, compressed tiles in playback order, detected areas and normalized traces. The timed runs skip hashing. Alternate which version runs first and compare the medians. Even a small movement can make every sample different.

## Time the work after decoding

Stay in the shell where you ran the first block. The next build adds timers to temporary copies of `Decoder.swift`. Read its `stage` lines separately from the numbers above.

```bash
awk -f QA/HoldStage.awk "$work/base/Decoder.swift" > "$work/BeforeDecoder.swift"
awk -f QA/HoldStage.awk Keysplice/Media/Decoder.swift > "$work/AfterDecoder.swift"
build_probe stageBefore "$work/base"/{Geometry,Motion,Frames}.swift "$work/BeforeDecoder.swift"
build_probe stageAfter Keysplice/Core/{Geometry,Motion}.swift Keysplice/Media/Frames.swift "$work/AfterDecoder.swift"
for exe in stageBefore stageAfter stageAfter stageBefore stageBefore stageAfter stageAfter stageBefore; do
    echo "$exe"
    timeout 90s "$work/$exe" "${inputs[@]}" | grep '^stage '
done
```

The timer wraps `FrameBank.store` (formerly `Bank.store`). `store_ms` adds up elapsed time after decoding and resizing, `storeCPU_ms` counts thread CPU time and `held_ms` counts elapsed time on identical samples. For `p50us` and `p95us`, the probe sorts elapsed times and takes the values at `count / 2` and `count * 95 / 100`. Compare the median for each movie across runs.

## Measurements on a shared Apple silicon Mac

I compared `06d0f2a` with `0b92e20` over six pairs of optimized runs. Both processes in a pair read the same files in the same order. Between pairs I rotated the starting file and alternated which version ran first. Each ratio divides the old median by the new median for that movie. Other work on the Mac affected elapsed times, especially on short clips.

| Movie | Decoder.read wall ms | Process CPU ms | Distinct tile lists |
|---|---:|---:|---:|
| Holds, 1600 × 900 | 682.0 → 342.9 (1.99×) | 705.6 → 219.0 (3.22×) | 480 → 15 |
| Sparse UI, 1200 × 1200 | 885.6 → 362.4 (2.44×) | 892.9 → 279.6 (3.19×) | 480 → 12 |
| Still | 16.9 → 14.9 (1.13×) | 14.1 → 8.6 (1.64×) | 24 → 1 |
| Steps | 32.3 → 26.0 (1.24×) | 36.0 → 21.3 (1.69×) | 60 → 5 |
| Delivery | 193.7 → 142.8 (1.36×) | 201.3 → 152.8 (1.32×) | 158 → 157 |
| Kinetic | 543.5 → 591.2 (0.92×) | 526.1 → 562.6 (0.94×) | 168 → 167 |
| Screen recording | 374.2 → 381.7 (0.98×) | 372.2 → 365.9 (1.02×) | 330 → 330 |
| 4K Delivery | 1,355.1 → 1,298.1 (1.04×) | 1,328.8 → 1,267.9 (1.05×) | 158 → 158 |
| Moving lower corner | 410.5 → 282.7 (1.45×) | 416.6 → 294.0 (1.42×) | 240 → 240 |
| Continuous motion | 502.5 → 436.2 (1.15×) | 442.5 → 442.7 (1.00×) | 180 → 180 |

Holds kept all 480 frame positions. The 465 lists we saved each held 375 references of 8 bytes apiece. That comes to 465 × 375 × 8 = 1,395,000 bytes before allocator overhead. The compressed pictures still took 103,500 bytes.

I ran four separate pairs to time motion and tile processing after decoding and resizing. Load varied, so compare the two numbers in the same row. For Steps the ratio of median sample times was 14.36×. Taking the median of the four individual ratios gave 9.66×. Opening the whole movie took 26.0 ms instead of 32.3 ms.

| Movie | Bank.store, all samples (ms) | Typical sample (p50 µs) |
|---|---:|---:|
| Holds | 783.9 → 113.3 (6.92×) | 1,259.1 → 186.1 (6.77×) |
| Sparse UI | 858.9 → 147.2 (5.84×) | 1,571.2 → 228.4 (6.88×) |
| Steps | 23.6 → 4.3 (5.51×) | 384.4 → 26.8 (14.36×) |
| Still | 3.8 → 0.6 (6.21×) | 138.5 → 14.4 (9.64×) |
| Delivery | 146.9 → 152.6 (0.96×) | 846.2 → 916.3 (0.92×) |
| Moving lower corner | 388.1 → 221.2 (1.75×) | 1,510.5 → 853.2 (1.77×) |
| Continuous motion | 515.2 → 407.5 (1.26×) | 2,859.7 → 2,174.9 (1.31×) |

## When every frame changes

Holds and Sparse UI opened faster in all six pairs. Kinetic took longer in the mixed run. When I ran six more pairs on Kinetic alone, elapsed time went from 672.7 to 674.3 ms and process CPU fell from 575.1 to 547.6 ms.

With networking blocked and background priority (`taskpolicy -b`, nice +12), four pairs put Holds at 2,532.5 ms before and 704.5 ms after. Continuous motion went from 1,209.2 to 1,317.5 ms. It was slower in two of four pairs. Process CPU went from 1,080.0 to 1,091.0 ms. I could change the scheduling pressure on this Mac. I didn't have an older Mac for comparison.

To check both slowdowns I tried four more passes. I sent each decoded picture to both encoders and both motion fields, alternating order on each frame. For continuous motion median thread CPU went from 308.0 to 299.6 ms at normal priority and from 1,113.2 to 1,102.2 ms in the background. For Kinetic at normal priority it fell from 474.5 to 461.8 ms. I couldn't reproduce a consistent CPU penalty in the changed code.

## Did the movies still match?

All 16 movies matched on frame counts, byte counts, cues and digest. They included variable frame times, rotation, 4K scaling, a dim flash and changes confined to the bottom corner. With networking blocked I separately checked cancellation, a local file disappearing during import, too much compressed data, invalid inputs and the 800 MB limit.
