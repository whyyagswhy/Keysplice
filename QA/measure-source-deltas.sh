#!/bin/bash
# Read a trusted local baseline. Both painters share exactly the same decoded clip.
set -euo pipefail
cd "$(dirname "$0")/.."
source script/env.sh
if (( $# == 0 )); then
    echo "Usage: $0 baseline-commit [movies of at least 12 frames...]" >&2
    exit 2
fi
base=$(timeout 10s git rev-parse --verify --end-of-options "$1^{commit}")
shift
if (( $# == 0 )); then set -- Keysplice/Resources/{Delivery,Kinetic}.mp4; fi
out=$(mktemp -d "$PWD/.work/deltas.XXXXXX")
echo "Comparing Painter at $base with the checkout. Log in $out"
timeout 15s git show "$base:Keysplice/Media/Painter.swift" | \
    sed 's/^final class Painter {/final class ReferencePainter {/' > "$out/ReferencePainter.swift"
timeout -k 5s 90s xcrun swiftc -swift-version 6 -warnings-as-errors -target "$(uname -m)-apple-macos14.0" \
    -j 2 -parse-as-library -O -whole-module-optimization Keysplice/Core/*.swift \
    Keysplice/Media/{Frames,Decoder,Painter}.swift "$out/ReferencePainter.swift" QA/SourceDeltaProbe.swift -o "$out/pair"
NSUnbufferedIO=YES timeout -k 5s 300s /usr/bin/sandbox-exec -f QA/no-internet.sb \
    "$out/pair" "$@" | tee "$out/results.log"
