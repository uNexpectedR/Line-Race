import QtQuick
import "rules.mjs" as R
import "draw.mjs" as D

// The night behind the race: stars, two rows of a neon city that pass at their own speed, and far lightning.
// Every layer is painted once and then only moved.
Item {
    id: back
    property real at: 0                       // the camera, in pixels of the race
    property real floor: height * 0.69        // where the line is
    property real flash: 0                    // 0 to 1
    property int strike: 0                    // another number, another flash of lightning
    clip: true

    Rectangle {
        anchors.fill: parent
        gradient: Gradient {
            GradientStop { position: 0; color: "#040922" }
            GradientStop { position: 0.68; color: "#0d1f5e" }
            GradientStop { position: 0.7; color: "#081339" }
            GradientStop { position: 1; color: "#040820" }
        }
    }
    Canvas {
        anchors { left: parent.left; right: parent.right; top: parent.top } height: back.floor
        onPaint: {
            const c = getContext("2d"), r = R.rng(11); c.clearRect(0, 0, width, height); c.fillStyle = "#9fd8ff"
            for (let i = 0; i < 90; i++) { c.globalAlpha = 0.15 + 0.5 * r(); c.beginPath(); c.arc(r() * width, r() * r() * height * 0.9, 0.6 + r() * 1.1, 0, 7); c.fill() }
            c.globalAlpha = 1
        }
    }
    Canvas {
        id: far
        anchors { left: parent.left; right: parent.right; top: parent.top } height: back.floor
        opacity: back.flash; visible: opacity > 0.01
        onPaint: { const c = getContext("2d"), r = R.rng(back.strike), x = width * (0.1 + 0.8 * r()); c.clearRect(0, 0, width, height); D.lightning(c, x, -10, x + (r() - 0.5) * 200, height * (0.75 + 0.15 * r()), back.strike * 31 + 5, height / 9) }
        Connections { target: back; function onStrikeChanged() { far.requestPaint() } }
    }
    Rectangle { anchors.fill: parent; color: "#4f8dff"; opacity: back.flash * 0.16; visible: opacity > 0.002 }

    component City: Canvas {
        property int seed: 1
        property real tall: 0.4
        property real slow: 0.1
        property color edge: "#2f62ff"
        property color fill: "#0a174a"
        property real lamp: 0.4
        readonly property int once: Math.max(600, back.width)
        width: once * 2; height: back.floor
        x: -((back.at * slow) % once + once) % once
        onPaint: {
            const c = getContext("2d"), r = R.rng(seed), houses = []; c.clearRect(0, 0, width, height)
            for (let x = 0; x < once;) { let w = 34 + r() * 62; if (once - x - w < 34) w = once - x; houses.push([x, w, height * tall * (0.3 + 0.7 * r()), Math.floor(r() * 4)]); x += w }
            for (const off of [0, once]) {
                const q = R.rng(seed + 1)
                c.fillStyle = fill; c.strokeStyle = edge; c.lineWidth = 2; c.lineJoin = "round"
                c.beginPath(); c.moveTo(off, height)
                for (const h of houses) {
                    const l = off + h[0], y = height - h[2]
                    c.lineTo(l, y)
                    if (h[3] === 1) { c.lineTo(l + h[1] / 2, y); c.lineTo(l + h[1] / 2, y - 26); c.lineTo(l + h[1] / 2, y) }
                    if (h[3] === 2) { c.lineTo(l + h[1] * 0.25, y); c.lineTo(l + h[1] * 0.25, y - 14); c.lineTo(l + h[1] * 0.75, y - 14); c.lineTo(l + h[1] * 0.75, y) }
                    c.lineTo(l + h[1], y)
                }
                c.lineTo(off + once, height); c.fill(); c.stroke()
                c.fillStyle = "#35e4ff"
                for (const h of houses) for (let y = height - h[2] + 12; y < height - 14; y += 15) for (let x = h[0] + 9; x < h[0] + h[1] - 9; x += 13) { const a = q(); if (a < 0.2) { c.globalAlpha = lamp * (0.4 + 3 * a); c.fillRect(off + x, y, 4, 5) } }
                c.globalAlpha = 1
            }
        }
    }
    City { seed: 21; tall: 0.62; slow: 0.05; edge: "#1c3a9c"; fill: "#0a164a"; lamp: 0.22 }
    City { seed: 34; tall: 0.36; slow: 0.14; edge: "#2a55da"; fill: "#07103a"; lamp: 0.4 }
    // the ground under the line, with a little of its light
    Rectangle {
        anchors { left: parent.left; right: parent.right; bottom: parent.bottom } height: parent.height - back.floor
        gradient: Gradient { GradientStop { position: 0; color: "#12297a" } GradientStop { position: 0.3; color: "#081339" } GradientStop { position: 1; color: "#040820" } }
    }
    Repeater { model: 5; Rectangle { required property int index; width: back.width; height: 1; color: "#2f62ff"; opacity: 0.3 - index * 0.05; y: back.floor + (back.height - back.floor) * Math.pow((index + 1) / 5.5, 1.7) } }
}
