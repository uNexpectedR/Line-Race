#!/usr/bin/env bash
# Everything the High Score Run's checker has to hold: the rules' tests, the checker built natively and as WebAssembly,
# the same answer from both, and that the .wasm in this folder is the one these sources make on Linux. A build on macOS
# differs in a few bytes (the C++ library there has the folder it was built in inside), so there only the answers are compared.
# usage: check.sh [runs to play]; --write puts the new .wasm here; KEEP=DIR keeps a copy. Needs nix, and node for the comparison.
set -euo pipefail
HERE="$(cd "$(dirname "$0")" && pwd)"; ROOT="$(dirname "$HERE")"; write=; [ "${1:-}" != --write ] || { write=1; shift; }
T=$(mktemp -d); trap 'rm -rf "$T"' EXIT
command -v sha256sum > /dev/null || { mkdir "$T/bin"; printf '#!/bin/sh\nexec shasum -a 256 "$@"\n' > "$T/bin/sha256sum"; chmod +x "$T/bin/sha256sum"; PATH="$T/bin:$PATH"; }
[ ! -d /Library/Developer/CommandLineTools/SDKs/MacOSX26.sdk ] || export SDKROOT=${SDKROOT:-/Library/Developer/CommandLineTools/SDKs/MacOSX26.sdk}
NODE=${NODE:-$(command -v node || echo "$(nix build --no-link --print-out-paths nixpkgs#nodejs)/bin/node")}
mkdir "$T/line-race"; cp -R "$ROOT/core" "$ROOT/sdk" "$ROOT/verifier" "$T/line-race/"; cd "$T/line-race"      # the build can't take spaces in a path
core/test/build.sh "$T/b" & a=$!
OUT="$T/out" verifier/build.sh > "$T/log" 2>&1 || { cat "$T/log"; exit 1; }
wait $a; WRITE_VECTORS="$T/vectors.json" "$T/b/solo_test" "${1:-6}"
for v in "$T/vectors.json" "$HERE/vectors.json"; do [ ! -f "$v" ] || "$NODE" sdk/wasm/compare.js "$T/out/line-race-verifier.wasm" "$T/out/line-race-verify-native" "$v" | tail -1; done
if [ -n "${KEEP:-}" ]; then mkdir -p "$KEEP"; cp "$T/out/line-race-verifier.wasm" "$KEEP/"; fi
if [ -n "$write" ]; then cp "$T/out/line-race-verifier.wasm" "$HERE/"; cp "$T/vectors.json" "$HERE/"; (cd "$HERE" && sha256sum line-race-verifier.wasm > SHA256); fi
(cd "$HERE" && sha256sum -c SHA256)
"$NODE" sdk/wasm/compare.js "$HERE/line-race-verifier.wasm" "$T/out/line-race-verify-native" "$T/vectors.json" | tail -1      # the one in this folder answers the same
if cmp "$T/out/line-race-verifier.wasm" "$HERE/line-race-verifier.wasm"; then echo "the checker in this folder is made from these sources, byte for byte"
elif [ "$(uname)" = Linux ]; then exit 1; fi
