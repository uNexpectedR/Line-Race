#!/bin/bash
# 100 bot races in four parts at the same time, about 30 seconds
cd "$(dirname "$0")"
Q=${QTDECL:-/nix/store/fn7iqppsl6z7ikbspxnjirwdz345w8mj-qtdeclarative-6.9.2}
pids=()
for from in 1 26 51 76; do
  QT_QPA_PLATFORM=offscreen "$Q/bin/qml" -I "$Q/lib/qt-6/qml" sim.qml -- $from 25 2>&1 | grep -v OpenGL | sed "s/^qml:/[$from]/" & pids+=($!)
done
wait
