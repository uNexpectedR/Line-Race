import QtQuick
import QtQuick.Window
import "../ui/qml/rules.mjs" as R
import "../ui/qml/draw.mjs" as D
import "../ui/qml"

// 20 runners in one heap, all talking, for ten seconds: no two labels may ever touch. Then a picture (path: last argument)
Window {
    id: win
    visible: true; width: 1180; height: 700; color: "#0d1f5e"
    Canvas {
        id: c; anchors.fill: parent
        onPaint: {
            const g = getContext("2d"), w = R.makeWorld(3, Array.from({ length: 20 }, (_, i) => ({ id: i + 1, mine: true }))), who = {}, r = R.rng(5)
            const say = ["Ha ha!", "Who took the floor from under me again?", "Wait for me!", "Extraordinarilylongwordwithoutanyspaceatallinsideit", "That was you!"]
            for (const p of w.players) { who[p.id] = { name: "Runner " + p.id, color: p.id % 12, hat: p.id % 9 }; p.v = 9; p.hold = true }
            const talk = w.players.map((p, i) => ({ who: p.id, chat: i % 4 !== 3, age: 1, life: 99, text: say[i % 5] }))
            let hits = 0, shown = 0, frames = 600
            for (let f = 0; f < frames; f++) {
                w.t += 1 / 60; for (const p of w.players) { p.x += (8 + p.id % 5 + 2 * r()) / 60; p.y = R.ground(p.x) }
                const o = { S: 60, w: width, h: height, cx: w.players[0].x - 6, cy: R.ground(w.players[0].x) - 3.6, me: 1, who: who, signs: [], dust: [], talk: talk }
                D.world(g, w, o); words.list = o.out
                const b = talk.filter(b => b.at).map(b => b.at); shown += b.length
                for (let i = 0; i < b.length; i++) for (let j = 0; j < i; j++) if (b[i].l < b[j].r && b[i].r > b[j].l && b[i].t < b[j].b && b[i].b > b[j].t) hits++
                for (const q of b) if (q.l < 0 || q.r > width || q.t < 0) hits++
            }
            console.log("overlaps or outside the window:", hits, "| bubbles shown on average:", (shown / frames).toFixed(1))
        }
        onPainted: win.contentItem.grabToImage(r => { { const f = Qt.application.arguments.slice(-1)[0]; if (f.endsWith(".png")) r.saveToFile(f) }; Qt.quit() })
    }
    Words { id: words; anchors.fill: parent }
}
