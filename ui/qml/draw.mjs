// Everything on the canvas: one line, the runners on it, and what happens to the line.
import { ground, stampH, stampShakes, wallH, wallShakes, stormOn, stormSoon, smellFrom, rng, LEN, WAVE_LEN, AIM, STRIKE, ZONE, SMELLS } from "rules.mjs"
import { figure, COLORS, CLOTH, WEAR, HAIR, CUTS, HATS, TALL, DRESS, OUTFITS } from "figure.mjs"
export { COLORS, CLOTH, WEAR, HAIR, CUTS, HATS, DRESS, OUTFITS }

// night: dark blue ground, neon blue for things, cyan for what matters
export const INK = "#eefbff", DARK = "#070d26", CYAN = "#35e4ff", BLUE = "#2f62ff", HOT = "#ff4d6d", STINK = "#a4ff5e"
export const PANEL = "#0b1436", QUIET = "#9fb1e0"
export const ITEMS = {
    gun: ["Cork Gun", "Shoots the next one ahead. Jump, or run past the shooter, and it misses.", "Shoots the next one ahead"],
    fart: ["Fart", "Pushes you ahead. Whoever runs through the cloud gets slow.", "Slows everyone behind you"],
    bolt: ["Thunder", "Strikes just in front of the leader. Braking saves them.", "Strikes the leader"],
    bump: ["Wave", "Races down the line and trips everyone who doesn't jump.", "Trips everyone ahead"],
    eraser: ["Eraser", "Rubs a hole into the line behind you.", "A hole behind you"],
    spring: ["Spring", "Throws you high and far.", "Jump over everything"]
}
function line(c, pts) {
    c.beginPath(); c.moveTo(pts[0], pts[1])
    for (let i = 2; i < pts.length; i += 2) c.lineTo(pts[i], pts[i + 1])
    c.stroke()
}

// ---- the line

function lift(w, x) {
    let y = 0
    for (const q of w.waves) if (w.t >= q.t0) {
        const d = (x - q.x) / 0.75, fade = Math.min(1, (q.x0 + WAVE_LEN - q.x) / 6)
        if (d > -4 && d < 4) y += 1.0 * fade * Math.exp(-d * d)
    }
    return y
}
function shake(w, x) {
    let a = 0
    for (const g of w.rubbed) if (w.t < g.t0 && x > g.a - 0.3 && x < g.b + 0.3) a = 0.13
    for (const q of w.waves) if (w.t < q.t0 && Math.abs(x - q.x0) < 1.2) a = 0.13
    for (const o of w.track.things) if (o.k === "wall" && Math.abs(x - o.x) < 0.9 && wallShakes(o, w.t)) a = 0.09
    return a ? a * Math.sin(w.t * 70 + x * 9) : 0
}

function track(c, w, X, Y, S, x0, x1) {
    c.lineJoin = "round"; c.lineCap = "round"
    // cuts and columns in view, in order
    const cuts = []
    for (const o of w.track.things) {
        if (o.k === "gap" && o.b > x0 && o.a < x1) cuts.push([o.a, o.b, 0])
        if (o.k === "wall" && o.x + 1 > x0 && o.x - 1 < x1) { const h = wallH(o, w.t); if (h > 0.01) cuts.push([o.x - o.w, o.x + o.w, h]) }
    }
    for (const g of w.rubbed) if (w.t >= g.t0 && g.b > x0 && g.a < x1) {
        const k = Math.max(0, (w.t - g.t1 + 0.5) / 0.5)                    // drawn again from left to right
        cuts.push([g.a + (g.b - g.a) * k, g.b, 0])
    }
    cuts.sort((a, b) => a[0] - b[0])
    let x = x0, open = false
    const pt = (x, up) => {
        const y = ground(x) + up
        if (open) c.lineTo(X(x), Y(y)); else { c.moveTo(X(x), Y(y)); open = true }
    }
    const to = end => {
        for (; x < end; x += 0.25) pt(x, lift(w, x) + shake(w, x))
        x = end; pt(x, lift(w, x) + shake(w, x))
    }
    c.beginPath()
    for (const q of cuts) {
        if (q[0] > x) to(q[0])
        if (q[2] > 0) { pt(q[0], q[2]); pt(q[1], q[2]); pt(q[1], 0); x = q[1]; continue }
        // the end of the line curls down a little
        if (q[0] >= x0) c.quadraticCurveTo(X(q[0] + 0.3), Y(ground(q[0])), X(q[0] + 0.28), Y(ground(q[0]) - 0.4))
        open = false; x = Math.max(x, q[1])
        if (q[1] < x1) {
            c.moveTo(X(x - 0.28), Y(ground(x) - 0.4))
            c.quadraticCurveTo(X(x - 0.3), Y(ground(x)), X(x), Y(ground(x))); open = true
        }
    }
    if (x < x1) to(x1)
    c.globalAlpha = 0.28; c.strokeStyle = BLUE; c.lineWidth = 0.5 * S; c.stroke()        // a neon tube: its light, then itself
    c.globalAlpha = 0.45; c.strokeStyle = CYAN; c.lineWidth = 0.25 * S; c.stroke()
    c.globalAlpha = 1; c.strokeStyle = INK; c.lineWidth = 0.1 * S; c.stroke()
}

function stamp(c, w, o, X, Y, S, top) {
    const g = ground(o.x), h = stampH(o, w.t), j = stampShakes(o, w.t) ? 0.06 * Math.sin(w.t * 75) : 0
    const x = o.x + j, b = Y(g + h) - 0.06 * S, l = X(x - o.w), r = X(x + o.w), t = b - 0.75 * S
    c.lineWidth = 0.09 * S; c.strokeStyle = stampShakes(o, w.t) ? CYAN : "#5f86ff"; c.fillStyle = "#101d55"
    c.beginPath()
    c.moveTo(X(x) - 0.16 * S, top); c.lineTo(X(x) - 0.16 * S, t - 0.5 * S)
    c.quadraticCurveTo(X(x) - 0.2 * S, t, l + 0.1 * S, t)
    c.lineTo(l, b); c.lineTo(r, b); c.lineTo(r - 0.1 * S, t)
    c.quadraticCurveTo(X(x) + 0.2 * S, t, X(x) + 0.16 * S, t - 0.5 * S); c.lineTo(X(x) + 0.16 * S, top)
    c.fill(); c.stroke()
    // its shadow on the line says where it lands
    c.lineWidth = 0.16 * S; c.strokeStyle = "rgba(47,98,255,0.7)"
    line(c, [X(o.x - o.w), Y(ground(o.x - o.w)) + 0.24 * S, X(o.x + o.w), Y(ground(o.x + o.w)) + 0.24 * S])
}

// a flash of lightning from one point to another; the same seed gives the same one
export function lightning(c, xa, ya, xb, yb, seed, S, thin) {
    const r = rng(Math.floor(seed)), n = 9, p = [xa, ya]
    for (let i = 1; i < n; i++) p.push(xa + (xb - xa) * i / n + (r() - 0.5) * 1.1 * S, ya + (yb - ya) * (i + (r() - 0.5) * 0.7) / n)
    p.push(xb, yb)
    c.lineJoin = "miter"; c.lineCap = "round"
    const k = 2 * (3 + Math.floor(r() * 3)), side = r() < 0.5 ? -1 : 1, twig = [p[k], p[k + 1], p[k] + side * 0.7 * S, p[k + 1] + 0.6 * S, p[k] + side * 0.9 * S, p[k + 1] + 1.4 * S]
    for (const [w, col, a] of thin ? [[0.12, BLUE, 0.35], [0.04, CYAN, 0.6]] : [[0.5, BLUE, 0.35], [0.24, CYAN, 0.7], [0.09, "#ffffff", 1]]) {
        c.lineWidth = w * S; c.strokeStyle = col; c.globalAlpha = a; line(c, p); c.lineWidth = w * 0.6 * S; line(c, twig)
    }
    c.globalAlpha = 1
}
function thundercloud(c, x, y, S, angry) {
    c.lineWidth = 0.08 * S; c.lineJoin = "round"; c.strokeStyle = angry ? CYAN : "#5f86ff"; c.fillStyle = angry ? "#1c3485" : "#101d55"
    c.beginPath(); c.moveTo(x - 1.3 * S, y)
    c.bezierCurveTo(x - 2.0 * S, y - 0.1 * S, x - 1.8 * S, y - 0.9 * S, x - 1.05 * S, y - 0.75 * S)
    c.bezierCurveTo(x - 0.9 * S, y - 1.5 * S, x + 0.2 * S, y - 1.55 * S, x + 0.4 * S, y - 0.95 * S)
    c.bezierCurveTo(x + 1.0 * S, y - 1.35 * S, x + 1.6 * S, y - 0.9 * S, x + 1.3 * S, y - 0.55 * S)
    c.bezierCurveTo(x + 1.9 * S, y - 0.5 * S, x + 1.8 * S, y, x + 1.3 * S, y); c.closePath(); c.fill(); c.stroke()
}
// the piece of line where it will strike
function zone(c, X, Y, S, x, half, k, col) {
    c.globalAlpha = 0.25 + 0.45 * k; c.fillStyle = col
    c.beginPath(); c.moveTo(X(x - half), Y(0)); c.lineTo(X(x - half * 0.75), Y(0.5 + 0.5 * k)); c.lineTo(X(x + half * 0.75), Y(0.5 + 0.5 * k)); c.lineTo(X(x + half), Y(0)); c.fill()
    c.globalAlpha = 1
}
function pistol(c, x, y, dir, S, bang) {
    c.save(); c.translate(x, y); c.scale(dir, 1); c.lineJoin = "round"; c.fillStyle = "#3f6dff"; c.strokeStyle = CYAN; c.lineWidth = 0.05 * S
    c.beginPath(); c.moveTo(-0.1 * S, -0.19 * S); c.lineTo(0.5 * S, -0.19 * S); c.lineTo(0.5 * S, -0.01 * S); c.lineTo(0.1 * S, 0.01 * S); c.lineTo(0.04 * S, 0.24 * S); c.lineTo(-0.13 * S, 0.2 * S); c.closePath(); c.fill(); c.stroke()
    if (bang) {
        c.fillStyle = "#ffd53d"; c.beginPath()
        for (let i = 0; i < 14; i++) { const a = i * Math.PI / 7, q = (i % 2 ? 0.2 : 0.55) * S; c.lineTo(0.85 * S + Math.cos(a) * q, -0.08 * S + Math.sin(a) * q) }
        c.fill()
    }
    c.restore()
}

export function icon(c, kind, x, y, s) {
    c.save(); c.translate(x, y); c.lineJoin = "round"; c.lineCap = "round"; c.strokeStyle = INK; c.lineWidth = s * 0.13
    if (kind === "eraser") {
        c.rotate(-0.5); c.fillStyle = "#ff7fa8"
        c.beginPath(); c.rect(-s * 0.6, -s * 0.32, s * 1.2, s * 0.64); c.fill(); c.stroke()
        c.beginPath(); c.moveTo(s * 0.1, -s * 0.32); c.lineTo(s * 0.1, s * 0.32); c.stroke()
    } else if (kind === "spring") {
        c.beginPath(); c.moveTo(-s * 0.4, s * 0.6)
        for (let i = 0; i < 4; i++) { c.lineTo(s * 0.4, s * (0.4 - i * 0.3)); c.lineTo(-s * 0.4, s * (0.28 - i * 0.3)) }
        c.lineTo(s * 0.45, -s * 0.68); c.stroke()
    } else if (kind === "gun") {
        c.translate(-s * 0.5, s * 0.05); pistol(c, 0, 0, 1, s * 2.5, false)
    } else if (kind === "fart") {
        c.fillStyle = STINK; c.beginPath(); for (const q of [[-0.4, 0.15, 0.36], [0.1, -0.22, 0.42], [0.42, 0.22, 0.32], [0, 0.3, 0.34]]) { c.moveTo((q[0] + q[2]) * s, q[1] * s); c.arc(q[0] * s, q[1] * s, q[2] * s, 0, 7) } c.fill()
        c.strokeStyle = DARK; c.lineWidth = s * 0.1; line(c, [-s * 0.28, -s * 0.02, -s * 0.12, s * 0.1]); line(c, [s * 0.3, -s * 0.02, s * 0.14, s * 0.1]); c.beginPath(); c.arc(0, s * 0.36, s * 0.14, Math.PI, 2 * Math.PI); c.stroke()
    } else if (kind === "bolt") {
        c.fillStyle = CYAN; c.beginPath(); c.moveTo(s * 0.2, -s * 0.75); c.lineTo(-s * 0.45, s * 0.12); c.lineTo(-s * 0.02, s * 0.12); c.lineTo(-s * 0.2, s * 0.75); c.lineTo(s * 0.45, -s * 0.16); c.lineTo(s * 0.04, -s * 0.16); c.closePath(); c.fill()
    } else {
        c.beginPath(); c.moveTo(-s * 0.8, s * 0.35)
        c.bezierCurveTo(-s * 0.3, s * 0.35, -s * 0.35, -s * 0.5, 0, -s * 0.5)
        c.bezierCurveTo(s * 0.35, -s * 0.5, s * 0.3, s * 0.35, s * 0.8, s * 0.35); c.stroke()
    }
    c.restore()
}

// a runner with what is in the hand
export function runner(c, p, t, col, cap, X, Y, S, wear, plain) {
    const h = figure(c, p, t, col, cap, X, Y, S, wear, plain)
    if (p.aim) pistol(c, h.hand[0], h.hand[1], p.aim, S, p.bang)
    else if (p.item === "gun") pistol(c, h.hand[0], h.hand[1], 1, S, false)
    else if (p.item) icon(c, p.item, h.hand[0], h.hand[1] - 0.2 * S, 0.42 * S)
    return h
}

// ---- what they say. Nothing here ever covers anything else: a bubble climbs, or steps aside, until its place is free

export function wrap(c, text, most, lines) {
    const out = []; let l = ""
    for (let word of text.split(" ")) {
        while (c.measureText(word).width > most) {                  // a word that is wider than a line
            let n = word.length - 1; while (n > 1 && c.measureText(word.slice(0, n)).width > most) n--
            if (l) { out.push(l); l = "" }
            out.push(word.slice(0, n)); word = word.slice(n)
        }
        if (l && c.measureText(l + " " + word).width > most) { out.push(l); l = word } else l = l ? l + " " + word : word
    }
    if (l) out.push(l)
    if (out.length > lines) { out.length = lines; out[lines - 1] = out[lines - 1].replace(/.$/, "") + "\u2026" }
    return out
}
// boxes: [{ x, y (its bottom middle), w, h, lift, side }] in order of importance. Gives those that found a place
export function settle(boxes, W, top) {
    const put = []
    const hit = r => { for (const q of put) if (r.l < q.r + 5 && r.r > q.l - 5 && r.t < q.b + 5 && r.b > q.t - 5) return q; return null }
    const at = (b, lift, side) => { const x = Math.max(b.w / 2 + 6, Math.min(W - b.w / 2 - 6, b.x + side)), y = b.y - lift; return { l: x - b.w / 2, r: x + b.w / 2, t: y - b.h, b: y } }
    for (const b of boxes) {
        let ok = null
        const step = 7, was = b.lift || 0
        for (const y of [Math.max(0, was - step / 3), was]) if (!ok) { const r = at(b, y, b.side || 0); if (r.t >= top && !hit(r)) { ok = r; b.lift = y } }      // where it was, sinking back slowly
        for (const side of [0, b.w * 0.6, -b.w * 0.6, b.w * 1.2, -b.w * 1.2]) for (let y = 0; !ok && y < 420;) {
            const r = at(b, y, side); if (r.t < top) break
            const q = hit(r); if (q) y = Math.max(y + 1, b.y - q.t + 5.1); else { ok = r; b.lift = y; b.side = side }                // over the one in the way
        }
        if (ok) put.push(ok)
        b.at = ok
    }
    return boxes.filter(b => b.at)
}
// Only places are worked out here and the bubbles' tails drawn; the words are ordinary Text items (Words.qml), which cost
// a tenth of text on a canvas. o.out gets them: [{ kind, l, t, w, h, text, col, px, a }]
function labels(c, o, S, heads) {
    const boxes = [], big = Math.round(0.34 * S), small = Math.round(0.27 * S), loud = Math.round(0.42 * S)
    const rank = b => (b.chat ? 0 : 2) + (b.who === o.me ? 0 : 1)
    for (const b of o.talk) b.at = null
    for (const b of o.talk.slice().sort((a, b) => rank(a) - rank(b) || a.age - b.age)) {
        const h = heads.find(h => h.id === b.who); if (!h) continue
        if (b.px !== big) {
            b.px = big; c.font = b.chat ? "600 " + big + "px sans-serif" : "italic 800 " + loud + "px sans-serif"
            b.lines = b.chat ? wrap(c, b.text, 4.4 * S, 3) : [b.text]
            b.w = Math.max(...b.lines.map(l => c.measureText(l).width)) * 1.04 + (b.chat ? 0.5 : 0.15) * S
            b.h = b.chat ? b.lines.length * big * 1.25 + 0.3 * S : 0.55 * S
        }
        b.x = h.x + (b.chat ? 0.3 : 0.2) * S; b.y = h.y - 0.3 * S; b.head = h
        boxes.push(b)
    }
    for (const h of heads) if (h.name && !h.me) boxes.push({ name: h, x: h.x, y: h.y - 0.02 * S, w: small * 0.62 * h.name.length + 6, h: small * 1.25, lift: 0 })
    c.strokeStyle = INK; c.lineWidth = 0.05 * S
    for (const b of settle(boxes, o.w, 100)) {
        const r = b.at, q = { l: r.l, t: r.t, w: r.r - r.l, h: r.b - r.t }
        if (b.name) { if (b.lift <= 0.5 * S) o.out.push(Object.assign(q, { kind: 0, text: b.name.name, col: b.name.col, px: small, a: 1 })); continue }
        if (!b.chat) { o.out.push(Object.assign(q, { kind: 1, text: b.lines[0], col: b.head.col, px: loud, a: Math.min(1, b.age / 0.08) })); continue }
        const a = Math.min(1, b.age / 0.1, (b.life - b.age) / 0.4)
        c.globalAlpha = Math.max(0, a); c.beginPath(); c.moveTo(Math.max(r.l + 12, Math.min(r.r - 12, b.head.x)), r.b - 2); c.lineTo(b.head.x, b.head.y - 0.06 * S); c.stroke(); c.globalAlpha = 1
        o.out.push(Object.assign(q, { kind: 2, text: b.lines.join("\n"), col: INK, px: big, a: a }))
    }
}

// ---- the whole picture
// o: S pixels a metre, w h, cx cy (left bottom corner in metres), me, eye (whom the picture follows), who: { id: { name, color, hat, bot } }

export function world(c, w, o) {
    const S = o.S, X = x => (x - o.cx) * S, Y = y => o.h - (y - o.cy) * S
    const x0 = o.cx - 1, x1 = o.cx + o.w / S + 1, nobody = { name: "", color: 0, hat: 0 }
    const fine = o.fine || 1                                        // a coarser picture for a slow machine
    c.save(); c.scale(fine, fine); c.clearRect(0, 0, o.w, o.h); o.out = []
    c.textAlign = "center"
    for (const s of o.signs) if (s.x > x0 - 8 && s.x < x1 + 8) {
        c.fillStyle = "#a9d8ff"; c.font = "600 " + Math.round(0.42 * S) + "px sans-serif"
        s.text.split("\n").forEach((l, i) => c.fillText(l, X(s.x), Y(ground(s.x) + 5.1 - i * 0.55)))
    }
    for (const s of w.track.things) if (s.k === "stamp" && s.x > x0 - 2 && s.x < x1 + 2) stamp(c, w, s, X, Y, S, -20)
    for (const s of w.track.things) if (s.k === "storm" && s.x > x0 - 3 && s.x < x1 + 3) {
        const on = stormOn(s, w.t), soon = stormSoon(s, w.t)
        zone(c, X, Y, S, s.x, s.w, on ? 1 : soon ? 0.5 + 0.3 * Math.sin(w.t * 20) : 0, on || soon ? CYAN : BLUE)
        thundercloud(c, X(s.x) + (soon ? 0.05 * S * Math.sin(w.t * 60) : 0), Y(6.2), S, on || soon)
        if (on) lightning(c, X(s.x), Y(6.2), X(s.x), Y(0), s.x * 7 + Math.floor(w.t * 14), S)
    }
    for (const q of w.bolts) if (q.x > x0 - 3 && q.x < x1 + 3) {
        const k = 1 - (q.t0 - w.t) / STRIKE
        if (k < 1) { zone(c, X, Y, S, q.x, ZONE, k * (0.8 + 0.2 * Math.sin(w.t * 40)), HOT); thundercloud(c, X(q.x), Y(6.4 + 2.5 * Math.max(0, 1 - k * 3)), S, true) }
        else if (w.t < q.t0 + 0.28) { thundercloud(c, X(q.x), Y(6.4), S, true); lightning(c, X(q.x), Y(6.4), X(q.x), Y(0), q.t0 * 50 + Math.floor(w.t * 14), S * 1.25) }
    }
    if (LEN < x1 && !w.endless) {                                                 // the finish: a flag that is part of the line
        const g = ground(LEN); c.strokeStyle = INK; c.lineWidth = 0.1 * S
        line(c, [X(LEN), Y(g), X(LEN), Y(g + 4.2)])
        for (let i = 0; i < 12; i++) {
            const a = i % 4, b = Math.floor(i / 4), y = g + 4.2 - b * 0.4 + 0.07 * Math.sin(w.t * 6 + a)
            c.fillStyle = (a + b) % 2 ? INK : DARK; c.fillRect(X(LEN + a * 0.4), Y(y), 0.4 * S + 1, 0.4 * S + 1)
        }
    }
    track(c, w, X, Y, S, x0, x1)

    let me = null
    for (const p of w.players) if (p.id === o.me) me = p
    for (const k of w.track.pickups) if (k.x > x0 && k.x < x1) {
        const g = ground(k.x), got = me && me.taken[k.x], b = 0.08 * Math.sin(w.t * 4 + k.x)
        for (let i = 1; i <= 2; i++) {
            const y = g + (i === 1 ? 1.0 : 3.0) + b
            c.globalAlpha = got ? 0.15 : 1
            c.fillStyle = "#0d1a4d"; c.strokeStyle = CYAN; c.lineWidth = 0.06 * S
            c.beginPath(); c.arc(X(k.x), Y(y), 0.62 * S, 0, 2 * Math.PI); c.fill(); c.stroke()
            icon(c, i === 1 ? k.low : k.high, X(k.x), Y(y), 0.4 * S)
        }
        c.globalAlpha = 1
    }
    if (w.rub !== undefined && w.rub > x0 - 2.5) icon(c, "eraser", X(w.rub - 0.7 + 0.22 * Math.sin(w.t * 23)), Y(1.25 + 0.1 * Math.sin(w.t * 46)), 2.1 * S)      // it comes after you
    for (const d of o.dust) {
        c.globalAlpha = Math.max(0, d.life / d.full); c.fillStyle = d.col
        c.beginPath(); c.arc(X(d.x), Y(d.y), d.r * S, 0, 2 * Math.PI); c.fill()
    }
    c.globalAlpha = 1

    const many = w.players.length > 6, heads = []
    // clouds nobody wants to be in
    for (const q of w.clouds) if (w.t >= q.t0 && q.x > x0 && q.x - 14 < x1) {
        const from = smellFrom(q, w.t), f = Math.min(1, (q.t1 - w.t) / 1.2); c.fillStyle = STINK
        for (let i = 0; i < 13; i++) {
            const x = q.x - (q.x - from) * (i + 0.5) / 13, b = Math.sin(w.t * 1.7 + i * 2.1)
            c.globalAlpha = (0.24 + 0.06 * (i % 3)) * f; c.beginPath(); c.arc(X(x + 0.2 * b), Y(0.7 + 0.5 * (i % 2) + 0.14 * b), (0.75 + 0.14 * ((i * 5) % 4)) * S, 0, 7); c.fill()
        }
        c.globalAlpha = 0.8 * f; c.strokeStyle = STINK; c.lineWidth = 0.07 * S               // and the lines everybody knows
        for (let i = 0; i < 4; i++) {
            const x = q.x - (q.x - from) * (i + 0.6) / 4, y = 1.9 + 0.15 * Math.sin(w.t * 3 + i), u = 0.16 * Math.sin(w.t * 5 + i)
            c.beginPath(); c.moveTo(X(x), Y(y)); c.bezierCurveTo(X(x + 0.3 + u), Y(y + 0.3), X(x - 0.3 + u), Y(y + 0.55), X(x + u), Y(y + 0.9)); c.stroke()
        }
        c.globalAlpha = 1
    }
    for (const p of w.players) { p.aim = 0; p.bang = false }
    for (const q of w.shots) if (w.t < q.t0 + 0.35) {
        let a = null, b = null
        for (const p of w.players) { if (p.id === q.by) a = p; if (p.id === q.to) b = p }
        if (!a) continue
        if (!b) {                                                   // into the air
            a.aim = 1; a.bang = w.t >= q.t0 && w.t < q.t0 + 0.12
            if (a.bang) { c.strokeStyle = "#ffe98a"; c.lineWidth = 0.09 * S; line(c, [X(a.x + 0.9), Y(a.y + 1.3), X(a.x + 27), Y(a.y + 6)]) }
            continue
        }
        a.aim = q.back ? -1 : 1; a.bang = w.t >= q.t0 && w.t < q.t0 + 0.12
        const k = 1 - (q.t0 - w.t) / AIM, ya = Y(a.y + 1.3), yb = Y(b.y + 1.05), xa = X(a.x + 0.9 * a.aim), off = q.up || (b.x - a.x) * a.aim < 0
        if (k < 1) {
            c.strokeStyle = off ? CYAN : HOT; c.globalAlpha = 0.3 + 0.3 * k; c.lineWidth = 0.035 * S; line(c, [xa, ya, X(b.x), yb]); c.globalAlpha = 1
            const R = (1.7 - 0.9 * k) * S; c.lineWidth = 0.075 * S
            c.beginPath(); c.arc(X(b.x), yb, R, 0, 7); c.stroke()
            for (const d of [[1, 0], [-1, 0], [0, 1], [0, -1]]) line(c, [X(b.x) + d[0] * R * 0.75, yb + d[1] * R * 0.75, X(b.x) + d[0] * R * 1.25, yb + d[1] * R * 1.25])
        } else if (a.bang) { c.strokeStyle = "#ffe98a"; c.lineWidth = 0.09 * S; line(c, off ? [xa, ya, xa + a.aim * 26 * S, ya - 5 * S] : [xa, ya, X(b.x), yb]) }
    }
    for (let i = 0; i <= w.players.length; i++) {                   // you last, so you are in front
        const p = i < w.players.length ? w.players[i] : me
        if (!p || (p === me && i < w.players.length) || p.x < x0 - 1 || p.x > x1 + 1 || (p.st === "fall" && p.stT > 0.75)) continue
        const l = o.who[p.id] || nobody
        const apart = o.crowd && p !== me                           // Crowd.qml paints the others
        if (many && p !== me) c.globalAlpha = 0.72
        const h = apart ? [X(p.x) + (p.head ? p.head[0] : 0.1) * S, Y(p.y) + (p.head ? p.head[1] : -1.75) * S] : runner(c, p, w.t, p.sick > w.t ? Qt.tint(COLORS[l.color], "#90a4ff5e") : COLORS[l.color], l.hat, X, Y, S, l.wear, many && p !== me)
        c.globalAlpha = 1
        const tall = TALL[l.hat] || 0.04
        heads.push({ id: p.id, me: p === me, x: h[0], y: h[1] - (0.34 + tall) * S, name: l.bot ? "" : l.name, col: COLORS[l.color] })
        if (p === me && p.st !== "done") {
            c.fillStyle = COLORS[l.color]; c.beginPath(); const y = h[1] - (0.34 + tall) * S
            c.moveTo(h[0] - 0.14 * S, y - 0.18 * S); c.lineTo(h[0] + 0.14 * S, y - 0.18 * S); c.lineTo(h[0], y); c.fill()
        }
    }
    labels(c, o, S, heads)
    // a wave comes from behind
    if (me) for (const q of w.waves) if (q.by !== me.id && q.x < x0 + 1 && me.x - q.x < 32 && me.x > q.x) {
        c.globalAlpha = 0.7 + 0.3 * Math.sin(w.t * 25); icon(c, "bump", 0.9 * S, Y(ground(o.cx) + 1.2), 0.5 * S); c.globalAlpha = 1
    }
    c.restore()
}

// a bolt of light
export function flash(c, w, h) {
    c.clearRect(0, 0, w, h); c.lineJoin = "round"
    const p = [[0.66, 0.08], [0.24, 0.54], [0.48, 0.56], [0.34, 0.92], [0.78, 0.42], [0.53, 0.4]]
    for (const [k, col, a] of [[0.24, BLUE, 0.45], [0.1, CYAN, 1]]) { c.globalAlpha = a; c.strokeStyle = col; c.lineWidth = k * w; c.beginPath(); p.forEach((q, i) => i ? c.lineTo(q[0] * w, q[1] * h) : c.moveTo(q[0] * w, q[1] * h)); c.closePath(); c.stroke() }
    c.globalAlpha = 1; c.fillStyle = INK; c.fill()
}
// the lit corners of a card, and the light along its top edge. m: how far the picture reaches over the card
export function corners(c, w, h, m, r) {
    c.clearRect(0, 0, w, h); c.lineCap = "round"; const l = 34
    for (const [k, col, a] of [[9, BLUE, 0.3], [5, CYAN, 0.35], [2.4, CYAN, 1]]) {
        c.globalAlpha = a; c.strokeStyle = col; c.lineWidth = k
        for (const [x, y, sx, sy] of [[m, m, 1, 1], [w - m, m, -1, 1], [m, h - m, 1, -1], [w - m, h - m, -1, -1]]) {
            c.beginPath(); c.moveTo(x, y + sy * (r + l)); c.lineTo(x, y + sy * r); c.quadraticCurveTo(x, y, x + sx * r, y); c.lineTo(x + sx * (r + l), y); c.stroke()
        }
    }
    const g = c.createLinearGradient(w * 0.3, 0, w * 0.7, 0); g.addColorStop(0, "rgba(53,228,255,0)"); g.addColorStop(0.5, "rgba(190,247,255,1)"); g.addColorStop(1, "rgba(53,228,255,0)")
    c.strokeStyle = g; for (const [k, a] of [[7, 0.25], [2.2, 1]]) { c.globalAlpha = a; c.lineWidth = k; c.beginPath(); c.moveTo(w * 0.3, m); c.lineTo(w * 0.7, m); c.stroke() }
    c.globalAlpha = 1
}
// where a runner is shown: light behind, wind going by, and the line that fades out at both ends
export function spot(c, w, hh, g0, S) {
    const m = w / 2, y0 = g0 - 1.05 * S, r = 1.75 * S, h = c.createRadialGradient(m, y0, 0, m, y0, r); c.clearRect(0, 0, w, hh)
    h.addColorStop(0, "rgba(47,98,255,0.5)"); h.addColorStop(0.55, "rgba(47,98,255,0.18)"); h.addColorStop(1, "rgba(47,98,255,0)"); c.fillStyle = h; c.fillRect(m - r, y0 - r, 2 * r, 2 * r)
    c.lineCap = "butt"
    for (const [k, col, a] of [[0.3, "47,98,255", 0.3], [0.15, "53,228,255", 0.5], [0.05, "238,251,255", 1]]) {
        const g = c.createLinearGradient(0, 0, w, 0); g.addColorStop(0, "rgba(" + col + ",0)"); g.addColorStop(0.22, "rgba(" + col + "," + a + ")"); g.addColorStop(0.78, "rgba(" + col + "," + a + ")"); g.addColorStop(1, "rgba(" + col + ",0)")
        c.globalAlpha = 1; c.strokeStyle = g; c.lineWidth = k * S; c.beginPath(); c.moveTo(0, g0); c.lineTo(w, g0); c.stroke()
    }
}
// things from the race in thin light, and the wind between them. around: either side of the middle; else along the bottom
const DRAWN = {
    gun: [[-1, -0.35, 0.95, -0.35, 0.95, 0.08, 0.1, 0.08, 0, 0.32, -0.36, 0.32, -0.5, 0.8, -0.98, 0.8, -0.78, 0.08, -1, -0.05, -1, -0.35], [-0.6, -0.35, -0.45, -0.55, -0.3, -0.35]],
    bolt: [[0.25, -1, -0.55, 0.15, -0.05, 0.15, -0.28, 1, 0.58, -0.22, 0.08, -0.22, 0.25, -1]],
    spring: [[-0.6, 0.9, 0.6, 0.9], [-0.45, 0.9, 0.45, 0.6, -0.45, 0.35, 0.45, 0.08, -0.45, -0.18, 0.45, -0.45, -0.45, -0.7], [-0.6, -0.75, 0.6, -0.75]],
    flag: [[-0.6, 1, -0.6, -0.95, 0.8, -0.95, 0.5, -0.45, 0.8, 0.05, -0.6, 0.05], [-0.13, -0.95, -0.13, 0.05], [0.33, -0.95, 0.33, 0.05], [-0.6, -0.45, 0.5, -0.45]],
    shoe: [[-0.85, -0.6, -0.3, -0.6, 0.1, -0.1, 0.75, 0.08, 0.95, 0.45, -0.85, 0.45, -0.85, -0.6], [-0.95, 0.68, 1, 0.68], [-0.12, -0.32, 0.08, -0.45], [0.08, -0.12, 0.28, -0.26]],
    cloud: []
}
export function charms(c, w, h, left, around) {
    c.clearRect(0, 0, w, h); c.lineJoin = c.lineCap = "round"
    const l = w - left, put = (kind, u, v, s, turn, col) => {
        c.save(); c.translate(left + u * l, v * h); c.rotate(turn); c.scale(s, s); c.beginPath()
        for (const q of DRAWN[kind]) for (let i = 0; i < q.length; i += 2) if (i) c.lineTo(q[i], q[i + 1]); else c.moveTo(q[i], q[i + 1])
        if (kind === "cloud") { c.moveTo(-0.7, 0.35); c.bezierCurveTo(-1.25, 0.3, -1.1, -0.35, -0.6, -0.25); c.bezierCurveTo(-0.45, -0.85, 0.35, -0.85, 0.42, -0.3); c.bezierCurveTo(1.05, -0.45, 1.2, 0.32, 0.65, 0.35); c.closePath(); c.moveTo(0.1, 0.5); c.lineTo(-0.12, 0.85); c.lineTo(0.12, 0.85); c.lineTo(-0.08, 1.2) }
        for (const [k, a] of [[5, 0.16], [1.7, 0.75]]) { c.globalAlpha = a; c.strokeStyle = col; c.lineWidth = k / s; c.stroke() }
        c.restore()
    }
    const k = Math.min(1, h / 560)
    const list = around ? [["cloud", 0.12, 0.2, 34], ["bolt", 0.25, 0.4, 22], ["gun", 0.1, 0.52, 27], ["spring", 0.2, 0.86, 22], ["flag", 0.88, 0.2, 28], ["shoe", 0.77, 0.4, 25], ["bolt", 0.91, 0.52, 25], ["cloud", 0.81, 0.86, 30]]
        : [["spring", 0.09, 0.88, 21], ["cloud", 0.26, 0.8, 29], ["gun", 0.44, 0.89, 25], ["bolt", 0.6, 0.79, 22], ["shoe", 0.76, 0.89, 24], ["flag", 0.92, 0.8, 24]]
    list.forEach((q, i) => put(q[0], q[1], q[2], q[3] * k, (i % 2 ? 1 : -1) * 0.14, i % 3 === 1 ? CYAN : "#5b86ff"))
    for (let i = 0; i < 14; i++) {                                  // the wind
        const a = Math.abs(Math.sin(i * 53.3) * 713.7) % 1, b = Math.abs(Math.sin(i * 17.9) * 391.3) % 1, x = left + (around ? (i % 2 ? 0.02 + 0.2 * a : 0.72 + 0.2 * a) : 0.02 + 0.86 * a) * l, y = (around ? 0.1 + 0.85 * b : 0.72 + 0.24 * b) * h
        c.globalAlpha = 0.35; c.strokeStyle = i % 3 ? BLUE : CYAN; c.lineWidth = 1.5; c.beginPath(); c.moveTo(x, y); c.lineTo(x + 24 + 50 * b, y); c.stroke()
    }
    c.globalAlpha = 1
}

// ---- the small signs of the menu, in a square of 20
export function sign(c, name, col) {
    c.clearRect(0, 0, 20, 20); c.strokeStyle = c.fillStyle = col; c.lineWidth = 1.8; c.lineJoin = c.lineCap = "round"
    const l = (...p) => { c.beginPath(); for (let i = 0; i < p.length; i += 2) if (i) c.lineTo(p[i], p[i + 1]); else c.moveTo(p[i], p[i + 1]); c.stroke() }
    const o = (x, y, r) => { c.beginPath(); c.arc(x, y, r, 0, 7); c.stroke() }
    if (name === "play") { l(4, 18, 4, 3, 16, 3, 13, 7, 16, 11, 4, 11); c.fillRect(7, 3, 3, 4); c.fillRect(10, 7, 3, 4) }
    else if (name === "runner") { o(11.5, 3.8, 2.3); l(10.5, 7.5, 8.8, 12, 12.5, 14.5, 11.5, 18.5); l(8.8, 12, 7, 15, 3, 15); l(5, 10.5, 7, 8, 10.5, 7.8, 13, 10.5, 16, 10) }
    else if (name === "board") { l(2, 18, 2, 12, 7, 12, 7, 18); l(7, 12, 7, 5, 13, 5, 13, 18); l(13, 9, 18, 9, 18, 18, 2, 18) }
    else for (const [y, x] of [[4, 13], [10, 6], [16, 11]]) { l(2, y, 18, y); c.beginPath(); c.arc(x, y, 2.6, 0, 7); c.fill() }
}
// ---- a sign of its own for every room
const SIGNS = {
    bolt: DRAWN.bolt,
    city: [[-1, 0.9, -1, -0.1, -0.5, -0.1, -0.5, -0.75, 0, -0.75, 0, 0.1, 0.4, 0.1, 0.4, -0.4, 0.95, -0.4, 0.95, 0.9, -1, 0.9]],
    bridge: [[-1, 0.4, 1, 0.4], [-0.5, 0.85, -0.5, -0.7], [0.5, 0.85, 0.5, -0.7], [-1, 0.3, -0.5, -0.7, -0.2, -0.1, 0.2, -0.1, 0.5, -0.7, 1, 0.3]],
    exit: [[-0.95, -0.75, -0.95, 0.75], [-0.6, 0, 0.9, 0], [0.3, -0.6, 0.9, 0, 0.3, 0.6]],
    robot: [[-0.75, -0.4, 0.75, -0.4, 0.75, 0.75, -0.75, 0.75, -0.75, -0.4], [0, -0.4, 0, -0.9], [-0.32, 0, -0.32, 0.15], [0.32, 0, 0.32, 0.15], [-0.3, 0.45, 0.3, 0.45]],
    laser: [[-1, 0.8, 0.95, -0.1], [-1, 0.3, 0.95, -0.6], [-0.7, -0.35, 0.5, -0.9], [-0.1, 0.9, 0.95, 0.42]],
    chip: [[-0.55, -0.55, 0.55, -0.55, 0.55, 0.55, -0.55, 0.55, -0.55, -0.55], [-0.95, -0.25, -0.55, -0.25], [-0.95, 0.25, -0.55, 0.25], [0.55, -0.25, 0.95, -0.25], [0.55, 0.25, 0.95, 0.25], [-0.25, -0.95, -0.25, -0.55], [0.25, -0.95, 0.25, -0.55], [-0.25, 0.55, -0.25, 0.95], [0.25, 0.55, 0.25, 0.95]],
    pixel: [[0, -0.3, 0.22, -0.3, 0.22, -0.62, 0.7, -0.62, 0.7, -0.32, 0.95, -0.32, 0.95, 0.1, 0.7, 0.1, 0.7, 0.35, 0.45, 0.35, 0.45, 0.6, 0.2, 0.6, 0.2, 0.85, -0.2, 0.85, -0.2, 0.6, -0.45, 0.6, -0.45, 0.35, -0.7, 0.35, -0.7, 0.1, -0.95, 0.1, -0.95, -0.32, -0.7, -0.32, -0.7, -0.62, -0.22, -0.62, -0.22, -0.3, 0, -0.3]],
    sign: [[-0.9, -0.5, 0.4, -0.5, 0.95, 0, 0.4, 0.5, -0.9, 0.5, -0.9, -0.5], [-0.5, 0, 0.3, 0]]
}
const ROOM = { "Thunder Road": "bolt", "Storm Bay": "cloud", "Volt Valley": "bolt", "Midnight": "moon", "Moonlight Mile": "moon", "The Rooftop": "city", "Skyline": "city", "Circuit City": "chip", "Neon Alley": "sign", "Blue Bridge": "bridge", "Last Exit": "exit", "Robot Road": "robot", "Laser Lane": "laser", "Pixel Park": "pixel" }
const LIGHTS = [CYAN, "#6f95ff", "#a98bff", "#ff7fc0", "#5df2c8"]
export function hasSign(name) { return ROOM[name] !== undefined }
export function lightOf(name) { let n = 7; for (let i = 0; i < name.length; i++) n = (n * 31 + name.charCodeAt(i)) % 9973; return LIGHTS[n % LIGHTS.length] }
export function roomSign(c, name, s) {
    const kind = ROOM[name]; c.clearRect(0, 0, s, s); if (!kind) return
    c.save(); c.translate(s / 2, s / 2); c.scale(s * 0.36, s * 0.36); c.lineJoin = c.lineCap = "round"; c.strokeStyle = lightOf(name); c.beginPath()
    if (kind === "moon") { c.arc(0, 0, 0.9, 0.12 * Math.PI, 1.38 * Math.PI); c.quadraticCurveTo(-0.35, 0.45, 0.84, 0.33) }
    else if (kind === "cloud") { c.moveTo(-0.7, 0.3); c.bezierCurveTo(-1.25, 0.25, -1.1, -0.4, -0.6, -0.3); c.bezierCurveTo(-0.45, -0.95, 0.35, -0.95, 0.42, -0.35); c.bezierCurveTo(1.1, -0.5, 1.2, 0.3, 0.7, 0.3); c.closePath(); c.moveTo(0.1, 0.35); c.lineTo(-0.2, 0.7); c.lineTo(0.12, 0.68); c.lineTo(-0.08, 1) }
    else for (const q of SIGNS[kind]) for (let i = 0; i < q.length; i += 2) if (i) c.lineTo(q[i], q[i + 1]); else c.moveTo(q[i], q[i + 1])
    for (const [k, a] of [[6, 0.22], [2, 1]]) { c.globalAlpha = a; c.lineWidth = k / (s * 0.36); c.stroke() }
    c.restore()
}
// racing stripes across the corner of a card
export function stripes(c, w, h) {
    c.save(); for (const [x, b, a] of [[0.7, 46, 0.1], [0.775, 22, 0.13], [0.82, 9, 0.2]]) {
        const g = c.createLinearGradient(0, 0, 0, h * 0.62); g.addColorStop(0, "rgba(63,120,255," + a + ")"); g.addColorStop(1, "rgba(63,120,255,0)")
        const l = w * x + 90; c.fillStyle = g; c.beginPath(); c.moveTo(l, 0); c.lineTo(l + b, 0); c.lineTo(l + b - h * 0.24, h * 0.62); c.lineTo(l - h * 0.24, h * 0.62); c.closePath(); c.fill()
    }
    c.restore()
}
