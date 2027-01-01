#!/bin/bash
# Builds both Basecamp packages (.lgx) into the folder given. Nix can't take a path with a space, so it works on a copy
set -euo pipefail
cd "$(dirname "$0")"; OUT=$1; mkdir -p "$OUT"
T=$(mktemp -d /private/tmp/line-race.XXXXXX 2>/dev/null || mktemp -d); T=$(cd "$T" && pwd -P)
cp -R core ui flake.nix flake.lock "$T/"
nix build "path:$T/core#lgx-portable" --accept-flake-config -o "$T/a" & a=$!
nix build "path:$T#lgx-portable" --accept-flake-config -o "$T/b" & b=$!
wait $a; wait $b
cp -L "$T"/a/*.lgx "$T"/b/*.lgx "$OUT/"; chmod u+w "$OUT"/*.lgx; ls -la "$OUT"
