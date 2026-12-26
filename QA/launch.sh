#!/bin/bash
set -euo pipefail
app="$1"
pass="${2:-smoke}"
[[ "$pass" =~ ^[a-zA-Z0-9][a-zA-Z0-9-]*$ ]] || { echo 'Start the test name with a letter or digit. Use only A-Z, a-z, 0-9 and hyphens.' >&2; exit 2; }
out="$PWD/.work/Checks/$pass"
if test -d "$out"; then
  mkdir -p "$PWD/.work/prior"
  mv "$out" "$PWD/.work/prior/$pass-$(date +%s)-$$"
fi
mkdir -p "$out"
result=0
isolation=()
if [[ "$pass" == round-* && -x /usr/bin/sandbox-exec ]]; then
  isolation=(/usr/bin/sandbox-exec -f "$PWD/QA/no-internet.sb")
  echo "Network access is restricted for this test process only." > "$out/isolation.txt"
fi
NSUnbufferedIO=YES timeout -k 5s 275s ${isolation[@]+"${isolation[@]}"} "$app/Contents/MacOS/Keysplice" -ApplePersistenceIgnoreState YES \
  --audit "$out" > "$out/stdout.log" 2> "$out/stderr.log" || result=$?
cat "$out/stdout.log"
cat "$out/stderr.log"
test "$result" = 0 && grep -q "^PASS" "$out/stdout.log"
