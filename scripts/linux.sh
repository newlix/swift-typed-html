#!/usr/bin/env bash
# Linux (decision 34): cross-compiles the library for x86_64 and aarch64 with the swift.org toolchain and the Static
# Linux SDK a site deploys with, then runs the whole test suite on Linux in the official image of the same Swift, in
# Docker. The Static Linux SDK has no Swift Testing, so the tests run under the image's glibc; decision 31's 128 KB of
# musl is what StackTests' threads are given.
set -euo pipefail
cd "$(dirname "$0")/.."
swift_version=6.4.2
toolchain=~/Library/Developer/Toolchains/swift-$swift_version-RELEASE.xctoolchain
sdk=swift-$swift_version-RELEASE_static-linux-0.1.0
image=swift:$swift_version
swift=$toolchain/usr/bin/swift
[ -x "$swift" ] || {
  echo "linux: missing the swift.org toolchain $swift_version at $toolchain: install it from https://www.swift.org/install/macos/" >&2
  exit 1
}
grep -qx "$sdk" <<<"$("$swift" sdk list)" || {
  echo "linux: missing the Static Linux SDK $sdk: install it with $swift sdk install, as https://www.swift.org/documentation/articles/static-linux-getting-started.html says" >&2
  exit 1
}
for arch in x86_64 aarch64; do
  # Apart from .build, which holds the Xcode toolchain's macOS build.
  "$swift" build --swift-sdk $arch-swift-linux-musl --scratch-path .build/static-linux --product TypedHTML --quiet
  echo "linux: TypedHTML builds for $arch-swift-linux-musl"
done
# The checkout is mounted read-only and copied, but its .build, into the container, which builds there and is removed.
# The container's .build is a named volume, kept between runs so the Linux build is incremental (a fresh one took 9 s
# of the step's 11); `docker volume rm swift-typed-html-linux-build` starts it over.
out=$(docker run --rm -v "$PWD":/src:ro -v swift-typed-html-linux-build:/build/.build "$image" bash -c '
  set -euo pipefail
  tar -C /src --exclude=./.build -cf - . | tar -C /build -xf -
  cd /build
  swift test 2>&1
  swift run typedhtml-lint Sources/TypedHTML 2>&1' 2>&1) || {
  grep -vE '^(◇|↳|✔)' <<<"$out" >&2
  echo "linux: swift test or typedhtml-lint failed in $image" >&2
  exit 1
}
tests=$(grep -E '^✔ Test run with [0-9]+ tests' <<<"$out" | awk '{s += $5} END {print s}')
echo "linux: $tests tests passed in $image ($(docker image inspect "$image" --format '{{.Architecture}}'))"
# Decision 40's tool, built and run there as a consuming package's gate runs it.
grep '^typedhtml-lint: ' <<<"$out" | sed 's/^/linux: /'
