import QtCore
import QtQuick
import "rules.mjs" as R
import "draw.mjs" as D
import "words.mjs" as W
import "local.mjs" as Local

// Hold to run, let go to brake, click again quickly to jump, right click or Space for the item.
// This machine moves its own runner (and the bots, when it hosts); the core tells about everybody else.
Item {
    id: root
    // ---- for tests
    property bool demo: false                 // a bot plays you and is always ready
    property bool clocked: true               // false: a test moves the time
    property var core: null                   // function (method, args, answer): instead of Basecamp's
    property string savedIn: ""               // a settings file of its own
    property int localSeed: Math.floor(Math.random() * 100000)

    // ---- you
    Settings {
        id: save
        category: "LineRace"
        location: root.savedIn
        property string name: ""
        property int color: 0
        property int hat: 0
        property int light: 0                 // how light the picture has to be on this machine
        property string outfit: ""            // five numbers, see WEAR in figure.mjs
        property bool dressed: false          // the runner has been made once
        property real volume: 0.35
        property bool always: false
        property bool flashes: true
        property string records: "{}"
    }
    property var rec: Object.assign({ races: 0, wins: 0, streak: 0, bestStreak: 0, best: 0, flat: 0, fall: 0, mean: 0, clean: 0, dodge: 0, runs: 0, far: 0, posted: 0 }, JSON.parse(save.records || "{}"))
    function keep(v) { rec = v; if (!demo) save.records = JSON.stringify(v) }
    property alias myName: save.name
    property alias myColor: save.color
    property alias myHat: save.hat
    property alias made: save.dressed
    readonly property var myWear: { const l = save.outfit.split(",").map(Number); return l.length === 5 && l.every(n => n >= 0 && n < 256) ? l : D.DRESS }
    function dress(part, n) { const l = myWear.slice(); l[part] = n; save.outfit = l.join(",") }
    property bool entered: false              // past the first screen
    function enter() { made = true; entered = true; panelAt = now; forceActiveFocus(); poll() }
    property alias volume: save.volume
    property alias always: save.always
    property alias flashes: save.flashes      // lightning that lights the sky, and the picture that shakes
    function owns(i) { const h = D.HATS[i]; return !h.need || (rec[h.need] || 0) >= h.n }

    // ---- the room, as last told
    readonly property bool hasCore: core !== null || (typeof logos !== "undefined" && logos !== null && typeof logos.callModuleAsync === "function")
    property bool solo: false                 // playing without a network
    readonly property alias run: runs
    readonly property bool scoring: runs.stage !== ""      // alone, as far as you get: see Run.qml
    Run { id: runs; game: root }
    property real coreAt: 0                   // when the core last answered, and when a relay last did
    property real linkAt: 0
    property real begun: Date.now()
    property real clock_: Date.now()
    Timer { interval: 1000; repeat: true; running: root.hasCore && !root.racing; onTriggered: root.clock_ = Date.now() }
    property int patience: 30000              // after that we say what is wrong instead of "Connecting"
    readonly property string net: !hasCore ? "none" : lobby.relaysUp > 0 ? "up" : clock_ - Math.max(begun, coreAt) > patience ? "core" : coreAt > 0 && clock_ - Math.max(begun, linkAt) > patience ? "relay" : "wait"
    property var local: null
    property string mode: "menu"              // menu, joining, playing
    property int myId: 0
    property bool host: false
    property var roster: []
    property var who: ({})
    property int rv: -1
    property int raceNo: 0
    property string phase: "ready"
    property real startsIn: 0                 // seconds until the race starts without the others
    property var result: []
    property bool ready: false
    property string error: ""
    property var lobby: ({ rooms: [], relays: [] })
    property var board: ({ status: "", entries: [] })
    property bool waiting: false              // for the core's answer
    property int botCount: 0                  // bots in the next race
    property int crew: -1                     // how many the host asked for
    readonly property int botMost: Math.min(7, 20 - people().length)
    function setBots(n) { if (!host && !solo) return; crew = Math.max(0, Math.min(botMost, n)); botCount = crew; snd(16, 0.5); if (solo) exchange() }
    property var pendingEv: []
    property var sounds: []
    property var played: ({})                 // when each one was last heard
    property var w: null
    property var me: null
    property var bots: []
    property real t0: 0                       // when the race's clock was 0, in this machine's time
    property real now: 0
    property real cx: 0
    readonly property real cy: -3.6           // the camera only ever moves sideways
    property var dust: []
    property var talk: []
    property var news: []
    property var words: ({})                  // the last thing everybody said, for the ready page
    property bool typing: false
    property bool cruise: false               // who was running when the text box opened runs on, and a moment longer
    onTypingChanged: if (typing) { handsBack.stop(); cruise = racing && (mouseHold || keyHold || cruise) } else handsBack.restart()
    Timer { id: handsBack; interval: 900; onTriggered: root.cruise = false }
    readonly property var quick4: ["Ha ha!", "Wait for me!", "That was you!", "Good race!"]
    property int heard: 0
    property int counted: 0
    property bool mouseHold: false
    property bool keyHold: false
    property bool wantJump: false
    property bool wantUse: false
    property real upAt: -9
    property real sent: -9
    property int place: 0
    property string item: ""
    property var dots: []
    property real dotsAt: -9
    property var shake: [0, 0]
    property int watch: 0                     // whom you look at when you don't run
    property real count: 0                    // countdown
    property bool shout: false                // the big word in the middle
    property real flash: 0
    property real jolt: 0
    property int strike: 0
    property real strikeAt: 4
    property string alarm: ""                 // what would save you now
    property var last: ({ place: 0, of: 0, line: "", awards: [], open: "" })
    readonly property bool racing: phase === "run" && w !== null
    property bool menuOpen: false
    property real panelAt: -9
    readonly property var stateNames: ["run", "fall", "trip", "flat", "up", "done", "zap"]
    property var signs: []
    readonly property var lessons: [
        { x: 9, text: "Hold D or the mouse button to run" }, { x: 27, text: "W or a double click:\njump" },
        { x: 53, text: "Run through the low one,\nor jump for the high one" }, { x: 68, text: "Let go to brake.\nWait until it has come down" },
        { x: 88, text: "The line shakes\nbefore it shoots up" }, { x: 104, text: "Space or right click:\nuse what you carry" },
        { x: 114, text: "Wait until\nit has struck" }
    ]

    // ---- talking to the core
    function call(method, args, cb) {
        const answer = r => {
            let v = r
            for (let i = 0; i < 3 && typeof v === "string"; i++) { try { v = JSON.parse(v) } catch (e) { v = null } }
            if (cb) cb(v && typeof v === "object" ? v : null)
        }
        if (core) core(method, args, answer)
        else logos.callModuleAsync("line_race_core", method, args, answer, 20000)
    }
    function command(c) {
        error = ""
        call("command", [JSON.stringify(c)], r => { if (r && r.ok === false) root.error = r.error || "That didn't work"; root.poll() })
    }
    function poll() {
        if (hasCore) call("lobby", [], r => {
            if (!r) return
            root.coreAt = Date.now(); if (r.relaysUp > 0) root.linkAt = Date.now()
            if (r.relaysUp !== root.lobby.relaysUp || (r.rooms || []).length !== root.lobby.rooms.length) console.log("Line Race: relays", r.relaysUp, "rooms", (r.rooms || []).length)
            root.lobby = r
            if (r.board && JSON.stringify(r.board) !== JSON.stringify(root.board)) root.board = r.board
            if (root.solo) return
            if (r.state) root.setMode(r.state, r.error)
            if (r.error) root.error = r.error
            root.gather()
        })
    }
    // ---- a click on a room holds until you are in it, whatever happens to the room meanwhile
    property string place_: ""                // the name you clicked
    readonly property string roomName: mode !== "playing" ? "" : scoring ? "High Score Run" : solo ? "Playing Alone" : place_ || (lobby.match && lobby.match.title) || ""
    property string wentTo: ""                // the room behind it (its number)
    property var gone: ({})                   // rooms that closed; the list still shows them for some seconds
    property int turn: 0                      // when nobody has the room open: whose turn it is to do so
    property int tries: 0
    property double lostAt: 0
    function people() { return roster.filter(p => !p.bot) }
    function lost() {
        if (wentTo) { const g = Object.assign({}, gone); g[wentTo] = Date.now(); gone = g }
        lostAt = Date.now(); again.restart()
    }
    Timer {
        id: again; interval: 500; repeat: true
        onTriggered: {
            if (root.mode !== "menu" || !root.place_ || root.solo) { stop(); return }
            if (/full|version/.test(root.error) || ++root.tries > 40) { root.place_ = ""; stop(); return }
            const r = root.roomAt(root.place_)
            if (r && r.players < r.max) root.joinRoom(r.id)
            else if (Date.now() - root.lostAt > 600 + root.turn * 3000) root.openRoom(root.place_, false)
        }
    }
    // the same room opened twice at the same moment: the smaller one goes over to the bigger one, and its guests follow
    function gather() {
        const m = lobby.match, n = people().length
        if (!host || racing || mode !== "playing" || !m || !m.id || !place_) return
        const o = rooms.find(r => r.name === m.title && r.id !== m.id && r.players + n <= r.max && (r.players > n || (r.players === n && r.id < m.id)))
        if (o) joinRoom(o.id)
    }
    Timer { interval: root.racing ? 6000 : 1500; repeat: true; running: root.hasCore; triggeredOnStart: true; onTriggered: root.poll() }
    function setMode(m, why) {
        if (mode === m) return
        if (scoring && m !== "playing") runs.stop()
        if (m === "menu" && place_ && !solo && (why || (mode === "playing" && !host))) {
            turn = Math.max(0, people().map(p => p.id).sort((a, b) => a - b).slice(1).indexOf(myId))      // the first number was the host
            lost()
        }
        mode = m
        if (m !== "playing") { roster = []; rv = -1; raceNo = 0; phase = "ready"; w = null; me = null; result = []; ready = false; menuOpen = false; crew = -1; botCount = 0 }
    }
    // rooms with people first, then the quickest line
    readonly property var rooms: (lobby.rooms || []).filter(r => !(Date.now() - (gone[r.id] || 0) < 8000)).sort((a, b) => (a.players >= a.max) - (b.players >= b.max) || b.players - a.players || a.ping - b.ping)
    function roomAt(name) { const l = rooms.filter(r => r.name === name); return l.find(r => r.players < r.max) || l[0] || null }
    property var live: []                     // the list changes only when something in it does: making it anew takes time
    onLiveNowChanged: { const k = l => JSON.stringify(l.map(r => [r.name, r.players, r.max, r.info, r.bots])); if (k(live) !== k(liveNow)) live = liveNow }
    readonly property var liveNow: {          // the games people are in, each name once
        const out = []; for (const r of rooms) if (r.players > 0 && !out.some(o => o.name === r.name)) out.push(roomAt(r.name))
        const free = W.BOT_ROOMS.filter(b => !out.some(o => o.name === b[0])).slice(0, 2).map(b => ({ name: b[0], bots: b[1], players: 0, max: 20 }))
        return out.filter(r => r.players < r.max).concat(free, out.filter(r => r.players >= r.max))      // two against bots are always there
    }
    function enterRoom(name) {
        again.stop()
        if (mode === "playing" && !solo && place_ === name) return
        const r = roomAt(name); if (r && r.players >= r.max) return
        place_ = name; tries = 0; turn = 0
        if (r) joinRoom(r.id); else { openRoom(name, false); ready = W.botsIn(name) >= 0 }      // bots don't let you wait
    }
    function quick() { const r = rooms.find(r => r.players > 0 && r.players < r.max); if (r) enterRoom(r.name); else fresh() }
    function fresh(name) {                    // a room of your own: with the name you give it, else one nobody uses
        const taken = n => !!roomAt(n) || W.botsIn(n) >= 0
        let own = (name || "").replace(/\s+/g, " ").trim(); while (own && encodeURIComponent(own).replace(/%../g, "x").length > 28) own = Array.from(own).slice(0, -1).join("").trim()
        if (own) { let n = own; for (let i = 2; taken(n); i++) n = own + " " + i; enterRoom(n); return }
        const l = W.PLACES.filter(n => !roomAt(n)); enterRoom(l.length ? l[Math.floor(Math.random() * l.length)] : (myName || "Runner") + "'s Room")
    }
    Component.onDestruction: if (hasCore && !solo && mode !== "menu") command({ do: "leave" })      // nobody waits for a closed window
    function online() { if (solo) { solo = false; setMode("menu") } }
    function joinRoom(id) { online(); wentTo = id; command({ do: "join", id: id }) }
    function joinCode(c) { online(); command({ do: "code", code: c.trim() }) }
    function openRoom(title, secret) { online(); wentTo = ""; command({ do: "host", title: title, private: secret, bots: W.botsIn(title) }) }
    function leaveRoom() { place_ = ""; again.stop(); if (solo) online(); else command({ do: "leave" }) }
    function alone() {
        place_ = ""; again.stop(); if (hasCore && !solo && mode !== "menu") command({ do: "leave" })
        setMode("menu"); solo = true; local = Local.makeLocal(localSeed); setMode("playing")
    }
    function highScore() {
        if (!scoring) { place_ = ""; again.stop(); if (hasCore && !solo && mode !== "menu") command({ do: "leave" }); setMode("menu"); solo = true }
        setMode("playing"); phase = "ready"; w = null; result = []; menuOpen = false; error = ""
        roster = [{ id: 1, name: myName || "Runner", color: myColor, hat: owns(myHat) ? myHat : 0, wear: myWear }]; who = { 1: roster[0] }; myId = 1; host = false
        runs.start()
    }
    function beginRun(world) {
        w = world; me = R.by(w, 1); bots = []; signs = rec.runs < 3 ? [{ x: 9, text: "Hold D or the mouse button to run.\nThe eraser is coming!" }] : []
        cleanUp(); counted = 1; t0 = now; cx = me.x - 7; beat = 1 / 60; slow = 0; phase = "run"
    }
    function endRun() { phase = "ready"; menuOpen = false; panelAt = now; mouseHold = keyHold = cruise = false }
    function cleanUp() {
        heard = 0; counted = 4; dust = []; talk = []; news = []; pendingEv = []
        wantJump = wantUse = cruise = false; item = ""; place = 0; flash = jolt = 0; strikeAt = 4; alarm = ""; watch = 0
    }

    function forOthers(e) {                   // what happened to a runner moved here
        const k = R.KINDS.indexOf(e.k); if (k < 0) return
        pendingEv.push([e.who, k, +(e.a || 0).toFixed(2), +(e.b || 0).toFixed(2), +(e.t0 || 0).toFixed(3)])
    }
    function packed(p) { return [p.id, +w.t.toFixed(3), +p.x.toFixed(2), +p.y.toFixed(2), +p.v.toFixed(1), +p.vy.toFixed(1), stateNames.indexOf(p.st), p.on ? 1 : 0, p.hold ? 1 : 0] }

    function exchange() {
        sent = now
        const q = { rv: rv, ready: ready || (always && entered && now - panelAt > 6) || demo, name: myName || "Runner", color: myColor, hat: owns(myHat) ? myHat : 0, wear: myWear, vol: volume }
        if (crew >= 0) q.crew = crew
        if (racing) {
            q.no = raceNo
            if (me) q.me = packed(me)
            q.bots = w.players.filter(p => p.mine && p !== me).map(p => packed(p))
            q.ev = pendingEv; pendingEv = []
        }
        if (sounds.length) { q.snd = sounds; sounds = [] }
        if (solo) {                            // the race is here, the loudspeakers are still the core's
            if (hasCore && q.snd) call("frame", [JSON.stringify({ vol: volume, snd: q.snd })], () => {})
            handle(local(q, now), 0); return
        }
        waiting = true
        const at = now
        call("frame", [JSON.stringify(q)], r => { root.waiting = false; if (r && !root.solo) root.handle(r, (root.now - at) / 2) })
    }

    function handle(r, late) {
        if (r.error) error = r.error
        setMode(r.state || "menu", r.error)
        if (mode !== "playing" || !r.race) return
        myId = r.me; host = !!r.host; startsIn = r.race.left || 0
        if (crew < 0 || !host) botCount = r.race.bots || 0
        if (r.roster) { rv = r.rv === undefined ? -1 : r.rv; roster = r.roster; const m = {}; for (const p of r.roster) m[p.id] = p; who = m }
        for (const c of r.said || []) heardSay(c[0], c[1])
        const est = now - late - r.race.t
        if (r.race.phase === "run") {
            if (r.race.no !== raceNo || phase !== "run") begin(r.race, est)
            else t0 += Math.abs(est - t0) > 0.4 ? est - t0 : Math.max(-0.02, Math.min(0.02, est - t0))      // far off: this window was away
            for (const p of w.players) p.gone = p.id < 200 && !who[p.id]
            for (const s of r.s || []) R.told(w, s[0], [s[1], s[2], s[3], s[4], s[5], stateNames[s[6]] || "run", !!s[7], !!s[8]])
            for (const e of r.ev || []) if (e[0] !== myId) R.apply(w, e[0], R.KINDS[e[1]], e[2], e[3], e[4])
        } else if (phase === "run") finish(r.result || [])
        else if (r.result && !result.length) result = r.result
    }

    function begin(race, est) {
        const mine = i => i === myId || (host && i > 200)
        if (light > 0 && !settled && beat < 0.0175) { light--; }      // it went well: try the finer one again
        beat = 1 / 60; slow = 0; tries = 0; raceNo = race.no; t0 = est; ready = false; menuOpen = false
        w = R.makeWorld(race.seed, race.racers.map(i => ({ id: i, mine: mine(i) })))
        me = R.by(w, myId)
        const soft = rec.races < 5 && race.racers.filter(i => i < 200).length === 1 ? 0.15 : 0      // your first races against bots alone are easier
        bots = race.racers.filter(mine).map((i, k) => R.makeBot(i, i === myId ? 0.93 : 0.92 - (k % 5) * 0.05 - soft, race.seed))
        w.t = Math.max(-3, race.t); cleanUp(); signs = rec.races < 3 ? lessons : []
        cx = (me ? me.x : 2) - 7
        phase = "run"
    }

    function finish(res) {
        result = res
        const of = res.length, at = res.findIndex(r => r[0] === myId) + 1, done = at > 0 && res[at - 1][1] > 0
        const humans = res.filter(r => r[0] < 200).length
        const line = !at ? "" : W.pick(!done ? W.HEAD.none : at === 1 ? (humans > 1 ? W.HEAD.first : W.HEAD.alone) : at === of ? W.HEAD.last : W.HEAD.middle, raceNo)
        const aw = []
        for (const a of W.AWARDS) {
            let best = 0
            for (const id in w.tally) if (!best || w.tally[id][a.k] > w.tally[best][a.k]) best = Number(id)
            if (!best || w.tally[best][a.k] < a.min) continue
            aw.push(W.fill(best === myId ? a.you : a.say, who[best] ? who[best].name : "Somebody", "", w.tally[best][a.k]))
        }
        let open = ""
        const facts = []
        if (done) {                            // how close it was, your best time, wins in a row
            const mine = res[at - 1][1], o = at === 1 ? res[1] : res[at - 2], name = o && who[o[0]] ? who[o[0]].name : ""
            if (o && o[1] && name) facts.push([(at === 1 ? "Ahead Of " : "Behind ") + name, Math.abs(mine - o[1]).toFixed(1) + " s"])
            facts.push(!rec.best || mine < rec.best ? ["New Best", mine.toFixed(1) + " s", true] : ["Your Best", rec.best.toFixed(1) + " s"])
        }
        if (me) {
            const c = w.tally[myId], had = D.HATS.map((h, i) => owns(i)), v = Object.assign({}, rec)
            for (const k of ["fall", "flat", "mean", "dodge"]) v[k] += c[k]
            if (done) { v.races++; v.best = v.best ? Math.min(v.best, res[at - 1][1]) : res[at - 1][1]; if (!c.fall && !c.flat && !c.hit && !c.bonk && !c.shot && !c.zap) v.clean++ }
            if (done && at === 1) { v.wins++; v.streak++; v.bestStreak = Math.max(v.bestStreak, v.streak) } else v.streak = 0
            if (v.streak > 1) facts.push(["In A Row", v.streak + " wins"])
            keep(v)
            D.HATS.forEach((h, i) => { if (!had[i] && owns(i)) open = h.name })
        }
        last = { place: done ? at : 0, of: of, line: line, awards: aw.slice(0, 2), open: open, facts: facts }
        phase = "ready"; ready = false; menuOpen = false; panelAt = now; mouseHold = keyHold = cruise = false
        if (me) snd(done && at === 1 ? 13 : 14, 0.8)
    }

    // ---- talking: typed or one of four
    function speak(text) {
        text = text.trim().slice(0, 80); if (!text) return
        if (solo) heardSay(myId, text); else command({ do: "chat", text: text })
    }
    function heardSay(id, text) {
        talk = talk.filter(b => b.who !== id).concat([{ who: id, text: text, age: 0, chat: true, life: 3 + text.length * 0.05 }])
        const m = Object.assign({}, words); m[id] = { text: text, at: now }; words = m
        const p = racing && w ? R.by(w, id) : null
        if (racing && id !== myId && (!p || p.x < cx - 1 || p.x > cx + width / Math.min(height / 11.5, width / 17))) news = news.slice(-2).concat([{ text: (who[id] ? who[id].name : "Somebody") + ": " + text, age: 0, mine: false }])
        snd(10, 0.5)
    }

    function snd(id, loud, at, pitch) {
        if (volume <= 0 || !hasCore) return
        let l = loud, side = 0
        if (at !== undefined && w) { const d = at - cx - 8; l *= Math.max(0, 1 - Math.abs(d) / 16); side = Math.max(-1, Math.min(1, d / 10)) }
        if (now - (played[id] || -9) < 0.09) return      // twenty at once are one
        if (l > 0.03 && sounds.length < 8) { played[id] = now; sounds.push([id, +l.toFixed(2), +side.toFixed(2), +(pitch || 1).toFixed(2)]) }
    }

    // ---- hands
    function press() {
        if (!racing || menuOpen) return
        if (!me || me.st === "done") { nextWatch(); return }
        if (now - upAt < 0.25) wantJump = true
        mouseHold = true; cruise = false
    }
    function release() { mouseHold = false; upAt = now }
    function nextWatch() {
        const o = R.order(w).filter(p => p !== me && !p.fin)
        if (o.length) watch = o[(o.findIndex(p => p.id === watch) + 1) % o.length].id
    }
    function getReady() {                     // a click left over from the race doesn't count
        if (now - panelAt < 0.5 || phase !== "ready") return
        snd(16, 0.6)
        if (scoring) { if (runs.stage === "done" || runs.stage === "broken") highScore(); return }
        ready = !ready
        if (solo) exchange()
    }

    // ---- time
    function tick(dt) {
        now += dt
        if (scoring) {
            runs.tick(dt)
            if (racing) { if (runs.stage === "run" && !menuOpen) advance(); else t0 += dt }
            if (sounds.length && now - sent > 0.03) { sent = now; call("frame", [JSON.stringify({ vol: volume, snd: sounds })], null); sounds = [] }
        } else if (racing) advance()
        if (mode === "playing" && !scoring) {
            const since = now - sent
            if (solo ? since > 0.05 : !waiting && (since > (racing ? 0.05 : 0.15) || (sounds.length && since > 0.012))) exchange()
        }
        if (w && (racing || now - panelAt < 1.5)) picture(dt)      // behind the menu nothing moves
        if (racing && !menuOpen) pace(dt)
    }

    // ---- how much this machine can do: too slow for two seconds and the picture gets lighter; it stays so for the next time
    property int light: Math.max(0, Math.min(2, save.light))
    readonly property real fine: Screen.devicePixelRatio > 1.4 ? [1, 0.7, 0.5][light] : [1, 0.85, 0.65][light]
    property real beat: 1 / 60                // seconds a picture takes, smoothed
    property real slow: 0
    property bool settled: false              // the finer picture was tried again and was too much
    function pace(dt) {
        if (dt > 0.25) return                 // the window was away
        beat += (dt - beat) * 0.03; slow = beat > 0.0225 ? slow + dt : 0
        if (slow > 2 && light < 2) { light++; slow = 0; beat = 1 / 60; if (save.light > light - 1) settled = true; save.light = light; console.log("Line Race: lighter picture", light) }
    }

    function advance() {
        const T = now - t0, before = w.t
        if (T - w.t > 0.4) w.t = T            // this machine was away: the race went on without you
        while (w.t + R.DT <= T) {
            const inp = {}
            for (const b of bots) inp[b.id] = b.id === myId && !demo ? { hold: mouseHold || keyHold || cruise, jump: wantJump, use: wantUse } : w.t > 0 ? R.botInput(w, b) : { hold: true }
            if (w.t >= 0) wantJump = wantUse = false
            R.step(w, inp)
        }
        const c = Math.max(0, Math.ceil(-w.t))
        if (c < counted) { counted = c; snd(c > 0 ? 11 : 12, 0.6) }
        count = c; shout = w.t < 0.6
        for (const o of w.track.things) {
            if (o.k === "gap" || Math.abs(o.x - cx - 6) > 18) continue
            if (o.k === "stamp" && R.stampH(o, before) > 0 && R.stampH(o, w.t) === 0) {
                snd(15, 0.7, o.x); shudder(o.x, 0.4); puff(o.x - 1, R.ground(o.x), 3, D.INK, 2); puff(o.x + 1, R.ground(o.x), 3, D.INK, 2)
            }
            if (o.k === "wall" && R.wallH(o, before) === 0 && R.wallH(o, w.t) > 0) snd(17, 0.35, o.x, 0.6)
            if (o.k === "storm" && !R.stormOn(o, before) && R.stormOn(o, w.t)) { snd(9, 0.35, o.x); shudder(o.x, 0.3); puff(o.x, 0, 5, D.CYAN, 3) }
        }
    }

    readonly property var noise: ({ jump: [0, 0.6], land: [1, 0.5], fall: [2, 0.9], hit: [3, 0.9], bonk: [4, 0.9], flat: [5, 0.9], boing: [6, 0.9], eraser: [7, 0.8], bump: [8, 0.8], spring: [17, 0.9], fart: [19, 0.9], shot: [3, 0.9], zap: [9, 0.9], dodge: [10, 0.8], got: [10, 0.8], fin: [14, 0.8], no: [16, 0.5] })
    function events(dt) {
        for (; heard < w.ev.length; heard++) {
            const e = w.ev[heard], p = R.by(w, e.who), i = e.who === myId
            if (p && p.mine) forOthers(e)
            const say = W.SHOUT[e.k]
            if (say && (e.k !== "no" || i) && !talk.some(b => b.chat && b.who === e.who)) talk = talk.filter(b => b.who !== e.who).concat([{ who: e.who, text: W.pick(say, e.t * 997 + e.who * 7), age: 0, life: 1.2 }])
            if (noise[e.k] && (i || (e.k !== "jump" && e.k !== "land"))) snd(noise[e.k][0], noise[e.k][1] * (i ? 1 : 0.35), e.x)      // yours, and faintly the others'
            if (e.k === "land" || e.k === "bonk" || e.k === "hit" || e.k === "flat" || e.k === "shot") puff(e.x, e.y, e.k === "land" ? 5 : 10, D.INK, 2)
            if (e.k === "zap") puff(e.x, e.y + 1, 14, D.CYAN, 4)
            if (e.k === "fart") puff(e.x - 0.4, e.y + 0.7, 14, D.STINK, 3)
            if (i && (e.k === "hit" || e.k === "bonk" || e.k === "shot" || e.k === "zap" || e.k === "flat")) jolt = 1
            if (e.k === "got") puff(e.x, e.y + 1, 8, D.COLORS[who[e.who] ? who[e.who].color : 0], 3)
            // who did what to whom: always when it's about you, else only when it's quiet
            const by = e.a, to = e.who
            if (W.NEWS[e.k] && by > 0 && by !== to && (by === myId || to === myId || news.length < 2)) {
                const n = k => who[k] ? who[k].name : "Somebody", set = by === myId ? W.NEWS_BY_YOU : to === myId ? W.NEWS_TO_YOU : W.NEWS
                news = news.slice(-2).concat([{ text: W.fill(W.pick(set[e.k], e.t * 131), n(by), n(to)), age: 0, mine: by === myId || to === myId }])
            }
        }
        for (const g of w.rubbed) if (!g.seen && w.t >= g.t0) { g.seen = true; for (let x = g.a; x < g.b; x += 0.22) puff(x, R.ground(x), 1, D.INK, 1.6) }
        for (const q of w.shots) if (!q.heard && w.t >= q.t0) { q.heard = true; const a = R.by(w, q.by); if (a) snd(18, q.by === myId || q.to === myId ? 0.9 : 0.35, a.x) }
        for (const q of w.bolts) if (!q.heard && w.t >= q.t0) { q.heard = true; snd(20, 0.8, q.x); shudder(q.x, 0.8); puff(q.x, 0, 14, D.CYAN, 4); if (Math.abs(q.x - cx - 6) < 16) flash = Math.max(flash, 0.9) }
        // far lightning now and then, and its thunder a moment later
        flash = Math.max(0, flash - dt * 2.2); jolt = Math.max(0, jolt - dt * 3.5)
        if (w.t > strikeAt) { strike = raceNo * 100 + Math.floor(strikeAt); strikeAt = w.t + 5 + (strike * 7919 % 60) / 10; flash = 1; rumble.restart() }
        for (const p of w.players) if (p.on && !p.hold && p.st === "run" && p.v > 3 && Math.random() < dt * 40) puff(p.x + 0.5, p.y, 1, D.INK, 1.5)
        for (const d of dust) { d.life -= dt; d.vy -= 9 * dt; d.x += d.vx * dt; d.y += d.vy * dt }
        dust = dust.filter(d => d.life > 0)
        for (const b of talk) b.age += dt
        talk = talk.filter(b => b.age < b.life)
        for (const b of news) b.age += dt
        if (news.some(b => b.age >= 3.5)) news = news.filter(b => b.age < 3.5)
    }
    function shudder(x, k) { const d = Math.abs(x - cx - 6); if (d < 14) jolt = Math.max(jolt, k * (1 - d / 14)) }
    Timer { id: rumble; interval: 900; onTriggered: if (root.racing) root.snd(20, 0.28, undefined, 0.7) }
    function puff(x, y, n, col, f) {
        if (dust.length > [150, 60, 0][light]) return
        for (let i = 0; i < n; i++) {
            const l = 0.3 + Math.random() * 0.35
            dust.push({ x: x, y: y + 0.1, vx: (Math.random() - 0.5) * 2 * f, vy: Math.random() * 1.6 * f, r: 0.035 + Math.random() * 0.05, life: l, full: l, col: col })
        }
    }

    function picture(dt) {
        events(dt)
        const o = R.order(w)
        let eye = me && (me.st !== "done" || me.stT < 1.5) ? me : null
        if (!eye) {
            eye = R.by(w, watch)
            if (!eye || eye.fin) eye = o.find(p => !p.fin) || me || o[0]
            if (racing && eye !== me) watch = eye.id
        }
        const far = eye.x - 5.2 - eye.v * 0.12 - (scoring ? 3.2 * Math.max(0, Math.min(1, (13 - runs.behind) / 5)) : 0)      // you see the eraser coming
        if (Math.abs(far - cx) > 40) cx = far
        cx += (far - cx) * (1 - Math.exp(-dt * 7))
        let warn = ""
        if (me && me.st === "run" && racing) {
            for (const q of w.shots) if (q.to === myId && w.t < q.t0) warn = q.up ? "Safe!" : "Jump!"
            for (const q of w.bolts) if (q.by !== myId && w.t < q.t0 && Math.abs(me.x + me.v * (q.t0 - w.t) - q.x) < R.ZONE + 0.5) warn = "Brake!"
        }
        alarm = warn
        place = me ? o.indexOf(me) + 1 : 0
        item = me ? me.item : ""
        if (Math.abs(now - dotsAt) > 0.1) { dotsAt = now; dots = w.players.map(p => ({ id: p.id, at: Math.max(0, Math.min(1, p.x / R.LEN)) })) }
        const j = flashes ? jolt * jolt * 0.13 : 0
        shake = [j * Math.sin(now * 83), j * Math.sin(now * 97)]
        crowd.show(me ? myId : 0, canvas.px, cx + shake[0], cy + shake[1])
        canvas.requestPaint()
    }

    Component.onCompleted: { if (demo) entered = true; if (!hasCore) alone() }
    FrameAnimation { running: root.clocked && root.visible; onTriggered: root.tick(Math.min(frameTime, 1)) }

    // ---- the picture
    Back {
        anchors.fill: parent; at: root.cx * canvas.px; floor: Math.round(height + root.cy * canvas.px)
        flash: root.flashes ? root.flash : 0; strike: root.strike
    }
    Crowd { id: crowd; anchors.fill: parent; w: root.w; who: root.who; fine: root.fine; most: [7, 4, 3][root.light] }
    Canvas {
        id: canvas
        width: Math.ceil(root.width * root.fine); height: Math.ceil(root.height * root.fine); scale: 1 / root.fine; transformOrigin: Item.TopLeft
        readonly property real px: Math.min(root.height / 11.5, root.width / 17)
        onPaint: {
            const c = getContext("2d")
            if (root.w) {
                const o = { S: px, w: root.width, h: root.height, fine: root.fine, crowd: true, cx: root.cx + root.shake[0], cy: root.cy + root.shake[1], me: root.me ? root.myId : 0, who: root.who,
                            signs: root.signs, dust: root.dust, talk: root.talk }
                D.world(c, root.w, o); labels.list = o.out
            }
            else c.clearRect(0, 0, width, height)
        }
        Connections { target: root; function onWChanged() { canvas.requestPaint() } }
    }
    Words { id: labels; anchors.fill: parent; visible: root.racing }
    MouseArea {
        anchors.fill: parent
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        onPressed: m => { root.typing = false; root.forceActiveFocus(); if (m.button === Qt.RightButton) root.wantUse = true; else root.press() }
        onReleased: m => { if (m.button === Qt.LeftButton) root.release() }
        onCanceled: root.release()
    }
    focus: true
    Keys.onPressed: e => {
        if (e.isAutoRepeat) { e.accepted = true; return }
        const k = e.key
        if (!root.entered) { if ((k === Qt.Key_Return || k === Qt.Key_Enter || k === Qt.Key_Space) && root.made) root.enter(); e.accepted = true; return }
        if (k === Qt.Key_Escape) { if (root.racing) root.menuOpen = !root.menuOpen }
        else if (!root.racing && root.mode === "playing" && (k === Qt.Key_Space || k === Qt.Key_Return || k === Qt.Key_Enter)) root.getReady()
        else if (root.mode === "playing" && !root.scoring && (k === Qt.Key_T || ((k === Qt.Key_Return || k === Qt.Key_Enter) && root.racing))) root.typing = true
        else if (root.mode === "playing" && !root.scoring && k >= Qt.Key_1 && k <= Qt.Key_4) root.speak(root.quick4[k - Qt.Key_1])
        else if (k === Qt.Key_Right || k === Qt.Key_D) { root.keyHold = true; root.cruise = false }
        else if (k === Qt.Key_Up || k === Qt.Key_W) root.wantJump = true
        else if (k === Qt.Key_Space) root.wantUse = true
        else return
        e.accepted = true
    }
    Keys.onReleased: e => { if (!e.isAutoRepeat && (e.key === Qt.Key_Right || e.key === Qt.Key_D)) root.keyHold = false }
    onActiveFocusChanged: if (!activeFocus && !typing) { keyHold = false; mouseHold = false }

    // ---- while the race is on
    Item {
        anchors.fill: parent
        visible: root.racing
        Text {                                // where you are
            anchors { horizontalCenter: parent.horizontalCenter; top: parent.top; topMargin: 5 }
            width: Math.min(implicitWidth, parent.width * 0.5); elide: Text.ElideRight
            text: root.roomName; textFormat: Text.PlainText; color: D.CYAN; font.pixelSize: 15; font.weight: Font.Bold
        }
        Item {
            id: strip
            visible: !root.scoring
            anchors { top: parent.top; topMargin: 32; horizontalCenter: parent.horizontalCenter }
            width: parent.width * 0.5; height: 20
            Rectangle { width: parent.width; height: 3; radius: 2; y: 9; color: D.BLUE }
            Rectangle { x: parent.width - 2; width: 3; height: 18; color: D.CYAN }
            Repeater {
                model: root.w ? root.w.players.length : 0
                Rectangle {
                    required property int index
                    readonly property var d: root.dots[index] || ({ id: 0, at: 0 })
                    readonly property bool mine: d.id === root.myId
                    width: mine ? 18 : 12; height: width; radius: width / 2; y: 10 - height / 2; z: mine ? 1 : 0
                    x: d.at * strip.width - width / 2
                    color: D.COLORS[root.who[d.id] ? root.who[d.id].color : 0]; border.width: 2; border.color: mine ? D.INK : D.DARK
                }
            }
        }
        Text {
            anchors { left: parent.left; top: parent.top; leftMargin: 28; topMargin: 14 }
            visible: !root.scoring
            text: !root.place ? "Watching" : root.place + (root.place > 3 ? "th" : ["", "st", "nd", "rd"][root.place])      // never more than 20
            color: root.place === 1 ? D.CYAN : D.INK; font.pixelSize: root.place ? 40 : 26; font.weight: Font.Black
        }
        Column {                              // the High Score Run: how far, and how near the eraser is
            visible: root.scoring
            anchors { left: parent.left; top: parent.top; leftMargin: 28; topMargin: 12 }
            Text { text: runs.metres + " m"; color: root.rec.far > 0 && runs.metres > root.rec.far ? "#ffd84d" : D.INK; font.pixelSize: 40; font.weight: Font.Black }
            Text { visible: root.rec.far > 0; text: runs.metres > root.rec.far ? "New best" : "Best " + root.rec.far + " m"; color: D.QUIET; font.pixelSize: 16; font.weight: Font.DemiBold }
        }
        Text {
            visible: root.scoring && runs.stage === "run" && runs.behind < 30
            anchors { right: parent.right; top: parent.top; rightMargin: 28; topMargin: 20 }
            text: "Eraser " + Math.max(0, Math.round(runs.behind)) + " m"; color: runs.behind < 9 ? D.HOT : D.QUIET; font.pixelSize: runs.behind < 9 ? 26 : 18; font.weight: Font.Black
        }
        Column {
            anchors { horizontalCenter: parent.horizontalCenter; top: strip.bottom; topMargin: 14 }
            spacing: 2
            Repeater {
                model: root.news
                Text {
                    required property var modelData
                    anchors.horizontalCenter: parent.horizontalCenter
                    width: Math.min(implicitWidth, root.width - 40); elide: Text.ElideRight
                    text: modelData.text; textFormat: Text.PlainText; color: modelData.mine ? D.CYAN : D.INK; font.pixelSize: 17; font.weight: Font.DemiBold
                }
            }
        }
        Text {
            anchors.centerIn: parent; anchors.verticalCenterOffset: -parent.height * 0.1
            visible: root.shout
            text: root.count > 0 ? root.count : "Run!"
            color: D.CYAN; font.pixelSize: 110; font.weight: Font.Black
        }
        Text {
            anchors { horizontalCenter: parent.horizontalCenter; top: parent.top; topMargin: parent.height * 0.24 }
            visible: root.alarm !== ""; text: root.alarm
            color: D.HOT; font.pixelSize: 54; font.weight: Font.Black
        }
        // the controls, always there, small enough not to be in the way
        Row {
            id: keys
            anchors { bottom: parent.bottom; bottomMargin: 10; horizontalCenter: parent.horizontalCenter }
            spacing: 16; transformOrigin: Item.Bottom; scale: Math.min(1, (parent.width - 24) / Math.max(1, implicitWidth))
            Repeater {
                model: root.scoring ? [["D", "Run"], ["Let go", "Brake"], ["W", "Jump"], ["Esc", "Pause"]] : root.watch > 0 || !root.me ? [["Enter", "Chat"], ["Esc", "Menu"]]
                    : [["D", "Run"], ["Let go", "Brake"], ["W", "Jump"], ["Space", "Item"], ["Enter", "Chat"], ["Esc", "Menu"]]
                Row {
                    required property var modelData
                    spacing: 6
                    Rectangle {
                        width: cap.implicitWidth + 14; height: 22; radius: 6; color: "#c00b1436"; border.width: 1; border.color: D.BLUE
                        Text { id: cap; anchors.centerIn: parent; text: modelData[0]; color: D.INK; font.pixelSize: 12; font.weight: Font.Bold }
                    }
                    Text { anchors.verticalCenter: parent.verticalCenter; text: modelData[1]; color: D.QUIET; font.pixelSize: 13 }
                }
            }
        }
        // what you carry, and the key that uses it: it jumps out big where you picked it up and settles down here
        Rectangle {
            id: dock
            property string kind: ""                    // stays while it fades
            property real grow: 1                       // 0: just picked up
            readonly property bool full: root.item !== "" && root.me !== null && root.me.st !== "done"
            anchors { bottom: parent.bottom; bottomMargin: 44; horizontalCenter: parent.horizontalCenter }
            width: inside.width + 28; height: 84; radius: 16
            color: "#f00b1436"; border.width: 2.5; border.color: D.CYAN
            opacity: full ? 1 : 0; visible: opacity > 0
            Behavior on opacity { NumberAnimation { duration: 140 } }
            Connections { target: root; function onItemChanged() { if (root.item) { dock.kind = root.item; dock.grow = 0; popup.restart() } } }
            NumberAnimation { id: popup; target: dock; property: "grow"; from: 0; to: 1; duration: 620; easing.type: Easing.InOutCubic }
            Rectangle {                                 // its light, breathing
                anchors { fill: parent; margins: -6 } z: -1; radius: 22; color: "transparent"; border.width: 6; border.color: D.CYAN
                SequentialAnimation on opacity { running: dock.full; loops: Animation.Infinite; NumberAnimation { from: 0.1; to: 0.45; duration: 500 } NumberAnimation { from: 0.45; to: 0.1; duration: 500 } }
            }
            Row {
                id: inside
                anchors { left: parent.left; leftMargin: 14; verticalCenter: parent.verticalCenter }
                spacing: 16
                Item {
                    width: 60; height: 60
                    Rectangle { anchors.fill: parent; radius: 12; color: "#332f62ff" }
                    Canvas {
                        id: big
                        width: 200; height: 200; x: -70; y: -70 - (1 - dock.grow) * root.height * 0.62; scale: 0.32 + (1 - dock.grow) * 0.68
                        property string kind: dock.kind
                        onKindChanged: requestPaint()
                        onPaint: { const c = getContext("2d"); c.clearRect(0, 0, width, height); if (kind) D.icon(c, kind, 100, 100, 66) }
                    }
                }
                Column {
                    anchors.verticalCenter: parent.verticalCenter; spacing: 1
                    Text { text: dock.kind ? D.ITEMS[dock.kind][0] : ""; color: D.INK; font.pixelSize: 24; font.weight: Font.Black }
                    Text { text: dock.kind ? D.ITEMS[dock.kind][2] : ""; color: D.QUIET; font.pixelSize: 14 }
                }
                Column {
                    anchors.verticalCenter: parent.verticalCenter; spacing: 4
                    Rectangle { width: 132; height: 36; radius: 8; color: D.CYAN; Rectangle { anchors { left: parent.left; right: parent.right; bottom: parent.bottom } height: 5; radius: 3; color: "#1a9fbb" } Text { anchors { centerIn: parent; verticalCenterOffset: -2 } text: "Space"; color: D.DARK; font.pixelSize: 17; font.weight: Font.Black } }
                }
            }
        }
        Text {
            anchors { bottom: parent.bottom; bottomMargin: 46; horizontalCenter: parent.horizontalCenter }
            visible: root.watch > 0
            text: (root.me ? "You're in! " : "You run in the next race. ") + "Watching " + (root.who[root.watch] ? root.who[root.watch].name : "somebody") + ". Click for the next runner"
            textFormat: Text.PlainText; color: D.INK; font.pixelSize: 17; font.weight: Font.DemiBold
        }
    }
    Rectangle {
        id: box
        visible: root.typing && root.mode === "playing"
        anchors { bottom: parent.bottom; bottomMargin: 60; horizontalCenter: parent.horizontalCenter }
        z: 5; width: Math.min(440, parent.width - 40); height: 44; radius: 12; color: D.PANEL; border.width: 2; border.color: D.CYAN
        onVisibleChanged: if (visible) { say.text = ""; say.forceActiveFocus() } else root.forceActiveFocus()
        TextInput {
            id: say
            anchors { fill: parent; leftMargin: 20; rightMargin: 20 }
            verticalAlignment: TextInput.AlignVCenter; clip: true; color: D.INK; font.pixelSize: 17; maximumLength: 80
            // taken here as keys: Enter goes on to the game after accepted(), and would open the box again
            function send() { root.speak(text); root.typing = false }
            Keys.onReturnPressed: send()
            Keys.onEnterPressed: send()
            Keys.onEscapePressed: root.typing = false
        }
        Text { anchors { left: parent.left; leftMargin: 20; verticalCenter: parent.verticalCenter } visible: !say.text; text: "Say something. Enter sends it"; color: D.QUIET; font.pixelSize: 17 }
    }
    Lobby { game: root; anchors.fill: parent; visible: root.entered && (root.menuOpen || !root.racing) }
    Start { game: root; anchors.fill: parent; visible: !root.entered }
}
