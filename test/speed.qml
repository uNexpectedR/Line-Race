import QtQuick
import QtQuick.Window
import "../ui/qml/rules.mjs" as R
import "../ui/qml/draw.mjs" as D
import "../ui/qml"

// Milliseconds a picture costs with N runners in view (everything: script, painting, putting it on screen)
Window {
    id: win
    visible: true; width: 1180; height: 700; color: "#0d1f5e"
    property var w: null
    property var sizes: [[4, 1, 7], [20, 1, 7], [20, 0.65, 3]]
    property real fine: 1
    property int most: 7
    property int n: 0
    property int frames: 0
    property double from: 0
    property double js: 0
    property var talk: []
    // everybody in the clothes that cost the most to draw
    readonly property var who: { const o = {}; for (let i = 1; i <= 20; i++) o[i] = { name: "R" + i, color: i % 12, hat: i % 10, wear: [(i % 2 ? 176 : 80) + i % 12, 48 + i % 12, 16 * (2 + i % 2) + i % 12, 16 * (i % 4) + i % 12, 16 * (2 + i % 3) + i % 12] }; return o }
    Crowd { id: crowd; anchors.fill: parent; w: win.w; who: win.who; fine: win.fine; most: win.most }
    Canvas {
        id: c; width: Math.ceil(win.width * win.fine); height: Math.ceil(win.height * win.fine); scale: 1 / win.fine; transformOrigin: Item.TopLeft
        onPaint: { if (!win.w) return; const a = Date.now(), o = { S: 60, fine: win.fine, crowd: true, w: win.width, h: win.height, cx: -1, cy: -4, me: 1, who: win.who, signs: [], dust: [], talk: win.talk }; D.world(getContext("2d"), win.w, o); words.list = o.out; win.js += Date.now() - a }
        onPainted: { if (!win.w) return; if (++win.frames >= 120) { const ms = (Date.now() - win.from) / win.frames; console.log(win.n, "runners, detail", win.fine, ":", ms.toFixed(1), "ms a picture, script", (win.js / win.frames).toFixed(1)); win.next() } else win.turn() }
    }
    Words { id: words; anchors.fill: parent }
    function next() {
        if (!sizes.length) { Qt.quit(); return }
        const z = sizes.shift(); n = z[0]; fine = z[1]; most = z[2]; w = R.makeWorld(3, Array.from({ length: n }, (_, i) => ({ id: i + 1, mine: true }))); frames = 0; js = 0; talk = Array.from({ length: n }, (_, i) => ({ who: i + 1, chat: true, age: 1, life: 99, text: ["Ha ha!", "Who took the floor from under me again?", "Wait for me!"][i % 3] }))
        w.players.forEach((p, i) => { p.x = 1 + 17 * i / n; p.y = R.ground(p.x); p.v = 9; p.hold = true }); from = Date.now(); turn()
    }
    function turn() { w.t += 1 / 60; for (const p of w.players) p.phase += 0.05; crowd.show(1, 60, -1, -4); c.requestPaint() }
    Timer { interval: 300; running: true; onTriggered: win.next() }
}
