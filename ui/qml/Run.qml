import QtQuick
import "rules.mjs" as R

// The High Score Run. Here the core moves the runner (core/src/solo.h), so that anybody can run a run again and get the
// same metres. This tells it what your hands do, shows what it says, and puts a new best on the board.
Item {
    id: run
    required property var game
    property string stage: ""                 // "": not running. wait: for the line, run, check: it is over, done, broken
    property string gameId: ""
    property bool counts: false               // it can go on the board
    property int metres: 0
    property real behind: 99                  // how far away the eraser is
    property bool newBest: false
    property int place: 0                     // on the board, when it is on it
    property var board: ({ status: "", entries: [] })
    readonly property var entries: {          // of your own runs only the best
        let had = false
        return (board.entries || []).filter(e => { if (!e.mine) return true; const first = !had; had = true; return first })
    }
    property int round: 0                     // answers to an earlier run are for nobody
    property bool busy: false
    property int lost: 0
    property int jumps: 0
    property bool stopping: false
    property int made: -1
    property int ev: 0
    property real overAt: 0
    property real asked: -9
    property var taught: ({})
    property var bot: null

    function ask(what, args, cb) { const n = round; game.call("run", [what, JSON.stringify(args)], r => { if (n === run.round) cb(r); else if (what === "newGame" && r && r.gameId) game.call("run", ["abandon", JSON.stringify([r.gameId])], null) }) }
    function start() {
        stop(); stage = "wait"; metres = 0; behind = 99; newBest = false; place = 0; lost = 0; jumps = 0; stopping = false; made = -1; ev = 0; taught = ({}); busy = false
        ask("setNickname", [game.myName || "Runner"], null_)
        ask("newGame", [JSON.stringify({ scored: true })], r => {
            if (!r || !r.ok) { stage = "broken"; return }
            gameId = r.gameId; counts = !!r.claimable
            const w = R.makeWorld(1, [{ id: 1, mine: false }]), p = w.players[0]
            w.track = { things: [], pickups: [] }; w.endless = true; w.rub = -25; w.rubV = 0; w.t = 0; p.x = 2
            w.rubbed = [{ id: "line", by: 0, a: -1e6, b: -25, t0: -1, t1: 1e9, seen: true }]
            bot = game.demo ? R.makeBot(1, 1, 5) : null
            game.beginRun(w); stage = "run"
        })
    }
    function null_() {}
    function stop() {
        if (gameId) game.call("run", ["abandon", JSON.stringify([gameId])], null)
        round++; gameId = ""; stage = ""
    }
    function enough() { stopping = true; game.menuOpen = false }          // it counts as far as you got

    function tick(dt) {
        const g = game
        if (stage === "run" && !g.menuOpen && !busy) {
            let hold = g.mouseHold || g.keyHold
            if (bot) { const i = R.botInput(g.w, bot); hold = i.hold; if (i.jump) g.wantJump = true }
            if (g.wantJump || g.wantUse) jumps++
            g.wantJump = g.wantUse = false
            look({ hold: hold, jumps: jumps, stop: stopping, made: made, ev: ev })
        } else if (stage === "check" && !busy && g.now - asked > 0.1) look({ hold: false, jumps: jumps, made: made, ev: ev })
        if (g.w && (stage === "run" || stage === "check")) {
            if (stage === "run" && !g.menuOpen) g.w.rub += g.w.rubV * dt
            g.w.rubbed[0].b = g.w.rub
            if (g.racing && !g.menuOpen && g.w.rub > g.cx - 1 && Math.random() < dt * 30) g.puff(g.w.rub, 0, 2, "#ff9fbf", 2)
        }
        if (stage === "done" && g.racing && g.now - overAt > 1.3) g.endRun()
    }
    function look(q) {
        busy = true; asked = game.now
        const at = game.now
        ask("frame", [gameId, JSON.stringify(q)], r => {
            busy = false
            if (!r || !r.ok) { if (++lost > 2) { stage = "broken"; game.endRun() } return }
            lost = 0; take(r, (game.now - at) / 2)
        })
    }
    readonly property var kinds: ["gap", "stamp", "wall", "storm"]
    readonly property var lessons: ["W or a double click:\njump", "Let go to brake.\nWait until it has come down", "The line shakes\nbefore it shoots up", "Wait until\nit has struck"]
    function take(r, late) {
        const g = game, w = g.w
        if (stage === "run") {
            const d = g.now - late - r.t - g.t0
            g.t0 += Math.abs(d) > 0.1 ? d : Math.max(-0.004, Math.min(0.004, d * 0.1))      // the first answer, and after a pause
        }
        made = r.made; metres = r.metres; w.rubV = r.over ? 0 : r.rubV
        const rub = r.rub + (r.over ? 0 : r.rubV * Math.max(0, Math.min(0.3, w.t - r.t))); w.rub = Math.abs(rub - w.rub) > 2 ? rub : w.rub + (rub - w.rub) * 0.2
        behind = r.me[0] - r.rub
        if (r.things) {
            w.track.things = r.things.map(o => o[0] === 0 ? { k: "gap", a: o[1], b: o[2] } : { k: kinds[o[0]], x: o[1], w: o[2], ph: o[3], T: o[0] === 3 ? 1.9 : 2.6 })
            if (g.rec.runs < 3) for (const o of r.things) if (!taught[o[0]]) { taught[o[0]] = true; g.signs = g.signs.concat([{ x: o[1] - 8.5, text: lessons[o[0]] }]) }
        }
        for (const e of r.ev) { ev = e[0]; if (e[1] === "erased") { g.snd(7, 0.9); g.jolt = 1; g.puff(e[3], e[4] + 0.8, 26, "#ff9fbf", 5) } else w.ev.push({ k: e[1], who: 1, t: e[2], x: e[3], y: e[4] }) }
        R.told(w, 1, [r.t, r.me[0], r.me[1], r.me[2], r.me[3], g.stateNames[r.me[4]] || "run", r.me[5], r.me[6]])
        w.players[0].ex = w.players[0].ey = 0                    // told at every picture: nothing to melt away
        if (!r.over) return
        if (stage === "run") { stage = "check"; overAt = g.now }
        if (r.check && r.check.state === "done") finished(!!(r.check.result && r.check.result.ok))
    }
    function finished(good) {
        const g = game, v = Object.assign({}, g.rec)
        stage = "done"; v.runs++; newBest = good && metres > v.far; if (newBest) v.far = metres
        const send = good && counts && metres > v.posted
        g.keep(v)
        if (send) ask("postScore", [gameId], r => { if (r && r.ok) { const v = Object.assign({}, g.rec); v.posted = r.score; g.keep(v) } run.read() }); else read()
    }

    function read() {
        game.call("run", ["leaderboard", "[]"], r => {
            if (!r || !r.ok) return
            if (JSON.stringify(r.entries) !== JSON.stringify(run.board.entries) || r.status !== run.board.status) run.board = { status: r.status || "", entries: r.entries || [] }
            const me = run.entries.findIndex(e => e.mine); run.place = me + 1
        })
    }
    Timer { interval: 8000; repeat: true; triggeredOnStart: true; running: run.game.hasCore && run.game.entered && !run.game.racing; onTriggered: run.read() }
}
