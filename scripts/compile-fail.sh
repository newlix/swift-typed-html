#!/usr/bin/env bash
# Decision 15. A fixture names an unavailable init's message without the init's labels, which every new parameter
# changes. Warnings are errors, as decision 15 says why.
set -euo pipefail
cd "$(dirname "$0")/.."
swift build --product TypedHTML >/dev/null
bin=$(swift build --show-bin-path)
modules=$bin/Modules
[ -d "$modules" ] || modules=$bin
check() {
  snippet=$1
  want=$(head -n 1 "$snippet" | sed -n 's|^// error: ||p')
  if [ -z "$want" ]; then echo "$snippet: first line is not // error: <text>"; return; fi
  if got=$(xcrun swiftc -swift-version 6 -warnings-as-errors -typecheck -I "$modules" "$snippet" 2>&1); then
    echo "$snippet: compiled, want error: $want"
  elif ! grep 'error: ' <<<"$got" | grep -qF -- "$want"; then
    echo "$snippet: want error: $want; got:"
    grep 'error:' <<<"$got" | sort -u
  fi
}
export -f check
export modules
failures=$(ls Tests/CompileFail/*.swift | xargs -P "$(sysctl -n hw.ncpu)" -I {} bash -c 'check "$1"' _ {})
# Decision 45: each refusal is a row of the table of mistakes.
for snippet in Tests/CompileFail/*.swift; do
  grep -q "^| $(basename "$snippet" .swift) |" docs/compile-errors.md \
    || failures+=$'\n'"$snippet: no row in docs/compile-errors.md"
done
failures=${failures#$'\n'}
if [ -n "$failures" ]; then
  echo "$failures" >&2
  exit 1
fi
echo "compile-fail: $(ls Tests/CompileFail/*.swift | wc -l | tr -d ' ') refusals held"
