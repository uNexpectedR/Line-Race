import QtQuick
import "../ui/qml/rules.mjs" as R
import QtTest
import "../ui/qml"
import "../ui/qml/words.mjs" as W

// Playing alone inside Basecamp: sounds still go to the core
Item {
    width: 1000; height: 620
    property var got: []
    Main {
        id: g; anchors.fill: parent; savedIn: "file:///private/tmp/line-race-alone-" + Date.now() + ".ini"
        core: (m, a, cb) => { if (m === "frame") got.push(JSON.parse(a[0])); cb(JSON.stringify(m === "lobby" ? { state: "menu", relaysUp: 1, rooms: [] } : { ok: true, state: "menu" })) }
        Component.onCompleted: { myName = "Ada"; made = true; entered = true; volume = 0.35 }
    }
    Component { id: other; Main { savedIn: "file:///private/tmp/line-race-other-" + Date.now() + ".ini" } }
    TestCase {
        name: "Alone"; when: windowShown
        function test_board() {               // plain sentences, never the raw text
            const raw = "error: createNode: failed to acquire remote object 'delivery_module' (module not loaded, not published, or transport failure)"
            verify(W.boardLine(true, raw).indexOf("Package Manager") > 0); verify(W.boardLine(true, "error: timeout 0x7f").indexOf("0x7f") < 0)
            for (const x of [raw, "error: timeout", "not available", "starting", "", "online"]) verify(!/error|createNode|delivery_module/.test(W.boardLine(true, x)), x)
            compare(W.boardLine(true, "starting"), "Connecting...")
        }
        function test_light() {               // too slow for two seconds: a lighter picture, and it stays; one short stall changes nothing
            compare(g.light, 0); g.pace(0.2); for (let i = 0; i < 120; i++) g.pace(0.0167); compare(g.light, 0)
            for (let i = 0; i < 200; i++) g.pace(0.04); verify(g.light >= 1); for (let i = 0; i < 400; i++) g.pace(0.04); compare(g.light, 2); verify(g.fine < 1); g.light = 0
        }
        function test_names() {               // your own name for a room, a free one if it's taken, any if you give none
            g.fresh("  My   Room "); compare(g.place_, "My Room"); g.leaveRoom(); g.fresh("Robot Road"); compare(g.place_, "Robot Road 2"); g.leaveRoom()
            g.fresh("\u017d".repeat(24)); compare(g.place_, "\u017d".repeat(14)); g.leaveRoom(); g.fresh("   "); verify(W.PLACES.indexOf(g.place_) >= 0); g.leaveRoom(); compare(g.place_, "")
        }
        function test_rules() {               // own places on the line, warned by late news, nobody aims at who has left
            for (let n = 2; n <= 20; n++) for (let seed = 0; seed < 40; seed++) {
                const w = R.makeWorld(seed, Array.from({ length: n }, (_, i) => ({ id: i + 1, mine: i === 0 })))
                compare(new Set(w.players.map(p => p.x.toFixed(3))).size, n)
            }
            const w = R.makeWorld(5, [1, 2, 3].map(i => ({ id: i, mine: i === 1 }))); w.t = 10; w.players.forEach((p, i) => p.x = 20 + i * 4)
            R.apply(w, 2, "gun", 1, 0, 9.5); verify(w.shots[0].t0 >= 10.4)
            compare(R.aimAt(w, w.players[0]).id, 2); w.players[1].gone = true; compare(R.aimAt(w, w.players[0]).id, 3)
        }
        function state(t, ids, phase, result) {      // what the core would say
            return { state: "playing", me: 1, host: true, rv: t, roster: ids.map(i => ({ id: i, name: ["", "Ada", "Ben"][i] || "Nova", color: i % 9, hat: 0, wear: [0, 0, 0, 0, 0], ready: false, bot: i > 200, racing: true })),
                     race: { no: 7, seed: 5, phase: phase || "run", t: t, left: 0, racers: [1, 2, 201], bots: 1 }, result: result || [], s: [], ev: [] }
        }
        function test_away() {                // the room's name; ten seconds away; somebody leaves; words from outside the picture; how it went
            const all = [1, 2, 201]; g.online(); g.place_ = "Night Shift"; g.handle(state(0, all), 0); compare(g.roomName, "Night Shift"); verify(g.racing)
            const a = g.now - g.t0; g.handle(state(0.1, all), 0); verify(Math.abs(g.now - g.t0 - a) < 0.03); g.handle(state(12, all), 0); fuzzyCompare(g.now - g.t0, 12, 0.01)
            R.by(g.w, 2).x = g.cx + 200; g.heardSay(2, "Over here"); compare(g.news[0].text, "Ben: Over here"); g.handle(state(12.1, [1, 201]), 0); verify(R.by(g.w, 2).gone); verify(!R.by(g.w, 201).gone)
            g.rec = Object.assign({}, g.rec, { best: 60, streak: 1 }); g.handle(state(70, all, "ready", [[1, 58.2], [201, 60.3], [2, 0]]), 0)
            compare(g.last.facts.map(f => f[0] + ": " + f[1]).join("|"), "Ahead Of Nova: 2.1 s|New Best: 58.2 s|In A Row: 2 wins"); compare(g.rec.best, 58.2); g.leaveRoom(); wait(600)
        }
        function test_keys() {                // D runs, W jumps, Space uses the item; the same as the mouse
            wait(600); g.alone(); tryVerify(() => g.myId === 1); g.forceActiveFocus(); g.getReady(); tryVerify(() => g.racing); g.t0 = g.now; g.w.t = 0; tryVerify(() => g.w.t > 0.1)
            keyPress(Qt.Key_D); tryVerify(() => g.me.v > 5, 3000, "D runs"); g.me.item = "spring"; tryVerify(() => g.me.on); keyClick(Qt.Key_W); tryVerify(() => !g.me.on, 1000, "W jumps")
            tryVerify(() => g.me.on, 3000); keyClick(Qt.Key_Space); tryVerify(() => g.me.item !== "spring", 1000, "Space uses it"); keyRelease(Qt.Key_D); tryVerify(() => !g.me.hold, 1000); g.leaveRoom()
        }
        function test_closed() {              // a closed window says goodbye, one in the menu has nobody to say it to
            const said = [], m = other.createObject(g.parent, { core: (n, a, cb) => { if (n === "command") said.push(JSON.parse(a[0]).do); cb(JSON.stringify({ ok: true, state: "playing", relaysUp: 1, rooms: [] })) } })
            m.handle(state(0, [1, 2]), 0); compare(m.mode, "playing"); m.destroy(); tryVerify(() => said.indexOf("leave") >= 0, 1000)
        }
        function test_bots() {                // two games against bots are always there; alone you choose how many run
            compare(g.live.length, 2); verify(g.live.every(r => W.about(r).bots && r.players === 0)); compare(W.about(g.live[0]).line, "3 bots, waiting for you")
            verify(!W.about({ name: "Bean Street", players: 1, info: "ready 3" }).bots); verify(W.about({ name: "Robot Road", players: 1, info: "racing 1" }).bots); verify(!W.about({ name: "Robot Road", players: 2, info: "racing 3" }).bots)
            compare(W.about({ name: "Robot Road", players: 2, info: "racing 1" }).line, "2 racing, 1 bot"); compare(W.about({ name: "X", players: 2, info: "junk" }).line, "2 getting ready")
            g.alone(); tryVerify(() => g.myId === 1 && g.botCount === 3); g.setBots(6); compare(g.botCount, 6); g.setBots(99); compare(g.botCount, 7)
            tryVerify(() => g.roster.length === 8); g.getReady(); tryVerify(() => g.racing); compare(g.w.players.length, 8); g.leaveRoom(); compare(g.crew, -1)
        }
        function test_all() {
            g.alone(); compare(g.solo, true); tryVerify(() => g.myId === 1); got = []
            g.speak("Wait for me!")
            tryVerify(() => got.some(q => q.snd && q.snd.length && q.vol > 0), 2000, "heard"); compare(g.solo, true); compare(g.mode, "playing"); compare(g.words[1].text, "Wait for me!")
            got = []; g.volume = 0; g.speak("Not this"); wait(400); verify(!got.some(q => q.snd && q.snd.length), "sound off")
        }
    }
}
