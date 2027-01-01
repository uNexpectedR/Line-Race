import QtQuick
import "draw.mjs" as D

// A button. It leans, lights up under the pointer, gives way when pressed and ticks softly
Item {
    id: b
    property string text
    property bool main: false                 // the one filled button of a page
    property bool on: false
    property bool usable: true
    signal hit
    implicitWidth: label.implicitWidth + (main ? 92 : 36); implicitHeight: main ? 50 : 38
    opacity: usable ? 1 : 0.35
    readonly property bool lit: usable && area.containsMouse
    function press() {
        let p = b.parent; while (p && typeof p.snd !== "function") p = p.parent
        if (p) p.snd(16, 0.4)
        b.hit()
    }
    Item {
        anchors.fill: parent
        scale: area.pressed ? 0.95 : 1; Behavior on scale { NumberAnimation { duration: 90; easing.type: Easing.OutBack } }
        Slab {                                // its light
            anchors { fill: parent; margins: -4 } radius: 9; color: b.main ? D.CYAN : D.BLUE
            opacity: b.lit ? (b.main ? 0.42 : 0.5) : 0; Behavior on opacity { NumberAnimation { duration: 140 } }
        }
        Slab {
            visible: !b.main; anchors.fill: parent
            color: area.pressed ? "#ff2347b8" : b.on ? "#ff135a86" : b.lit ? "#ff1b3a94" : "#ff0d1a4c"; Behavior on color { ColorAnimation { duration: 110 } }
            border { width: b.on ? 2 : 1.5; color: b.on ? D.CYAN : b.lit ? "#9db4ff" : D.BLUE }
        }
        Slab {
            visible: b.main; anchors.fill: parent
            gradient: Gradient { orientation: Gradient.Horizontal; GradientStop { position: 0; color: "#7cf3ff" } GradientStop { position: 0.5; color: D.CYAN } GradientStop { position: 1; color: "#3b9dff" } }
            Rectangle { anchors.fill: parent; radius: 6; color: area.pressed ? "#0a3a66" : "#ffffff"; opacity: area.pressed ? 0.25 : b.lit ? 0.22 : 0; Behavior on opacity { NumberAnimation { duration: 110 } } }
            Repeater {                        // speed marks: under the pointer they run
                model: 3
                Rectangle {
                    id: mark
                    required property int index
                    x: parent.width - 42 + index * 11; width: 5; height: parent.height; color: D.DARK; opacity: 0.1 + 0.09 * index
                    SequentialAnimation on opacity { running: b.main && b.lit; loops: Animation.Infinite; alwaysRunToEnd: true; PauseAnimation { duration: 90 * mark.index } NumberAnimation { to: 0.5; duration: 120 } NumberAnimation { to: 0.1 + 0.09 * mark.index; duration: 260 } PauseAnimation { duration: 90 * (3 - mark.index) } }
                }
            }
            Rectangle {                       // a gleam now and then
                id: gleam
                width: 26; height: parent.height; opacity: 0
                gradient: Gradient { orientation: Gradient.Horizontal; GradientStop { position: 0; color: "#00ffffff" } GradientStop { position: 0.5; color: "#ccffffff" } GradientStop { position: 1; color: "#00ffffff" } }
                SequentialAnimation {
                    running: b.main && b.usable && b.visible; loops: Animation.Infinite
                    PauseAnimation { duration: 2600 }
                    ParallelAnimation {
                        NumberAnimation { target: gleam; property: "x"; from: 4; to: b.width - 34; duration: 620; easing.type: Easing.InOutQuad }
                        SequentialAnimation { NumberAnimation { target: gleam; property: "opacity"; to: 0.8; duration: 180 } PauseAnimation { duration: 240 } NumberAnimation { target: gleam; property: "opacity"; to: 0; duration: 200 } }
                    }
                }
            }
        }
        Text {
            id: label
            anchors { centerIn: parent; horizontalCenterOffset: b.main ? -14 : 0 }
            text: b.text; textFormat: Text.PlainText
            color: b.main ? D.DARK : b.on ? "#d6fbff" : D.INK; font { pixelSize: b.main ? 19 : 15; weight: b.main ? Font.Black : Font.Bold; italic: true }
        }
    }
    MouseArea { id: area; anchors.fill: parent; hoverEnabled: true; enabled: b.usable; cursorShape: Qt.PointingHandCursor; onClicked: b.press() }
}
