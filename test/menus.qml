import QtQuick
import QtTest
import "../ui/qml"
import "../ui/qml/draw.mjs" as D

// Every button there is, clicked with the mouse, in a large and in a small window: qmltestrunner -input menus.qml
Item {
    id: all
    width: 1000; height: 640
    property var said: []
    property string state_: "menu"
    property int relays: 1
    property bool dead: false                 // the core says nothing
    readonly property var rooms: [["Thunder Road", 7], ["Bean Street", 20], ["My Own Place", 2]].map((r, i) => ({ id: "r" + i, name: r[0], players: r[1], max: 20, info: "racing 1", ping: 20 }))
    property var ran: []                      // what the High Score Run asked for
    property int games: 0
    property var late: null                   // the answer to newGame, kept back
    property bool slow: false
    property bool counted: true
    property real t: 0
    readonly property var far: [["Zed", 900, false], ["ada", 700, true], ["ada", 300, true]].map((e, i) => ({ rank: i + 1, name: e[0], score: e[1], mine: e[2], ticks: 7200 + i * 60 }))
    function running(a, cb) {
        const what = a[0], q = JSON.parse(a[1]); if (what !== "frame" && what !== "leaderboard") ran.push(what)
        if (what === "newGame") { t = 0; const r = JSON.stringify({ ok: true, gameId: "g" + ++games, claimable: counted }); if (slow) late = () => cb(r); else cb(r); return }
        if (what === "leaderboard") { cb(JSON.stringify({ ok: true, status: "online", entries: far })); return }
        if (what !== "frame") { if (cb) cb(JSON.stringify({ ok: true, score: 41 })); return }
        const i = JSON.parse(q[1]), over = i.stop === true; t += 1 / 60
        cb(JSON.stringify({ ok: true, t: t, me: [2 + t * 8, 0, 8, 0, 0, true, i.hold], rub: -25, rubV: 0, metres: over ? 41 : Math.floor(t * 8), made: 2, things: [[0, 36, 39, 0], [1, 60, 1.1, 0.2]], ev: [], over: over, check: { state: over ? "done" : "", result: { ok: true } } }))
    }
    function answer(n, a, cb) {
        if (dead) return
        if (n === "run") { running(a, cb); return }
        if (n === "command") { const c = JSON.parse(a[0]); said.push(c); if (c.do === "host" || c.do === "join") state_ = "playing"; if (c.do === "leave") state_ = "menu" }
        const r = { ok: true, state: state_, me: 1, host: true, relaysUp: relays, rooms: rooms, board: { status: "online", entries: [] } }
        if (n === "frame" && state_ === "playing") Object.assign(r, { rv: 1, roster: [{ id: 1, name: "Ada", color: 0, hat: 0, wear: [0, 0, 0, 0, 0], ready: false, bot: false }], race: { no: 0, seed: 1, phase: "ready", t: 0, left: 0, racers: [], bots: JSON.parse(a[0]).crew || 0 }, result: [], s: [], ev: [] })
        cb(JSON.stringify(r))
    }
    Component { id: view; Main { anchors.fill: parent; core: all.answer; savedIn: "file:///private/tmp/line-race-menus-" + Date.now() + Math.random() + ".ini" } }
    TestCase {
        name: "Menus"; when: windowShown
        property var g
        function look(i, ok, out) { if (!i.visible || i.opacity === 0) return out; if (ok(i)) out.push(i); for (const c of i.children || []) look(c, ok, out); return out }
        function btn(text) { const l = look(g, i => typeof i.press === "function" && i.text === text, []); compare(l.length, 1, "one button " + text); return l[0] }
        function word(text) { const l = look(g, i => i.text === text && typeof i.press !== "function" && i.elide !== undefined, []); verify(l.length > 0, "the word " + text); return l[0] }
        function tap(i) {                     // it has to be inside the window, and nothing may lie over it
            const p = i.mapToItem(all, 0, 0); verify(p.x >= -4 && p.y >= -4 && p.x + i.width <= all.width + 4 && p.y + i.height <= all.height + 4, "inside: " + (i.text || "")); mouseMove(i, i.width / 2, i.height / 2); mouseClick(i, i.width / 2, i.height / 2); wait(20)
        }
        function page(name) { const wide = look(g, i => i.tab !== undefined && i.pages, [])[0]; if (wide.wide) tap(word(name)); else tap(btn(name)); wait(260); compare(wide.tab, wide.pages.find(p => p[1] === name)[0]) }
        function last() { return all.said[all.said.length - 1] }
        function test_trouble() {             // what the menu says while there is no way to the others, and that it fits
            for (const size of [[1000, 640], [642, 440]]) {
                all.width = size[0]; all.height = size[1]; all.state_ = "menu"; all.relays = 0; all.dead = false; g = view.createObject(all, { patience: 1500, myName: "Ada", made: true, entered: true }); waitForRendering(all)
                const line = () => look(g, i => i.trouble !== undefined && i.line !== undefined, [])[0]
                compare(g.net, "wait"); verify(line().line.startsWith("Looking")); tryCompare(g, "net", "relay", 4000); verify(line().line.startsWith("No way")); verify(line().trouble); compare(g.live.length > 0, true)
                const list = look(g, i => i.cellHeight !== undefined, [])[0]; verify(list.height >= list.cellHeight, "a game still fits: " + list.height)
                all.relays = 1; tryCompare(g, "net", "up", 3000); verify(!line().trouble); all.dead = true; all.relays = 0; g.destroy(); wait(50)
                g = view.createObject(all, { patience: 1500, myName: "Ada", made: true, entered: true }); tryCompare(g, "net", "core", 4000); verify(line().line.startsWith("The online part")); all.dead = false; tryCompare(g, "net", "relay", 2500); g.destroy(); wait(50)
            }
            all.relays = 1
        }
        function test_far_data() { return [{ tag: "large", w: 1000, h: 640 }, { tag: "small", w: 642, h: 440 }] }
        function test_far(d) {                // the High Score Run from the first click to the board
            all.width = d.w; all.height = d.h; all.state_ = "menu"; all.ran = []; all.slow = false; all.counted = true; g = view.createObject(all, { myName: "ada", made: true, entered: true }); waitForRendering(all); wait(300)
            tap(btn("High Score Run")); tryVerify(() => g.racing && g.run.metres > 2); compare(g.strip, undefined); verify(g.scoring)
            keyPress(Qt.Key_D); tryVerify(() => g.me.hold); keyRelease(Qt.Key_D); const j = g.run.jumps; keyClick(Qt.Key_W); tryCompare(g.run, "jumps", j + 1); keyClick(Qt.Key_Return); verify(!g.typing)
            keyClick(Qt.Key_Escape); wait(300); const m = g.run.metres; wait(200); compare(g.run.metres, m); tap(btn("Keep Running")); tryVerify(() => g.run.metres > m)
            keyClick(Qt.Key_Escape); wait(300); tap(btn("Stop Here")); tryVerify(() => !g.racing && g.run.stage === "done", 4000); wait(300)
            compare(g.rec.far, 41); compare(g.run.newBest, true); compare(g.rec.posted, 41); compare(g.run.place, 2); compare(g.run.entries.length, 2); word("41 Metres"); compare(all.ran.filter(x => x === "postScore").length, 1)
            tap(btn("Run Again")); tryVerify(() => g.racing); verify(all.ran.indexOf("abandon") > 0); keyClick(Qt.Key_Escape); wait(300); tap(btn("Stop Here")); tryVerify(() => !g.racing && g.run.stage === "done", 4000)
            compare(all.ran.filter(x => x === "postScore").length, 1); compare(g.run.newBest, false)                            // not better: not sent
            wait(700); all.counted = false; keyClick(Qt.Key_Space); tryVerify(() => g.racing); g.rec = Object.assign({}, g.rec, { far: 5, posted: 5 }); keyClick(Qt.Key_Escape); wait(300); tap(btn("Stop Here")); tryVerify(() => !g.racing && g.run.stage === "done", 4000)
            compare(g.rec.far, 41); compare(g.rec.posted, 5); compare(all.ran.filter(x => x === "postScore").length, 1); all.counted = true       // without a connection it stays here
            page("Leaderboard"); word("Zed"); tap(btn("Races")); tap(btn("High Scores")); page("Play"); tap(btn("Leave")); verify(!g.scoring); compare(g.mode, "menu"); wait(300)
            all.slow = true; tap(btn("High Score Run")); compare(g.run.stage, "wait"); wait(300); verify(!btn("Wait...").usable); tap(btn("Leave")); const n = all.ran.length; all.late(); all.slow = false      // left before the line came
            compare(all.ran[all.ran.length - 1], "abandon"); compare(all.ran.length, n + 1); compare(g.mode, "menu"); g.destroy(); wait(50)
        }
        function test_clicks_data() { return [{ tag: "large", w: 1000, h: 640 }, { tag: "small", w: 642, h: 440 }] }
        function test_clicks(d) {
            all.width = d.w; all.height = d.h; all.state_ = "menu"; all.said = []; g = view.createObject(all); waitForRendering(all)
            // the first screen: no name, no race
            verify(!btn("Start Racing").usable); let f = look(g, i => i.hint === "Your name", [])[0]; tap(f); for (const c of "ada") keyClick(c); compare(g.myName, "ada"); tap(btn("Start Racing")); verify(g.entered)
            // your racer
            page("Racer"); tap(btn("Girl")); verify(g.myWear[0] > 127); compare(btn("Girl").on, true); tap(btn("Boy")); verify(g.myWear[0] < 128)
            const arrows = look(g, i => i.way !== undefined, []); compare(arrows.length, 4); for (const a of arrows) { const was = JSON.stringify(g.myWear); tap(a); verify(JSON.stringify(g.myWear) !== was, "an arrow changes something") }
            const paints = look(g, i => i.index !== undefined && i.mine !== undefined, []); compare(paints.length, 12); for (const q of paints) { tap(q); compare(g.myColor, q.index) }
            const was = JSON.stringify([g.myWear, g.myColor]); for (let i = 0; i < 4; i++) tap(btn("Surprise Me")); verify(JSON.stringify([g.myWear, g.myColor]) !== was)
            // settings
            page("Settings"); for (const [t, v] of [["Off", 0], ["Loud", 0.8], ["Low", 0.35]]) { tap(btn(t)); fuzzyCompare(g.volume, v, 0.01); verify(btn(t).on) }
            const sw = look(g, i => i.hit !== undefined && i.on !== undefined && i.press === undefined, []); compare(sw.length, 2)
            for (const s of sw) { const v = [g.always, g.flashes].join(); tap(s); verify([g.always, g.flashes].join() !== v); tap(s); compare([g.always, g.flashes].join(), v) }
            page("Leaderboard"); word("Best Time")
            // games: a full one does nothing, the others let you in
            page("Play"); tryVerify(() => g.live.length > 2); word("Live Games"); const cells = look(g, i => i.d !== undefined && i.about !== undefined, []), at = n => cells.find(c => c.d.name === n)
            if (at("Bean Street")) { const n = all.said.length; mouseClick(at("Bean Street"), 60, 20); compare(all.said.length, n) }
            tap(at("Thunder Road")); compare(last().do, "join"); compare(last().id, "r0"); tryVerify(() => g.mode === "playing")
            // the room
            tryVerify(() => g.roomName === "Thunder Road"); word("Thunder Road"); wait(700); tap(btn("Ready")); verify(g.ready); tap(btn("Not Yet")); verify(!g.ready)
            const n = g.botCount; tap(btn("+")); compare(g.botCount, n + 1); tap(btn("\u2212")); compare(g.botCount, n); tap(btn("Leave")); compare(last().do, "leave"); tryVerify(() => g.mode === "menu")
            // a room of your own, with a name and without; and the big button
            wait(300); f = look(g, i => (i.hint || "").indexOf("Room name") === 0, [])[0]; tap(f); for (const c of "zed") keyClick(c); tap(btn("New Room")); compare(last().do, "host"); compare(last().title, "zed"); tryVerify(() => g.mode === "playing"); tap(btn("Leave")); tryVerify(() => g.mode === "menu")
            wait(300); tap(btn("New Room")); compare(last().do, "host"); verify(last().title.length > 2); tryVerify(() => g.mode === "playing"); tap(btn("Leave")); tryVerify(() => g.mode === "menu")
            wait(300); tap(btn("Play Now")); compare(last().do, "join"); tryVerify(() => g.mode === "playing"); tap(btn("Leave")); tryVerify(() => g.mode === "menu")
            // back at the first screen
            g.entered = false; wait(100); tap(btn("Change Racer")); tap(btn("Start Racing")); verify(g.entered); g.entered = false; g.destroy(); wait(50)
            g = view.createObject(all); g.myName = "Ada"; g.made = true; wait(100); tap(btn("Play")); verify(g.entered); g.destroy(); wait(50)
        }
    }
}
