#!/bin/bash
# Build a trusted checkout with Swift 6 from the selected Apple toolchain.
set -euo pipefail
cd "$(dirname "$0")/.."
mkdir -p .work
build=$(mktemp -d "$PWD/.work/Local.XXXXXX")
app="$build/Keysplice.app"
contents="$app/Contents"
mkdir -p "$contents"/{MacOS,Resources} "$build"/{tmp,modules}
export TMPDIR="$build/tmp/"
export CLANG_MODULE_CACHE_PATH="$build/modules"

# Read the same version, deployment target and bundle ID as Xcode.
setting() {
    awk -v name="$1:" '$1 == name { gsub(/"/,"",$2); print $2; exit }' project.yml
}
version=$(setting MARKETING_VERSION)
minimum=$(setting MACOSX_DEPLOYMENT_TARGET)
number=$(setting CURRENT_PROJECT_VERSION)
identifier=$(setting PRODUCT_BUNDLE_IDENTIFIER)
if [[ ! "$version" || ! "$minimum" || ! "$number" || ! "$identifier" ]]; then
    echo "Check project.yml for the app version, build number, minimum macOS version and bundle ID." >&2
    exit 1
fi

sdk=$(/usr/bin/xcrun --sdk macosx --show-sdk-path)
echo "Compiling Keysplice $version for $(uname -m)…" >&2
/usr/bin/xcrun --sdk macosx swiftc -swift-version 6 -parse-as-library -O \
    -whole-module-optimization -j 2 -sdk "$sdk" -module-name Keysplice \
    -module-cache-path "$CLANG_MODULE_CACHE_PATH" \
    -target "$(uname -m)-apple-macos$minimum" \
    Keysplice/{App,Core,Media,UI}/*.swift -o "$contents/MacOS/Keysplice"

cp Keysplice/Resources/{Keysplice.icns,Delivery.mp4,Kinetic.mp4} "$contents/Resources/"
info="$contents/Info.plist"
cp Keysplice/Info.plist "$info"
add() { /usr/bin/plutil -insert "$1" -string "$2" "$info"; }
add CFBundleDevelopmentRegion en
add CFBundleDisplayName Keysplice
add CFBundleExecutable Keysplice
add CFBundleIdentifier "$identifier"
add CFBundleInfoDictionaryVersion 6.0
add CFBundleName Keysplice
add CFBundlePackageType APPL
add CFBundleShortVersionString "$version"
add CFBundleVersion "$number"
add LSApplicationCategoryType public.app-category.video
add LSMinimumSystemVersion "$minimum"
add NSHumanReadableCopyright "Keysplice • 2026"
/usr/bin/plutil -insert CFBundleSupportedPlatforms -json '["MacOSX"]' "$info"
/usr/bin/codesign --force --sign - --timestamp=none --options runtime "$app"
/usr/bin/codesign --verify --strict --deep "$app"
printf '%s\n' "$app"
