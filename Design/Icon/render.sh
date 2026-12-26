#!/bin/bash
# Run from the project root. The tools that ship with macOS can rebuild the icon.
set -euo pipefail
source script/env.sh
timeout 45s xcrun swiftc -target "$(uname -m)-apple-macos14.0" -warnings-as-errors -O -swift-version 6 \
  -parse-as-library Design/Icon/Draw.swift -o .work/draw
timeout 20s .work/draw
iconset=".work/Keysplice.iconset"
mkdir -p "$iconset"
for side in 16 32 128 256 512; do
  timeout 8s sips -s format png -z "$side" "$side" .work/icon1.png --out "$iconset/icon_${side}x${side}.png" >/dev/null
  retina=$((side * 2))
  timeout 8s sips -s format png -z "$retina" "$retina" .work/icon1.png --out "$iconset/icon_${side}x${side}@2x.png" >/dev/null
done
cp "$iconset/icon_512x512@2x.png" Design/Icon/Keysplice.png
timeout 15s iconutil -c icns "$iconset" -o Keysplice/Resources/Keysplice.icns
