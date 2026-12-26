#!/bin/bash
# Run ./script/build_and_run.sh --universal first. This script builds the disk image and checks the copy inside.
set -euo pipefail
cd "$(dirname "$0")/.."
source script/env.sh
python="${PYTHON:-python3}"
command -v timeout >/dev/null || { echo "The release checks need the timeout command from GNU coreutils." >&2; exit 1; }
"$python" -B -c "import ds_store, mac_alias"

app="$PWD/.work/Universal/Build/Products/Release/Keysplice.app"
bin="$app/Contents/MacOS/Keysplice"
plist="$app/Contents/Info.plist"
version=$(/usr/bin/plutil -extract CFBundleShortVersionString raw -o - "$plist")
[[ "$version" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]]
[[ "$(/usr/bin/plutil -extract CFBundleIdentifier raw -o - "$plist")" = studio.keysplice.mac ]]
for cpu in arm64 x86_64; do /usr/bin/lipo -verify_arch "$cpu" "$bin"; done
/usr/bin/codesign --verify --strict --deep "$app"
timeout 20s "$python" -B Design/Distribution/check_paths.py "$app"

stage=$(mktemp -d "$PWD/.work/Disk.XXXXXX")
volume="$stage/Keysplice"
mounted=no
modern=no
if timeout 8s diskutil image create blank --help >/dev/null 2>&1; then modern=yes; fi
detach() {
  if [[ $mounted == yes ]]; then
    local point
    point=$(timeout 8s diskutil info -plist "$volume" | plutil -extract MountPoint raw -o - -)
    [[ "$point" == "$volume" ]] || { echo "Could not confirm the mount point. The script skipped ejecting the volume." >&2; return 1; }
    timeout 25s diskutil eject "$volume" || return 1
    mounted=no
  fi
}
trap detach EXIT
mount_disk() {
  mkdir -p "$volume"
  if [[ $modern == yes ]]; then
    local flags=(--nobrowse --mountPoint "$volume")
    if [[ "$2" == -readonly ]]; then flags+=(--readOnly); fi
    timeout 45s diskutil image attach "${flags[@]}" "$1"
  else
    timeout 45s hdiutil attach "$1" -nobrowse -noautoopen -owners off -mountpoint "$volume" "$2"
  fi
  mounted=yes
}

timeout 60s xcrun swift -warnings-as-errors Design/Distribution/Draw.swift "$stage"
timeout 20s tiffutil -cathidpicheck "$stage/Install.png" "$stage/Install@2x.png" -out "$stage/Install.tiff"
if [[ $modern == yes ]]; then
  timeout 50s diskutil image create blank --size 64m --fs APFS --volumeName Keysplice "$stage/Stage.dmg"
else
  timeout 50s hdiutil create -size 64m -fs HFS+ -volname Keysplice "$stage/Stage.dmg"
fi
mount_disk "$stage/Stage.dmg" -readwrite
touch "$volume/.metadata_never_index"
mkdir "$volume/.background"
cp "$stage/Install.tiff" "$volume/.background/Install.tiff"
cp Keysplice/Resources/Keysplice.icns "$volume/.VolumeIcon.icns"
timeout 15s xcrun SetFile -a C "$volume"
timeout 25s ditto --noextattr --noqtn --noacl "$app" "$volume/Keysplice.app"
ln -s /Applications "$volume/Applications"
timeout 20s "$python" -B Design/Distribution/layout.py "$volume"
detach
timeout 30s "$python" -B Design/Distribution/check_paths.py "$stage/Stage.dmg"

name="Keysplice-$version-universal.dmg"
image="$stage/$name"
if [[ $modern == yes ]]; then
  timeout 65s diskutil image create from --format UDZO "$stage/Stage.dmg" "$image"
else
  timeout 65s hdiutil convert "$stage/Stage.dmg" -format UDZO -imagekey zlib-level=9 -o "$image"
fi
timeout 40s hdiutil verify -quiet "$image"
mount_disk "$image" -readonly
timeout 20s "$python" -B Design/Distribution/layout.py --check "$volume"
timeout 25s diff -rq "$app" "$volume/Keysplice.app"
timeout 20s codesign --verify --deep --strict "$volume/Keysplice.app"
timeout 20s ditto --noextattr --noqtn --noacl "$volume/Keysplice.app" "$stage/Extracted/Keysplice.app"
detach
timeout 25s diff -rq "$app" "$stage/Extracted/Keysplice.app"
timeout 15s codesign --verify --deep --strict "$stage/Extracted/Keysplice.app"
(cd "$stage" && shasum -a 256 "$name" > "$name.sha256" && shasum -a 256 -c "$name.sha256")
echo "$image"
