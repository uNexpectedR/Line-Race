// The race itself, without any drawing. Fixed steps, one seed: the same inputs give the same race.
// Metres and seconds. y is up. Obstacles depend only on the race clock, so every machine sees the same.

export const DT = 1 / 120
export const LEN = 520
const G = 27, JUMP = 10.4            // 0.77 s in the air, 2 m high
export const HEAD = 1.75             // height of a runner
export const WARN = 0.5              // an item trembles this long before it bites
export const WAVE_V = 24, WAVE_LEN = 45
export const MAX = 20                // runners in a race
export const ITEMS = ["gun", "fart", "bolt", "bump", "eraser", "spring"]
export const AIM = 0.7                // a gun aims this long: jump meanwhile, or run past whoever aims, and it misses
export const STRIKE = 1.2             // so long after it was called the thunder comes down
export const ZONE = 2                 // and so far to both sides it reaches
export const SMELL = 13, SMELLS = 5   // metres behind you, seconds
const SICK = 6.6                      // as fast as anybody runs with that in the nose: still enough for every gap
// what happens to a runner, as it travels between machines (the number is the place in this list)
export const KINDS = ["eraser", "bump", "spring", "gun", "fart", "bolt", "fall", "flat", "hit", "bonk", "boing", "shot", "zap", "stink", "dodge", "fin"]

export function rng(seed) {
    let a = seed >>> 0
    return function () {
        a = (a + 0x6D2B79F5) | 0
        let t = Math.imul(a ^ (a >>> 15), 1 | a)
        t = (t + Math.imul(t ^ (t >>> 7), 61 | t)) ^ t
        return ((t ^ (t >>> 14)) >>> 0) / 4294967296
    }
}

export function ground() { return 0 }                // the line is dead straight; only what happens to it bends it

// ---- the track

export function makeTrack(seed) {
    const r = rng(seed), things = [], pickups = []
    const gap = (a, len, slow) => things.push({ k: "gap", a: a, b: a + len, slow: !!slow })
    const stamp = x => things.push({ k: "stamp", x: x, w: 1.1, T: 2.6, ph: r() })
    const wall = x => things.push({ k: "wall", x: x, w: 0.5, T: 2.6, ph: r() })
    const storm = x => things.push({ k: "storm", x: x, w: 2.2, T: 1.9, ph: r() })
    const pick = x => { const a = Math.floor(r() * 6), b = (a + 1 + Math.floor(r() * 5)) % 6; pickups.push({ x: x, low: ITEMS[a], high: ITEMS[b] }) }
    // the first ones come in a fixed order: each teaches one thing
    gap(36, 3); pickups.push({ x: 56, low: "gun", high: "bolt" }); stamp(76); wall(96); storm(120)
    let x = 138, last = "storm", n = 0
    while (x < LEN - 28) {
        if (n % 3 === 1) { pick(x); x += 13 + r() * 4; n++; continue }
        let k = last
        while (k === last) k = ["gap", "double", "stamp", "wall", "gap", "storm"][Math.floor(r() * 6)]
        if (k === "gap") { const l = 3 + r() * 1.6; gap(x, l); x += l }
        else if (k === "double") { gap(x, 3, true); gap(x + 7, 3); x += 10 }
        else if (k === "stamp") { stamp(x); if (x > 260 && r() < 0.5) { x += 7; stamp(x) } }
        else if (k === "storm") { storm(x + 1.5); x += 3 }
        else wall(x)
        last = k; n++
        x += 14 + r() * 7
    }
    return { seed: seed, things: things, pickups: pickups }
}

function clock(o, t) { return ((t / o.T + o.ph) % 1) * o.T }
// height of the stamp's underside above the line
export function stampH(o, t) {
    const c = clock(o, t)
    if (c < 1.5) return 3.4
    if (c < 1.62) return 3.4 * (1 - (c - 1.5) / 0.12)
    if (c < 2.1) return 0
    return 3.4 * (c - 2.1) / 0.5
}
export function stampShakes(o, t) { const c = clock(o, t); return c > 1.05 && c < 1.5 }
// height of the piece of line that shoots up
export function wallH(o, t) {
    const c = clock(o, t)
    if (c < 1.2) return 0
    if (c < 1.35) return 2.7 * (c - 1.2) / 0.15
    if (c < 2.1) return 2.7
    return 2.7 * (1 - (c - 2.1) / 0.5)
}
export function wallShakes(o, t) { const c = clock(o, t); return c > 0.75 && c < 1.2 }

export function stormOn(o, t) { const c = clock(o, t); return c >= 1.3 && c < 1.55 }
export function stormSoon(o, t) { const c = clock(o, t); return c > 0.7 && c < 1.3 }

// ---- the world

// racers: [{ id, mine }]. This machine moves its own runners, the others are told to it (puppet)
export function makeWorld(seed, racers) {
    const w = { track: makeTrack(seed), t: -3, players: [], rubbed: [], waves: [], shots: [], clouds: [], bolts: [], ev: [], tally: {} }
    const n = racers.length, gap = Math.min(0.8, 6 / n)
    for (let i = 0; i < n; i++)
        w.players.push({
            id: racers[i].id, mine: racers[i].mine, x: 2.4 - ((i * 23 + seed) % n) * gap, y: 0, v: 0, vy: 0, on: true, st: "run", stT: 0, top: 10.8,
            hold: false, relT: -9, jb: -9, lastOn: 0, item: "", taken: {}, inv: 0, fin: 0, place: 0,
            sick: -9, smelt: {}, hole: null, phase: i * 0.3, last: null, ex: 0, ey: 0
        })
    for (const p of w.players) { p.y = ground(p.x); w.tally[p.id] = { fall: 0, flat: 0, hit: 0, bonk: 0, shot: 0, zap: 0, stink: 0, dodge: 0, mean: 0 } }
    return w
}
export function by(w, id) { for (const p of w.players) if (p.id === id) return p; return null }

export function holeAt(w, x) {
    for (const g of w.track.things) if (g.k === "gap" && x > g.a && x < g.b) return g
    for (const g of w.rubbed) if (w.t >= g.t0 && w.t < g.t1 && x > g.a && x < g.b) return g
    return null
}

function say(w, k, p, a, b, t0) {
    const e = { k: k, who: p.id, x: p.x, y: p.y, t: w.t, a: a, b: b, t0: t0 }
    w.ev.push(e); count(w, e)
}
function count(w, e) {
    const c = w.tally[e.who]
    if (c && c[e.k] !== undefined) c[e.k]++
    if ((e.k === "hit" || e.k === "fall" || e.k === "shot" || e.k === "zap") && e.a > 0 && e.a !== e.who && w.tally[e.a]) w.tally[e.a].mean++
}
function bite(w, who, k, a, b, t0) {                 // an item somebody used starts to work
    if (k === "eraser") w.rubbed.push({ a: a, b: b, by: who, id: who + ":" + Math.round(t0 * 100), t0: t0, t1: t0 + 6.5 })
    if (k === "bump") w.waves.push({ id: who + ":" + Math.round(t0 * 100), by: who, x0: a, t0: t0, x: a, px: a })
    if (k === "gun") w.shots.push({ by: who, to: a, t0: t0, done: false, up: false, back: b === 1 })      // back: aimed at somebody behind
    if (k === "fart") w.clouds.push({ id: who + ":" + Math.round(t0 * 100), by: who, x: a, t0: t0, t1: t0 + SMELLS })
    if (k === "bolt") w.bolts.push({ id: who + ":" + Math.round(t0 * 100), by: who, x: a, t0: t0, seen: {} })
}
// news from another machine
export function apply(w, who, k, a, b, t0) {
    const p = by(w, who); if (!p || p.mine) return
    bite(w, who, k, a, b, k === "gun" || k === "eraser" || k === "bump" ? Math.max(t0, w.t + 0.4) : t0)      // late news still warns you
    if (k === "fin" && !p.fin) p.fin = a
    if (k === "stink") p.sick = w.t + 1.2
    say(w, k, p, a, b, t0)
}
// where another machine's runner was at time t: [t, x, y, v, vy, state, on, hold]
export function told(w, id, s) {
    const p = by(w, id); if (!p || p.mine || (p.last && s[0] <= p.last[0])) return
    const x = p.x, y = p.y
    if (p.st !== s[5]) { p.st = s[5]; p.stT = Math.max(0, w.t - s[0]) }
    p.last = s; guess(w, p)
    // no jumps in the picture: the difference melts away
    p.ex = Math.abs(x - p.x) < 4 ? x - p.x : 0; p.ey = Math.abs(y - p.y) < 2 ? y - p.y : 0
}
function guess(w, p) {
    const s = p.last, d = Math.max(w.endless ? -0.05 : 0, Math.min(0.4, w.t - s[0]))
    p.v = s[3]; p.on = s[6]; p.hold = s[7]; p.vy = s[4] - (p.on ? 0 : G * d); p.x = s[1] + p.v * d
    p.y = p.on ? ground(p.x) : s[2] + s[4] * d - G / 2 * d * d
    if (!p.on && p.st !== "fall" && !holeAt(w, p.x)) p.y = Math.max(p.y, ground(p.x))
}
function puppet(w, p) {
    p.stT += DT
    if (!p.last) return
    guess(w, p)
    const k = 1 - DT * 8; p.ex *= k; p.ey *= k; p.x += p.ex; p.y += p.ey
    p.phase += p.v * DT / (1.2 + 0.2 * p.v)
}
function go(p, st) { p.st = st; p.stT = 0 }

function trip(w, p, k, by) {
    go(p, "trip"); p.v = Math.min(p.v, 5); p.vy = 4; p.on = false
    say(w, k, p, by || 0)
}

// free place for a rubbed-out piece behind the runner, never next to another obstacle
function rubPlace(w, x) {
    for (let s = 0; s <= 14; s += 0.5) {
        const a = x - 4.8 - s, b = a + 3.2
        if (a < 4) return null
        let ok = true
        for (const o of w.track.things) {
            const l = o.k === "gap" ? o.a : o.x - o.w, h = o.k === "gap" ? o.b : o.x + o.w
            if (b > l - 4 && a < h + 4) { ok = false; break }
        }
        for (const o of w.rubbed) if (w.t < o.t1 && b > o.a - 4 && a < o.b + 4) ok = false
        if (ok) return { a: a, b: b }
    }
    return null
}

// the next one ahead; whoever is first turns round and takes the next one behind
export function aimAt(w, p) {
    let a = null, b = null
    for (const o of w.players) {
        if (o === p || o.fin || o.gone || Math.abs(o.x - p.x) > 70) continue
        if (o.x >= p.x) { if (!a || o.x < a.x) a = o } else if (!b || o.x > b.x) b = o
    }
    return a || b
}
// somebody aimed at from the front has run past the gun
function past(w, q, p) { const a = q.back && by(w, q.by); return !!a && p.x > a.x }
// how far back a cloud reaches at time t
export function smellFrom(q, t) { return q.x - SMELL * Math.max(0, Math.min(1, (t - q.t0) / 0.6)) }

function zap(w, p, by) { go(p, "zap"); p.v = 0; p.vy = Math.min(p.vy, 0); say(w, "zap", p, by) }

function use(w, p) {
    if (!p.item) return
    const t0 = w.t + WARN
    if (p.item === "eraser") {
        const g = rubPlace(w, p.x)
        if (!g) { say(w, "no", p); return }
        bite(w, p.id, "eraser", g.a, g.b, t0); say(w, "eraser", p, g.a, g.b, t0)
    } else if (p.item === "bump") {
        bite(w, p.id, "bump", p.x + 1, 0, t0); say(w, "bump", p, p.x + 1, 0, t0)
    } else if (p.item === "spring") {
        if (!p.on || p.st !== "run") return
        p.vy = 17; p.v = Math.max(p.v, 13); p.on = false; p.lastOn = -9; p.jb = -9; say(w, "spring", p, 0, 0, w.t)
    } else if (p.item === "gun") {
        const q = aimAt(w, p), to = q ? q.id : 0, back = q && q.x < p.x ? 1 : 0        // nobody near: into the air
        bite(w, p.id, "gun", to, back, w.t + AIM); say(w, "gun", p, to, back, w.t + AIM)
    } else if (p.item === "fart") {                     // behind you it slows, you it pushes
        p.v = Math.max(p.v, 13)
        bite(w, p.id, "fart", p.x - 0.4, 0, w.t + 0.15); say(w, "fart", p, p.x - 0.4, 0, w.t + 0.15)
    } else {
        let q = null                                    // where the first one who isn't you will be: whoever brakes gets away
        for (const o of w.players) if (o !== p && !o.fin && !o.gone && (!q || o.x > q.x)) q = o
        const x = Math.min(LEN - 3, q ? q.x + q.v * STRIKE : p.x + 14)
        bite(w, p.id, "bolt", x, 0, w.t + STRIKE); say(w, "bolt", p, x, 0, w.t + STRIKE)
    }
    p.item = ""
}

// inputs: { id: { hold, jump, use }: } hold is a state, jump and use are true for one step
export function step(w, inputs) {
    const t = w.t += DT
    if (t < 0) { for (const p of w.players) if (!p.mine) puppet(w, p); else { p.hold = !!(inputs[p.id] || {}).hold } return }
    let lead = 0
    for (const p of w.players) if (!p.gone) lead = Math.max(lead, p.x)

    for (const q of w.waves) { q.px = q.x; q.x = t < q.t0 ? q.x0 : q.x0 + WAVE_V * (t - q.t0) }
    w.waves = w.waves.filter(q => q.x < q.x0 + WAVE_LEN)
    w.rubbed = w.rubbed.filter(g => t < g.t1)
    w.shots = w.shots.filter(q => t < q.t0 + 2)
    w.clouds = w.clouds.filter(q => t < q.t1)
    w.bolts = w.bolts.filter(q => t < q.t0 + 0.5)

    for (const p of w.players) {
        if (!p.mine) { puppet(w, p); continue }
        const i = inputs[p.id] || {}
        p.stT += DT
        if (p.inv > 0) p.inv -= DT
        if (p.hold && !i.hold) p.relT = t
        p.hold = !!i.hold
        if (i.jump) p.jb = t
        if (i.use && p.st !== "done") use(w, p)

        const px = p.x
        if (p.st === "run") run(w, p, t, px, lead)
        else if (p.st === "fall") {
            p.vy -= G * DT; p.y += p.vy * DT
            if (p.hole) p.x = Math.min(p.x + p.v * 0.3 * DT, p.hole.b - 0.3)
            if (p.stT > 0.9) {
                let x = p.hole ? p.hole.b + 0.8 : p.x + 1, g
                while ((g = holeAt(w, x))) x = g.b + 0.8
                stand(p, x)
            }
        } else if (p.st === "trip") {
            p.v = Math.max(0, p.v - 6 * DT)
            const nx = p.x + p.v * DT
            if (!holeAt(w, nx) && !blocked(w, p, p.x, nx, t)) p.x = nx
            fly(p)
            if (p.stT > 0.85) { stand(p, p.x) }
        } else if (p.st === "flat") {
            if (p.stT > 0.95) stand(p, p.x + p.push)
        } else if (p.st === "zap") {
            fly(p)
            if (p.stT > 0.75) {
                const h = holeAt(w, p.x)
                if (h) { p.hole = h; p.on = false; p.vy = 0; go(p, "fall") } else stand(p, p.x)
            }
        } else if (p.st === "up") {
            p.y = ground(p.x); p.on = true
            if (p.stT > 0.35) go(p, "run")
        } else if (p.st === "done") {
            const goal = LEN + 1.5 + 9.5 / p.place
            p.v = p.x < goal ? Math.min(p.v, Math.max(1.5, (goal - p.x) * 2)) : 0
            p.x += p.v * DT
            fly(p)
            if (p.v === 0 && p.on && (p.stT % 0.9) < DT) { p.vy = 5; p.on = false }
        }
        p.phase += p.v * DT / (1.2 + 0.2 * p.v)

        if (p.st === "run")                              // a new one takes the place of what you carry
            for (const k of w.track.pickups) {
                if (p.taken[k.x] || px > k.x || p.x < k.x) continue
                const h = p.y - ground(p.x)
                const got = h > 0.9 ? k.high : h < 0.7 ? k.low : ""
                if (got) { p.item = got; p.taken[k.x] = h > 0.9 ? 2 : 1; say(w, "got", p) }
            }
        for (const q of w.waves)
            if (q.by !== p.id && t >= q.t0 && q.px <= px && q.x > p.x && p.on && p.st === "run" && p.inv <= 0)
                trip(w, p, "hit", q.by)
        for (const q of w.shots) {
            if (q.to !== p.id || q.done) continue
            if (!p.on || past(w, q, p)) q.up = true
            if (t < q.t0) continue
            q.done = true
            if (p.st !== "run" || p.inv > 0) continue
            if (!q.up) trip(w, p, "shot", q.by)
            else { if (!p.on) p.v = Math.max(p.v, 12); say(w, "dodge", p, q.by) }
        }
        for (const q of w.bolts) {
            if (q.by === p.id || q.seen[p.id] || t < q.t0) continue
            q.seen[p.id] = 1
            if (p.st === "run" && p.inv <= 0 && Math.abs(p.x - q.x) < ZONE) zap(w, p, q.by)
        }
        if (p.st === "run" && p.inv <= 0) for (const s of w.track.things)
            if (s.k === "storm" && Math.abs(p.x - s.x) < s.w && stormOn(s, t)) { zap(w, p, 0); break }
        for (const q of w.clouds) {
            if (q.by === p.id || p.st !== "run" || t < q.t0 || p.x > q.x || p.x < smellFrom(q, t)) continue
            p.sick = t + 0.9
            if (!p.smelt[q.id]) { p.smelt[q.id] = 1; say(w, "stink", p, q.by) }
        }
        if (p.st !== "done" && p.x >= LEN) { go(p, "done"); p.fin = t; p.place = w.players.filter(q => q.fin > 0 && q.fin <= t).length; say(w, "fin", p, t) }
    }
}

function stand(p, x) { p.x = x; p.y = ground(x); p.v = 0; p.vy = 0; p.on = true; p.inv = 1.2; p.hole = null; p.jb = -9; go(p, "up") }

function fly(p) {
    const g = ground(p.x)
    if (p.on) { p.y = g; return }
    p.vy -= G * DT; p.y += p.vy * DT
    if (p.y <= g) { p.y = g; p.vy = 0; p.on = true }
}

// does something stand in the way between px and nx?
function blocked(w, p, px, nx, t) {
    const h = p.y - ground(px)
    for (const o of w.track.things) {
        if (o.k === "gap" || o.k === "storm") continue
        const edge = o.x - o.w - 0.2
        if (px > edge || nx <= edge) continue
        if (o.k === "stamp" ? stampH(o, t) < HEAD + h : wallH(o, t) > h + 0.3) return o
    }
    return null
}

function run(w, p, t, px, lead) {
    if (p.on) {
        const sick = p.sick > t
        const top = sick ? SICK : p.top * (1 + Math.min(0.1, (lead - p.x) / 500))   // whoever is behind runs a little faster
        let a
        if (p.hold) a = p.v < Math.min(8, top) ? 11 : p.v < top ? 0.9 : sick ? -14 : -2
        else a = t - p.relT < 0.2 ? -3 : -20                            // a short let-go hardly costs speed
        p.v = Math.max(0, p.v + a * DT)
    }
    if ((p.on || t - p.lastOn < 0.1) && t - p.jb < 0.15) {
        p.vy = JUMP; p.on = false; p.lastOn = -9; p.jb = -9; say(w, "jump", p)
    }
    const nx = px + p.v * DT, o = blocked(w, p, px, nx, t)
    if (o) {
        if (p.v > 6) { p.v = 0; trip(w, p, "bonk"); return }
        p.v = 0
    } else p.x = nx

    const g = ground(p.x), hole = holeAt(w, p.x)
    if (p.on) {
        if (hole) { p.on = false; p.vy = 0; p.lastOn = t; p.hole = hole }
        else { p.y = g; p.lastOn = t }
    } else {
        p.vy -= G * DT; p.y += p.vy * DT
        if (hole) p.hole = hole
        if (p.y <= g) {
            if (!hole && p.y > g - 0.6) { p.y = g; p.vy = 0; p.on = true; p.hole = null; say(w, "land", p) }
            else if (p.y < g - 0.6) { if (!p.hole) p.hole = holeAt(w, px); go(p, "fall"); say(w, "fall", p, p.hole && p.hole.by || 0); return }
        }
    }
    for (const s of w.track.things) {
        if (s.k === "gap" || s.k === "storm" || Math.abs(p.x - s.x) > s.w + 0.2) continue
        const h = p.y - g
        if (s.k === "stamp" && stampH(s, t) < HEAD * 0.8 + h) {
            go(p, "flat"); p.push = s.x + s.w + 0.6 - p.x; p.v = 0; p.vy = 0; p.y = g; p.on = true
            say(w, "flat", p); return
        }
        if (s.k === "wall" && wallH(s, t) > h + 0.05) {                 // it throws whoever stands on it
            p.y = g + wallH(s, t); p.vy = 11; p.on = false; p.v = Math.max(p.v, 7)
            if (!(t - p.threw < 0.3)) say(w, "boing", p)
            p.threw = t
        }
    }
}

export function order(w) {
    return w.players.slice().sort((a, b) => (a.fin || 999) - (b.fin || 999) || b.x - a.x)
}

// ---- bots: they only give inputs, like a person

export function makeBot(id, skill, seed) {
    return { id: id, skill: skill, r: rng(seed * 31 + id * 977), mind: {}, useAt: 0 }
}

export function botInput(w, b) {
    const p = by(w, b.id), t = w.t, out = { hold: true, jump: false, use: false }
    if (p.st !== "run") return out
    const think = (key, chance) => {
        if (b.mind[key] === undefined) b.mind[key] = b.r() < chance
        return b.mind[key]
    }
    let target = 99
    const brake = v => (p.v * p.v - v * v) / 40 + p.v * 0.2
    const gap = (g, key, sees) => {
        const d = g.a - p.x
        if (d < -0.1 || d > 16 || !sees) return
        if (g.slow && d < brake(6.4) + 0.6) target = Math.min(target, 6.4)
        if (p.on && d < 0.45) out.jump = true
    }
    for (const o of w.track.things) {
        if (o.k === "gap") { gap(o, "g" + o.a, think("g" + o.a, o.slow ? b.skill - 0.1 : b.skill)); continue }
        const d = o.x - o.w - 0.2 - p.x
        if (d < 0 || d > 16) continue
        const care = think("o" + o.x, b.skill)
        const v = Math.max(p.v, 0.1)
        const tA = p.v < 5 ? Math.sqrt(2 * d / 11) : d / v, tB = tA + (2 * o.w + 0.7) / Math.max(5, v)
        let safe = true
        for (let k = 0; k <= 8; k++) {
            const s = t + tA - 0.06 + (tB - tA + 0.12) * k / 8
            if (o.k === "storm" ? stormOn(o, s) : o.k === "stamp" ? stampH(o, s) < HEAD + 0.15 : wallH(o, s) > 0.02) safe = false
        }
        if (!safe && d < brake(0) + 1.1 && care) target = 0
    }
    for (const g of w.rubbed) if (g.by !== b.id || p.x < g.a) gap(g, "r" + g.id, think("r" + g.id, b.skill - 0.25))
    for (const q of w.waves) {
        const d = p.x - q.x
        if (q.by !== b.id && t > q.t0 && d > 0 && d < 3.2 && p.on && think("w" + q.id, b.skill - 0.4)) out.jump = true
    }
    for (const q of w.shots) if (q.to === b.id && !q.done && !q.up && p.on && q.t0 - t < 0.35 && think("s" + q.by + q.t0, b.skill - 0.35)) out.jump = true
    for (const q of w.bolts) if (q.by !== b.id && q.t0 > t && Math.abs(p.x + p.v * (q.t0 - t) - q.x) < ZONE + 0.6 && think("b" + q.id, b.skill - 0.4)) target = Math.min(target, 3)
    if (!p.item) for (const k of w.track.pickups) {
        const d = k.x - p.x
        if (p.on && d > 0 && d < p.v * 0.36 && think("p" + k.x, 0.45)) out.jump = true
    }
    if (p.item) {
        if (!b.useAt) b.useAt = t + 1 + b.r() * 3
        if (t > b.useAt) for (const q of w.players) {
            const d = q.x - p.x
            if (q !== p && q.st !== "done" && (p.item === "eraser" ? d < -5 && d > -16 : p.item === "bump" ? d > 4 && d < 26 : p.item === "fart" ? d < -2 && d > -18 : p.item === "gun" ? Math.abs(d) < 60 : true)) out.use = true
        }
        if (out.use) b.useAt = t + 0.6                                  // no room for it here: try again a little later
    } else b.useAt = 0
    out.hold = p.v < target
    return out
}
