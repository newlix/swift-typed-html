#!/usr/bin/env bash
# Builds the debug tests and prints the largest stack frames of TypedHTMLTests, in bytes: the sum of a function's
# `sub sp, sp, #…` in `objdump -d` (arm64), the method decision 31 measured by. With `--check <page>=<bytes>...` it
# prints those page functions of LargePageTests.swift instead and fails when one's frame exceeds its budget.
set -euo pipefail
cd "$(dirname "$0")/.."
check=
if [ "${1:-}" = --check ]; then
  shift
  check=1
  [ $# -gt 0 ] || { echo "usage: scripts/frame-sizes.sh [--check <page>=<bytes>...]" >&2; exit 2; }
fi
swift build --build-tests >/dev/null
binary=$(swift build --show-bin-path)/TypedHTMLTests.xctest/Contents/MacOS/TypedHTMLTests
frames=$(xcrun objdump -d --no-show-raw-insn "$binary" | awk '
  function hex(text,   n, i) {
    n = 0; text = tolower(substr(text, 3))
    for (i = 1; i <= length(text); i++) n = n * 16 + index("0123456789abcdef", substr(text, i, 1)) - 1
    return n
  }
  /^[0-9a-f]+ <.*>:$/ { name = $2; sub(/^</, "", name); sub(/>:$/, "", name); next }
  /\tsub\tsp, sp, #/ {
    value = $0
    if (value ~ /; =0x/) { sub(/.*; =/, "", value) } else { sub(/.*sp, sp, #/, "", value) }
    sub(/[^0-9a-fx].*/, "", value)
    frame[name] += hex(value)
  }
  END { for (name in frame) print frame[name], name }' | sort -rn)
if [ -z "$check" ]; then
  head -n 15 <<<"$frames" | xcrun swift-demangle --simplified
  exit 0
fi
failed=0
for budget in "$@"; do
  page=${budget%%=*}
  bytes=${budget#*=}
  frame=$(awk -v symbol="_\$s14TypedHTMLTests${#page}${page}0A4HTML4MainVyF" '$2 == symbol { print $1 }' <<<"$frames")
  if [ -z "$frame" ]; then
    echo "frame-sizes: no function $page() in TypedHTMLTests" >&2
    failed=1
  elif [ "$frame" -gt "$bytes" ]; then
    echo "frame-sizes: $page() takes $frame bytes of stack, over its budget of $bytes: an element holds one reference, and a part's content is its own function (decision 31)" >&2
    failed=1
  else
    echo "$page(): $frame bytes of stack, budget $bytes"
  fi
done
exit "$failed"
