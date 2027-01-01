import QtQuick
import "draw.mjs" as D

// On or off, with one click
Item {
    id: sw
    property bool on: false
    property bool usable: true
    signal hit
    width: 74; height: 34; opacity: usable ? 1 : 0.35
    Slab { anchors { fill: parent; margins: -3 } radius: 9; color: sw.on ? D.CYAN : D.BLUE; opacity: area.containsMouse ? 0.4 : sw.on ? 0.14 : 0; Behavior on opacity { NumberAnimation { duration: 140 } } }
    Slab {
        anchors.fill: parent; color: sw.on ? "#ff135a86" : "#ff0d1a4c"; Behavior on color { ColorAnimation { duration: 140 } }
        border { width: 1.5; color: sw.on ? D.CYAN : D.BLUE }
        Rectangle {
            y: 5; width: 30; height: parent.height - 10; radius: 4; x: sw.on ? parent.width - width - 5 : 5; color: sw.on ? D.CYAN : "#5a76c8"
            Behavior on x { NumberAnimation { duration: 160; easing.type: Easing.OutBack } } Behavior on color { ColorAnimation { duration: 140 } }
        }
    }
    Text { anchors.verticalCenter: parent.verticalCenter; x: sw.on ? 13 : 42; text: sw.on ? "On" : "Off"; color: sw.on ? D.INK : D.QUIET; font { pixelSize: 13; weight: Font.Bold; italic: true } }
    MouseArea { id: area; anchors.fill: parent; hoverEnabled: true; enabled: sw.usable; cursorShape: Qt.PointingHandCursor; onClicked: { let p = sw.parent; while (p && typeof p.snd !== "function") p = p.parent; if (p) p.snd(16, 0.4); sw.hit() } }
}
