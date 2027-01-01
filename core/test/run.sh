#!/usr/bin/env bash
# The core's tests: 20 players on a bad line, cheating, the boards, the sounds, and the High Score Run with honest and
# faked scores. usage: run.sh [runs to play]; SAN=address,undefined for sanitizers
set -euo pipefail
OUT=$(mktemp -d); trap 'rm -rf "$OUT"' EXIT
"$(dirname "$0")/build.sh" "$OUT"
"$OUT/solo_test" "${1:-6}" > "$OUT/solo.txt" 2>&1 & a=$!      # both at once: each waits a lot
b=0; "$OUT/race_test" || b=$?
c=0; wait $a || c=$?; cat "$OUT/solo.txt"; exit $((b || c))
