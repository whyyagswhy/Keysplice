#!/bin/bash
# Compare one historical revision with these working sources. No build products are installed.
set -euo pipefail
cd "$(dirname "$0")/.."
source script/env.sh
if [[ $# == 0 ]]; then
  echo 'Usage: QA/measure-motion.sh <base commit> [other local movies...]' >&2
  exit 2
fi
revision=$(git rev-parse --verify --end-of-options "$1^{commit}")
shift
here=$(mktemp -d "$PWD/.work/motion.XXXXXX")
sources=(Core/Geometry.swift Core/Motion.swift Media/Decoder.swift Media/Frames.swift)
before=()
after=()
for s in "${sources[@]}"; do
  name="$here/${s##*/}"
  git show "$revision:Keysplice/$s" > "$name"
  before+=("$name")
  after+=("Keysplice/$s")
done
build() {
  local label=$1
  shift
  timeout 120s xcrun swiftc -swift-version 6 -O -whole-module-optimization -j 2 -warnings-as-errors \
    -target "$(uname -m)-apple-macos14.0" "$@" QA/MotionProbe.swift -o "$here/$label"
}
build before "${before[@]}"
build after "${after[@]}"
echo "Comparing $revision to this checkout with the same probe. Logs in $here"
for label in before after; do
  echo "$label"
  timeout 180s "$here/$label" Keysplice/Resources/{Delivery,Kinetic}.mp4 "$@" | tee "$here/$label.log"
  awk '$1 == "AREA" {print NR, $NF}' "$here/$label.log" > "$here/$label.check"
  test -s "$here/$label.check"
done
diff -u "$here/before.check" "$here/after.check"
echo "All area checksums agree."
