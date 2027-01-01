import QtQuick

// The words over the runners' heads: names (0), shouts (1) and what people say (2). Places come from draw.mjs
Item {
    id: words
    property var list: []
    property int shown: 0
    onListChanged: {                           // by hand: most of the time only a place changes
        const n = Math.min(all.count, list.length)
        for (let i = 0; i < n; i++) all.itemAt(i).put(list[i])
        for (let i = n; i < shown; i++) all.itemAt(i).visible = false
        shown = n
    }
    Repeater {
        id: all
        model: 44                              // 20 names, 20 voices and a few to spare: nothing is made anew during a race
        Item {
            id: one
            property string text: ""
            property int kind: 0
            property color col: "white"
            property int px: 12
            visible: false
            function put(d) { text = d.text; kind = d.kind; col = d.col; px = d.px; x = d.l; y = d.t; width = d.w; height = d.h; opacity = d.a; visible = true }
            Rectangle { anchors.fill: parent; visible: one.kind === 2; radius: 13; color: "#eefbff" }
            Text {
                anchors.centerIn: parent
                horizontalAlignment: Text.AlignHCenter; textFormat: Text.PlainText
                text: one.text; color: one.kind === 2 ? "#070d26" : one.col
                font.pixelSize: one.px; font.italic: one.kind === 1; font.weight: one.kind === 1 ? Font.Black : one.kind === 2 ? Font.DemiBold : Font.Bold
                lineHeight: 1.05
            }
        }
    }
}
