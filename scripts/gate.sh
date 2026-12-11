#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
# Each step's time, so a commit's Gate: trailer quotes it without a second, timed run.
start=$SECONDS
step() {
  local began=$SECONDS
  "$@"
  echo "gate: $* took $((SECONDS - began)) s"
}
step scripts/swift-format.sh lint
step swift build
step swift test
step swift run typedhtml-lint Sources/TypedHTML Tests/TypedHTMLTests
# Decision 31: LargePageTests' largest parts' debug frames, about twice what they take; an element's fields back in
# its struct, some 260 bytes a node, fail here.
step scripts/frame-sizes.sh --check productCard=6500 largePart=4200 totalsTable=2200
step scripts/compile-fail.sh
step scripts/plugin.sh
step scripts/linux.sh
echo "GATE PASS in $((SECONDS - start)) s"
