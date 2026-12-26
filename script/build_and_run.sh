#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
source script/env.sh
mode="${1:-run}"
config=Release
destination="platform=macOS,arch=$(uname -m)"
options=()
case "$mode" in
  --test-ui|--build-audit) options+=("SWIFT_ACTIVE_COMPILATION_CONDITIONS=KEYSPLICE_AUDIT" "PRODUCT_BUNDLE_IDENTIFIER=studio.keysplice.audit"); output=Audit ;;
  --build|--verify|run) output=Build ;;
  --universal)
    output=Universal
    destination="generic/platform=macOS"
    options+=("ONLY_ACTIVE_ARCH=NO" "ARCHS=arm64 x86_64"
      "DEPLOYMENT_POSTPROCESSING=YES" "STRIP_INSTALLED_PRODUCT=YES" "STRIP_STYLE=all")
    ;;
  --debug) output=Debug;config=Debug ;;
  *) echo "Usage: $0 [--build|--universal|--verify|--test-ui|--build-audit|--debug]" >&2; exit 2 ;;
esac
derived="$PWD/.work/$output"
app="$derived/Build/Products/$config/Keysplice.app"
# On systems without coreutils, the developer's normal build can use xcodebuild directly.
limit() {
  if command -v timeout >/dev/null; then timeout 300s "$@"; else "$@"; fi
}
limit xcodebuild -project Keysplice.xcodeproj -scheme Keysplice -configuration "$config" \
  -destination "$destination" -derivedDataPath "$derived" -jobs 2 \
  -disableAutomaticPackageResolution -skipPackageUpdates \
  COMPILER_INDEX_STORE_ENABLE=NO ${options[@]+"${options[@]}"} build
if [[ "$mode" == --build || "$mode" == --build-audit || "$mode" == --universal ]]; then
  echo "$app"
elif [[ "$mode" == --debug ]]; then
  exec xcrun lldb -- "$app/Contents/MacOS/Keysplice"
elif [[ "$mode" == --test-ui ]]; then
  shift
  exec bash QA/launch.sh "$app" "$@"
else
  limit /usr/bin/open -n "$app"
  if [[ "$mode" == --verify ]]; then
    for i in {1..50}; do
      if ps -A -o comm= | grep -Fxq "$app/Contents/MacOS/Keysplice"; then exit 0; fi
      sleep .1
    done
    exit 1
  fi
fi
