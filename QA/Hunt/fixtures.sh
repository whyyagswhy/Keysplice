#!/bin/bash
# Create local synthetic stress clips. Print the new work directory to stdout.
set -euo pipefail
cd "$(dirname "$0")/../.."
mkdir -p .work
W=$(mktemp -d "$PWD/.work/hunt-inputs.XXXXXX")
make_clip() {
  timeout 90s ffmpeg -nostdin -v error -threads 1 -filter_threads 1 -f lavfi -i "$2" -c:v libx264 -threads 1 -pix_fmt yuv420p -preset veryfast -crf 14 -g 60 -movflags +faststart -n "$W/$1.mp4"
}
make_clip sparse-square 'color=c=0x405260:s=1200x1200:r=60:d=8,drawbox=x=220:y=700:w=160:h=80:color=0x55bbfd:t=fill:enable=between(t\,1\,1.35),drawbox=x=930:y=180:w=90:h=36:color=0xd4b2c8:t=fill:enable=between(t\,4\,4.8),drawbox=x=640:y=410:w=90:h=36:color=0xb98c7a:t=fill:enable=between(t\,6.3\,7.5)'
make_clip dense 'testsrc2=size=1600x900:rate=60:duration=3'
make_clip noise 'nullsrc=size=1600x900:rate=60:duration=1,noise=alls=100:allf=t+u'
timeout 90s ffmpeg -hide_banner -nostdin -v error -threads 1 -filter_threads 1 -f lavfi -i "color=c=0x242427:s=1600x900:r=60:d=8" -vf "drawbox=x=120:y=380:w=120:h=72:color=red:t=fill:enable='between(n,60,209)',drawbox=x=400:y=400:w=720:h=32:color=cyan:t=fill:enable='between(n,110,410)',drawbox=x=1350:y=350:w=94:h=100:color=orange:t=fill:enable='between(n,290,448)'" -c:v libx264 -crf 11 -threads 1 -preset veryfast -pix_fmt yuv420p -n "$W/holds.mp4"
timeout 90s ffmpeg -hide_banner -nostdin -v error -threads 1 -filter_threads 1 -i "Keysplice/Resources/Delivery.mp4" -vf "scale=3840:-2,pad=3840:2160:0:360:color=white" -c:v libx264 -crf 18 -threads 1 -preset ultrafast -pix_fmt yuv420p -n "$W/ui4k.mp4"
printf '%s\n' "$W"
