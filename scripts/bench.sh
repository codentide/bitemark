#!/bin/bash
# Compares Bitemark and Shottr: size and cost while waiting, and the time a capture takes.
#   scripts/bench.sh [--idle] [--rounds N] [--bitemark-key KEY] [--shottr-key KEY]
set -euo pipefail

root="$(cd "$(/usr/bin/dirname "$0")/.." && pwd -P)"
out="$root/build/bench"
src="$root/scripts/bench.m"
bin="$out/bench"

/bin/mkdir -p "$out"
if [[ ! -x "$bin" || "$src" -nt "$bin" ]]; then
    /usr/bin/clang -O2 -fobjc-arc -framework Cocoa -o "$bin" "$src"
fi

exec "$bin" "$root" "$@"
