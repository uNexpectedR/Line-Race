import QtQuick
import "draw.mjs" as D

// The panel everything stands on: night blue, lit at the top and in its corners, with things from the race in it
Rectangle {
    id: card
    radius: 16; border.width: 1.5; border.color: D.BLUE
    gradient: Gradient { GradientStop { position: 0; color: "#f8142463" } GradientStop { position: 0.55; color: "#f80b1436" } GradientStop { position: 1; color: "#f80a1240" } }
    property int menu: 0                      // this much at the left is a menu: nothing is drawn there
    property bool details: true
    property bool around: false               // details on both sides, instead of along the bottom
    Canvas {                                  // racing stripes, painted once
        anchors { fill: parent; margins: 2 } onWidthChanged: requestPaint(); onHeightChanged: requestPaint()
        onPaint: { const c = getContext("2d"); c.clearRect(0, 0, width, height); if (width > 80 && height > 80) D.stripes(c, width, height) }
    }
    Canvas {
        id: things
        anchors { fill: parent; margins: 2 } opacity: 0.42; visible: card.details && (card.around || height > 500)      // no room for them in a small window
        readonly property var look: [width, height, card.menu, card.around]
        onLookChanged: requestPaint(); onPaint: if (width > 80 && height > 80) D.charms(getContext("2d"), width, height, card.menu, card.around)
    }
    Canvas {
        anchors.fill: parent; anchors.margins: -6
        onWidthChanged: requestPaint(); onHeightChanged: requestPaint(); onPaint: if (width > 80 && height > 80) D.corners(getContext("2d"), width, height, 6, card.radius)
    }
}
