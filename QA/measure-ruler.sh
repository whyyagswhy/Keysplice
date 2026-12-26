#!/bin/bash
# Run from the repository root. Pass a revision to test it with this same probe.
set -euo pipefail
source script/env.sh
dir="$(mktemp -d "$TMPDIR/ruler.XXXXXX")"
trap 'rm -rf "$dir"' EXIT
if [[ $# == 0 ]]; then
    mkdir "$dir/Keysplice"
    cp -R Keysplice/{App,Core,Media,UI} "$dir/Keysplice"
else
    git archive "$1" Keysplice/{App,Core,Media,UI} | tar -x -C "$dir"
fi
src="$dir/Keysplice"
# Give the probe file-private access to the exact production getter, without launching the GUI.
sed -i '' 's/^@main @MainActor/@MainActor/' "$src/App/KeyspliceApp.swift"
cat QA/RulerProbe.swift >> "$src/UI/Score.swift"
timeout 90s xcrun swiftc -swift-version 6 -warnings-as-errors -target "$(uname -m)-apple-macos14.0" \
    -j 2 -parse-as-library -O -whole-module-optimization "$src"/{Core,Media,App,UI}/*.swift -o "$dir/probe"
timeout 45s "$dir/probe"
