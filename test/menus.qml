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
    function answer(n, a, cb) {
        if (dead) return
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
