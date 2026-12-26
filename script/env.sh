#!/bin/bash
# Source from the repository root. Keep compilation products in the project.
set -eu
export DEVELOPER_DIR="${DEVELOPER_DIR:-/Applications/Xcode.app/Contents/Developer}"
export TMPDIR="$PWD/.work/tmp/"
export CLANG_MODULE_CACHE_PATH="$PWD/.work/modules"
export SWIFT_MODULECACHE_PATH="$CLANG_MODULE_CACHE_PATH"
mkdir -p "$TMPDIR" "$CLANG_MODULE_CACHE_PATH"
