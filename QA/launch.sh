#!/bin/bash
set -euo pipefail
app="$1"
pass="${2:-smoke}"
out="$PWD/.work/Checks/$pass"
if test -d "$out"; then
  mkdir -p "$PWD/.work/prior"
  mv "$out" "$PWD/.work/prior/$pass-$(date +%s)-$$"
fi
mkdir -p "$out"
timeout 175s /usr/bin/open -g -n -W "$app" --stdout "$out/stdout.log" --stderr "$out/stderr.log" --args -ApplePersistenceIgnoreState YES --audit "$out"
cat "$out/stdout.log"
cat "$out/stderr.log"
grep -q "^PASS" "$out/stdout.log"
