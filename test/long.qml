import QtQuick
import QtQuick.Window
import "../ui/qml"

// Races one after the other as fast as they go: long.qml -- RACES SETTINGS. Every race must start, end, and cost the same
Window {
    id: win
    readonly property var arg: Qt.application.arguments.slice(-2)
    visible: true; width: 900; height: 600
    Main { id: g; anchors.fill: parent; clocked: false; demo: true; savedIn: "file://" + win.arg[1]; localSeed: 50 }
    property int done: 0
    property var ms: []
    Timer {
        interval: 1; repeat: true; running: true
        onTriggered: {
            const no = g.raceNo, from = Date.now(); let n = 0
            while (g.raceNo === no || g.racing) { g.tick(1 / 60); if (n++ > 25000) { console.log("stuck in race", g.raceNo); Qt.exit(1); return } }
            win.ms.push((Date.now() - from) / n); win.done++
            if (win.done >= Number(win.arg[0])) {
                const a = win.ms.slice(0, 3).reduce((x, y) => x + y) / 3, b = win.ms.slice(-3).reduce((x, y) => x + y) / 3
                console.log(win.done, "races. Thinking per picture: first", a.toFixed(2), "ms, last", b.toFixed(2), "ms. Records:", JSON.stringify(g.rec)); Qt.quit()
            }
        }
    }
}
