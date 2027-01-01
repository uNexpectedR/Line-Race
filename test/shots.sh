#!/bin/bash
cd "$(dirname "$0")"; Q=${QTDECL:-/nix/store/fn7iqppsl6z7ikbspxnjirwdz345w8mj-qtdeclarative-6.9.2}
QT_QPA_PLATFORM=offscreen QT_QUICK_BACKEND=software perl -e 'alarm 100; exec @ARGV' "$Q/bin/qml" -I "$Q/lib/qt-6/qml" shots.qml -- "$@" 2>&1 | grep -v -E 'OpenGL|font family'
