#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
scripts/swift-format.sh lint
swift build
swift test
swift run typedhtml-lint \
  --exclude "Tests/TypedHTMLTests/LargePageTests.swift=decisions 31 and 37 measure its one-expression pages" \
  Sources/TypedHTML Tests/TypedHTMLTests
# Decision 31: a debug page's frame within half of musl's 128 KB thread stack, the other half for the render loop
# and the handler below it; the fields back in the element's struct (129,280 to 155,440 bytes) fail here.
scripts/frame-sizes.sh --check interactivePage=64000 largePage=64000 structuredPage=64000
scripts/compile-fail.sh
scripts/linux.sh
echo "GATE PASS"
