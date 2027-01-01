import QtQuick
import "draw.mjs" as D

// Your runner on one page: a name, boy or girl, hair, outfit, color
Item {
    id: racer
    required property var game
    readonly property bool big: width > 520
    readonly property var wear: game.myWear
    readonly property bool girl: wear[0] > 127
    readonly property int gap: height < 330 ? 8 : 14
    readonly property var hats: { game.rec; return D.HATS.map((h, i) => i).filter(i => game.owns(i)) }
    readonly property var rows: [[0, "Hair"], [1, "Outfit"], [2, "Color"]].concat(hats.length > 2 ? [[3, "Hat"]] : [])      // hats: once you have earned one
    readonly property real rowH: Math.max(24, (Math.min(410, height) - 76 - 2 * gap) / rows.length)      // everything fits, nothing scrolls
    readonly property int outfit: D.OUTFITS.findIndex(o => o.wear[1] === wear[1] && o.wear[4] === wear[3] && o.wear[5] === wear[4])

    function turn(list, now, by) { return list[(Math.max(0, list.indexOf(now)) + by + list.length) % list.length] }
    function put(g, hair, n) {                // boy or girl, haircut, outfit
        const o = D.OUTFITS[n].wear; [(g ? 128 : 0) + hair * 16 + o[0], o[1], o[g ? 3 : 2], o[4], o[5]].forEach((x, i) => game.dress(i, x))
    }
    readonly property int cut: { const l = D.HAIR[girl ? 1 : 0], h = wear[0] >> 4 & 7; return l.indexOf(h) < 0 ? l[0] : h }
    function body(g) { if (g !== girl) put(g, D.HAIR[g ? 1 : 0][0], Math.max(0, outfit)) }
    function change(i, by) {
        if (i === 0) game.dress(0, (wear[0] & 143) + turn(D.HAIR[girl ? 1 : 0], cut, by) * 16)
        else if (i === 1) put(girl, cut, outfit < 0 ? 0 : (outfit + by + D.OUTFITS.length) % D.OUTFITS.length)
        else if (i === 2) game.myColor = (game.myColor + by + 12) % 12
        else game.myHat = turn(hats, game.myHat, by)
    }
    function called(i) { return i === 0 ? D.CUTS[girl ? 1 : 0][D.HAIR[girl ? 1 : 0].indexOf(cut)] : i === 1 ? (outfit < 0 ? "Your Own" : D.OUTFITS[outfit].name) : i === 3 ? D.HATS[hats.indexOf(game.myHat) < 0 ? 0 : game.myHat].name : "" }
    function surprise() {
        const any = n => Math.floor(Math.random() * n), h = D.HAIR[girl ? 1 : 0]
        put(girl, h[any(h.length)], any(D.OUTFITS.length)); game.myColor = any(12)
    }

    component Arrow: Item {
        id: arrow
        property int way: 1
        signal hit
        width: 40; height: Math.min(34, racer.rowH - 6); scale: aa.pressed ? 0.92 : 1; Behavior on scale { NumberAnimation { duration: 90 } }
        Slab { anchors.fill: parent; radius: 4; color: aa.pressed ? "#ff2347b8" : aa.containsMouse ? "#ff1b3a94" : "#ff0d1a4c"; border { width: 1.5; color: aa.containsMouse ? D.CYAN : D.BLUE } Behavior on color { ColorAnimation { duration: 110 } } }
        Canvas {
            anchors.centerIn: parent; width: 12; height: 16
            onPaint: { const c = getContext("2d"), a = arrow.way > 0 ? 3 : 9, b = 12 - a; c.clearRect(0, 0, 12, 16); c.strokeStyle = D.CYAN; c.lineWidth = 2.6; c.lineCap = c.lineJoin = "round"; c.beginPath(); c.moveTo(a, 2); c.lineTo(b, 8); c.lineTo(a, 14); c.stroke() }
        }
        MouseArea { id: aa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: { racer.game.snd(16, 0.4); arrow.hit() } }
    }
    Stage { id: stage; visible: racer.big; game: racer.game; width: Math.min(240, parent.width * 0.38); height: Math.min(410, parent.height) }
    Flickable {
        anchors { fill: parent; leftMargin: racer.big ? stage.width + 24 : 0 }
        clip: true; contentHeight: all.height; boundsBehavior: Flickable.StopAtBounds
        Column {
            id: all
            x: 4; width: Math.min(parent.width - 8, 540); spacing: racer.gap
            Row {
                spacing: 10
                Field { width: (all.width - 10) / 2; hint: "Your name"; most: 16; Component.onCompleted: text = racer.game.myName; onTyped: racer.game.myName = text; onEntered: racer.game.forceActiveFocus() }
                Btn { width: (all.width - 10) / 2; text: "Surprise Me"; onHit: racer.surprise() }
            }
            Row {
                spacing: 10
                Btn { width: (all.width - 10) / 2; text: "Boy"; on: !racer.girl; onHit: racer.body(false) }
                Btn { width: (all.width - 10) / 2; text: "Girl"; on: racer.girl; onHit: racer.body(true) }
            }
            Column {
                width: parent.width
                Repeater {
                    model: racer.rows
                    Item {
                        id: row
                        required property var modelData
                        readonly property int i: modelData[0]
                        width: all.width; height: racer.rowH
                        Rectangle { visible: row.i > 0; width: parent.width; height: 1; color: "#442f62ff" }
                        Text { anchors.verticalCenter: parent.verticalCenter; text: row.modelData[1]; color: D.QUIET; font.pixelSize: 16 }
                        Arrow { id: before; visible: row.i !== 2; x: 88; way: -1; anchors.verticalCenter: parent.verticalCenter; onHit: racer.change(row.i, -1) }
                        Text { anchors { left: before.right; right: next.left; verticalCenter: parent.verticalCenter } horizontalAlignment: Text.AlignHCenter; elide: Text.ElideRight; text: racer.called(row.i); color: D.INK; font { pixelSize: 18; weight: Font.Black; italic: true } }
                        Row {                  // every color at once: one click
                            id: paints
                            visible: row.i === 2; x: 88; anchors.verticalCenter: parent.verticalCenter; spacing: 5
                            Repeater {
                                model: row.i === 2 ? 12 : 0
                                Item {
                                    id: paint
                                    required property int index
                                    readonly property bool mine: racer.game.myColor === index
                                    width: (row.width - 92 - 55) / 12; height: Math.min(34, racer.rowH - 6)
                                    Slab { anchors { fill: parent; margins: paint.mine ? 0 : pa.containsMouse ? 1 : 4 } radius: 3; color: D.COLORS[paint.index]; border { width: paint.mine ? 2.5 : 0; color: "#ffffff" } }
                                    MouseArea { id: pa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: { racer.game.snd(16, 0.4); racer.game.myColor = paint.index } }
                                }
                            }
                        }
                        Arrow { id: next; visible: row.i !== 2; anchors { rightMargin: 4; right: parent.right; verticalCenter: parent.verticalCenter } onHit: racer.change(row.i, 1) }
                    }
                }
            }
        }
    }
}
