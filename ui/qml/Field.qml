import QtQuick
import "draw.mjs" as D

// A line to type in
Rectangle {
    id: field
    property alias text: input.text
    property alias most: input.maximumLength
    property string hint
    signal typed
    signal entered
    width: 220; height: 38; color: "transparent"
    Slab { anchors { fill: parent; margins: -4 } radius: 9; color: D.CYAN; opacity: input.activeFocus ? 0.25 : 0; Behavior on opacity { NumberAnimation { duration: 140 } } }
    Slab { anchors.fill: parent; color: "#ff080f30"; border { width: input.activeFocus ? 2 : 1.5; color: input.activeFocus ? D.CYAN : D.BLUE } }
    TextInput {
        id: input
        anchors { fill: parent; leftMargin: 18; rightMargin: 16 }
        verticalAlignment: TextInput.AlignVCenter; clip: true; color: D.INK; font.pixelSize: 15; selectByMouse: true
        onTextEdited: parent.typed()
        function done() { focus = false; parent.entered() }        // as keys: after accepted() Enter would go on to the game
        Keys.onReturnPressed: done()
        Keys.onEnterPressed: done()
    }
    Text { anchors { left: parent.left; leftMargin: 18; right: parent.right; rightMargin: 8; verticalCenter: parent.verticalCenter } elide: Text.ElideRight; visible: !input.text && !input.activeFocus; text: parent.hint; color: D.QUIET; font.pixelSize: 15 }
}
