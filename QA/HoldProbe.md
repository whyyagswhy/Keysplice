# Recheck repeated-frame ingest

Run at the repository root on a Mac with Xcode, FFmpeg (libx264) and GNU timeout. This probe compiles the production decoder from the base commit and current checkout with the same settings. All generated data stays under `.work`. Only synthetic and bundled test movies are read.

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

The probe prints wall and process CPU milliseconds for `Decoder.read`, including AVFoundation. It then counts distinct arrays of tile references kept by the loaded clip. An array is a list of references. Its size excludes compressed payloads, motion grids, decoded pixels, and framework allocations. `payload` sums per-picture byte counts, so a gap in a variable-rate clip can include the original count more than once.

Compare `digest` in the two verification runs. It covers the working size, rate, ordered occurrences of all compressed tile data, detected areas and normalized energy traces. Timing runs omit hashing. Alternate execution order and compare medians. A recording with continuous changes may have no repeated samples even if most of the picture stays still.

## Isolate motion and tile processing

Use the same shell after the block above. This second build instruments disposable copies of `Decoder.swift`. Read its `stage` lines separately from the previous uninstrumented results.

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

`store_ms` sums wall time in `Bank.store` after decoding and any resize. `storeCPU_ms` sums thread CPU time there. `held_ms` counts the wall time spent on identical samples. `p50us` and `p95us` use the samples at indices `count / 2` and `count * 95 / 100` in the sorted wall times. Compare the median of each run's per-movie values.

## Measurements on a shared Apple silicon Mac

Compared `06d0f2a` with `0b92e20` using six pairs of optimized processes. Each pair used the same files in the same order. The first file rotated and the first build alternated between pairs. Ratios divide the two medians for each movie. Other work on the Mac affected elapsed times, particularly on short clips.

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

Holds kept all 480 frame positions. Reusing 465 tile lists saved 465 × 375 × 8 = 1,395,000 bytes of tile references on this Mac. The compressed payload stayed at 103,500 bytes. The calculation excludes allocator overhead and other application memory.

Four separate pairs measured motion and tile processing after decode and resize. Machine load varied between experiments, so compare within each row. In Steps, the ratio of median sample times was 14.36×. The median of the four individual pair ratios was 9.66×. The complete import took 26.0 ms, down from 32.3 ms.

| Movie | Bank.store, all samples (ms) | Typical sample (p50 µs) |
|---|---:|---:|
| Holds | 783.9 → 113.3 (6.92×) | 1,259.1 → 186.1 (6.77×) |
| Sparse UI | 858.9 → 147.2 (5.84×) | 1,571.2 → 228.4 (6.88×) |
| Steps | 23.6 → 4.3 (5.51×) | 384.4 → 26.8 (14.36×) |
| Still | 3.8 → 0.6 (6.21×) | 138.5 → 14.4 (9.64×) |
| Delivery | 146.9 → 152.6 (0.96×) | 846.2 → 916.3 (0.92×) |
| Moving lower corner | 388.1 → 221.2 (1.75×) | 1,510.5 → 853.2 (1.77×) |
| Continuous motion | 515.2 → 407.5 (1.26×) | 2,859.7 → 2,174.9 (1.31×) |

Holds and Sparse UI opened faster in all six pairs. Results for continuously changing clips varied. Kinetic slowed in the mixed run. Six additional pairs reading Kinetic alone measured 672.7 → 674.3 ms, with process CPU falling from 575.1 to 547.6 ms.

With networking denied and background scheduling (`taskpolicy -b`, nice +12), four pairs measured 2,532.5 → 704.5 ms for Holds. Continuous motion took 1,209.2 → 1,317.5 ms, slower in two of four pairs, with process CPU of 1,080.0 → 1,091.0 ms. This tests resource pressure on the same Mac. Older physical Macs were unavailable.

To check those two slowdowns, a separate four-pass test sent each decoded raster to both encoders and motion fields, alternating their order on each frame. Median thread CPU for continuous motion was 308.0 → 299.6 ms at normal priority and 1,113.2 → 1,102.2 ms in the background. Kinetic used 474.5 → 461.8 ms at normal priority. These controls showed no consistent CPU penalty in the changed code.

All 16 verification movies matched in frame count, byte counts, cues and digest. These included variable frame times, rotation, 4K scaling, a dim flash and changes confined to the lower corner. Cancellation, loss of a local file during import, excessive compressed payload, invalid inputs and the 800 MB file limit were checked separately with networking denied.
