#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
scripts/swift-format.sh lint
swift build
swift test
swift run typedhtml-lint Sources/TypedHTML Tests/TypedHTMLTests
# Decision 31: LargePageTests' largest parts' debug frames, about twice what they take; an element's fields back in
# its struct, some 260 bytes a node, fail here.
scripts/frame-sizes.sh --check productCard=6500 largePart=4200 totalsTable=2200
scripts/compile-fail.sh
scripts/plugin.sh
scripts/linux.sh
echo "GATE PASS"
