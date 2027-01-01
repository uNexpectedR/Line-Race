import QtQuick
import "../ui/qml/rules.mjs" as R

// The gun: what makes it miss
Item {
    function shoot(name, xa, xb, vb, jumpAt, want) {
        const w = R.makeWorld(5, [{ id: 1, mine: true }, { id: 2, mine: true }]), a = R.by(w, 1), b = R.by(w, 2)
        w.track.things = []; w.track.pickups = []; w.t = 1
        a.x = xa; b.x = xb; a.y = R.ground(xa); b.y = R.ground(xb); b.v = vb; a.item = "gun"
        for (let i = 0; i < 120; i++) R.step(w, { 1: { hold: false, use: i === 0 }, 2: { hold: vb > 0, jump: jumpAt >= 0 && i === Math.round(jumpAt * 120) } })
        const got = ["shot", "dodge"].filter(k => w.ev.some(e => e.k === k && e.who === 2)).join("+")
        console.log(got === want ? "ok  " : "BAD ", name, got || "nothing"); return got === want
    }
    Component.onCompleted: {
        let ok = true
        ok = shoot("ahead, stands", 20, 26, 0, -1, "shot") && ok
        ok = shoot("ahead, runs", 20, 26, 8, -1, "shot") && ok
        ok = shoot("ahead, jumps early", 20, 26, 0, 0.05, "dodge") && ok
        ok = shoot("ahead, jumps late", 20, 26, 0, 0.55, "dodge") && ok
        ok = shoot("ahead, jumps after it", 20, 26, 0, 0.8, "shot") && ok
        ok = shoot("behind, stays behind", 40, 25, 0, -1, "shot") && ok
        ok = shoot("behind, runs past", 40, 37.5, 9, -1, "dodge") && ok
        // nobody near: it goes off all the same, and the hands are free
        const w = R.makeWorld(5, [{ id: 1, mine: true }, { id: 2, mine: true }]), a = R.by(w, 1); w.track.things = []; w.track.pickups = []; w.t = 1; a.x = 20; R.by(w, 2).x = 200; a.item = "gun"
        for (let i = 0; i < 120; i++) R.step(w, { 1: { use: i === 0 }, 2: {} })
        const gone = a.item === "" && w.ev.some(e => e.k === "gun") && !w.ev.some(e => e.k === "shot"); console.log(gone ? "ok  " : "BAD ", "nobody near, fires"); ok = gone && ok
        // carrying one, running over another
        a.item = "gun"; a.y = R.ground(a.x); w.track.pickups = [{ x: a.x + 3, low: "bolt", high: "" }]
        for (let i = 0; i < 240; i++) R.step(w, { 1: { hold: true }, 2: {} })
        console.log(a.item === "bolt" ? "ok  " : "BAD ", "a new one is swapped in"); ok = a.item === "bolt" && ok
        console.log(ok ? "all good" : "FAILED"); Qt.quit()
    }
}
