import QtQuick
import "draw.mjs" as D

// Your runner, running on the spot in a pool of light: the line and the wind go by. Only the runner is painted anew
Rectangle {
    id: stage
    required property var game
    property real speed: 7
    radius: 12; color: "#80070d26"; border.width: 1; border.color: "#662f62ff"; clip: true
    readonly property real size: Math.max(1, Math.min(width / 1.9, height / 2.75))
    readonly property real floor: height * 0.5 + 1.08 * size
    property real t: 0
    property real pace: 1 / 60                // smoothed, so that a busy moment is no jump
    FrameAnimation { running: stage.visible; onTriggered: { stage.pace += (Math.min(frameTime, 0.034) - stage.pace) * 0.1; stage.t += stage.pace; model.requestPaint() } }
    Canvas {                                  // the light and the line
        anchors.fill: parent; anchors.margins: stage.border.width
        onWidthChanged: requestPaint(); onHeightChanged: requestPaint()
        onPaint: if (width > 10 && height > 10) D.spot(getContext("2d"), width, height, stage.floor - stage.border.width, stage.size)
    }
    Repeater {                                // the wind
        model: 12
        Rectangle {
            required property int index
            readonly property real a: Math.abs(Math.sin(index * 91.7) * 437.5) % 1
            readonly property real b: Math.abs(Math.sin(index * 37.3) * 911.1) % 1
            readonly property real u: (((a - stage.t * stage.speed * (0.028 + 0.03 * b)) % 1) + 1) % 1
            width: (0.25 + 0.5 * b) * stage.size; height: Math.max(1.5, 0.022 * stage.size); radius: height / 2; color: index % 3 ? D.BLUE : D.CYAN
            x: u * (stage.width + 2 * width) - width; y: stage.floor - (0.18 + 2.1 * ((index * 0.37) % 1)) * stage.size
            opacity: 0.5 * Math.sin(Math.PI * Math.max(0, Math.min(1, x / stage.width)))
        }
    }
    Canvas {
        id: model
        readonly property real k: stage.size
        width: Math.ceil(Math.min(stage.width, 3.6 * k)); height: Math.ceil(Math.min(stage.floor + 0.35 * k, 3.6 * k)); x: Math.round((stage.width - width) / 2); y: Math.round(stage.floor + 0.35 * k - height)
        onPaint: {
            if (width < 10 || height < 10) return
            const c = getContext("2d"), g = stage.game, S = k, mid = stage.width / 2 - x, g0 = stage.floor - y
            c.clearRect(0, 0, width, height)
            D.runner(c, { id: 1, x: 0, y: 0, v: stage.speed, vy: 0, on: true, st: "run", stT: 0, phase: stage.t * (stage.speed > 5 ? 2.7 : 1.8), hold: true }, stage.t, D.COLORS[g.myColor], g.owns(g.myHat) ? g.myHat : 0, x => mid + (x - 0.06) * S, y => g0 - y * S, S, g.myWear)
        }
    }
}
