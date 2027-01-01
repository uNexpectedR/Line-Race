import QtQuick
import QtQuick.Window
import "../ui/qml/draw.mjs" as D

// Every body, hair, piece of clothing and hat on one sheet (path: last argument)
Window {
    visible: true; width: 1500; height: 1010; color: "#0b1436"
    Canvas {
        id: c; anchors.fill: parent
        onPaint: {
            const g = getContext("2d"), S = 92; let x = 0, y = 0
            const put = (wear, hat, st, col) => {
                const p = Object.assign({ id: 1, x: 0, y: 0, v: 8, vy: 0, on: true, st: "run", stT: 0, phase: 0.13 + (x % 4) * 0.21, hold: true }, st || {}), ox = 62 + x * 125, oy = 180 + y * 200
                D.runner(g, p, 1.3 + x * 0.37, D.COLORS[col === undefined ? (x * 5 + y) % 12 : col], hat || 0, q => ox + q * S, q => oy - q * S, S, wear); if (++x > 11) { x = 0; y++ }
            }
            const gl = 128
            for (let i = 0; i < 12; i++) put([D.HAIR[i > 5 ? 1 : 0][i % 6] * 16 + [0, 1, 4, 3, 10, 9][i % 6] + (i > 5 ? gl : 0), 16 * (i % 6) + 7, 16 * (i % 5) + 1, 0, 0], 0)
            for (let i = 0; i < 6; i++) put([0x11, i * 16 + [6, 7, 2, 8, 4, 11][i], 0x01, 0x00, 0], 0)
            for (let i = 0; i < 6; i++) put([gl + 0x39 + i % 3, i * 16 + [9, 8, 6, 5, 2, 0][i], 16 * [2, 3, 1, 3, 0, 2][i] + [7, 6, 1, 9, 8, 1][i], 16 * (i % 4) + 0, 0], 0)
            for (let i = 0; i < 5; i++) put([0x2a, 0x40 + i + 3, i * 16 + [7, 1, 8, 9, 7][i], 16 * (i % 4) + 2, 0], 0)
            for (let i = 1; i < 6; i++) put([(i % 2 ? gl + 0x40 : 0x10) + i, 0x11 + i, 0x01, 0x16, i * 16 + [0, 4, 2, 7, 6, 3][i]], 0)
            for (let i = 1; i < 10; i++) put([(i % 2 ? gl + 0x50 : 0x10) + i, 16 * (i % 6) + i, 16 * (i % 5) + 7, 16 * (i % 4), 0], i)
            const w = [gl + 0x39, 0x46, 0x37, 0x20, 0x14]
            put(w, 0, { on: false, vy: 6 }); put(w, 0, { st: "fall", on: false }); put(w, 0, { st: "zap", v: 0 }); put(w, 0, { st: "zap", v: 0, id: 2, item: "" }); put(w, 0, { st: "trip", stT: 0.2 }); put([0x11, 0x57, 0x40, 0x12, 0x33], 1, { st: "flat", stT: 0.75 }); put([0x11, 0x57, 0x40, 0x12, 0x33], 1, { hold: false }); put([0x11, 0x57, 0x40, 0x12, 0x33], 1, { item: "gun" }); put([0x11, 0x57, 0x40, 0x12, 0x33], 1, { st: "done", on: false, vy: 3 })
        }
        onPainted: c.grabToImage(r => { { const f = Qt.application.arguments.slice(-1)[0]; if (f.endsWith(".png")) r.saveToFile(f) }; Qt.quit() })
    }
}
