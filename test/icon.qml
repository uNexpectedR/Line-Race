import QtQuick
import QtQuick.Window
import "../ui/qml/draw.mjs" as D

// Draws the icon: qml test/icon.qml -- OUT.png. With a name that ends in sheet.png: also at small sizes
Window {
    id: win
    readonly property string out: Qt.application.arguments.slice(-1)[0]
    readonly property bool sheet: out.endsWith("sheet.png")
    visible: true; width: sheet ? 270 : 256; height: sheet ? 350 : 256; color: "transparent"
    component Icon: Canvas {
        id: c
        width: 256; height: 256; smooth: true; antialiasing: true
        function bolt(g, x, y, s, turn, look) {
            const p = [[0.3, -1], [-0.62, 0.14], [-0.08, 0.14], [-0.34, 1], [0.64, -0.26], [0.1, -0.26]]
            g.save(); g.translate(x, y); g.rotate(turn); g.beginPath(); p.forEach((q, i) => i ? g.lineTo(q[0] * s, q[1] * s) : g.moveTo(q[0] * s, q[1] * s)); g.closePath(); g.lineJoin = "round"; look(g, s); g.restore()
        }
        onPaint: {
            const g = getContext("2d"), r = 56; g.clearRect(0, 0, 256, 256); g.save()
            g.beginPath(); g.roundedRect(0, 0, 256, 256, r, r); g.clip()
            let f = g.createLinearGradient(0, 0, 0, 256); f.addColorStop(0, "#1d3fae"); f.addColorStop(0.6, "#0d1a55"); f.addColorStop(1, "#070d2c"); g.fillStyle = f; g.fillRect(0, 0, 256, 256)
            f = g.createRadialGradient(136, 112, 0, 136, 112, 150); f.addColorStop(0, "rgba(53,170,255,0.55)"); f.addColorStop(1, "rgba(47,98,255,0)"); g.fillStyle = f; g.fillRect(0, 0, 256, 256)
            // the lightning
            const solid = (h, s) => { for (const [w, col, a] of [[34, "#2f62ff", 0.4], [17, D.CYAN, 0.45]]) { h.globalAlpha = a; h.strokeStyle = col; h.lineWidth = w; h.stroke() } h.globalAlpha = 1; const q = h.createLinearGradient(0, -s, 0, s); q.addColorStop(0, "#d9fbff"); q.addColorStop(0.45, D.CYAN); q.addColorStop(1, "#2f7bff"); h.fillStyle = q; h.strokeStyle = q; h.lineWidth = 6; h.fill(); h.stroke() }
            bolt(g, 124, 116, 104, 0.16, solid)
            // the line
            g.lineCap = "butt"; for (const [w, col, a] of [[30, "#2f62ff", 0.45], [16, D.CYAN, 0.7], [7, "#ffffff", 1]]) { g.globalAlpha = a; g.strokeStyle = col; g.lineWidth = w; g.beginPath(); g.moveTo(0, 222); g.lineTo(256, 222); g.stroke() }
            g.globalAlpha = 1
            // the runner, with a dark edge so it stands off the light
            const S = 93, X = x => 124 + x * S, Y = y => 217 - y * S, p = () => ({ id: 1, x: 0, y: 0, v: 9, vy: 0, on: true, st: "run", stT: 0, phase: 0.86, hold: true })
            const wear = [0x1a, 0x12, 0x01, 0x00, 0x14]
            g.shadowColor = "#050a26"; g.shadowBlur = 5; for (let i = 0; i < 3; i++) D.runner(g, p(), 1.2, D.COLORS[0], 0, X, Y, S, wear, true)
            g.shadowColor = "transparent"; g.shadowBlur = 0; D.runner(g, p(), 1.2, D.COLORS[0], 0, X, Y, S, wear, true)
            g.restore()
            g.strokeStyle = "rgba(53,228,255,0.9)"; g.lineWidth = 5; g.beginPath(); g.roundedRect(2.5, 2.5, 251, 251, r - 2, r - 2); g.stroke()
        }
    }
    Icon { id: one; visible: !win.sheet }
    Item {
        id: all
        visible: win.sheet; width: 270; height: 350
        Rectangle { anchors.fill: parent; color: "#2a2d33" }
        Repeater { model: win.sheet ? 1 : 0; Item { id: col; required property int index; x: index * 270 + 7
            Icon { id: big; y: 6 }
            Repeater { model: [64, 40, 24]; Item { id: sm; required property int modelData; required property int index; x: [10, 100, 170][index]; y: 274; Icon { transformOrigin: Item.TopLeft; scale: sm.modelData / 256 } } } } }
    }
    Timer { interval: 500; running: win.out.endsWith(".png"); onTriggered: (win.sheet ? all : one).grabToImage(r => { r.saveToFile(win.out); Qt.quit() }) }
}
