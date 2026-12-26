#!/bin/bash
# Build contact sheets and an exact readout from one passing, instrumented run.
# Only reference the files produced by QA/launch.sh. Never capture the desktop.
set -euo pipefail
cd "$(dirname "$0")/.."
source script/env.sh
label="${1:?Use a round-N folder name from .work/Checks}"
[[ "$label" =~ ^round-[a-zA-Z0-9-]+$ ]] || exit 2
dir="$PWD/.work/Checks/$label"
log="$dir/stdout.log"
out="$dir/Review"
grep -qx PASS "$log"
mkdir -p "$out"
if [[ ! -x .work/contact || QA/ContactSheet.swift -nt .work/contact ]]; then
  timeout 45s xcrun swiftc -target "$(uname -m)-apple-macos14.0" -swift-version 6 -warnings-as-errors \
    -parse-as-library QA/ContactSheet.swift -o .work/contact
fi
{
  printf 'Keysplice  %s\n' "$label"
  printf 'Checks  %d\n' "$(grep -c '^OK ' "$log")"
  printf 'Window captures  %d\n' "$(find "$dir" -maxdepth 1 -name '*.png' | wc -l)"
  printf 'Movie samples  %d\n' "$(find "$dir/Frames" -name '*.png' | wc -l)"
  printf 'Key samples  %d\n' "$(find "$dir/Travel" -name '*.png' | wc -l)"
  grep -E '^(PLAY |PACING |GAPS |MEMORY |GROWTH |IDLE |PASS$)' "$log"
  printf '\n'
  grep -E '^(OK |• |shortcut )' "$log" | grep -v '^• run '
} > "$out/Checks.txt"
make_sheet() {
  name="$1"
  shift
  timeout 65s "$PWD/.work/contact" "$1" "$2" "$out/$name.jpg" "${@:3}"
}
make_sheet Console   3 412 "$dir"/0*.png "$dir"/1[01]*.png
make_sheet Editing   3 412 "$dir"/1[2-9]*.png "$dir"/20*.png
make_sheet Documents 3 412 "$dir"/2[1-9]*.png "$dir"/3[0-2]*.png
make_sheet Inputs    3 400 "$dir"/3[3-9]*.png "$dir"/4[0-8]*.png
make_sheet Pressure  3 400 "$dir"/49*.png "$dir"/5*.png
make_sheet Windows   3 440 "$dir"/6*.png
make_sheet Motion    4 320 "$dir"/Frames/*.png
make_sheet Travel    5 194 "$dir"/Travel/*.png
head -22 "$out/Checks.txt"
printf 'Review  %s\n' "$out"

