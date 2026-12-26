#!/bin/bash
# Regenerate the bundled sculpture study from the project root.
# This one-off art tool needs ffmpeg. Neither the app nor the Xcode build does.
set -euo pipefail
source script/env.sh
timeout 50s xcrun clang++ -std=c++20 -O3 -Wall -Wextra -Werror Design/Kinetic/Sculptures.cpp -o .work/sculptures
nice -n 12 timeout 6m .work/sculptures | nice -n 12 timeout 6m ffmpeg -threads 1 -filter_threads 1 -loglevel error -nostdin -y \
  -f rawvideo -s 1728x576 -pixel_format rgb24 -framerate 60 -i - -vf scale=out_color_matrix=bt709:out_range=tv \
  -c:v libx264 -threads 1 -crf 14 -g 60 -pix_fmt yuv420p -colorspace bt709 -color_primaries bt709 -color_trc bt709 \
  -movflags +faststart .work/Kinetic.mp4
cp .work/Kinetic.mp4 Keysplice/Resources/Kinetic.mp4
