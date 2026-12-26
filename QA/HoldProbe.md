# Recheck repeated-frame ingest

Run at the repository root on a Mac with Xcode, FFmpeg (libx264) and GNU timeout. This probe compiles the production decoder from the base commit and current checkout with the same settings. All generated data stays under `.work`. Only synthetic and bundled test movies are read.

```bash
set -euo pipefail
source script/env.sh
work=$(mktemp -d "$PWD/.work/holds.XXXXXX")
mkdir "$work/base"
for path in Core/Geometry.swift Core/Motion.swift Media/Frames.swift Media/Decoder.swift; do
    timeout 10s git show "06d0f2a:Keysplice/$path" > "$work/base/${path##*/}"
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
inputs=("$work/holds.mp4" Keysplice/Resources/{Delivery,Kinetic}.mp4 Tests/Fixtures/{Sparse,Portrait,Cinema}.mp4)
for exe in before after; do
    VERIFY=1 timeout 90s "$work/$exe" "${inputs[@]}" | tee "$work/$exe.txt"
done
for exe in before after after before before after after before before after after before; do
    echo "$exe"
    timeout 90s "$work/$exe" "${inputs[@]}"
done
```

The probe prints wall and process CPU milliseconds for `Decoder.read`, including AVFoundation. It then counts distinct arrays of tile references kept by the loaded clip. An array is a list of references. Its size excludes compressed payloads, motion grids, decoded pixels, and framework allocations. `payload` sums per-picture byte counts, so a gap in a variable-rate clip can include the original count more than once.

Compare `digest` in the two verification runs. It covers the working size, rate, ordered occurrences of all compressed tile data, detected areas and normalized energy traces. Timing runs omit hashing. Alternate execution order and compare medians. A recording with continuous changes may have no repeated samples even if most of the picture stays still.
