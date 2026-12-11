#!/usr/bin/env bash
# Decision 40: a package using the plugin fails its build on an over-limit body, as the compiler's error, naming the
# part it finds, on a node of the site's own and on a literal the render would trap on, and reads the typedhtml-lint.txt
# beside its manifest; decision 46: on a target its manifest builds without warnings as errors. Run by the gate on
# macOS and by scripts/linux.sh in the container.
set -euo pipefail
cd "$(dirname "$0")/.."
fixture="Tests/PluginFixture"
if out=$(swift build --package-path "$fixture" --scratch-path .build/plugin-fixture 2>&1); then
  echo "plugin: the fixture built, where its Page.swift is over the limit" >&2
  exit 1
fi
want=(
  "$fixture/Sources/Site/Page.swift:5: error: page builds 120 elements in one body (limit 100): split it into parts, each its own function (see $PWD/$fixture/Sources/Kit/Card.swift:3)"
  "$fixture/Sources/Site/Badge.swift:4: error: Badge conforms to Phrasing, whose content check() cannot see: conform to FlowPart (or PhrasingPart) and give its content"
  "$fixture/Sources/Site/Badge.swift:9: error: Class \"badge wide\": a Class is one class name; write each as its own value, as in [\"card\", \"wide\"]"
  "$fixture/Package.swift:11: error: target Site must build with warnings as errors (swiftSettings: [.treatAllWarnings(as: .error)]): a Words in a String interpolation is refused only as a warning"
)
for line in "${want[@]}"; do
  grep -qxF "$PWD/$line" <<<"$out" || {
    grep -E 'error|warning' <<<"$out" | cut -c1-400 >&2
    echo "plugin: no line \"$PWD/$line\" in the fixture's build" >&2
    exit 1
  }
done
grep -q 'Measured.swift' <<<"$(grep 'error:' <<<"$out" | grep -v 'Command line')" && {
  echo "plugin: Measured.swift, excluded in typedhtml-lint.txt, was refused" >&2
  exit 1
}
echo "plugin: the fixture's build failed on Page.swift's body, Badge.swift's node and class, and Site's settings"
