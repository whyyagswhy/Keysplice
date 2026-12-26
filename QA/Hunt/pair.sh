#!/bin/bash
# Build two trusted commits in temporary folders and run the same tests on each.
set -euo pipefail
cd "$(dirname "$0")/../.."
source script/env.sh
if (( $# < 3 )); then
    echo "Usage: $0 base-revision test-revision edit|paint|source|take|score|load|idle|swaps|lifetime|snapshots [local movies...]" >&2
    exit 2
fi
base=$(git rev-parse --verify --end-of-options "$1^{commit}")
test_rev=$(git rev-parse --verify --end-of-options "$2^{commit}")
task=$3
shift 3
case "$task" in
    edit|paint|source|take|score|load|idle|swaps|lifetime|snapshots) ;;
    *) echo "Unknown test $task. Run the script without arguments to see the test names." >&2; exit 2 ;;
esac
if (( $# == 0 )); then set -- Keysplice/Resources/{Delivery,Kinetic}.mp4; fi
movies=""
for path in "$@"; do
    if [[ ! -f "$path" || "$path" == *"|"* ]]; then
        echo "Pass a local movie file. Its path can't contain a vertical bar (|)." >&2
        exit 2
    fi
    movies="${movies:+$movies|}$path"
done
here=$(mktemp -d "$PWD/.work/window.XXXXXX")
echo "Output in $here"
echo "A $base" | tee "$here/inputs.txt"
echo "B $test_rev" | tee -a "$here/inputs.txt"
echo "$task $movies" >> "$here/inputs.txt"

arch=${HUNT_ARCH:-$(uname -m)}
flags=(-swift-version 6 -warnings-as-errors -target "$arch-apple-macos14.0" -parse-as-library -j 2 -O -whole-module-optimization)
build_snapshot() {
    local dir="$here/$1"
    local app="$dir/Keysplice.app"
    mkdir -p "$app/Contents/MacOS"
    timeout 30s git archive "$2" Keysplice | tar -xf - -C "$dir"
    if [[ "$task" == score ]]; then
        python3 -B - "$dir/Keysplice/UI/Score.swift" <<'PY'
import sys
from pathlib import Path

file = Path(sys.argv[1])
source = file.read_text()
start = "private var segments: [(Int, Int, Int)] {"
if source.count(start) != 1:
    raise SystemExit("Can't find a single Score.segments getter to time.")
file.write_text(source.replace(start, start + """
        let began = thread()
        defer { BarCounter.record(since: began) }"""))
PY
    fi
    cp -R "$dir/Keysplice/Resources" "$app/Contents/"
    cat > "$app/Contents/Info.plist" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<plist version="1.0">
<dict>
    <key>CFBundleExecutable</key><string>Keysplice</string>
    <key>CFBundleIdentifier</key><string>studio.keysplice.hunt.$1</string>
    <key>CFBundleName</key><string>Keysplice</string>
    <key>CFBundlePackageType</key><string>APPL</string>
    <key>NSPrincipalClass</key><string>NSApplication</string>
    <key>LSMinimumSystemVersion</key><string>14.0</string>
</dict>
</plist>
PLIST
    timeout -k 5s 150s xcrun swiftc "${flags[@]}" -D KEYSPLICE_AUDIT \
        "$dir"/Keysplice/{Core,App,Media,UI}/*.swift QA/Hunt/{Machine,Checkpoints}.swift -o "$app/Contents/MacOS/Keysplice"
    timeout 20s codesign -fs - "$app"
    timeout 20s codesign --verify --deep --strict "$app"
}
build_snapshot A "$base"
build_snapshot B "$test_rev"
if [[ "$task" == edit ]] && grep -q 'struct MotionGrid:' "$here/B/Keysplice/Core/Motion.swift"; then
    timeout 90s xcrun swiftc "${flags[@]}" "$here/B/Keysplice"/Core/*.swift \
        "$here/B/Keysplice/Media/Frames.swift" QA/Hunt/CheckRegions.swift -o "$here/check"
    timeout 60s "$here/check" | tee "$here/regions.log"
fi
runner=(/usr/bin/env)
if [[ "${BACKGROUND:-0}" == 1 ]]; then runner=(/usr/sbin/taskpolicy -b /usr/bin/nice -n 12); fi
limit=180s
if [[ "$task" == lifetime && "${KS_LONG_LIFETIME:-0}" == 1 ]]; then limit=480s; fi
for item in A1 B1 B2 A2; do
    program="$here/${item:0:1}/Keysplice.app/Contents/MacOS/Keysplice"
    mkdir "$here/$item"
    echo "Running $item"
    KS_LABEL="$item" KS_TASK="$task" KS_PATHS="$movies" NSUnbufferedIO=YES \
        timeout -k 5s "$limit" "${runner[@]}" /usr/bin/sandbox-exec -f QA/no-internet.sb "$program" \
        -ApplePersistenceIgnoreState YES --audit "$here/$item" > "$here/$item.log" 2> "$here/$item.err"
    grep -qx PASS "$here/$item.log"
done
python3 -B QA/Hunt/summarize.py "$here"
