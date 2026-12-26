#!/bin/bash
# Build both compositors together and compare them on identical decoded frames.
set -euo pipefail
cd "$(dirname "$0")/.."
source script/env.sh
if (( $# == 0 )); then
    echo "Usage: $0 baseline-commit [other local movies...]" >&2
    exit 2
fi
base=$(git rev-parse --verify --end-of-options "$1^{commit}")
shift
out=$(mktemp -d "$PWD/.work/take.XXXXXX")
echo "Comparing Painter at $base with the checkout. Output in $out"
git show "$base:Keysplice/Media/Painter.swift" | \
    sed 's/^final class Painter {/final class BeforePainter {/' > "$out/BeforePainter.swift"
sed -e 's/^enum MovieExport {/enum BeforeMovieExport {/' -e 's/Painter(clip)/BeforePainter(clip)/' \
    -e '/^enum TimingSheet/,$d' Keysplice/Media/Export.swift > "$out/BeforeExport.swift"
timeout 120s xcrun swiftc -swift-version 6 -O -whole-module-optimization -j 2 -warnings-as-errors \
    -target "$(uname -m)-apple-macos14.0" Keysplice/{Core,Media}/*.swift \
    "$out"/Before*.swift QA/TakeProbe.swift -o "$out/compare"
timeout 240s /usr/bin/sandbox-exec -f QA/no-internet.sb "$out/compare" \
    Keysplice/Resources/{Delivery,Kinetic}.mp4 "$@" | tee "$out/results.log"
