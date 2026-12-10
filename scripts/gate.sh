#!/usr/bin/env bash
# The gate: run before each commit; it prints GATE PASS.
set -euo pipefail
cd "$(dirname "$0")/.."
scripts/swift-format.sh lint
# The library reads no environment and uses no Foundation: a site's own imports never collide with its names.
if grep -rnE '^import (Foundation|FoundationEssentials)|ProcessInfo|getenv' Sources/TypedHTML; then
  echo "Sources/TypedHTML imports no Foundation and reads no environment" >&2
  exit 1
fi
swift build
swift test
# Decision 31: a debug page's frame within half of musl's 128 KB thread stack, the other half for the render below
# it; the fields back in the element's struct (129,280 to 155,440 bytes) fail here.
scripts/frame-sizes.sh --check interactivePage=64000 largePage=64000 structuredPage=64000
scripts/compile-fail.sh
scripts/linux.sh
echo "GATE PASS"
