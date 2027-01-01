// The runners: how they move, their bodies, hair and clothes. Metres, x forward, y up, feet at 0

export const COLORS = ["#ffd53d", "#ff7d6b", "#63e6b4", "#8fd0ff", "#ff9f45", "#c79bff", "#ff9ccf", "#b8e35a", "#4fd8e6", "#e8d3b0", "#ff5f8f", "#a9b8ff"]
export const CLOTH = ["#eefbff", "#33448f", "#ff4d5e", "#ff9f45", "#ffd53d", "#2fcf7a", "#35e4ff", "#2f62ff", "#8a5cff", "#ff6fb5", "#a8703f", "#8f9bb8"]
const TRIM = ["#2f9dff", "#35e4ff", "#ffe98a", "#fff6cf", "#ff4dd2", "#e2ff6e", "#ffffff", "#6ff0ff", "#ffa6f5", "#fff0a8", "#ffc06b", "#35e4ff"]        // the light sewn into each color
// what a runner wears: five numbers, the kind times 16 plus the color; in the first one 128 more is a girl
export const WEAR = [
    ["Hair"],
    ["Light Tee", "Strip Jacket", "Puffer", "Hoodie", "Bolt Jersey", "Core Armor"],
    ["Track Pants", "Cargo Shorts", "Ring Leggings", "Pleated Skirt", "Baggy Jeans"],
    ["Trail Runners", "High Boots", "Rocket Shoes", "Hover Soles"],
    ["Nothing", "Lightning Scarf", "Light Cape", "Jetpack", "Wings", "Backpack"]
]
// boys, girls: the number of a haircut in what a runner wears, its name, and how it is drawn below
export const HAIR = [[1, 2, 7, 0, 3, 4], [3, 4, 5, 6, 1, 2]]
export const CUTS = [["Spikes", "Quiff", "Mohawk", "Bald", "Afro", "Dreads"], ["Ponytail", "Long", "Bob", "Buns", "Curls", "Pixie"]]
const CUT = [[1, 2, 7, 0, 10, 11], [3, 4, 5, 6, 8, 9]]
// ready-made: hair color, top, bottoms for a boy and for a girl, shoes, back
export const OUTFITS = [
    { name: "Neon", wear: [10, 0x17, 0x01, 0x21, 0x00, 0x00] },
    { name: "Thunder", wear: [4, 0x46, 0x11, 0x37, 0x27, 0x14] },
    { name: "Hero", wear: [1, 0x42, 0x01, 0x31, 0x12, 0x24] },
    { name: "Rocket", wear: [2, 0x50, 0x27, 0x27, 0x12, 0x32] },
    { name: "Street", wear: [3, 0x38, 0x47, 0x47, 0x00, 0x53] },
    { name: "Angel", wear: [0, 0x06, 0x00, 0x30, 0x36, 0x40] },
    { name: "Winter", wear: [10, 0x23, 0x41, 0x21, 0x10, 0x57] },
    { name: "Party", wear: [9, 0x19, 0x08, 0x38, 0x39, 0x16] }
]
export const DRESS = [0x1a, 0x17, 0x01, 0x00, 0x14]
// need: which record opens it, and from what number
export const HATS = [
    { name: "Nothing", say: "Show your hair" },
    { name: "Light Visor", say: "Yours from the start" },
    { name: "Headphones", need: "races", n: 1, say: "Finish a race" },
    { name: "Cat Ears", need: "races", n: 10, say: "Finish 10 races" },
    { name: "Space Helmet", need: "wins", n: 5, say: "Win 5 races" },
    { name: "Antenna", need: "flat", n: 10, say: "Get flattened 10 times" },
    { name: "Storm Cloud", need: "fall", n: 50, say: "Fall into 50 holes" },
    { name: "Neon Horns", need: "mean", n: 20, say: "Bring down 20 others" },
    { name: "Lightning Crown", need: "bestStreak", n: 3, say: "Win 3 races in a row" },
    { name: "Light Ring", need: "clean", n: 1, say: "Finish a race without a scratch" }
]
export const TALL = [0.04, 0.04, 0.1, 0.2, 0.16, 0.42, 0.62, 0.24, 0.3, 0.26]      // how far each reaches over the head

const INK = "#eefbff", DARK = "#070d26", CYAN = "#35e4ff", LEG = 0.45, ARM = 0.31, PI = Math.PI

// shades, worked out once each
const shades = {}
function shade(f, x, k) { const n = x + f + k; return shades[n] || (shades[n] = String(f ? Qt.lighter(x, k) : Qt.darker(x, k))) }
function darker(x, k) { return shade(0, x, k) }
function lighter(x, k) { return shade(1, x, k) }

function knee(hx, hy, fx, fy, len, side) {          // the joint between hip and foot
    let dx = fx - hx, dy = fy - hy, d = Math.hypot(dx, dy)
    if (d > 2 * len - 0.005) { const k = (2 * len - 0.005) / d; dx *= k; dy *= k; d = 2 * len - 0.005 }
    const h = Math.sqrt(Math.max(0, len * len - d * d / 4)) * side
    return [hx + dx / 2 - dy / d * h, hy + dy / 2 + dx / d * h, hx + dx, hy + dy]
}
// where a foot is in its step: it stands still on the line, then swings through, heel high
function foot(ph, v) {
    ph = ((ph % 1) + 1) % 1
    const L = 1.2 + 0.2 * v, run = Math.min(1, v / 7), st = 0.58 - 0.3 * run, r = st * L / 2
    if (ph < st) return [r - 2 * r * ph / st, 0]
    const k = (ph - st) / (1 - st), e = k * k * (3 - 2 * k)
    return [-r + 2 * r * e - 0.25 * run * Math.sin(k * PI) * (1 - k), (0.14 + 0.5 * run) * Math.sin(PI * Math.pow(k, 0.8)) * (1 - 0.35 * k)]
}
const mix = (a, b, u) => [a[0] + (b[0] - a[0]) * u, a[1] + (b[1] - a[1]) * u]

// plain: without the soft light round the trims, for runners in a crowd. Returns the head's middle; its hand is in .hand
export function figure(c, p, t, col, cap, X, Y, S, wear, plain) {
    const W = wear && wear.length === 5 ? wear : DRESS, girl = W[0] > 127, slim = girl ? 0.92 : 1, base = c.globalAlpha
    const kind = i => i ? W[i] >> 4 : W[0] >> 4 & 7, cloth = i => CLOTH[(W[i] & 15) % 12], trim = i => TRIM[(W[i] & 15) % 12]
    const v = p.v, run = Math.min(1, v / 7), air = !p.on, fast = Math.min(1, v / 8)
    let hip = 0.84, lean = 0.05 + 0.028 * v, f1, f2, a1, a2, roll = 0, sq = 1, head = 0, bones = false
    const swing = Math.sin(2 * PI * p.phase), beat = Math.cos(4 * PI * (p.phase - 0.14))
    if (v < 0.3) {
        f1 = [0.13, 0]; f2 = [-0.13, 0]; hip += 0.012 * Math.sin(t * 3 + p.id); lean = 0.02
        a1 = [0.12, 0.25]; a2 = [-0.12, 0.2]
    } else {
        hip += -0.07 * run * beat - 0.02
        f1 = foot(p.phase, v); f2 = foot(p.phase + 0.5, v)
        const A = 0.35 + 0.6 * run, B = 0.4 + 1.2 * run
        a1 = [-A * swing, B]; a2 = [A * swing, B]
    }
    if (p.st === "run" && p.on && !p.hold && v > 1.5) {             // braking: leaning back, heels in front
        const j = 0.02 * Math.sin(t * 60)
        lean = -0.32; hip = 0.72; f1 = [0.62, j]; f2 = [0.4, 0]; a1 = [1.5, 0.3]; a2 = [-1.0, 0.4]
    }
    if (air && (p.st === "run" || p.st === "done")) {
        const up = Math.max(-1, Math.min(1, p.vy / 10))             // knees up on the way up, legs ahead for the landing
        lean = 0.12 + 0.1 * up
        f1 = [0.42 - 0.08 * up, 0.2 + 0.28 * Math.max(0, up)]; f2 = [-0.42 * Math.max(0.1, 0.5 + up / 2) + 0.12 * (1 - up), 0.12 + 0.12 * up]
        a1 = [1.9 + 0.5 * up, 0.5]; a2 = [-1.3 - 0.4 * up, 0.6]
        if (p.st === "done") { a1 = [2.7, 0.3]; a2 = [-2.7, -0.3]; f1 = [0.2, 0.1]; f2 = [-0.2, 0.1] }
    }
    if (p.st === "fall") {
        lean = 0; f1 = [0.35 * Math.sin(t * 24), 0.15]; f2 = [-0.35 * Math.sin(t * 24), 0.15]
        a1 = [2.6 + 0.5 * Math.sin(t * 30), 0.3]; a2 = [-2.6 + 0.5 * Math.cos(t * 30), -0.3]
    }
    if (p.st === "trip") {
        roll = Math.min(1, p.stT / 0.5) * 2 * PI
        const k = Math.sin(Math.min(1, p.stT / 0.55) * PI)
        hip = 0.84 - 0.3 * k; lean = 0.9 * k; f1 = [0.3 * k + 0.1, 0.25 * k]; f2 = [0.1 * k - 0.1, 0.3 * k]; a1 = [1.4, 1.2 * k]; a2 = [0.9, 1.4 * k]
        if (p.stT > 0.55) { hip = 0.55; f1 = [0.35, 0]; f2 = [-0.1, 0]; lean = 0.4; head = 0.2 * Math.sin(t * 20) }
    }
    if (p.st === "flat") {                                          // pressed like a spring, then it opens
        const k = p.stT
        sq = k < 0.6 ? 0.13 : 0.13 + 0.87 * Math.min(1, (k - 0.6) / 0.25) + 0.15 * Math.sin(Math.max(0, k - 0.6) * 18)
        f1 = [0.2, 0]; f2 = [-0.2, 0]; a1 = [1.2, 0.3]; a2 = [-1.2, -0.3]; lean = 0
    }
    if (p.st === "zap") {                                           // stiff, everything spread, trembling, and now and then you see the bones
        const j = 0.12 * Math.sin(t * 90); hip = 0.86; lean = 0; f1 = [0.36 + j * 0.3, 0.05]; f2 = [-0.36 - j * 0.3, 0.05]; a1 = [2.1 + j, 0.2]; a2 = [-2.1 + j, -0.2]
        bones = Math.sin(t * 32) > 0
    }
    if (p.aim) a1 = [p.aim * PI / 2 - lean * 0.5, 0]
    if (p.st === "up") { const k = p.stT / 0.35; hip = 0.5 + 0.34 * k; lean = 0.5 * (1 - k); f1 = [0.15, 0]; f2 = [-0.15, 0]; a1 = [0.5, 0.4]; a2 = [0.2, 0.4] }

    // ---- tools
    let back = false                                                // drawing the far side
    const sx = p.st === "flat" ? 1 + (1 - Math.min(1, sq)) * 0.7 : 1, cs = Math.cos(roll), sn = Math.sin(roll), mid = 0.8
    const P = q => {                                                // body to screen
        const x = q[0], y = q[1], u = x * cs + (y - mid) * sn, w = -x * sn + (y - mid) * cs + mid
        return [X(p.x + u * sx), Y(p.y + 0.06 + w * sq)]
    }
    const paint = (x, far) => bones ? (far ? "#8fbfe0" : INK) : far ? darker(x, 1.45) : x
    const limb = (a, b, wa, wb, fill) => {                          // a rounded piece that gets thinner
        const A = P(a), B = P(b), g = Math.atan2(B[1] - A[1], B[0] - A[0])
        c.fillStyle = fill; c.beginPath(); c.arc(A[0], A[1], Math.max(0.1, wa * S / 2), g + PI / 2, g + PI * 1.5); c.arc(B[0], B[1], Math.max(0.1, wb * S / 2), g - PI / 2, g + PI / 2); c.closePath(); c.fill()
    }
    const path = pts => { c.beginPath(); pts.forEach((q, i) => { const s = P(q); if (i) c.lineTo(s[0], s[1]); else c.moveTo(s[0], s[1]) }) }
    const poly = (pts, fill) => { path(pts); c.closePath(); c.fillStyle = fill; c.fill() }
    const line = (pts, w, stroke) => { path(pts); c.lineWidth = w * S; c.strokeStyle = stroke; c.stroke() }
    const light = (pts, stroke, w) => {                             // a strip that shines
        if (bones || (plain && back)) return
        w = w || 0.032; path(pts); c.strokeStyle = stroke
        if (!plain) { c.globalAlpha = base * 0.16; c.lineWidth = w * 2.7 * S; c.stroke(); c.globalAlpha = base * 0.3; c.lineWidth = w * 1.8 * S; c.stroke(); c.globalAlpha = base }
        c.lineWidth = w * S; c.stroke()
    }
    const smooth = (pts, fill) => {                                 // a soft closed shape
        const q = pts.map(P), n = q.length; c.beginPath(); c.moveTo((q[n - 1][0] + q[0][0]) / 2, (q[n - 1][1] + q[0][1]) / 2)
        for (let i = 0; i < n; i++) { const e = q[(i + 1) % n]; c.quadraticCurveTo(q[i][0], q[i][1], (q[i][0] + e[0]) / 2, (q[i][1] + e[1]) / 2) }
        c.fillStyle = fill; c.fill()
    }
    const across = (a, b, u, w) => { const m = mix(a, b, u), d = Math.hypot(b[0] - a[0], b[1] - a[1]) || 1, x = -(b[1] - a[1]) / d * w / 2, y = (b[0] - a[0]) / d * w / 2; return [[m[0] - x, m[1] - y], [m[0] + x, m[1] + y]] }
    const sh = [Math.sin(lean) * 0.5, hip + Math.cos(lean) * 0.5]
    const hd = [sh[0] + Math.sin(lean + 0.06 + head) * 0.3, sh[1] + Math.cos(lean + 0.06 + head) * 0.3]
    const on = (k, side) => [sh[0] * k + Math.cos(lean) * side, hip + (sh[1] - hip) * k - Math.sin(lean) * side]        // a place on the body: 0 hip, 1 shoulders
    const H = [0, hip]
    c.lineJoin = "round"; c.lineCap = "round"

    // ---- legs, trousers, shoes
    const low = kind(2), feet = kind(3), extra = kind(4), top = kind(1)
    const leg = (f, far) => {
        const k = knee(0, hip, f[0], f[1], LEG, 1), K = [k[0], k[1]], A = [k[2], k[3]], skin = paint(col, far), pc = paint(cloth(2), far)
        if (bones) { limb(H, K, 0.07, 0.07, skin); limb(K, A, 0.07, 0.06, skin); limb(K, K, 0.11, 0.11, skin); limb(A, [A[0] + 0.14, A[1]], 0.07, 0.06, skin); return }
        if (low === 1 || low === 3) { limb(H, K, 0.17 * slim, 0.125 * slim, skin); limb(K, A, 0.125 * slim, 0.085 * slim, skin) }
        if (low === 0) { const e = mix(K, A, 0.84); limb(H, K, 0.2, 0.16, pc); limb(K, A, 0.1, 0.085, skin); limb(K, e, 0.16, 0.115, pc); if (!far) light([mix(H, K, 0.12), K, e], trim(2)) }
        if (low === 1) { limb(H, mix(H, K, 0.95), 0.2, 0.21, pc); if (!far) limb(mix(H, K, 0.5), mix(H, K, 0.72), 0.11, 0.11, darker(cloth(2), 1.25)); light(across(H, K, 0.98, 0.17), trim(2)) }
        if (low === 2) { limb(H, K, 0.18 * slim, 0.135 * slim, pc); limb(K, A, 0.135 * slim, 0.095 * slim, pc); for (const u of [0.22, 0.46, 0.7]) light(across(K, A, u, 0.1), trim(2), 0.028) }
        if (low === 4) { const e = mix(K, A, 0.9); limb(H, K, 0.23, 0.2, pc); limb(K, e, 0.2, 0.23, pc); line(across(K, A, 0.94, 0.2), 0.055, paint(lighter(cloth(2), 1.35), far)); if (!far) limb(mix(H, K, 0.9), mix(K, A, 0.12), 0.09, 0.09, lighter(cloth(2), 1.2)) }
        // the shoe points where the shin does, on the line it stands flat
        const d = Math.hypot(K[0] - A[0], K[1] - A[1]) || 1, up = [(K[0] - A[0]) / d, (K[1] - A[1]) / d], flat = f[1] < 0.05 && p.on, u = flat ? [1, 0] : [up[1], -up[0]], n = [-u[1], u[0]]
        const at = (a, b) => [A[0] + u[0] * a + n[0] * b, A[1] + u[1] * a + n[1] * b], sc = paint(cloth(3), far)
        if (feet === 1) { limb(mix(K, A, 0.42), at(0, 0.06), 0.165, 0.13, sc); light(across(K, A, 0.4, 0.13), trim(3)) }
        poly([at(-0.085, 0), at(0.2, 0), at(0.215, 0.045), at(0.12, 0.1), at(0.045, 0.16), at(-0.075, 0.15)], sc)
        light([at(-0.085, -0.005), at(0.2, -0.005)], trim(3), feet === 3 ? 0.05 : 0.035)
        if (feet === 0 && v > 4 && f[1] > 0.08) { c.globalAlpha = base * 0.5; const e = at(-0.1, 0.05); line([e, [e[0] - 0.035 * v, e[1] + 0.02]], 0.03, trim(3)); c.globalAlpha = base }
        if (feet === 2 && v > 4) { const l = 0.14 + 0.06 * Math.sin(t * 50 + f[0] * 9); poly([at(-0.08, 0.11), at(-0.08 - l, 0.05), at(-0.08, 0.01)], "#ff9f45"); poly([at(-0.08, 0.085), at(-0.08 - l * 0.55, 0.05), at(-0.08, 0.03)], "#fff0a8") }
        if (feet === 3) light([at(-0.05, -0.035), at(0.16, -0.035)], "#2f62ff", 0.03)
    }
    // ---- arms and sleeves
    const arm = (a, far) => {
        const u = a[0] + lean * 0.5, s = [sh[0], sh[1] - 0.035], e = [s[0] + Math.sin(u) * ARM, s[1] - Math.cos(u) * ARM], q = u + a[1], h = [e[0] + Math.sin(q) * ARM, e[1] - Math.cos(q) * ARM]
        const skin = paint(col, far), tc = paint(cloth(1), far)
        if (bones) { limb(s, e, 0.06, 0.06, skin); limb(e, h, 0.06, 0.05, skin); limb(e, e, 0.09, 0.09, skin); return P(h) }
        limb(s, e, 0.115 * slim, 0.095 * slim, skin); limb(e, h, 0.095 * slim, 0.075 * slim, skin); limb(h, h, 0.11 * slim, 0.11 * slim, skin)
        if (top === 0 || top === 4) { limb(s, mix(s, e, 0.62), 0.165 * slim, 0.16 * slim, tc); light(across(s, e, 0.68, 0.12), trim(1)) }
        if (top === 1) { const g = mix(e, h, 0.86); limb(s, e, 0.165, 0.14, tc); limb(e, g, 0.14, 0.115, tc); if (!far) light([mix(s, e, 0.05), e, g], trim(1)) }
        if (top === 2) { const lc = paint(lighter(cloth(1), 1.14), far); limb(mix(s, e, 0.62), mix(s, e, 0.95), 0.18, 0.18, lc); limb(mix(s, e, 0.05), mix(s, e, 0.35), 0.21, 0.21, tc); limb(mix(e, h, 0.55), mix(e, h, 0.8), 0.15, 0.14, lc); limb(mix(e, h, 0.12), mix(e, h, 0.38), 0.175, 0.17, tc) }
        if (top === 3) { const g = mix(e, h, 0.8); limb(s, e, 0.18, 0.16, tc); limb(e, g, 0.16, 0.15, tc); light(across(e, h, 0.84, 0.1), trim(1)) }
        if (top === 5) { limb(s, mix(s, e, 0.3), 0.215, 0.17, tc); limb(mix(e, h, 0.15), mix(e, h, 0.78), 0.135, 0.12, tc); light([mix(e, h, 0.25), mix(e, h, 0.7)], trim(1), 0.026) }
        return P(h)
    }

    // ---- on the back
    const ec = paint(cloth(4)), et = trim(4), wave = i => Math.sin(t * (5 + v) + i)
    if (!bones && extra === 2) {                                    // flat behind when fast, hanging when slow
        const a = on(1, -0.05), b = [sh[0] - 0.3 - 0.75 * fast, sh[1] - 0.85 + 0.5 * fast + 0.06 * wave(0)], d = [sh[0] - 0.05 - 0.45 * fast, hip - 0.24 + 0.12 * fast - 0.06 * wave(1)], m = [(a[0] + b[0]) / 2, (a[1] + b[1]) / 2 + 0.13 + 0.05 * wave(2)]
        smooth([a, a, m, b, b, d, on(0.4, -0.05)], darker(cloth(4), 1.15)); light([mix(m, b, 0.35), b, mix(b, d, 0.6), d], et)
    }
    if (!bones && extra === 4) { const b = on(0.82, -0.08), fl = air ? 0.45 * Math.sin(t * 22) : 0.1 * Math.sin(t * 5 + p.id); for (let i = 2; i >= 0; i--) { const g = 0.05 + 0.42 * i + fl, l = 0.62 - 0.07 * i, e = [b[0] - Math.cos(g) * l, b[1] + Math.sin(g) * l]; c.globalAlpha = base * 0.75; limb(b, e, 0.11, 0.03, i % 2 ? lighter(cloth(4), 1.2) : ec); c.globalAlpha = base; light([mix(b, e, 0.2), e], et, 0.024) } }
    if (!bones && extra === 3) {
        if (v > 5 || air) { const l = 0.28 + 0.08 * Math.sin(t * 47), a = on(0.3, -0.24), b = on(0.3, -0.13), e = [a[0] - l * 0.75, a[1] - l]; poly([a, e, b], "#ff9f45"); poly([mix(a, b, 0.2), mix(mix(a, b, 0.5), e, 0.55), mix(a, b, 0.8)], "#fff0a8") }
        limb(on(0.42, -0.18), on(0.94, -0.17), 0.17, 0.15, ec); limb(on(0.31, -0.185), on(0.33, -0.185), 0.11, 0.13, darker(cloth(4), 1.5)); light([on(0.5, -0.19), on(0.85, -0.18)], et)
    }
    if (!bones && extra === 5) { limb(on(0.36, -0.17), on(0.84, -0.16), 0.23, 0.19, ec); limb(on(0.32, -0.2), on(0.5, -0.21), 0.13, 0.13, darker(cloth(4), 1.25)); light([on(0.64, -0.26), on(0.62, -0.1)], et) }
    if (!bones && extra === 1) for (const o of [0, 1]) {            // two ends like lightning
        const n = on(1.02, -0.07), l = 0.4 + 0.5 * fast, z = []
        for (let i = 0; i <= 5; i++) z.push([n[0] - l * (1 - 0.2 * o) * i / 5, n[1] - (1 - fast) * 0.1 * i - 0.09 * o * i / 5 + (i && i < 5 ? (i % 2 ? 0.055 : -0.045) : 0) + 0.025 * wave(i + o)])
        line(z, 0.085 - 0.02 * o, o ? darker(cloth(4), 1.3) : ec); if (!o) light(z, et, 0.022)
    }

    // ---- the head lives in its own picture: middle 0, 0, facing right, y down, R its radius
    const R = 0.215 * S, hp = P(hd), hs = CUT[girl ? 1 : 0][Math.max(0, HAIR[girl ? 1 : 0].indexOf(kind(0)))], hc = cloth(0), hl = lighter(hc, 1.35)
    const inHead = f => { c.save(); c.translate(hp[0], hp[1]); c.rotate(roll + (p.st === "flat" ? 0 : lean * 0.5)); c.scale(sx * R, Math.max(0.3, sq) * R); f(); c.restore() }
    const strand = (w, stroke) => { c.lineWidth = w; c.strokeStyle = stroke; c.stroke() }
    const sway = 0.12 * Math.sin(t * (4 + v) + p.id), blow = fast
    if (!bones && (hs === 3 || hs === 4 || hs === 8 || hs === 11)) inHead(() => {            // what hangs or flies behind
        c.fillStyle = darker(hc, 1.12); c.beginPath()
        if (hs === 3) { const x = -2.0 - 1.4 * blow, y = 1.5 - 2.2 * blow + sway * 2; c.moveTo(-0.55, -1.0); c.bezierCurveTo(-1.5, -1.9, x + 0.7, y - 1.0, x, y); c.bezierCurveTo(x + 0.7, y + 0.15, -1.4, -0.5, -0.8, -0.5) }
        if (hs === 4) { const x = -0.95 - 0.55 * blow, y = 3.1 - 0.4 * blow + sway; c.moveTo(0, -1.05); c.bezierCurveTo(-1.9, -1.2, x - 0.75, 1.2, x - 0.45, y); c.bezierCurveTo(x + 0.2, y + 0.12, x + 0.8, y + 0.05, x + 1.05, y - 0.35); c.bezierCurveTo(-0.3, 1.9, 0, 1.2, 0.1, 0.5) }
        if (hs === 8) for (const q of [[-1.05, 0, 0.5], [-1.3, 0.55, 0.5], [-1.15, 1.15, 0.52], [-0.6, 0.85, 0.55], [-1.5, 1.6, 0.42], [-0.75, 1.6, 0.46]]) { const x = q[0] - 0.3 * blow * Math.max(0, q[1]), y = q[1] + sway * 0.5; c.moveTo(x + q[2], y); c.arc(x, y, q[2], 0, 7) }
        if (hs === 11) {
            const tips = []; for (let i = 0; i < 5; i++) { const x = -1.35 - 0.12 * i - (1.15 - 0.12 * i) * blow, y = 0.5 + 0.42 * i - 0.75 * blow + sway * (2 - 0.2 * i); c.moveTo(-0.75 + 0.02 * i, -0.75 + 0.27 * i); c.quadraticCurveTo(-1.35 - 0.3 * blow, -0.7 + 0.33 * i, x, y); tips.push([x, y]) }
            strand(0.27, darker(hc, 1.12)); c.beginPath(); for (const q of tips) { c.moveTo(q[0] + 0.16, q[1]); c.arc(q[0], q[1], 0.16, 0, 7) } c.fillStyle = trim(0); c.fill(); return
        }
        c.closePath(); c.fill()
    })
    back = true; leg(f2, true); arm(a2, true); back = false
    leg(f1, false)

    // ---- body
    const prof = girl ? [[0, 0.105], [0.36, 0.066], [0.72, 0.102], [1, 0.068]] : [[0, 0.088], [0.36, 0.085], [0.72, 0.122], [1, 0.09]]
    const trunk = (grow, from, fill) => { const l = []; for (const q of prof) l.push(on(Math.max(from, q[0]) * 1.02 - 0.01, q[1] * grow)); for (const q of prof.slice().reverse()) l.push(on(Math.max(from, q[0]) * 1.02 - 0.01, -q[1] * grow)); l.splice(4, 0, on(1.04, 0)); smooth(l, fill) }
    const tc = cloth(1), tt = trim(1)
    if (bones) { line([H, sh], 0.06, INK); for (const k of [0.45, 0.62, 0.79, 0.95]) line([on(k, -0.1), on(k, 0.1)], 0.035, INK) }
    else {
        limb(on(0.9, 0), hd, 0.11, 0.1, paint(col, true))
        limb(on(-0.02, 0), on(0.14, 0), girl ? 0.215 : 0.19, girl ? 0.19 : 0.185, cloth(2))
        trunk(1, 0, col)
        if (low === 3) {                                            // pleats, and light along the hem
            const w = 0.035 * Math.sin(t * 9 + p.id) * (0.3 + run), l = [-0.3 - 0.06 * run, hip - 0.25 + w + 0.1 * run], r = [0.29, hip - 0.24 - w], a = on(0.24, -0.09), b = on(0.24, 0.09)
            poly([a, b, r, [0.02, hip - 0.29], l], cloth(2)); if (!plain) for (const u of [0.25, 0.5, 0.75]) line([mix(a, b, u), mix(l, r, u)], 0.018, darker(cloth(2), 1.3)); light([l, [0.02, hip - 0.285], r], trim(2))
        }
        if (top === 0) { trunk(1.16, 0.12, tc); light([on(0.16, -0.085), on(0.16, 0.085)], tt); light([on(1, -0.03), on(0.95, 0.07)], tt, 0.026) }
        if (top === 1) { trunk(1.28, 0.06, tc); poly([on(0.92, -0.12), on(1.16, -0.11), on(1.1, 0.0), on(0.95, 0.1)], darker(tc, 1.25)); light([on(0.1, 0.055), on(0.6, 0.095), on(1, 0.05)], tt); light([on(0.42, -0.1), on(0.42, 0.04)], tt, 0.026) }
        if (top === 2) { const lc = lighter(tc, 1.14); for (const [k, w, f] of [[0.16, 0.13, lc], [0.42, 0.14, tc], [0.68, 0.17, lc], [0.92, 0.14, tc]]) limb(on(k, -w * 0.62), on(k, w * 0.62), 0.175, 0.175, f); light([on(0.12, 0.13), on(0.95, 0.12)], tt, 0.026) }
        if (top === 3) { trunk(1.36, 0.02, tc); smooth([on(0.9, -0.05), on(0.86, -0.2), on(1.1, -0.21), on(1.2, -0.08), on(1.05, 0.05)], darker(tc, 1.2)); poly([on(0.14, 0.02), on(0.36, 0.0), on(0.36, 0.105), on(0.14, 0.12)], darker(tc, 1.2)); light([on(1, 0.07), on(0.74, 0.12)], tt, 0.024) }
        if (top === 4) { trunk(1.18, 0.08, tc); light([on(0.12, -0.085), on(0.12, 0.085)], tt); poly([on(0.88, 0.045), on(0.5, -0.055), on(0.52, 0.01), on(0.22, -0.02), on(0.62, 0.07), on(0.6, 0.005)], tt) }
        if (top === 5) { trunk(1.24, 0.3, tc); smooth([on(0.55, 0.0), on(0.6, 0.12), on(0.92, 0.13), on(0.98, 0.0)], lighter(tc, 1.25)); limb(on(0.08, 0), on(0.2, 0), 0.2, 0.19, darker(tc, 1.35)); const m = on(0.72, 0.05); light([m, on(0.721, 0.05)], tt, 0.075) }
        if (extra === 5 || extra === 3) line([on(0.98, -0.04), on(0.72, 0.09), on(0.42, -0.02)], 0.042, darker(cloth(4), 1.4))
        if (extra === 1) limb(on(1.0, -0.075), on(1.04, 0.085), 0.115, 0.105, cloth(4))
    }

    // ---- head, face, hair, and what is on it
    inHead(() => {
        c.fillStyle = paint(col); c.beginPath(); c.arc(0, 0, 1, 0, 2 * PI); c.fill()
        const hurt = p.st === "trip" || p.st === "flat" || p.st === "zap"
        if (bones) { c.fillStyle = DARK; c.beginPath(); c.arc(0.45, -0.02, 0.27, 0, 7); c.fill(); c.beginPath(); c.arc(0.88, 0.22, 0.09, 0, 7); c.fill(); c.beginPath(); for (const x of [0.25, 0.45, 0.65]) { c.moveTo(x, 0.5); c.lineTo(x, 0.75) } strand(0.09, DARK); return }
        c.strokeStyle = DARK
        if (hurt) { c.beginPath(); c.moveTo(0.28, -0.17); c.lineTo(0.68, 0.23); c.moveTo(0.28, 0.23); c.lineTo(0.68, -0.17); strand(0.14, DARK) }
        else {
            const big = p.st === "fall" ? 1.35 : 1
            c.fillStyle = "#ffffff"; c.beginPath(); c.arc(0.47, 0, 0.27 * big, 0, 7); c.fill(); c.fillStyle = DARK; c.beginPath(); c.arc(0.57, 0.02, 0.145, 0, 7); c.fill()
            if (girl) { c.beginPath(); c.moveTo(0.3, -0.24); c.quadraticCurveTo(0.55, -0.36, 0.78, -0.16); c.moveTo(0.7, -0.24); c.lineTo(0.86, -0.36); c.moveTo(0.56, -0.31); c.lineTo(0.66, -0.46); strand(0.085, DARK) }
            else { c.beginPath(); c.moveTo(0.24, -0.4); c.lineTo(0.74, -0.36 + (v > 6 ? 0.08 : 0)); strand(0.12, darker(hs ? hc : col, 1.5)) }
        }
        c.beginPath()
        if (p.st === "fall" || p.st === "zap") { c.fillStyle = DARK; c.arc(0.6, 0.55, 0.2, 0, 7); c.fill() }
        else { c.moveTo(0.4, 0.52); c.quadraticCurveTo(0.62, p.st === "done" ? 0.86 : hurt ? 0.36 : 0.66, 0.84, 0.44); strand(0.09, DARK) }

        if (hs && hs !== 7) {                                       // the cap of hair, then its shape
            c.fillStyle = hc; c.beginPath(); c.arc(0, 0, 1.09, -0.2 * PI, 0.84 * PI, true); c.quadraticCurveTo(-0.5, 0.1, -0.12, -0.3); c.quadraticCurveTo(0.35, -0.42, 0.88, -0.64); c.closePath(); c.fill()
        }
        c.fillStyle = hc
        if (hs === 1) { c.beginPath(); c.moveTo(0.95, -0.55); for (const q of [[0.95, -1.35], [0.45, -0.95], [0.25, -1.75], [-0.15, -1.05], [-0.6, -1.65], [-0.65, -0.85], [-1.45, -1.05], [-0.98, -0.3], [-1.5, -0.1], [-0.95, 0.35]]) c.lineTo(q[0], q[1]); c.quadraticCurveTo(-0.3, -0.7, 0.95, -0.55); c.fill() }
        if (hs === 2) { c.beginPath(); c.moveTo(-0.5, -0.9); c.bezierCurveTo(-0.3, -1.9, 1.2, -1.95, 1.4, -1.25); c.bezierCurveTo(1.45, -0.85, 1.0, -0.8, 0.8, -0.55); c.closePath(); c.fill(); c.beginPath(); c.moveTo(0.0, -1.15); c.quadraticCurveTo(0.6, -1.65, 1.15, -1.25); strand(0.11, hl) }
        if (hs === 3) { c.beginPath(); c.arc(-0.72, -0.85, 0.27, 0, 7); c.fillStyle = trim(0); c.fill(); c.beginPath(); c.moveTo(-0.55, -0.7); c.quadraticCurveTo(0, -1.05, 0.6, -0.75); strand(0.1, hl) }
        if (hs === 4) { c.beginPath(); c.moveTo(-0.7, -0.4); c.quadraticCurveTo(-0.2, -1.0, 0.6, -0.76); strand(0.1, hl) }
        if (hs === 5) { c.beginPath(); c.moveTo(-0.1, -0.35); c.bezierCurveTo(0.12, 0.2, 0.05, 0.7, -0.1 - 0.15 * blow, 0.98 + sway * 0.6); c.bezierCurveTo(-0.9 - 0.3 * blow, 1.15, -1.45 - 0.2 * blow, 0.5, -1.1, -0.3); c.closePath(); c.fill(); c.beginPath(); c.moveTo(-0.7, -0.3); c.quadraticCurveTo(-0.85, 0.3, -0.6, 0.75); strand(0.1, hl) }
        if (hs === 6) { for (const q of [[-0.95, -0.95, 0.52], [0.1, -1.25, 0.46]]) { c.fillStyle = hc; c.beginPath(); c.arc(q[0], q[1], q[2], 0, 7); c.fill(); c.beginPath(); c.arc(q[0], q[1], q[2] * 0.55, 3.4, 5.6); strand(0.1, hl) } }
        if (hs === 7) {                                             // shaved at the sides, one tall smooth crest
            c.fillStyle = darker(col, 1.22); c.beginPath(); c.arc(0, 0, 1.02, -0.22 * PI, 0.86 * PI, true); c.quadraticCurveTo(-0.6, 0.05, -0.2, -0.4); c.quadraticCurveTo(0.3, -0.5, 0.8, -0.64); c.closePath(); c.fill()
            c.fillStyle = hc; c.beginPath(); c.moveTo(0.72, -0.7); c.bezierCurveTo(0.9, -1.3, 0.85, -1.8, 0.5, -2.1); c.bezierCurveTo(-0.7, -2.3, -1.95, -1.5, -1.85, 0.1); c.bezierCurveTo(-1.6, 0.35, -1.2, 0.3, -0.97, 0.2); c.bezierCurveTo(-1.05, -0.7, -0.3, -1.1, 0.72, -0.7); c.closePath(); c.fill()
            c.beginPath(); for (const q of [[0.3, -1.0, 0.25, -1.8], [-0.3, -1.05, -0.65, -1.7], [-0.78, -0.75, -1.35, -1.1], [-1.02, -0.25, -1.6, -0.35]]) { c.moveTo(q[0], q[1]); c.lineTo(q[2], q[3]) } strand(0.1, hl)
        }
        if (hs === 8 || hs === 10) {                                // curls down the neck; a round cloud
            c.beginPath(); for (const a of hs === 8 ? [-0.27, -0.45, -0.63, -0.81] : [-0.3, -0.44, -0.58, -0.72, -0.86, -1, -1.13]) { const d = hs === 8 ? 1.12 : 1.18, r = hs === 8 ? 0.42 : 0.56, x = d * Math.cos(a * PI), y = d * Math.sin(a * PI); c.moveTo(x + r, y); c.arc(x, y, r, 0, 7) } c.fill()
            c.beginPath(); for (const q of hs === 8 ? [[0.35, -1.15], [-0.45, -1.1], [-1.15, -0.45], [-1.2, 0.5]] : [[0.3, -1.3], [-0.55, -1.25], [-1.2, -0.65]]) { c.moveTo(q[0] + 0.22 * Math.cos(3.4), q[1] + 0.22 * Math.sin(3.4)); c.arc(q[0], q[1], 0.22, 3.4, 5.9) } strand(0.1, hl)
        }
        if (hs === 9) {                                             // short, swept over the forehead, with a clip
            c.beginPath(); c.moveTo(-0.85, -0.75); c.bezierCurveTo(-0.3, -1.75, 1.25, -1.45, 1.42, -0.2); c.bezierCurveTo(1.05, -0.72, 0.5, -0.62, -0.1, -0.35); c.closePath(); c.fill()
            c.beginPath(); c.moveTo(-0.95, -0.1); c.lineTo(-1.5, 0.35); c.lineTo(-0.98, 0.35); c.lineTo(-1.2, 0.82); c.lineTo(-0.55, 0.5); c.closePath(); c.fill()
            c.beginPath(); c.moveTo(-0.1, -1.2); c.quadraticCurveTo(0.65, -1.25, 1.05, -0.75); strand(0.1, hl); c.beginPath(); c.moveTo(-0.55, -0.72); c.lineTo(-0.15, -0.88); strand(0.2, trim(0))
        }
        if (hs === 11) { c.beginPath(); c.moveTo(-0.95, -0.55); c.quadraticCurveTo(-0.1, -0.75, 0.9, -0.62); strand(0.2, trim(0)); c.beginPath(); for (const q of [[0.45, -1.0], [-0.05, -1.1], [-0.55, -0.98]]) { c.moveTo(q[0], q[1]); c.lineTo(q[0] - 0.18, q[1] + 0.22) } strand(0.1, hl) }
        on_head(c, cap, t, v, plain, base, strand)
    })
    const hand = arm(a1, false), out = [hp[0], hp[1]]; out.hand = hand
    return out
}

function on_head(c, h, t, v, plain, base, strand) {                 // everything here is lit from inside
    const shine = (w, col) => { if (!plain) { c.globalAlpha = base * 0.35; strand(w * 2.6, col); c.globalAlpha = base } strand(w, col) }
    const pts = l => { c.beginPath(); l.forEach((q, i) => i ? c.lineTo(q[0], q[1]) : c.moveTo(q[0], q[1])) }
    c.lineJoin = "round"; c.lineCap = "round"
    if (h === 1) { pts([[-1.05, -0.15], [0.2, -0.08]]); strand(0.2, "#101d55"); pts([[0.12, -0.02], [1.02, -0.02]]); shine(0.46, CYAN); pts([[0.3, -0.12], [0.75, -0.12]]); strand(0.09, "#ffffff") }
    if (h === 2) { c.beginPath(); c.arc(-0.08, 0, 1.22, -0.9 * PI, -0.12 * PI); strand(0.2, "#33448f"); c.fillStyle = "#101d55"; c.beginPath(); c.arc(-0.12, 0.12, 0.5, 0, 7); c.fill(); c.beginPath(); c.arc(-0.12, 0.12, 0.34, 0, 7); shine(0.12, "#ff4dd2") }
    if (h === 3) for (const x of [-0.62, 0.42]) { pts([[x - 0.42, -0.85], [x - 0.12, -1.75], [x + 0.42, -0.98]]); c.closePath(); c.fillStyle = "#1c1440"; c.fill(); shine(0.12, "#ff6fd8") }
    if (h === 4) { c.beginPath(); c.arc(0.02, -0.08, 1.5, 0, 7); c.globalAlpha = base * 0.2; c.fillStyle = "#8fe9ff"; c.fill(); c.globalAlpha = base; shine(0.12, "#bff4ff"); c.beginPath(); c.arc(0.02, -0.08, 1.2, -0.42 * PI, -0.12 * PI); strand(0.13, "#ffffff"); pts([[-0.85, 1.28], [0.9, 1.28]]); strand(0.3, "#8f9bb8") }
    if (h === 5) { const s = 0.18 * Math.sin(t * (5 + v)) - 0.03 * v; c.beginPath(); c.moveTo(-0.05, -1.05); c.quadraticCurveTo(0, -1.9, s, -2.45); strand(0.12, "#8f9bb8"); c.beginPath(); c.arc(s, -2.6, 0.12, 0, 7); shine(0.3, Math.sin(t * 6) > 0 ? "#ff4d6d" : "#ffd53d") }
    if (h === 6) {
        const y = -2.5 + 0.1 * Math.sin(t * 3), x = -0.2 - 0.03 * v; if (Math.sin(t * 2.3) > 0.55) { pts([[x + 0.1, y + 0.3], [x - 0.2, y + 0.8], [x + 0.12, y + 0.8], [x - 0.1, y + 1.35]]); shine(0.12, "#ffe98a") }
        c.beginPath(); for (const q of [[-0.65, 0.05, 0.45], [0, -0.25, 0.6], [0.65, 0.08, 0.42], [0, 0.15, 0.45]]) { c.moveTo(x + q[0] + q[2], y + q[1]); c.arc(x + q[0], y + q[1], q[2], 0, 7) } c.fillStyle = "#6f83c9"; c.fill(); pts([[x - 0.75, y + 0.48], [x + 0.75, y + 0.48]]); shine(0.1, CYAN)
    }
    if (h === 7) for (const q of [[0.55, 1], [-0.45, 0.85]]) { c.beginPath(); c.moveTo(q[0], -0.88); c.bezierCurveTo(q[0] + 0.6 * q[1], -1.1, q[0] + 0.65 * q[1], -1.6, q[0] + 0.3 * q[1], -2.0); shine(0.2, "#ff4d6d") }
    if (h === 8) { pts([[-0.85, -0.72], [-1.05, -1.75], [-0.5, -1.2], [-0.2, -2.2], [0.05, -1.25], [0.6, -2.0], [0.62, -1.15], [1.05, -1.55], [0.8, -0.72]]); c.closePath(); c.fillStyle = "#ffc72e"; c.fill(); shine(0.09, "#fff6cf") }
    if (h === 9) { c.save(); c.translate(-0.05, -1.75 + 0.1 * Math.sin(t * 4)); c.scale(1, 0.32); c.beginPath(); c.arc(0, 0, 1, 0, 7); c.restore(); shine(0.17, CYAN) }
}
