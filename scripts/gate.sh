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
scripts/compile-fail.sh
echo "GATE PASS"
