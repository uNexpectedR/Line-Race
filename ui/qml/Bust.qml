import QtQuick
import "draw.mjs" as D

// Somebody's head: in lists and in the corner of the menu
Canvas {
    id: bust
    property int col
    property int hat
    property var wear
    readonly property var look: [col, hat, wear, width, height]
    onLookChanged: requestPaint()
    onPaint: {
        if (width < 6 || height < 6) return
        const c = getContext("2d"), S = height / 1.05; c.clearRect(0, 0, width, height)
        D.runner(c, { id: 1, x: 0, y: 0, v: 0, vy: 0, on: true, st: "run", stT: 0, phase: 0, hold: false }, 1, D.COLORS[col] || D.COLORS[0], hat, x => width * 0.47 + x * S, y => height * 0.6 + (1.62 - y) * S, S, wear, true)
    }
}
