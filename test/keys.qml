import QtQuick
import QtQuick.Window
import QtTest
import "../ui/qml"

// Keys as a person presses them: qmltestrunner -input keys.qml
Item {
    width: 1000; height: 620
    Main { id: g; anchors.fill: parent; savedIn: "file:///private/tmp/line-race-keys-" + Date.now() + ".ini"; Component.onCompleted: { myName = "Ada"; made = true; volume = 0 } }
    function field(i, hint) { if (i.hint === hint && i.visible) return i; for (const c of i.children || []) { const r = field(c, hint); if (r) return r } return null }
    TestCase {
        name: "Keys"; when: windowShown
        function say(word) { for (const c of word) keyClick(c) }
        function test_all() {
            tryVerify(() => g.width > 0); keyClick(Qt.Key_Return); verify(g.entered, "Enter plays"); verify(!g.ready)
            for (const enter of [Qt.Key_Return, Qt.Key_Enter]) {
                keyClick("t"); verify(g.typing); say("hello"); keyClick(enter)
                verify(!g.typing, "sent and closed"); verify(!g.ready, "Enter did nothing else"); compare(g.words[1].text, "hello")
            }
            keyClick("t"); verify(g.typing); keyClick(Qt.Key_Escape); verify(!g.typing)
            // a name, then Enter: only that
            for (const c of g.children) if (c.tab !== undefined) c.tab = "runner"
            const f = field(g, "Your name"); verify(f); mouseClick(f, 60, 15); say("x"); keyClick(Qt.Key_Return)
            verify(!g.ready); compare(g.myName, "Adax"); verify(!g.typing)
            // in the race: Enter opens, Enter sends, a click closes
            wait(600); g.getReady(); tryVerify(() => g.racing, 5000); g.forceActiveFocus()
            keyClick(Qt.Key_Return); verify(g.typing); say("go"); keyClick(Qt.Key_Return); verify(!g.typing); compare(g.words[1].text, "go")
            keyClick("t"); verify(g.typing); mouseClick(g, 300, 200); verify(!g.typing)
            keyPress(Qt.Key_Right); verify(g.keyHold); keyRelease(Qt.Key_Right); verify(!g.keyHold)
            // typing never stops a runner: with the key held, with the mouse held, and a moment after sending
            const runs = () => g.mouseHold || g.keyHold || g.cruise
            tryVerify(() => g.w.t > 0.3, 6000)
            keyPress(Qt.Key_Right); wait(500); keyClick(Qt.Key_Return); verify(g.typing); keyRelease(Qt.Key_Right); say("run on"); wait(300)
            verify(runs() && g.me.hold && g.me.v > 3, "runs while typing"); keyClick(Qt.Key_Return); verify(!g.typing && runs()); compare(g.words[1].text, "run on")
            tryVerify(() => !runs(), 1500); wait(100)
            mousePress(g, 300, 200); wait(200); keyClick("t"); say("me too"); wait(200); verify(runs() && g.me.hold); keyClick(Qt.Key_Return); wait(1100); verify(g.mouseHold && g.me.hold, "the button is still down")
            mouseRelease(g, 300, 200); wait(50); verify(!runs())
            // standing still, typing doesn't start you
            keyClick("t"); wait(100); verify(!runs()); keyClick(Qt.Key_Escape)
        }
    }
}
