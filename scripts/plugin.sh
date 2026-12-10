#!/usr/bin/env bash
# Decision 40: a package using the plugin fails its build on an over-limit body, as the compiler's error, and reads
# its typedhtml-lint.txt. Run by the gate on macOS and by scripts/linux.sh in the container.
set -euo pipefail
cd "$(dirname "$0")/.."
want="Tests/PluginFixture/Sources/Site/Page.swift:5: error: page builds 120 elements in one body (limit 100): split it into parts, each its own function (see $PWD/Tests/PluginFixture/Sources/Kit/Card.swift)"
if out=$(swift build --package-path Tests/PluginFixture --scratch-path .build/plugin-fixture 2>&1); then
  echo "plugin: the fixture built, where its Page.swift is over the limit" >&2
  exit 1
fi
grep -qxF "$PWD/$want" <<<"$out" || {
  grep -E 'error|warning' <<<"$out" | cut -c1-400 >&2
  echo "plugin: no line \"$PWD/$want\" in the fixture's build" >&2
  exit 1
}
grep -q 'Measured.swift' <<<"$(grep 'error:' <<<"$out" | grep -v 'Command line')" && {
  echo "plugin: Measured.swift, excluded in typedhtml-lint.txt, was refused" >&2
  exit 1
}
echo "plugin: the fixture's build failed on Page.swift's body"
