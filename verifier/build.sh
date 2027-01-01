#!/usr/bin/env bash
# The verifier of the High Score Run, natively and as WebAssembly, from the rules the game itself runs (core/src/solo.cpp)
set -euo pipefail
cd "$(dirname "$0")"; ROOT="$(cd .. && pwd)"
# named after the folder, as gamekit's sdk/check-game.sh expects; the bytes are the same whatever it is called
GAME_SRC="$ROOT/core/src/solo.cpp $PWD/spec_entry.cpp" GAME_INC="$ROOT/core/src" NAME=${NAME:-$(basename "$ROOT")} OUT=${OUT:-$PWD/out} "$ROOT/sdk/wasm/build.sh"
