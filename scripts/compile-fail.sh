#!/usr/bin/env bash
# Each Tests/CompileFail/*.swift must fail to typecheck against the built TypedHTML module with an error holding the
# text its first line names (`// error: <text>`): what TypedHTML refuses at compile time is its product, so a refusal
# that goes away is a failure. An unavailable init's message is named without the init's labels, which every new
# parameter changes.
set -euo pipefail
cd "$(dirname "$0")/.."
swift build --product TypedHTML >/dev/null
bin=$(swift build --show-bin-path)
modules=$bin/Modules
[ -d "$modules" ] || modules=$bin
failed=0
for snippet in Tests/CompileFail/*.swift; do
  want=$(head -n 1 "$snippet" | sed -n 's|^// error: ||p')
  if [ -z "$want" ]; then echo "$snippet: first line is not // error: <text>" >&2; failed=1; continue; fi
  if got=$(xcrun swiftc -swift-version 6 -typecheck -I "$modules" "$snippet" 2>&1); then
    echo "$snippet: compiled, want error: $want" >&2; failed=1
  elif ! grep 'error: ' <<<"$got" | grep -qF -- "$want"; then
    echo "$snippet: want error: $want; got:" >&2; grep 'error:' <<<"$got" | sort -u >&2; failed=1
  fi
done
[ "$failed" = 0 ] && echo "compile-fail: $(ls Tests/CompileFail/*.swift | wc -l | tr -d ' ') refusals held"
exit "$failed"
