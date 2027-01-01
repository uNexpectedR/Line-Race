import QtQuick
import QtQuick.Window
import "../ui/qml"

// The High Score Run against a core outside Basecamp (core/test/bridge): qml run.qml -- PORT PICTURES [demo]
// A bot runs, pauses once, stands still and is caught; then it starts again and stops by itself. It says how smooth the picture was.
Window {
    id: win
    readonly property var arg: { const a = Qt.application.arguments; return a.slice(a.indexOf("--") + 1) }
    visible: true; width: 1180; height: 700
    function send(method, args, answer) {
        const at = Date.now(), x = new XMLHttpRequest(); x.open("POST", "http://127.0.0.1:" + arg[0] + "/" + method)
        x.onreadystatechange = () => { if (x.readyState === XMLHttpRequest.DONE) { if (method === "run" && args[0] === "frame") { asks++; took += Date.now() - at } else if (method === "run" && args[0] !== "leaderboard") console.log(args[0], x.responseText.slice(0, 150)); if (answer) answer(x.responseText) } }
        x.send(method === "run" ? JSON.stringify(args) : args.length ? args[0] : "")
    }
    property int asks: 0
    property real took: 0
    property int step: 0
    property int frames: 0
    property real worst: 0
    property int rough: 0
    property real lastX: 0
    property real lastT: 0
    function shot(n, then) { g.grabToImage(r => { r.saveToFile(arg[1] + "/run-" + n + ".png"); if (then) then() }) }
    Main { id: g; anchors.fill: parent; core: win.send; savedIn: "file://" + win.arg[1] + "/run.ini"; demo: true; Component.onCompleted: { myName = "Ada"; made = true; entered = true; volume = 0.35 } }
    FrameAnimation { running: true; onTriggered: if (g.racing && g.scoring && !g.menuOpen && g.run.stage === "run" && g.me) {
        const d = Math.abs(g.me.x - win.lastX - g.me.v * (g.w.t - win.lastT)); if (g.w.t > 1 && g.now - win.since > 1 && win.lastT > 0 && g.me.st === "run") { win.frames++; if (d > 0.1) { win.rough++; if (win.rough < 9) console.log("off by", d.toFixed(2), "at", g.w.t.toFixed(2), "v", g.me.v.toFixed(1), "clock moved", (g.w.t - win.lastT).toFixed(3), "picture took", frameTime.toFixed(3)) } win.worst = Math.max(win.worst, d) } win.lastX = g.me.x; win.lastT = g.w.t } else win.lastT = 0 }
    Timer { interval: 200; repeat: true; running: true; onTriggered: {
        const r = g.run
        if (win.step === 0) { win.step = 1; g.highScore(); }
        else if (win.step === 1 && r.stage === "run" && g.w.t > 6.5) { win.step = 2; win.shot("race") }
        else if (win.step === 2 && g.w.t > 9) { win.step = 3; win.paused = r.metres; g.menuOpen = true; later.start() }
        else if (win.step === 4 && !g.racing && r.stage === "done") { win.step = 5; console.log("caught at", r.metres, "m, new best", r.newBest, "counts", r.counts, "place", r.place, "| asked", win.asks, "times,", (win.took / win.asks).toFixed(1), "ms each | picture off by", win.worst.toFixed(2), "m at worst in", win.frames, "pictures,", win.rough, "by more than 0.1"); later.start() }
        else if (win.step === 6) { win.step = -1; win.shot("end", () => { win.step = 7; g.highScore() }) }
        else if (win.step === 4 && g.racing && !win.near && r.behind < 6) { win.near = true; win.shot("near") }
        else if (win.step === 7 && r.stage === "run" && r.metres > 20) { win.step = 8; r.enough() }
        else if (win.step === 8 && r.stage === "done" && !g.racing) { console.log("stopped at", r.metres, "m, new best", r.newBest, "board", JSON.stringify(r.entries.map(e => [e.rank, e.name, e.score]))); Qt.quit() }
    } }
    property int paused: 0
    property bool near: false
    property real since: 0                    // the pause is over
    Timer { id: later; interval: 2500; onTriggered: { if (win.step === 3) { win.shot("pause", () => { console.log("paused at", win.paused, "and after 2.5 s", g.run.metres); g.menuOpen = false; g.run.bot = null; win.since = g.now; win.step = 4 }) } else win.step = 6 } }
}
