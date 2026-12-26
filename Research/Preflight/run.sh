#!/bin/bash
set -eu
source script/env.sh
destination="$PWD/.work/Probe.app/Contents"
mkdir -p "$destination/MacOS"
cat > "$destination/Info.plist" <<'PLIST'
<?xml version="1.0" encoding="UTF-8"?>
<plist version="1.0"><dict>
<key>CFBundleExecutable</key><string>Probe</string>
<key>CFBundleIdentifier</key><string>local.invention.PreflightProbe</string>
<key>CFBundleName</key><string>Probe</string>
<key>CFBundlePackageType</key><string>APPL</string>
<key>NSPrincipalClass</key><string>NSApplication</string>
</dict></plist>
PLIST
timeout 90s xcrun swiftc -swift-version 6 -module-cache-path "$CLANG_MODULE_CACHE_PATH" Research/Preflight/Probe.swift -o "$destination/MacOS/Probe"
timeout 5s codesign -s - -f "$PWD/.work/Probe.app"
