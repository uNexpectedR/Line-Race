#!/bin/bash
# N games on this machine, each with its own core, through a relay of their own: online.sh BUILD_DIR N RACES OUT_DIR
# HOW=bots: the first one opens a game against bots, the others join while it runs. PORT: for two of these at once
# HOW=click: all four click the same empty room at once, and its host leaves after every race
set -u; R=${PORT:-47790}; cd "$(dirname "$0")"; B=$1; N=${2:-4}; K=${3:-1}; O=$4; mkdir -p "$O"
Q=${QTDECL:-/nix/store/fn7iqppsl6z7ikbspxnjirwdz345w8mj-qtdeclarative-6.9.2}
export LINERACE_RELAYS=127.0.0.1:$R LINERACE_NO_DISCOVERY=1 LINERACE_SILENT=1 QT_QPA_PLATFORM=offscreen QT_QUICK_BACKEND=software QT_FORCE_STDERR_LOGGING=1
pids=(); trap 'kill "${pids[@]}" 2>/dev/null' EXIT
"$B/bridge" relay $R & pids+=($!)
views=()
for i in $(seq 1 "$N"); do
  D=$(mktemp -d "$O/p$i.XXXX"); "$B/bridge" $((R + 10 + i)) "$D" & pids+=($!)
  HOME=$D perl -e 'alarm shift; exec @ARGV' $((K * 120 + 30)) "$Q/bin/qml" -I "$Q/lib/qt-6/qml" net.qml -- $((R + 10 + i)) "Player$i" auto "${HOW:-click}" "$K" "$O/online$i.png" "$N" 2>&1 | grep --line-buffered -E 'Player|Tally|rror' & views+=($!)
done
wait "${views[@]}"
