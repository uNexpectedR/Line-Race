import QtQuick
import "draw.mjs" as D

// The first screen. A new player makes a runner here, everybody else is welcomed back
Item {
    id: start
    required property var game
    property bool editing: false
    readonly property bool fresh: !game.made
    readonly property bool make: fresh || editing

    Rectangle { anchors.fill: parent; color: D.DARK; opacity: 0.45 }
    MouseArea { anchors.fill: parent; hoverEnabled: true; acceptedButtons: Qt.AllButtons; onPressed: start.game.forceActiveFocus(); onWheel: w => w.accepted = true }
    Card {
        id: card
        around: !start.make; details: !start.make
        anchors.centerIn: parent
        width: Math.min(parent.width - 32, 860); height: Math.min(parent.height - 32, 600)
        readonly property int m: width < 700 ? 20 : 36

        Item {                                 // make a runner
            visible: start.make
            anchors { fill: parent; margins: card.m; topMargin: 26; bottomMargin: 24 }
            Column {
                id: head
                width: parent.width; spacing: 4
                Text { width: parent.width; horizontalAlignment: Text.AlignHCenter; text: start.fresh ? "Create Your Racer" : "Change Your Racer"; color: D.INK; font { pixelSize: 32; weight: Font.Black; italic: true } }
                Text { visible: card.height > 470; width: parent.width; horizontalAlignment: Text.AlignHCenter; elide: Text.ElideRight; text: "No account, no password. Others see your name and clothes."; color: D.QUIET; font.pixelSize: 15 }
            }
            Loader { active: start.make; anchors { top: head.bottom; topMargin: 14; left: parent.left; right: parent.right; bottom: go.top; bottomMargin: 14 } sourceComponent: Racer { game: start.game } }
            Btn { id: go; anchors { bottom: parent.bottom; horizontalCenter: parent.horizontalCenter } main: true; width: 220; text: "Start Racing"; usable: start.game.myName.trim().length > 0; onHit: start.game.enter() }
            Text { anchors { left: go.right; leftMargin: 18; right: parent.right; verticalCenter: go.verticalCenter } visible: !go.usable; wrapMode: Text.Wrap; text: "First give your racer a name"; color: D.QUIET; font.pixelSize: 15 }
        }

        Item {                                 // welcome back: your name, you, and off you go
            id: back
            visible: !start.make
            anchors.fill: parent
            readonly property bool low: height < 470
            Column {
                id: hello
                anchors { top: parent.top; topMargin: back.low ? 18 : 30; horizontalCenter: parent.horizontalCenter }
                spacing: back.low ? 0 : 4
                Row {
                    anchors.horizontalCenter: parent.horizontalCenter; spacing: 6
                    Canvas { width: 18; height: 23; anchors.verticalCenter: parent.verticalCenter; onPaint: D.flash(getContext("2d"), width, height) }
                    Text { text: "Welcome Back"; color: D.CYAN; font { pixelSize: 17; weight: Font.Bold; italic: true } }
                }
                Text { anchors.horizontalCenter: parent.horizontalCenter; width: Math.min(implicitWidth, back.width - 60); text: start.game.myName; textFormat: Text.PlainText; elide: Text.ElideRight; color: D.INK; font { pixelSize: back.low ? 40 : 58; weight: Font.Black; italic: true } }
                Text {
                    readonly property var r: start.game.rec
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: !r.races ? "Your first race is waiting" : r.races + (r.races === 1 ? " race, " : " races, ") + r.wins + (r.wins === 1 ? " win" : " wins")
                    color: D.QUIET; font.pixelSize: 16
                }
            }
            Stage { game: start.game; anchors { top: hello.bottom; topMargin: 4; bottom: doors.top; bottomMargin: back.low ? 8 : 18; left: parent.left; right: parent.right; leftMargin: 2; rightMargin: 2 } color: "transparent"; border.width: 0; radius: 0 }
            Row {
                id: doors
                anchors { bottom: parent.bottom; bottomMargin: back.low ? 22 : 36; horizontalCenter: parent.horizontalCenter }
                spacing: 14
                Btn { width: 190; height: 50; text: "Change Racer"; onHit: start.editing = true }
                Btn { main: true; width: 200; text: "Play"; onHit: start.game.enter() }
            }
        }
    }
}
