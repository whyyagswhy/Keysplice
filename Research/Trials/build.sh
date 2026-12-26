#!/bin/bash
set -euo pipefail
source script/env.sh
dir="$PWD/.work/Trials.app/Contents"
mkdir -p "$dir/MacOS" "$dir/Resources"
test -f .work/Probe.app/Contents/Info.plist || bash Research/Preflight/run.sh
sed 's/PreflightProbe/TrialDeck/; s/>Probe</>Trials</g' .work/Probe.app/Contents/Info.plist > "$dir/Info.plist"
timeout 55s xcrun swiftc -swift-version 6 -target "$(uname -m)-apple-macos14.0" -warnings-as-errors -O Research/Trials/Fixture.swift -o .work/fixture
timeout 15s .work/fixture | timeout 15s ffmpeg -nostdin -loglevel error -y -f rawvideo -s 640x288 -pixel_format rgb0 -framerate 30 -i - -threads 2 -c:v libx264 -crf 18 -pix_fmt yuv420p Research/Trials/Shapes.mp4
timeout 90s xcrun swiftc -swift-version 6 -target "$(uname -m)-apple-macos14.0" -warnings-as-errors -parse-as-library -O Research/Trials/Trials.swift -o "$dir/MacOS/Trials"
cp Research/Trials/Shapes.mp4 "$dir/Resources/"
timeout 8s codesign --sign - --force .work/Trials.app
