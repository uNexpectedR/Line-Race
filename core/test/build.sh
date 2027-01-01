#!/bin/bash
# Builds the tests and the bridge into the folder given (default: build/); then run race_test
set -euo pipefail
cd "$(dirname "$0")/.."; OUT=${1:-build}; mkdir -p "$OUT"
# the macOS 27 SDK needs a newer linker than some machines with it have
[ -n "${SDKROOT:-}" ] || [ ! -d /Library/Developer/CommandLineTools/SDKs/MacOSX26.sdk ] || export SDKROOT=/Library/Developer/CommandLineTools/SDKs/MacOSX26.sdk
N=github:NixOS/nixpkgs/e9f00bd893984bc8ce46c895c3bf7cac95331127
J=${JSON:-$(nix build --no-link --print-out-paths "$N#nlohmann_json" 2>/dev/null)}; SD=${SODIUM_DEV:-$(nix build --no-link --print-out-paths "$N#libsodium.dev" 2>/dev/null)}; SO=${SODIUM:-$(nix build --no-link --print-out-paths "$N#libsodium.out" 2>/dev/null)}
F=(-std=c++17 -O2 -Isrc -Irt -Igk "-I$J/include" "-I$SD/include"); [ -z "${SAN:-}" ] || F+=(-g "-fsanitize=$SAN")
pids=()
for f in src/{race,standings,sound,speaker,game,base64}.cpp rt/{wire,relay,node,online,discovery,room,pointer}.cpp test/{race_test,bridge}.cpp; do
  W=(); case $f in src/*) W=(-Wall -Wextra);; esac
  c++ "${F[@]}" ${W[@]+"${W[@]}"} -c "$f" -o "$OUT/$(basename "$f" .cpp).o" & pids+=($!)
done
for p in "${pids[@]}"; do wait "$p"; done
L=("-L$SO/lib" "-Wl,-rpath,$SO/lib" -lsodium -pthread); [ "$(uname)" != Darwin ] || L+=(-framework AudioToolbox); [ -z "${SAN:-}" ] || L+=("-fsanitize=$SAN")
lib=(); for x in race standings sound speaker game base64 wire relay node online discovery room pointer; do lib+=("$OUT/$x.o"); done
c++ "$OUT/race_test.o" "${lib[@]}" "${L[@]}" -o "$OUT/race_test" & a=$!; c++ "$OUT/bridge.o" "${lib[@]}" "${L[@]}" -o "$OUT/bridge" & wait $a; wait
