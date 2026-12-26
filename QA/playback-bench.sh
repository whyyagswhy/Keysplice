#!/bin/bash
# Optional local comparison. Requires Xcode, a clone containing 06d0f2a, and FFmpeg for default inputs.
set -euo pipefail
cd "$(dirname "$0")/.."
source script/env.sh
scratch=$(mktemp -d "$PWD/.work/playback.XXXXXX")
trap 'rm -rf "$scratch"' EXIT
git show 06d0f2a:Keysplice/Media/Painter.swift | sed 's/^final class Painter {/final class ReferencePainter {/' \
  > "$scratch/ReferencePainter.swift"
xcrun swiftc -O -whole-module-optimization -target "$(uname -m)-apple-macos14.0" -swift-version 6 \
  -j 2 -warnings-as-errors -parse-as-library Keysplice/Core/*.swift Keysplice/Media/{Frames,Decoder,Painter}.swift \
  "$scratch/ReferencePainter.swift" QA/PlaybackProbe.swift -o "$scratch/probe"

# Pass local movies instead to benchmark an existing recording.
if [ "$#" -eq 0 ]; then
  ffmpeg -nostdin -v error -threads 1 -filter_threads 1 -f lavfi -i "color=c=0x242427:s=1600x900:r=60:d=8" \
    -vf "drawbox=x=120:y=380:w=120:h=72:color=red:t=fill:enable='between(n,60,209)',drawbox=x=400:y=400:w=720:h=32:color=cyan:t=fill:enable='between(n,110,410)',drawbox=x=1350:y=350:w=94:h=100:color=orange:t=fill:enable='between(n,290,448)'" \
    -c:v libx264 -crf 11 -threads 1 -preset veryfast -pix_fmt yuv420p "$scratch/holds.mp4"
  ffmpeg -nostdin -v error -threads 1 -filter_threads 1 -i Keysplice/Resources/Delivery.mp4 \
    -vf "scale=3840:-2,pad=3840:2160:0:360:color=white" -c:v libx264 -crf 18 -threads 1 \
    -preset ultrafast -pix_fmt yuv420p "$scratch/ui4k.mp4"
  set -- "$scratch/holds.mp4" Keysplice/Resources/{Kinetic,Delivery}.mp4 "$scratch/ui4k.mp4"
fi
"$scratch/probe" "$@"
