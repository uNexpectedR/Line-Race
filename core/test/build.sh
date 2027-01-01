#!/bin/bash
# Builds the tests and the bridge into the folder given (default: build/); then run race_test and solo_test
set -euo pipefail
cd "$(dirname "$0")/.."; OUT=${1:-build}; mkdir -p "$OUT"
# the macOS 27 SDK needs a newer linker than some machines with it have
[ -n "${SDKROOT:-}" ] || [ ! -d /Library/Developer/CommandLineTools/SDKs/MacOSX26.sdk ] || export SDKROOT=/Library/Developer/CommandLineTools/SDKs/MacOSX26.sdk
N=github:NixOS/nixpkgs/e9f00bd893984bc8ce46c895c3bf7cac95331127
J=${JSON:-$(nix build --no-link --print-out-paths "$N#nlohmann_json" 2>/dev/null)}; SD=${SODIUM_DEV:-$(nix build --no-link --print-out-paths "$N#libsodium.dev" 2>/dev/null)}; SO=${SODIUM:-$(nix build --no-link --print-out-paths "$N#libsodium.out" 2>/dev/null)}
CI=${CURL_DEV:-$(nix build --no-link --print-out-paths "$N#curl.dev" 2>/dev/null)}; CO=${CURL:-$(nix build --no-link --print-out-paths "$N#curl.out" 2>/dev/null)}
KIT=$(cd ../sdk/test && pwd)
F=(-std=c++17 -O2 -Isrc -Irt -Igk -Itest "-I$KIT" "-I$J/include" "-I$SD/include" "-I$CI/include"); [ -z "${SAN:-}" ] || F+=(-g "-fsanitize=$SAN")
game=(race standings sound speaker line solo solo_host); sdk=(record check pow claim beacon session host score board); net=(wire relay node online discovery room pointer)
pids=(); cc() { c++ "${F[@]}" "${@:2}" -c "$1" -o "$OUT/$(basename "$1" .cpp).o" & pids+=($!); }
for x in "${game[@]}"; do cc "src/$x.cpp" -Wall -Wextra; done
for x in "${sdk[@]}"; do cc "gk/$x.cpp"; done; for x in "${net[@]}"; do cc "rt/$x.cpp"; done
for x in race_test bridge solo_test solo_bot; do cc "test/$x.cpp"; done; cc "$KIT/testkit.cpp"
for p in "${pids[@]}"; do wait "$p"; done
L=("-L$SO/lib" "-Wl,-rpath,$SO/lib" "-L$CO/lib" "-Wl,-rpath,$CO/lib" -lsodium -lcurl -pthread); [ "$(uname)" != Darwin ] || L+=(-framework AudioToolbox); [ -z "${SAN:-}" ] || L+=("-fsanitize=$SAN")
lib=(); for x in "${game[@]}" "${sdk[@]}" "${net[@]}"; do lib+=("$OUT/$x.o"); done
pids=(); for x in "race_test" "bridge" "solo_test solo_bot testkit"; do o=(); for y in $x; do o+=("$OUT/$y.o"); done; c++ "${o[@]}" "${lib[@]}" "${L[@]}" -o "$OUT/${x%% *}" & pids+=($!); done
for p in "${pids[@]}"; do wait "$p"; done
