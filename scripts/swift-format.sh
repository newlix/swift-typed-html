#!/usr/bin/env bash
# Generated files are left out: GenerateTests compares them byte for byte with what the generator writes.
set -euo pipefail
cd "$(dirname "$0")/.."
mode=${1:-}
files=()
while IFS= read -r f; do
  head -n 1 "$f" | grep -q 'Code generated .* DO NOT EDIT' || files+=("$f")
done < <(find Package.swift Plugins Sources Tests -name '*.swift' -not -path '*/.build/*' | sort)
case $mode in
  lint) xcrun swift-format lint --strict --parallel "${files[@]}" ;;
  format) xcrun swift-format format --in-place --parallel "${files[@]}" ;;
  *) echo "usage: scripts/swift-format.sh lint|format" >&2; exit 2 ;;
esac
