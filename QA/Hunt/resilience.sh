#!/bin/bash
# Run the media pipeline with independent local faults in a temporary work directory.
set -euo pipefail
cd "$(dirname "$0")/../.."
source script/env.sh
if (( $# < 1 )); then
    echo "Usage: $0 trusted-revision [fixture-directory]" >&2
    exit 2
fi
rev=$(git rev-parse --verify --end-of-options "$1^{commit}")
fixtures=${2:-$(QA/Hunt/fixtures.sh)}
test -f "$fixtures/dense.mp4"
test -f "$fixtures/noise.mp4"
here=$(mktemp -d "$PWD/.work/resilience.XXXXXX")
echo "Testing $rev in $here"
timeout 30s git archive "$rev" Keysplice/Core Keysplice/Media | tar -xf - -C "$here"
arch=${HUNT_ARCH:-$(uname -m)}
timeout 120s xcrun swiftc -O -whole-module-optimization -swift-version 6 -j 2 \
    -target "$arch-apple-macos14.0" -warnings-as-errors -parse-as-library \
    "$here"/Keysplice/{Core,Media}/*.swift QA/Hunt/Resilience.swift -o "$here/check"
for task in gates pipeline loss slow; do
    NSUnbufferedIO=YES timeout -k 5s 120s /usr/bin/sandbox-exec -f QA/no-internet.sb \
        "$here/check" "$task" "$here" "$fixtures" | tee "$here/$task.log"
    grep -qx "done $task" "$here/$task.log"
done
