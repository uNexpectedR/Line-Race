#!/usr/bin/env bash
# The core's tests: 20 players on a bad line, cheating, the board, the sounds. SAN=address,undefined for sanitizers
set -euo pipefail
OUT=$(mktemp -d); trap 'rm -rf "$OUT"' EXIT
"$(dirname "$0")/build.sh" "$OUT"
"$OUT/race_test"
