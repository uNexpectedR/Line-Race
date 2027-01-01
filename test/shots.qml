import QtQuick
import QtQuick.Window
import "../ui/qml"

// A bot plays you. shots.sh OUTDIR SEED WIDTH HEIGHT, then race times, or names of pages once the race is over
Window {
    id: win
    readonly property var arg: { const a = Qt.application.arguments; return a.slice(a.indexOf("--") + 1) }
    property var at: arg.slice(4)
    visible: true; width: Number(arg[2]); height: Number(arg[3])
    Main { id: g; anchors.fill: parent; clocked: false; savedIn: "file://" + win.arg[0] + "/settings.ini"; demo: true; localSeed: Number(win.arg[1]) - 1 }
    function page() { for (const c of g.children) if (c.tab !== undefined) return c }
    function next() {
        if (!at.length) { Qt.quit(); return }
        const t = at.shift()
        if (isNaN(Number(t))) {
            let n = 0
            while (g.demo && (g.raceNo < 1 || g.racing)) { g.tick(1 / 60); if (g.raceNo === 1 && !g.racing) break; if (n++ > 20000) { console.log("the race never ends"); break } }
            g.demo = false; page().tab = t
        } else while (!g.w || g.w.t < Number(t)) g.tick(1 / 60)
        settle.t = t; settle.restart()
    }
    Timer { id: settle; property string t; interval: 200
        onTriggered: g.grabToImage(r => { r.saveToFile(win.arg[0] + "/" + win.width + "-" + t + ".png"); win.next() }) }
    Timer { interval: 300; running: true; onTriggered: win.next() }
}
