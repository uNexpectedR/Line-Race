#!/bin/bash
# The High Score Run on screen, with a core of its own: run.sh BRIDGE PICTURES [PORT]. It needs the internet (gk/beacon.h)
cd "$(dirname "$0")"; Q=${QTDECL:-/nix/store/fn7iqppsl6z7ikbspxnjirwdz345w8mj-qtdeclarative-6.9.2}; D=$(mktemp -d); N=${3:-47310}
LINERACE_SILENT=1 LINERACE_NO_DISCOVERY=1 "$1" "$N" "$D" > "$D/log" 2>&1 & B=$!; trap 'kill $B; rm -rf "$D"' EXIT; sleep 1
QT_FORCE_STDERR_LOGGING=1 QT_QPA_PLATFORM=offscreen QT_QUICK_BACKEND=software perl -e 'alarm 60; exec @ARGV' "$Q/bin/qml" -I "$Q/lib/qt-6/qml" run.qml -- "$N" "$2" 2>&1 | grep -v -E 'OpenGL|font family'
