#!/usr/bin/env sh
# Build judge.o for every supported platform into dist/.
# Needs Zig 0.16 (https://ziglang.org/download/). Run from the repo root:
#   sh scripts/build-judge.sh
# Upload the files in dist/ to a GitHub Release.
set -eu

cd "$(dirname "$0")/.."
mkdir -p dist

for target in \
    x86_64-linux-gnu \
    aarch64-linux-gnu \
    x86_64-windows-gnu \
    x86_64-macos \
    aarch64-macos
do
    echo "building judge-$target.o"
    zig build-obj judge.zig -I. -lc \
        -O ReleaseSafe -fPIC -fno-stack-check -fstrip -fsingle-threaded \
        -target "$target" \
        -femit-bin="dist/judge-$target.o"
done

echo "done: $(ls dist)"
