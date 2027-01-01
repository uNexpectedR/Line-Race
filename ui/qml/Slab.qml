import QtQuick

// A plate that leans forward, as everything does that wants to be fast. What stands in it leans along
Item {
    id: slab
    property real lean: 0.2
    property alias color: plate.color
    property alias border: plate.border
    property alias gradient: plate.gradient
    property alias radius: plate.radius
    default property alias inside: plate.data
    Rectangle {
        id: plate
        anchors.fill: parent; radius: 6; antialiasing: true
        transform: Matrix4x4 { matrix: Qt.matrix4x4(1, -slab.lean, 0, slab.lean * slab.height / 2, 0, 1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1) }
    }
}
