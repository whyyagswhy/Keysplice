#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
source script/env.sh
limit=()
if command -v timeout >/dev/null; then limit=(timeout 270s); fi
"${limit[@]+"${limit[@]}"}" xcodebuild -project Keysplice.xcodeproj -scheme Keysplice -configuration Debug \
  -destination "platform=macOS,arch=$(uname -m)" -derivedDataPath "$PWD/.work/Tests" -jobs 2 \
  -disableAutomaticPackageResolution -skipPackageUpdates -parallel-testing-enabled NO \
  COMPILER_INDEX_STORE_ENABLE=NO build-for-testing
# A scoped child process reads the same test product without a separate IDE launch session.
"${limit[@]+"${limit[@]}"}" xcrun xctest "$@" "$PWD/.work/Tests/Build/Products/Debug/KeyspliceTests.xctest"
