import QtQuick
import QtQuick.Window
import "../ui/qml/rules.mjs" as R
import "../ui/qml/draw.mjs" as D
import "../ui/qml"

// Every item at work, side by side, in one picture (path: last argument)
Window {
    visible: true; width: 1400; height: 1000; color: "black"
    component Scene: Item {
        id: s
        property var set
        property var out: []
        width: 698; height: 330; clip: true
        Back { anchors.fill: parent; floor: height - 3.6 * 30; at: 300 }
        Canvas {
            anchors.fill: parent
            onPaint: {
                const w = R.makeWorld(7, [1, 2, 3].map(i => ({ id: i, mine: true }))), who = { 1: { name: "You", color: 6, hat: 0, wear: [185, 70, 55, 39, 20] }, 2: { name: "Ada", color: 1, hat: 0, wear: [203, 40, 72, 18, 70] }, 3: { name: "Bo", color: 9, hat: 1, wear: [34, 82, 23, 35, 54] } }
                w.t = 20; w.track.things = []; w.track.pickups = []
                w.players.forEach((p, i) => { p.x = [4, 13, 9][i]; p.v = 9; p.hold = true; p.phase = i * 0.3 + 0.1 }); s.set(w, w.players)
                const o = { S: 30, w: width, h: height, cx: -1, cy: -3.6, me: 1, who: who, signs: [], dust: [], talk: [] }
                D.world(getContext("2d"), w, o); s.out = o.out
            }
        }
        Words { anchors.fill: parent; list: s.out }
    }
    Grid {
        id: g; columns: 2; spacing: 4
        Scene { set: (w, p) => w.shots.push({ by: 1, to: 3, t0: w.t + 0.25 }) }
        Scene { set: (w, p) => { w.shots.push({ by: 1, to: 3, t0: w.t - 0.05 }); p[2].st = "trip"; p[2].stT = 0.2 } }
        Scene { set: (w, p) => { p[0].x = 16; w.clouds.push({ by: 1, x: 15.5, t0: w.t - 1, t1: w.t + 4 }); p[1].x = 9; p[1].sick = w.t + 1; p[2].x = 6; p[2].sick = w.t + 1 } }
        Scene { set: (w, p) => { w.bolts.push({ by: 1, x: 14, t0: w.t + 0.3 }); p[0].item = "fart"; p[1].x = 10; p[2].item = "bolt"; p[2].x = 7 } }
        Scene { set: (w, p) => { w.bolts.push({ by: 1, x: 13, t0: w.t - 0.1 }); p[1].st = "zap"; p[1].v = 0; p[0].item = "gun" } }
        Scene { set: (w, p) => { w.track.things = [{ k: "storm", x: 10, w: 2.2, T: 1.9, ph: 0 }, { k: "storm", x: 19, w: 2.2, T: 1.9, ph: 0.55 }]; p[1].x = 2; p[2].x = 6 } }
    }
    Timer { interval: 700; running: true; onTriggered: g.grabToImage(r => { { const f = Qt.application.arguments.slice(-1)[0]; if (f.endsWith(".png")) r.saveToFile(f) }; Qt.quit() }) }
}
