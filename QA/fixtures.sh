#!/bin/bash
# Rebuild the synthetic movies in Tests/Fixtures only if you need fresh copies.
set -euo pipefail
cd "$(dirname "$0")/.."
source script/env.sh
fixture() {
  nice -n 10 timeout 25s ffmpeg -v error -nostdin -y -threads 1 -filter_threads 1 -f lavfi -i "$2" \
    -vf "${3:-null}" -fps_mode vfr -c:v libx264 -threads 1 -preset veryfast -crf 10 -pix_fmt yuv420p \
    -g 30 -movflags +faststart "Tests/Fixtures/$1.mp4"
}
fixture Still 'color=c=0x352941:s=320x180:r=30:d=0.8'
fixture Long 'color=c=teal:s=128x72:r=10:d=8.1'
fixture Wide 'color=c=white:s=5248x80:r=30:d=0.16'
fixture Single 'color=c=black:s=128x72:r=30:d=0.03'
fixture Cinema 'color=c=black:s=3840x2160:r=24:d=0.50' "drawbox=x=100:y=200:w=900:h=1400:color=white:t=fill:enable='gte(n,6)'"
fixture Corners 'color=c=black:s=192x96:r=30:d=1' "drawbox=x=0:y=0:w=96:h=48:color=red:t=fill,drawbox=x=96:y=0:w=96:h=48:color=green:t=fill,drawbox=x=96:y=48:w=96:h=48:color=blue:t=fill,drawbox=x=0:y=48:w=96:h=48:color=white:t=fill:enable='gte(n,12)'"
timeout 12s ffmpeg -v error -nostdin -y -display_rotation 90 -i Tests/Fixtures/Corners.mp4 -c copy Tests/Fixtures/Portrait.mp4
fixture Sparse 'color=c=black:s=320x180:r=30:d=2' "drawbox=x=60:y=80:w=64:h=44:color=white:t=fill:enable='between(n,15,32)',select='eq(n,0)+eq(n,15)+eq(n,33)+eq(n,42)'"
fixture Steps 'color=c=black:s=640x360:r=30:d=2' "drawbox=x=46:y=40:w=156:h=100:color=white:t=fill:enable='gte(n,6)',drawbox=x=440:y=40:w=156:h=100:color=cyan:t=fill:enable='gte(n,18)',drawbox=x=46:y=218:w=156:h=100:color=red:t=fill:enable='gte(n,30)',drawbox=x=440:y=218:w=156:h=100:color=yellow:t=fill:enable='gte(n,42)'"
timeout 12s ffmpeg -v error -nostdin -y -threads 1 -filter_threads 1 -f lavfi -i 'anullsrc=r=16000:cl=mono' \
    -t 0.25 -c:a aac -threads 1 Tests/Fixtures/Silence.mp4

