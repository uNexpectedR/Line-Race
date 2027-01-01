#!/bin/bash
# Opens the race in a window, with the Qt that Basecamp 0.4.2 ships
cd "$(dirname "$0")"
Q=${QTDECL:-/nix/store/fn7iqppsl6z7ikbspxnjirwdz345w8mj-qtdeclarative-6.9.2}
exec "$Q/bin/qml" -I "$Q/lib/qt-6/qml" test/window.qml
