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
