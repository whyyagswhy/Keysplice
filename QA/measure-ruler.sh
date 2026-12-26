#!/bin/bash
# Pass a trusted local revision to test it with this same probe.
set -euo pipefail
cd "$(dirname "$0")/.."
source script/env.sh
dir="$(mktemp -d "$TMPDIR/ruler.XXXXXX")"
trap 'rm -rf "$dir"' EXIT
if [[ $# == 0 ]]; then
    mkdir "$dir/Keysplice"
    cp -R Keysplice/{App,Core,Media,UI} "$dir/Keysplice"
else
    revision=$(git rev-parse --verify --end-of-options "$1^{commit}")
    timeout 30s git archive "$revision" Keysplice/{App,Core,Media,UI} | tar -x -C "$dir"
fi
src="$dir/Keysplice"
# Give the probe file-private access to the exact production getter, without launching the GUI.
sed -i '' 's/^@main @MainActor/@MainActor/' "$src/App/KeyspliceApp.swift"
cat QA/RulerProbe.swift >> "$src/UI/Score.swift"
timeout -k 5s 90s xcrun swiftc -swift-version 6 -warnings-as-errors -target "$(uname -m)-apple-macos14.0" \
    -j 2 -parse-as-library -O -whole-module-optimization "$src"/{Core,Media,App,UI}/*.swift -o "$dir/probe"
runner=(/usr/bin/env)
if [[ "${CONSTRAINED:-0}" == 1 ]]; then
    runner=(/usr/sbin/taskpolicy -b /usr/bin/nice -n 12 /usr/bin/sandbox-exec -f QA/no-internet.sb)
fi
timeout -k 5s 45s "${runner[@]}" "$dir/probe"
