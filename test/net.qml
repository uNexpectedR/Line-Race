import QtQuick
import QtQuick.Window
import "../ui/qml"
import "../ui/qml/words.mjs" as W

// The game against a core outside Basecamp (core/test/bridge): qml net.qml -- PORT NAME [auto host|join RACES PICTURE]
// click: everybody clicks the same empty room at the same moment; after each race its host goes away and the others carry on
// auto: a bot plays; it opens or joins a room, runs that many races and says how it went
Window {
    id: win
    readonly property var arg: { const a = Qt.application.arguments; return a.slice(a.indexOf("--") + 1) }
    readonly property bool auto: arg[2] === "auto"
    visible: true; width: 1180; height: 700; title: "Line Race - " + arg[1]
    function send(method, args, answer) {
        if (method === "frame") for (const q of JSON.parse(args[0]).snd || []) sounds[q[0]] = (sounds[q[0]] || 0) + 1
        const x = new XMLHttpRequest(); x.open("POST", "http://127.0.0.1:" + arg[0] + "/" + method)
        x.onreadystatechange = () => { if (x.readyState === XMLHttpRequest.DONE) answer(x.responseText) }
        x.send(args.length ? args[0] : "")
    }
    property int races: 0
    property real worst: 0
    property real sum: 0
    property int n: 0
    property int talked: 0
    property var sounds: ({})                 // how often each one went to the loudspeakers
    property bool shot: false
    property bool asked: false
    Main { id: g; anchors.fill: parent; core: win.send; savedIn: win.arg[2] === "auto" ? "file://" + win.arg[5] + ".ini" : ""; demo: win.auto && (g.racing || win.arg[3] === "join" || (win.arg[3] !== "click" ? g.roster : g.roster.filter(p => !p.bot)).length >= Number(win.arg[6] || 1) - (win.arg[3] === "click" ? (win.races || g.tries ? 1 : 0) : 0)); Component.onCompleted: { entered = win.auto; myName = win.arg[1]; if (win.auto) myColor = win.arg[1].length } }
    Connections { target: g
        function onPhaseChanged() {
            if (!win.auto || g.mode !== "playing" || g.phase !== "ready" || !g.result.length) return
            win.races++
            console.log("Tally", win.races, JSON.stringify(g.result.map(r => [r[0], g.w.tally[r[0]]])))
            console.log(win.arg[1], "race", win.races, JSON.stringify(g.result), "| others jumped", (win.sum / Math.max(1, win.n)).toFixed(2), "m on average, at worst", win.worst.toFixed(1), "| words heard", win.talked)
            if (win.races >= Number(win.arg[4]) || (win.arg[3] === "click" && g.host)) quit.start()
        }
        function onWordsChanged() { win.talked++ }
    }
    Timer { id: quit; interval: 1500; onTriggered: { console.log(win.arg[1], "sounds", JSON.stringify(win.sounds), "board", g.board.status, "| error:", g.error || "none"); Qt.quit() } }
    Timer { interval: 500; repeat: true; running: win.auto
        onTriggered: {
            if (win.arg[3] === "click") { if (!win.asked && g.lobby.relaysUp > 0) { win.asked = true; g.enterRoom("Thunder Road") } }
            else if (win.arg[3] === "bots") {      // the first one opens a game against bots, the others click it while it runs; then two more bots
                if (!win.asked && g.lobby.relaysUp > 0 && (win.arg[1] === "Player1" || g.roomAt("Robot Road"))) { win.asked = true; console.log(win.arg[1], "sees", JSON.stringify(g.live.map(r => r.name + ": " + W.about(r).line))); g.enterRoom("Robot Road") }
                if (g.racing && g.w.t > 10 && g.host && g.crew < 0) g.setBots(5)
            } else if (g.mode === "menu") { if (win.arg[3] === "host") { if (!win.asked) { win.asked = true; g.openRoom("Test Room", false) } } else if (g.rooms.length) g.joinRoom(g.rooms[0].id) }
            if (g.racing && g.w.t > 5) {
                // how far the picture of the others was from what they say now
                for (const p of g.w.players) if (!p.mine && p.last && p.st === "run") { const d = Math.abs(p.ex); win.sum += d; win.n++; win.worst = Math.max(win.worst, d) }
                if (Math.random() < 0.1) g.speak("Hello from " + win.arg[1])
                if (!win.shot && g.w.t > 20 && win.arg[5]) { win.shot = true; g.grabToImage(r => r.saveToFile(win.arg[5])) }
            }
        }
    }
}
