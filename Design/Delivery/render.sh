#!/bin/bash
# The copy is of a project fixture, always into a new folder under .work.
set -euo pipefail
source script/env.sh
timeout 45s xcrun swiftc -target "$(uname -m)-apple-macos14.0" -O -warnings-as-errors -parse-as-library \
  -swift-version 6 Design/Delivery/Delivery.swift -o .work/delivery
timeout 90s .work/delivery | nice -n 12 timeout 95s ffmpeg -threads 1 -filter_threads 1 -loglevel error -nostdin -y \
  -f rawvideo -s 1536x576 -pixel_format rgba -framerate 60 -i - -vf scale=out_color_matrix=bt709:out_range=tv \
  -c:v libx264 -threads 1 -crf 14 -g 60 -pix_fmt yuv420p -colorspace bt709 -color_primaries bt709 -color_trc bt709 \
  -movflags +faststart .work/Delivery.mp4
cp .work/Delivery.mp4 Keysplice/Resources/Delivery.mp4
