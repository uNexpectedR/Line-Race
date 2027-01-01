import QtQuick
import "draw.mjs" as D

// The other runners, a little see-through. Each has a small picture of its own that is moved all the time and painted
// anew in turns, so that a full race costs hardly more than a small one
Item {
    id: crowd
    property real fine: 1                     // how fine they are painted
    property int most: 7                      // painted anew at a time
    property var w: null
    property var who: ({})
    onWChanged: { for (let i = 0; i < 20; i++) { const one = all.itemAt(i); if (one) { one.p = null; one.done = false; one.visible = false } } }

    // cx, cy: the camera; S: pixels a metre
    function show(me, S, cx, cy) {
        if (!w) return
        const wait = [], right = cx + width / S + 2
        for (let i = 0; i < 20; i++) {
            const one = all.itemAt(i), p = w.players[i]
            const seen = !!p && p.id !== me && p.x > cx - 2 && p.x < right && !(p.st === "fall" && p.stT > 0.75)
            one.visible = seen
            if (!seen) { one.done = false; continue }
            one.p = p; one.metre = S; one.x = (p.x - cx - 1.9) * S; one.y = height - (p.y - cy + 3.1) * S
            one.age += one.done ? 1 : 100; wait.push(one)
        }
        wait.sort((a, b) => b.age - a.age)
        for (let i = 0; i < wait.length && i < most; i++) { wait[i].age = 0; wait[i].requestPaint() }
    }
    Repeater {
        id: all
        model: 20
        Canvas {
            property var p: null
            property real metre: 60
            property int age: 0
            property bool done: false
            visible: false; opacity: done ? 0.68 : 0
            width: Math.ceil(3.5 * metre * crowd.fine); height: Math.ceil(3.6 * metre * crowd.fine); scale: 1 / crowd.fine; transformOrigin: Item.TopLeft
            onPaint: {
                if (!p || !crowd.w) return
                const c = getContext("2d"), l = crowd.who[p.id] || { color: 0, hat: 0 }, k = metre
                c.save(); c.scale(crowd.fine, crowd.fine); c.clearRect(0, 0, width / crowd.fine, height / crowd.fine)
                const h = D.runner(c, p, crowd.w.t, p.sick > crowd.w.t ? Qt.tint(D.COLORS[l.color], "#90a4ff5e") : D.COLORS[l.color], l.hat, x => (x - p.x + 1.9) * k, y => (3.1 - y + p.y) * k, k, l.wear, true)
                c.restore(); p.head = [h[0] / k - 1.9, h[1] / k - 3.1]; done = true
            }
        }
    }
}
