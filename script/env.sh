#!/bin/bash
# Source this file from the repo root to keep build files in .work.
set -eu
export DEVELOPER_DIR="${DEVELOPER_DIR:-/Applications/Xcode.app/Contents/Developer}"
export TMPDIR="$PWD/.work/tmp/"
export CLANG_MODULE_CACHE_PATH="$PWD/.work/modules"
export SWIFT_MODULECACHE_PATH="$CLANG_MODULE_CACHE_PATH"
mkdir -p "$TMPDIR" "$CLANG_MODULE_CACHE_PATH"
