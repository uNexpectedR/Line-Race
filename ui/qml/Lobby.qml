import QtQuick
import "draw.mjs" as D
import "words.mjs" as W

// Everything around the races: four pages, and nothing on them that isn't needed.
// Play is the list of games, or the room you are in.
Item {
    id: lobby
    required property var game
    readonly property bool inRoom: game.mode === "playing"
    readonly property bool wide: card.width >= 720
    readonly property bool low: card.height < 480             // a small window: less air, fewer pictures
    property string tab: "play"
    onInRoomChanged: tab = "play"
    onVisibleChanged: if (visible && inRoom) tab = "play"
    readonly property var pages: [["play", "Play"], ["runner", "Racer"], ["board", "Leaderboard"], ["settings", "Settings"]]
    function show(name) { tab = name; game.poll() }

    component Say: Text { color: D.INK; font.pixelSize: 15; textFormat: Text.PlainText }
    component Part: Text { color: "#6f95ff"; font.pixelSize: 13; font.weight: Font.Bold }
    component Page: Item {
        id: page
        property string name
        property string title
        property string line
        property string room: ""                                      // where you are, top right
        property bool trouble: false
        readonly property real below: head.height + (lobby.low ? 10 : 16)                // where its own things begin
        property bool here: true
        visible: here && lobby.tab === name
        onVisibleChanged: if (visible) { come.restart(); draw.restart() }
        transform: Translate { id: slide }
        ParallelAnimation { id: come; NumberAnimation { target: page; property: "opacity"; from: 0; to: 1; duration: 170 } NumberAnimation { target: slide; property: "x"; from: 26; to: 0; duration: 240; easing.type: Easing.OutCubic } }
        anchors { fill: parent; leftMargin: lobby.wide ? 228 : 20; rightMargin: lobby.wide ? 32 : 20; topMargin: lobby.wide ? 28 : 66; bottomMargin: 24 }
        property real drawn: 0
        SequentialAnimation { id: draw; PropertyAction { target: page; property: "drawn"; value: 0 } NumberAnimation { target: page; property: "drawn"; to: 1; duration: 420; easing.type: Easing.OutCubic } }
        Item {
            visible: page.room !== ""
            anchors { right: parent.right; rightMargin: 4; top: parent.top; topMargin: 4 }
            width: Math.min(roomText.implicitWidth + 34, parent.width * 0.5); height: 32
            Slab { anchors.fill: parent; color: "#ff13225c"; border { width: 1.5; color: D.CYAN } }
            Text { id: roomText; anchors.centerIn: parent; width: Math.min(implicitWidth, parent.width - 30); elide: Text.ElideRight; textFormat: Text.PlainText; text: page.room; color: D.CYAN; font { pixelSize: 15; weight: Font.Bold; italic: true } }
        }
        Column {
            id: head
            width: parent.width; spacing: 3
            Text { text: page.title; color: D.INK; font { pixelSize: lobby.low ? 28 : 34; weight: Font.Black; italic: true } }
            Text { width: parent.width; wrapMode: Text.Wrap; textFormat: Text.PlainText; text: page.line; color: page.trouble ? "#ffb35c" : D.QUIET; font.pixelSize: 15 }
            Item {                            // the line: it draws itself when a page opens, and a light runs along it
                width: parent.width; height: lobby.low ? 10 : 16
                Rectangle { anchors.bottom: parent.bottom; anchors.bottomMargin: -1; width: parent.width * page.drawn; height: 6; radius: 3; gradient: Gradient { orientation: Gradient.Horizontal; GradientStop { position: 0; color: "#552f62ff" } GradientStop { position: 1; color: "#002f62ff" } } }
                Rectangle { anchors.bottom: parent.bottom; anchors.bottomMargin: 1; width: parent.width * page.drawn; height: 2; gradient: Gradient { orientation: Gradient.Horizontal; GradientStop { position: 0; color: "#eefbff" } GradientStop { position: 0.12; color: D.CYAN } GradientStop { position: 0.6; color: "#882f62ff" } GradientStop { position: 1; color: "#002f62ff" } } }
                Rectangle {
                    id: spark
                    anchors.bottom: parent.bottom; width: 60; height: 4; radius: 2; opacity: 0
                    gradient: Gradient { orientation: Gradient.Horizontal; GradientStop { position: 0; color: "#0035e4ff" } GradientStop { position: 1; color: "#ffffffff" } }
                    SequentialAnimation {
                        running: page.visible; loops: Animation.Infinite
                        PauseAnimation { duration: 500 }
                        ParallelAnimation { NumberAnimation { target: spark; property: "x"; from: 0; to: page.width * 0.8; duration: 900; easing.type: Easing.InQuad } SequentialAnimation { NumberAnimation { target: spark; property: "opacity"; to: 1; duration: 150 } NumberAnimation { target: spark; property: "opacity"; to: 0; duration: 750 } } }
                        PauseAnimation { duration: 3400 }
                    }
                }
            }
        }
    }
    component Game: Item {                    // a live game: a click and you are in
        id: cell
        property var d
        readonly property bool full: d.players >= d.max
        readonly property var about: W.about(d)
        readonly property color light: D.lightOf(d.name)
        readonly property bool lit: ra.containsMouse && !full
        readonly property int door: width < 340 ? 44 : 92      // the button; in a small window only an arrow
        height: 60
        Item {
            width: parent.width; height: parent.height; x: cell.lit ? 5 : 0; Behavior on x { NumberAnimation { duration: 130; easing.type: Easing.OutCubic } }
            opacity: cell.full ? 0.5 : 1
            Slab { anchors { fill: parent; margins: -4 } radius: 9; color: cell.light; opacity: cell.lit ? 0.3 : 0; Behavior on opacity { NumberAnimation { duration: 130 } } }
            Slab {
                anchors.fill: parent; color: ra.pressed ? "#ff1f3f9a" : cell.lit ? "#ff18307c" : "#ff101d55"; Behavior on color { ColorAnimation { duration: 110 } }
                border { width: 1.5; color: cell.lit ? cell.light : "#ff2a4fc4" }
                Rectangle { x: 1.5; y: 1.5; width: 54; height: parent.height - 3; radius: 5; color: cell.light; opacity: 0.16 }
                Rectangle { x: 1.5; y: 1.5; width: 4; height: parent.height - 3; radius: 2; color: cell.light }
                Rectangle { x: 60; y: parent.height - 7; width: parent.width - 72 - cell.door; height: 3; radius: 1.5; color: "#332f62ff" }      // how full it is
                Rectangle { x: 60; y: parent.height - 7; width: (parent.width - 72 - cell.door) * Math.min(1, cell.d.players / cell.d.max); height: 3; radius: 1.5; color: cell.light }
            }
            Canvas { visible: D.hasSign(cell.d.name); x: 12; anchors.verticalCenter: parent.verticalCenter; width: 38; height: 38; readonly property string name: cell.d.name; onNameChanged: requestPaint(); onPaint: D.roomSign(getContext("2d"), name, 38) }
            Text { visible: !D.hasSign(cell.d.name); x: 12; width: 38; horizontalAlignment: Text.AlignHCenter; anchors.verticalCenter: parent.verticalCenter; text: Array.from(cell.d.name)[0].toUpperCase(); textFormat: Text.PlainText; color: cell.light; font { pixelSize: 26; weight: Font.Black; italic: true } }
            Say { x: 66; y: 7; width: parent.width - 78 - cell.door; elide: Text.ElideRight; text: cell.d.name; font { pixelSize: 17; weight: Font.Black; italic: true } }
            Item {                            // who is in it
                id: tag
                x: 63; y: 30; width: tt.implicitWidth + 18; height: 17
                Slab { anchors.fill: parent; radius: 3; color: cell.about.bots ? "#442f62ff" : "#44ff5c8a"; border { width: 1; color: cell.about.bots ? "#6f95ff" : "#ff7fa8" } }
                Text { id: tt; anchors.centerIn: parent; text: cell.about.bots ? "Bots" : "People"; color: cell.about.bots ? "#c6d5ff" : "#ffd0de"; font { pixelSize: 11; weight: Font.Bold; italic: true } }
            }
            Say { anchors { left: tag.right; leftMargin: 8; right: parent.right; rightMargin: 10 + cell.door; verticalCenter: tag.verticalCenter } elide: Text.ElideRight; text: cell.width < 350 ? cell.about.short : cell.about.line; color: D.QUIET; font.pixelSize: 13 }
            Item {
                anchors { right: parent.right; rightMargin: 14; verticalCenter: parent.verticalCenter } width: cell.door - 14; height: 36
                Slab { visible: !cell.full; anchors.fill: parent; gradient: Gradient { orientation: Gradient.Horizontal; GradientStop { position: 0; color: cell.lit ? "#c9f9ff" : "#7cf3ff" } GradientStop { position: 1; color: cell.lit ? "#7af0ff" : D.CYAN } } }
                Text { anchors.centerIn: parent; text: cell.full ? (cell.door < 60 ? "" : "Full") : cell.door < 60 ? "\u203a" : "Join"; color: cell.full ? D.QUIET : D.DARK; font { pixelSize: cell.door < 60 ? 24 : 15; weight: Font.Black; italic: true } }
            }
        }
        MouseArea { id: ra; anchors.fill: parent; hoverEnabled: true; enabled: !cell.full; cursorShape: Qt.PointingHandCursor; onClicked: { lobby.game.snd(16, 0.4); lobby.game.enterRoom(cell.d.name); lobby.game.forceActiveFocus() } }
    }
    component Scores: Item {                   // a board's list, or why it is empty
        id: scores
        property var g
        property bool far: false               // the High Score Run's: metres and time instead of points and wins
        property var entries: []
        property string status: ""
        Say { y: 7; width: parent.width; wrapMode: Text.Wrap; visible: !scores.entries.length; color: D.QUIET; text: W.boardLine(scores.g.hasCore, scores.status, scores.far) }
        ListView {
            id: bl
            anchors.fill: parent
            clip: true; boundsBehavior: Flickable.StopAtBounds
            model: scores.entries
            delegate: Item {
                id: br
                required property var modelData
                readonly property string medal: ["", "#ffd84d", "#d5e2ff", "#ffab70"][modelData.rank] || ""
                width: bl.width; height: 38
                Slab { visible: br.modelData.mine; anchors { fill: parent; margins: 1; leftMargin: 4; rightMargin: 4 } radius: 4; gradient: Gradient { orientation: Gradient.Horizontal; GradientStop { position: 0; color: "#6635e4ff" } GradientStop { position: 1; color: "#112f62ff" } } }
                Slab { visible: br.medal !== ""; x: 5; width: 30; height: 26; anchors.verticalCenter: parent.verticalCenter; radius: 4; color: br.medal || "transparent" }
                Say { x: 5; width: 30; horizontalAlignment: Text.AlignHCenter; anchors.verticalCenter: parent.verticalCenter; text: br.modelData.rank; color: br.medal ? D.DARK : D.QUIET; font { weight: Font.Black; italic: true } }
                Say { x: 46; width: parent.width - 220; elide: Text.ElideRight; anchors.verticalCenter: parent.verticalCenter; text: br.modelData.name + (br.modelData.mine ? " (you)" : ""); font.pixelSize: 16; font.weight: Font.Bold }
                Say { anchors { right: parent.right; rightMargin: 100; verticalCenter: parent.verticalCenter } text: scores.far ? W.clock(br.modelData.ticks / 60) : br.modelData.ticks || 0; color: D.QUIET }
                Say { anchors { right: parent.right; rightMargin: 6; verticalCenter: parent.verticalCenter } text: br.modelData.score; font.pixelSize: 17; font.weight: Font.Black }
            }
        }
    }
    component Rule: Rectangle { width: parent ? parent.width : 0; height: 1; color: "#442f62ff" }

    Rectangle { anchors.fill: parent; color: D.DARK; opacity: 0.45 }
    MouseArea { anchors.fill: parent; hoverEnabled: true; acceptedButtons: Qt.AllButtons; onPressed: lobby.game.forceActiveFocus(); onWheel: w => w.accepted = true }

    Card {
        id: card
        menu: lobby.wide ? 196 : 0; details: !lobby.inRoom && lobby.tab !== "board" && !(lobby.tab === "play" && lobby.game.live.length > 4)
        anchors.centerIn: parent
        width: Math.min(parent.width - 32, 980); height: Math.min(parent.height - 32, 620)

        // ---- the menu, wide
        Item {
            visible: lobby.wide
            width: 196; height: parent.height
            Rectangle { anchors { top: parent.top; bottom: parent.bottom; right: parent.right; margins: 1.5 } width: 1; color: "#662f62ff" }
            Column {
                x: 16; y: 26; width: 164; spacing: 6
                Row {
                    x: 8; bottomPadding: 16; spacing: 6
                    Canvas {
                        width: 24; height: 30; onPaint: D.flash(getContext("2d"), width, height)
                        SequentialAnimation on opacity { running: lobby.visible; loops: Animation.Infinite; PauseAnimation { duration: 3600 } NumberAnimation { to: 0.35; duration: 50 } NumberAnimation { to: 1; duration: 60 } NumberAnimation { to: 0.5; duration: 50 } NumberAnimation { to: 1; duration: 200 } }
                    }
                    Text { text: "Line Race"; color: D.INK; font { pixelSize: 25; weight: Font.Black; italic: true } }
                }
                Item {
                    width: 164; height: lobby.pages.length * 50 - 6
                    Slab {
                        width: 160; height: 44; x: 2; y: 50 * Math.max(0, lobby.pages.findIndex(q => q[0] === lobby.tab)); Behavior on y { NumberAnimation { duration: 220; easing.type: Easing.OutBack } }
                        gradient: Gradient { orientation: Gradient.Horizontal; GradientStop { position: 0; color: "#cc1f9fd0" } GradientStop { position: 1; color: "#332f62ff" } }
                        Rectangle { width: 4; height: parent.height; radius: 2; color: D.CYAN }
                    }
                    Repeater {
                        model: lobby.pages
                        Item {
                            id: entry
                            required property var modelData
                            required property int index
                            readonly property bool here: lobby.tab === modelData[0]
                            readonly property bool lit: ea.containsMouse && !here
                            y: index * 50; width: 164; height: 44
                            Slab { visible: opacity > 0; x: 2; width: 160; height: 44; color: "#332f62ff"; opacity: entry.lit ? 1 : 0; Behavior on opacity { NumberAnimation { duration: 120 } } }
                            Item {
                                width: parent.width; height: parent.height; x: entry.lit ? 4 : 0; Behavior on x { NumberAnimation { duration: 120 } }
                                Canvas { x: 18; width: 20; height: 20; anchors.verticalCenter: parent.verticalCenter; readonly property color ink: entry.here ? "#ffffff" : entry.lit ? D.INK : D.QUIET; onInkChanged: requestPaint(); onPaint: D.sign(getContext("2d"), entry.modelData[0], ink) }
                                Text { x: 48; anchors.verticalCenter: parent.verticalCenter; text: entry.modelData[1]; color: entry.here || entry.lit ? D.INK : D.QUIET; font { pixelSize: 16; weight: entry.here ? Font.Black : Font.DemiBold; italic: true } }
                            }
                            MouseArea { id: ea; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: { lobby.game.snd(16, 0.4); lobby.show(entry.modelData[0]) } }
                        }
                    }
                }
            }
            Column {
                anchors { left: parent.left; leftMargin: 16; right: parent.right; rightMargin: 16; bottom: parent.bottom; bottomMargin: 20 }
                spacing: 12
                Stage {                        // you, jogging
                    visible: lobby.tab !== "runner" && !(lobby.tab === "play" && !lobby.inRoom && games.hero) && card.height > (lobby.inRoom ? 520 : 480); game: lobby.game; speed: 4; width: parent.width; height: 128; color: "transparent"; border.width: 0
                    MouseArea { anchors.fill: parent; onClicked: lobby.show("runner") }
                }
                Row {
                    x: 12; spacing: 8
                    readonly property bool up: lobby.game.hasCore && lobby.game.lobby.relaysUp > 0
                    Rectangle { anchors.verticalCenter: parent.verticalCenter; width: 8; height: 8; radius: 4; color: parent.up ? "#63e6b4" : "#ffb35c" }
                    Text { text: !lobby.game.hasCore ? "No network here" : lobby.game.solo ? "Playing alone" : ({ up: "Online", core: "Not started", relay: "No connection" })[lobby.game.net] || "Connecting"; color: D.QUIET; font.pixelSize: 13 }
                }
                Btn { visible: lobby.inRoom && lobby.game.hasCore; width: parent.width; text: "Leave"; onHit: lobby.game.leaveRoom() }
            }
        }
        // ---- the menu, narrow
        Row {
            visible: !lobby.wide
            x: 20; y: 16; spacing: 6
            Repeater {
                model: lobby.pages
                Btn { required property var modelData; implicitWidth: 26 + 8.2 * modelData[1].length; text: modelData[1]; on: lobby.tab === modelData[0]; onHit: lobby.show(modelData[0]) }
            }
            Btn { visible: lobby.inRoom && lobby.game.hasCore; text: "Leave"; onHit: lobby.game.leaveRoom() }
        }

        // ---- the race: how it went, who is ready
        Page {
            id: race
            name: "play"; here: lobby.inRoom && !g.scoring; room: g.roomName
            readonly property var g: lobby.game
            readonly property bool after: g.result.length > 0
            readonly property int missing: { let n = 0; for (const p of g.roster) if (!p.bot && p.id !== g.myId && !p.ready) n++; return n }
            readonly property var rows: {
                const out = [], seen = {}
                g.result.forEach((r, i) => { const p = g.who[r[0]]; if (p) { out.push({ p: p, place: i + 1, time: r[1] }); seen[r[0]] = 1 } })
                for (const p of g.roster) if (!seen[p.id]) out.push({ p: p, place: 0, time: 0 })
                return out
            }
            title: g.racing ? "Race Is On" : !after ? "Ready To Run?" : g.last.place ? ["", "First!", "Second", "Third"][g.last.place] || g.last.place + "th of " + g.last.of : "Race Over"
            line: g.racing ? "The others keep running while you look around here." : after ? g.last.line : "Hold D or the mouse button to run, let go to brake. W or a double click jumps, Space uses your item."
            // up to three columns, so that twenty runners fit in a small window too; then without pictures and with a dot for who is ready
            readonly property bool tight: height < 420 && rows.length > 8
            readonly property int cols: { let c = rows.length > 8 ? 2 : 1; while (c < 3 && Math.ceil(rows.length / c) * 18 > awards.y - below - 38) c++; return Math.max(1, Math.min(c, Math.floor((width + 26) / 190))) }
            readonly property bool stand: after && !g.racing && rows.length > 2 && rows.length <= 8 && width > 560 && awards.y - below > 215
            readonly property real listW: width - (stand ? 236 : 0)
            readonly property real colW: (listW - (cols - 1) * 26) / cols
            Repeater {
                id: heads
                model: race.cols
                Item {
                    required property int index
                    x: index * (race.colW + 26); y: race.below; width: race.colW; height: 22
                    Part { text: "#" } Part { x: race.cols > 2 ? 32 : race.cols > 1 ? 54 : 64; text: "Runner" }
                    Part { anchors { right: parent.right; rightMargin: race.cols > 1 ? 20 : 74 } visible: race.after; text: "Time" } Part { visible: race.cols === 1; anchors.right: parent.right; text: "Status" }
                }
            }
            Rule { y: race.below + 23; width: race.listW }
            Grid {
                id: grid
                y: race.below + 28
                columnSpacing: 26; flow: Grid.TopToBottom
                rows: Math.max(1, Math.ceil(race.rows.length / race.cols))
                readonly property real rowH: Math.max(16, Math.min(36, (awards.y - y - 10) / rows))
                Repeater {
                    model: race.rows
                    Rectangle {
                        id: row
                        required property var modelData
                        readonly property var p: modelData.p
                        readonly property bool mine: p.id === race.g.myId
                        readonly property bool small: race.cols > 1
                        width: race.colW; height: grid.rowH; color: "transparent"
                        Slab { visible: row.mine; anchors { fill: parent; topMargin: 1; bottomMargin: 1 } radius: 4; gradient: Gradient { orientation: Gradient.Horizontal; GradientStop { position: 0; color: "#6635e4ff" } GradientStop { position: 1; color: "#112f62ff" } } }
                        Say { x: 6; anchors.verticalCenter: parent.verticalCenter; text: row.modelData.place || "-"; color: ["", "#ffd84d", "#d5e2ff", "#ffab70"][row.modelData.place] || D.QUIET; font { weight: Font.Black; italic: true } }
                        Bust { visible: race.cols < 3; x: 26; anchors.verticalCenter: parent.verticalCenter; width: height; height: Math.min(34, grid.rowH); col: row.p.color; hat: row.p.hat || 0; wear: row.p.wear }
                        Say { x: race.cols > 2 ? 32 : row.small ? 54 : 64; width: parent.width - x - (row.small ? 70 : 144); elide: Text.ElideRight; anchors.verticalCenter: parent.verticalCenter; text: row.p.name + (row.mine ? " (you)" : "") + (race.g.words[row.p.id] ? ":  " + race.g.words[row.p.id].text : ""); font.pixelSize: 16; font.weight: row.mine ? Font.Bold : Font.Normal }
                        Say { anchors { right: parent.right; rightMargin: row.small ? 20 : 74; verticalCenter: parent.verticalCenter } text: !row.modelData.place ? "" : row.modelData.time ? row.modelData.time.toFixed(1) + " s" : row.small ? "-" : "on the way"; color: D.QUIET }
                        Rectangle { visible: row.small && !row.p.bot; anchors { right: parent.right; rightMargin: 4; verticalCenter: parent.verticalCenter } width: 8; height: 8; radius: 4; color: (row.mine ? race.g.ready : row.p.ready) ? "#5df2a0" : "#3a4a8c" }
                        Say { visible: !row.small; anchors { right: parent.right; rightMargin: 6; verticalCenter: parent.verticalCenter } readonly property bool set: row.mine ? race.g.ready : !!row.p.ready; text: row.p.bot ? (row.p.ready ? "Bot" : "Leaving") : set ? "Ready" : "Waiting"; color: !row.p.bot && set ? "#63e6b4" : D.QUIET; font.weight: Font.Bold; font.pixelSize: 14 }
                    }
                }
            }
            Item {                             // the three who got there first
                id: podium
                visible: race.stand
                anchors { right: parent.right; rightMargin: 4 } width: 212; y: race.below; height: Math.min(300, awards.y - race.below - 8)
                readonly property real most: height - 74
                Repeater {
                    model: race.stand ? [[1, 0, 0.7, "#d5e2ff"], [0, 72, 1, "#ffd84d"], [2, 144, 0.48, "#ffab70"]] : []
                    Item {
                        id: step
                        required property var modelData
                        readonly property var r: race.rows[modelData[0]]
                        x: modelData[1]; width: 68; height: parent.height
                        Item {
                            width: 68; height: podium.most * step.modelData[2] * up; anchors.bottom: parent.bottom
                            property real up: 0; NumberAnimation on up { from: 0; to: 1; duration: 420 + 160 * (2 - step.modelData[0]); easing.type: Easing.OutBack }
                            Rectangle {
                                anchors.fill: parent; radius: 6; border { width: 1.5; color: step.modelData[3] }
                                gradient: Gradient { GradientStop { position: 0; color: "#ff2347a8" } GradientStop { position: 1; color: "#ff0c1645" } }
                                Rectangle { x: 6; y: 5; width: parent.width - 12; height: 3; radius: 1.5; color: step.modelData[3] }
                            }
                            Text { anchors { horizontalCenter: parent.horizontalCenter; top: parent.top; topMargin: 12 } text: step.modelData[0] + 1; color: step.modelData[3]; font { pixelSize: 34; weight: Font.Black; italic: true } }
                            Bust { anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.top; bottomMargin: -5 } width: 62; height: 62; col: step.r.p.color; hat: step.r.p.hat || 0; wear: step.r.p.wear }
                        }
                    }
                }
                Repeater {                     // you won: a little rain of paper
                    model: race.stand && race.g.last.place === 1 && race.g.flashes ? 26 : 0
                    Rectangle {
                        id: bit
                        required property int index
                        x: (index * 67 % 212); width: 5; height: 9; rotation: index * 47; color: [D.CYAN, "#ffd84d", "#ff7fc0", "#6f95ff"][index % 4]; opacity: 0
                        SequentialAnimation {
                            running: true
                            PauseAnimation { duration: 420 + bit.index * 53 }
                            ParallelAnimation { NumberAnimation { target: bit; property: "y"; from: -30; to: podium.height; duration: 1500 + bit.index * 31 } NumberAnimation { target: bit; property: "rotation"; to: bit.index * 47 + 540; duration: 1700 } SequentialAnimation { NumberAnimation { target: bit; property: "opacity"; to: 1; duration: 120 } PauseAnimation { duration: 1000 } NumberAnimation { target: bit; property: "opacity"; to: 0; duration: 380 } } }
                        }
                    }
                }
            }
            Column {
                id: awards
                anchors { bottom: foot.top; bottomMargin: 16 }
                width: parent.width; spacing: 10
                Row {                          // what this race was for you: same size, same place, gold when it is new
                    id: glory
                    readonly property var tiles: !race.after ? [] : (race.g.last.open ? [["New Hat", race.g.last.open, true]] : []).concat(race.g.last.facts || [])
                    visible: race.after && (!!race.g.last.open || (race.g.last.facts || []).length > 0); spacing: 10; width: parent.width
                    Repeater {
                        model: glory.tiles
                        Item {
                            id: fact
                            required property var modelData
                            readonly property bool flat: lobby.low
                            readonly property color light: modelData[2] ? "#ffd84d" : D.CYAN
                            width: Math.min(210, Math.floor((glory.width - (glory.tiles.length - 1) * 10) / glory.tiles.length)); height: flat ? 28 : 56
                            Slab {
                                anchors { fill: parent; leftMargin: fact.height * 0.1; rightMargin: fact.height * 0.1 } radius: 5
                                gradient: Gradient { GradientStop { position: 0; color: "#ff17307e" } GradientStop { position: 1; color: "#ff0d1a4c" } } border { width: 1.5; color: fact.modelData[2] ? "#99ffd84d" : "#882f62ff" }
                                Rectangle { width: 4; height: parent.height; radius: 2; color: fact.light }
                            }
                            Text { id: fv; x: fact.flat ? parent.width - width - 12 : 20; y: fact.flat ? 5 : 6; width: fact.flat ? Math.min(implicitWidth, parent.width - 26) : parent.width - 34; elide: Text.ElideRight; text: fact.modelData[1]; textFormat: Text.PlainText; color: fact.modelData[2] ? "#ffd84d" : D.INK; fontSizeMode: fact.flat ? Text.FixedSize : Text.HorizontalFit; minimumPixelSize: 13; height: fact.flat ? implicitHeight : 26; verticalAlignment: Text.AlignVCenter; font { pixelSize: fact.flat ? 14 : 20; weight: Font.Black; italic: true } }
                            Text { x: fact.flat ? 14 : 17; y: fact.flat ? 7 : 34; width: fact.flat ? fv.x - x - 5 : parent.width - 34; elide: Text.ElideRight; text: fact.modelData[0]; textFormat: Text.PlainText; color: D.QUIET; font.pixelSize: 12 }
                        }
                    }
                }
                Row {                          // and what there is to laugh about, on one line
                    id: jokes
                    readonly property var list: race.after && !race.tight ? race.g.last.awards || [] : []
                    visible: race.after && !race.tight && (race.g.last.awards || []).length > 0; spacing: 24
                    Repeater { model: jokes.list; Say { required property string modelData; required property int index; visible: index === 0 || x + implicitWidth <= awards.width; width: Math.min(implicitWidth, awards.width); elide: Text.ElideRight; text: modelData; color: D.QUIET } }
                }
            }
            Item {
                id: foot
                anchors { left: parent.left; right: parent.right; bottom: parent.bottom }
                height: 50
                Btn {
                    id: go; x: 4
                    main: true; width: Math.max(200, implicitWidth)
                    text: race.g.racing ? "Back To The Race" : race.g.ready ? "Not Yet" : race.after ? "Next Race" : "Ready"
                    onHit: { if (race.g.racing) race.g.menuOpen = false; else race.g.getReady(); race.g.forceActiveFocus() }
                }
                Say {
                    id: say
                    anchors { left: go.right; leftMargin: 18; verticalCenter: parent.verticalCenter; right: crew.visible ? crew.left : parent.right; rightMargin: 10 }
                    elide: Text.ElideRight; color: race.g.startsIn > 0 ? D.CYAN : D.QUIET; font { pixelSize: race.g.startsIn > 0 ? 22 : 15; weight: race.g.startsIn > 0 ? Font.Black : Font.Normal; italic: race.g.startsIn > 0 }
                    text: race.g.racing ? "" : race.g.startsIn > 0 ? "Starts in " + Math.ceil(race.g.startsIn) : race.g.ready && race.missing ? "Waiting for " + race.missing + (race.missing === 1 ? " runner" : " runners") : ""
                }
                Cap { visible: say.text === "" && lobby.wide; anchors { left: go.right; leftMargin: 20; verticalCenter: parent.verticalCenter } text: race.g.racing ? "Esc" : "Space" }
                Row {                          // the host's bots
                    id: crew
                    visible: race.g.host || race.g.solo; spacing: 8; anchors { right: parent.right; verticalCenter: parent.verticalCenter }
                    Say { anchors.verticalCenter: parent.verticalCenter; text: "Bots"; color: D.QUIET }
                    Btn { width: 38; text: "\u2212"; usable: race.g.botCount > 0; onHit: { race.g.setBots(race.g.botCount - 1); race.g.forceActiveFocus() } }
                    Say { anchors.verticalCenter: parent.verticalCenter; width: 20; horizontalAlignment: Text.AlignHCenter; text: race.g.botCount; font.pixelSize: 18; font.weight: Font.Bold }
                    Btn { width: 38; text: "+"; usable: race.g.botCount < race.g.botMost; onHit: { race.g.setBots(race.g.botCount + 1); race.g.forceActiveFocus() } }
                }
            }
        }

        // ---- the High Score Run: getting the line, a pause, how it went
        Page {
            id: far
            name: "play"; here: lobby.inRoom && g.scoring; room: g.roomName
            readonly property var g: lobby.game
            readonly property var r: g.run
            readonly property bool after: r.stage === "done"
            trouble: r.stage === "broken"
            title: g.racing ? "Paused" : after ? r.metres + " Metres" : trouble ? "That Didn't Work" : "Get Ready"
            line: g.racing ? "The eraser waits for you." : trouble ? "The run stopped answering. Try again, or restart Basecamp." : !after ? "Drawing a new line. It takes a few seconds."
                : !r.counts ? "No fresh line could be fetched, so this run stays on this computer." : r.newBest ? "Your best run so far. It's on its way to the leaderboard." : "Your best is " + g.rec.far + " m. The eraser is never tired."
            Row {
                id: ft
                y: far.below; width: parent.width; spacing: 10
                Repeater {
                    model: [["This Run", far.r.metres + " m", far.after && far.r.newBest], ["Your Best", far.g.rec.far ? far.g.rec.far + " m" : "-", false], ["Your Place", far.r.place ? "#" + far.r.place : "-", false]]
                    Item {
                        id: ff
                        required property var modelData
                        width: (ft.width - 20) / 3; height: lobby.low ? 52 : 66
                        Slab {
                            anchors { fill: parent; leftMargin: 5; rightMargin: 5 }
                            gradient: Gradient { GradientStop { position: 0; color: "#ff17307e" } GradientStop { position: 1; color: "#ff0d1a4c" } } border { width: 1.5; color: ff.modelData[2] ? "#99ffd84d" : "#882f62ff" }
                            Rectangle { width: 4; height: parent.height; radius: 2; color: ff.modelData[2] ? "#ffd84d" : D.CYAN }
                        }
                        Text { x: 22; y: lobby.low ? 5 : 8; text: ff.modelData[1]; color: ff.modelData[2] ? "#ffd84d" : D.INK; font { pixelSize: lobby.low ? 21 : 26; weight: Font.Black; italic: true } }
                        Text { x: 18; y: parent.height - 21; text: ff.modelData[0]; color: D.QUIET; font.pixelSize: 12 }
                    }
                }
            }
            Item {
                id: fh
                anchors { top: ft.bottom; topMargin: 18; left: parent.left; right: parent.right } height: 22
                Part { text: "#" } Part { x: 46; text: "High Scores" } Part { anchors { right: parent.right; rightMargin: 100 } text: "Time" } Part { anchors.right: parent.right; text: "Metres" }
            }
            Rule { y: fh.y + 23 }
            Scores { far: true; entries: far.r.entries; status: far.r.board.status; g: far.g; anchors { top: fh.bottom; topMargin: 6; left: parent.left; right: parent.right; bottom: fb.top; bottomMargin: 8 } }
            Row {
                id: fb
                anchors { left: parent.left; leftMargin: 4; bottom: parent.bottom } height: 50; spacing: 14
                Btn {
                    main: true; width: 200; usable: far.g.racing || far.after || far.trouble
                    text: far.g.racing ? "Keep Running" : far.after || far.trouble ? "Run Again" : "Wait..."
                    onHit: { if (far.g.racing) far.g.menuOpen = false; else far.g.highScore(); far.g.forceActiveFocus() }
                }
                Btn { visible: far.g.racing; anchors.verticalCenter: parent.verticalCenter; text: "Stop Here"; onHit: { far.r.enough(); far.g.forceActiveFocus() } }
                Cap { anchors.verticalCenter: parent.verticalCenter; visible: lobby.wide && (far.g.racing || far.after); text: far.g.racing ? "Esc" : "Space" }
            }
        }

        // ---- the games there are
        Page {
            id: games
            name: "play"; here: !lobby.inRoom
            readonly property var g: lobby.game
            readonly property bool going: g.mode === "joining" || (g.mode === "menu" && g.place_ !== "")
            title: "Play"
            trouble: (!!g.error || g.net === "core" || g.net === "relay") && !going
            line: going ? "Going to " + g.place_ + "..." : g.error ? g.error : !g.hasCore ? "This window has no network. Online games work inside Logos Basecamp."
                : g.net === "core" ? "The online part of the game didn't start. Quit Basecamp and open it again. If that doesn't help, remove Line Race and install it again."
                : g.net === "relay" ? "No way to the other players yet. A firewall or this network may block the game. It keeps trying, and the bots are ready."
                : g.net !== "up" ? "Looking for other players. The first time takes about 20 seconds." : "Join a live game, or start your own."
            // you, already running, and the one big button
            readonly property bool hero: height > 430
            readonly property int crowd: { let n = 0; for (const r of g.live) n += r.players; return n }
            Rectangle {
                id: hall
                visible: games.hero; y: games.below; width: parent.width; height: 140; radius: 12; clip: true
                border { width: 1.5; color: "#882f62ff" }
                gradient: Gradient { orientation: Gradient.Horizontal; GradientStop { position: 0; color: "#ff17307e" } GradientStop { position: 0.55; color: "#ff0d1a50" } GradientStop { position: 1; color: "#ff132a78" } }
                Stage { visible: games.hero; game: games.g; speed: 8; x: parent.width * 0.4; width: parent.width * 0.6 - 2; y: 2; height: parent.height - 4; color: "transparent"; border.width: 0; MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: lobby.show("runner") } }
                Text { x: 24; y: 18; width: parent.width * 0.5; elide: Text.ElideRight; text: !games.g.hasCore ? "Race the bots" : games.crowd > 1 ? games.crowd + " people are here" : games.crowd ? "Somebody is waiting" : "Be first on the line"; color: D.INK; font { pixelSize: 22; weight: Font.Black; italic: true } }
            }
            Btn {
                id: now
                x: games.hero ? 26 : 4; y: games.hero ? hall.y + 66 : games.below; main: true; width: 190; text: games.g.hasCore ? "Play Now" : "Play Alone"
                onHit: { if (games.g.hasCore) games.g.quick(); else games.g.alone(); games.g.forceActiveFocus() }
            }
            Btn {                              // alone, for the leaderboard
                visible: games.g.hasCore
                x: games.hero ? now.x + now.width + 14 : parent.width - width - 4; y: games.hero ? now.y + (now.height - height) / 2 : lh.y - 6; width: 156; text: "High Score Run"
                onHit: { games.g.highScore(); games.g.forceActiveFocus() }
            }
            Row {                              // a room of your own
                id: own
                visible: games.g.hasCore; spacing: 14
                anchors { right: parent.right; rightMargin: 4 } y: games.hero ? hall.y + hall.height + 16 : games.below + 6
                Field { id: called; width: Math.min(220, games.width - (games.hero ? 280 : 350)); most: 24; hint: "Room name (optional)"; onEntered: make.press() }
                Btn { id: make; width: 122; text: "New Room"; onHit: { games.g.fresh(called.text); called.text = ""; games.g.forceActiveFocus() } }
            }
            Text { id: lh; visible: games.g.hasCore; y: games.hero ? own.y + 5 : now.y + 62; text: "Live Games"; color: D.INK; font { pixelSize: 20; weight: Font.Black; italic: true } }
            GridView {                         // side by side when there are many
                id: lg
                anchors { left: parent.left; right: parent.right; rightMargin: two ? -10 : 4; bottom: parent.bottom; bottomMargin: -4; leftMargin: 4 }
                height: parent.height - lh.y - 34
                readonly property bool two: count * 68 > height && games.width > 560
                visible: lh.visible; clip: true; boundsBehavior: Flickable.StopAtBounds; interactive: contentHeight > height + 10
                cellWidth: two ? Math.floor(width / 2) : width; cellHeight: 68
                model: games.g.live
                delegate: Item { required property var modelData; width: lg.cellWidth; height: 68; Game { d: parent.modelData; x: 8; y: 4; width: parent.width - (lg.two ? 24 : 20) } }
            }
        }

        // ---- your runner
        Page {
            id: looks
            name: "runner"
            title: "Your Racer"
            line: {                            // the hat that is closest
                const r = lobby.game.rec; let best = null, near = 2
                D.HATS.forEach((h, i) => { if (h.need && !lobby.game.owns(i)) { const left = 1 - (r[h.need] || 0) / h.n; if (left < near) { near = left; best = h } } })
                return !best ? "You have earned every hat there is." : "Next hat: " + best.name + ". " + best.say + (best.n > 1 ? " (" + (r[best.need] || 0) + " so far)." : ".")
            }
            Racer { game: lobby.game; anchors { fill: parent; topMargin: looks.below } }
        }

        // ---- all time
        Page {
            id: boardPage
            name: "board"
            readonly property var g: lobby.game
            property bool far: true            // the High Score Run, or the races
            title: "Leaderboard"
            line: !g.hasCore ? "The all-time board lives on Logos Messaging and works inside Basecamp." : !lobby.wide ? (far ? "How far you got. Every run is checked." : "A point for every person behind you.") : far ? "How far you get before the eraser does. Every run here is checked." : "One point for every person who came in behind you. Bots don't count."
            Row {
                anchors { right: parent.right; rightMargin: 4; top: parent.top } spacing: 6
                Btn { text: "High Scores"; on: boardPage.far; onHit: boardPage.far = true }
                Btn { text: "Races"; on: !boardPage.far; onHit: boardPage.far = false }
            }
            Part { id: nh; y: boardPage.below; text: "Your Numbers" }
            Flow {
                id: tiles
                anchors { top: nh.bottom; topMargin: 8; left: parent.left; right: parent.right }
                spacing: 10
                Repeater {
                    model: [["races", "Races"], ["wins", "Wins"], ["best", "Best Time"], ["far", "Best Run"]]
                    Item {
                        id: tile
                        required property var modelData
                        required property int index
                        readonly property var n: boardPage.g.rec[modelData[0]] || 0
                        readonly property color light: [D.CYAN, "#ffd84d", "#ff7fc0", "#5df2c8"][index]
                        width: Math.floor((tiles.width - 3 * 10) / 4); height: lobby.low ? 52 : 66
                        Slab {
                            anchors { fill: parent; leftMargin: 5; rightMargin: 5 }
                            gradient: Gradient { GradientStop { position: 0; color: "#ff17307e" } GradientStop { position: 1; color: "#ff0d1a4c" } } border { width: 1.5; color: "#882f62ff" }
                            Rectangle { width: 4; height: parent.height; radius: 2; color: tile.light }
                        }
                        Text { x: 22; y: lobby.low ? 5 : 8; text: tile.modelData[0] === "best" ? (tile.n ? tile.n.toFixed(1) + " s" : "-") : tile.modelData[0] === "far" ? (tile.n ? tile.n + " m" : "-") : tile.n; color: D.INK; font { pixelSize: lobby.low ? 21 : 26; weight: Font.Black; italic: true } }
                        Text { x: 18; y: parent.height - 21; text: tile.modelData[1]; color: D.QUIET; font.pixelSize: 12 }
                    }
                }
            }
            Item {
                id: bh
                anchors { top: tiles.bottom; topMargin: 20; left: parent.left; right: parent.right } height: 22
                Part { text: "#" } Part { x: 46; text: "All Time" }
                Part { anchors { right: parent.right; rightMargin: 100 } text: boardPage.far ? "Time" : "Wins" } Part { anchors.right: parent.right; text: boardPage.far ? "Metres" : "Points" }
            }
            Rule { y: bh.y + 23 }
            Scores { far: boardPage.far; g: boardPage.g; entries: (far ? g.run.entries : g.board.entries) || []; status: (far ? g.run.board.status : g.board.status) || ""; anchors { top: bh.bottom; topMargin: 6; left: parent.left; right: parent.right; bottom: parent.bottom } }
        }

        // ---- settings
        Page {
            id: settings
            name: "settings"
            readonly property var g: lobby.game
            title: "Settings"
            line: "Kept on this computer."
            component Cap: Rectangle {                // a key
        property alias text: ct.text
        width: 78; height: 28; radius: 6; color: "#ff0a1238"; border { width: 1; color: D.BLUE }
        Rectangle { anchors { fill: parent; margins: 1; bottomMargin: 5 } radius: 5; color: "#ff1c3080" }
        Text { id: ct; anchors { centerIn: parent; verticalCenterOffset: -2 } color: D.INK; font { pixelSize: 13; weight: Font.Bold } }
    }
    component Choice: Item {
                id: choice
                property string name
                property string about
                default property alias buttons: right.data
                width: parent.width; height: 54
                Column {
                    anchors.verticalCenter: parent.verticalCenter; width: parent.width - right.width - 16; spacing: 2
                    Say { text: choice.name; font { pixelSize: 17; weight: Font.Black; italic: true } }
                    Say { width: parent.width; elide: Text.ElideRight; text: choice.about; color: D.QUIET; font.pixelSize: 13 }
                }
                Row { id: right; anchors { right: parent.right; rightMargin: 4; verticalCenter: parent.verticalCenter } spacing: 6 }
                Rule { anchors.bottom: parent.bottom }
            }
            Column {
                id: choices
                y: settings.below; width: parent.width
                Choice {
                    name: "Sound"; about: settings.g.hasCore ? "Steps, items and thunder." : "Works inside Basecamp."
                    Btn { usable: settings.g.hasCore; text: "Off"; on: settings.g.volume < 0.17; onHit: settings.g.volume = 0 }
                    Btn { usable: settings.g.hasCore; text: "Low"; on: Math.abs(settings.g.volume - 0.35) <= 0.18; onHit: settings.g.volume = 0.35 }
                    Btn { usable: settings.g.hasCore; text: "Loud"; on: settings.g.volume > 0.53; onHit: settings.g.volume = 0.8 }
                }
                Choice {
                    name: "Always Ready"; about: "The next race starts without asking you."
                    Switch { on: settings.g.always; onHit: settings.g.always = !settings.g.always }
                }
                Choice {
                    name: "Lightning And Shaking"; about: "Turn it off if flashes bother you."
                    Switch { on: settings.g.flashes; onHit: settings.g.flashes = !settings.g.flashes }
                }
            }
            Grid {                             // the controls, all of them
                id: keys
                anchors { top: choices.bottom; topMargin: 16 }
                columns: settings.height - choices.y - choices.height < 124 ? 3 : 2; columnSpacing: 16; rowSpacing: 8
                Repeater {
                    model: [["D", "Run, or hold click"], ["Let go", "Brake"], ["W", "Jump, or double click"], ["Space", "Item, or right click"], ["Enter", "Chat"], ["Esc", "Menu"]]
                    Row {
                        id: key
                        required property var modelData
                        spacing: 10; width: (settings.width - (keys.columns - 1) * 16) / keys.columns
                        Cap { text: key.modelData[0] }
                        Say { anchors.verticalCenter: parent.verticalCenter; text: keys.columns > 2 ? key.modelData[1].split(",")[0] : key.modelData[1]; color: D.QUIET }
                    }
                }
            }
        }
    }
}
