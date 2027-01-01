// A room without a network: the same answers as the core gives (core/src/race.h), with you and some bots in it.
import { BOTS } from "words.mjs"
import { KINDS } from "rules.mjs"

const FIN = KINDS.indexOf("fin")

export function makeLocal(seed) {
    let phase = "ready", no = 0, t0 = 0, end = 0, x = {}, fin = {}, result = [], me = {}, bots = [201, 202, 203], next = bots
    return function (q, now) {
        me = { name: q.name, color: q.color, hat: q.hat, wear: q.wear }
        if (q.me) x[1] = q.me[1]
        for (const b of q.bots || []) x[b[0]] = b[2]
        for (const e of q.ev || []) if (e[1] === FIN) fin[e[0]] = e[2]
        if (q.crew >= 0) next = [201, 202, 203, 204, 205, 206, 207].slice(0, q.crew)
        if (phase === "ready" && q.ready) { phase = "run"; bots = next; no++; t0 = now + 3; end = 0; x = {}; fin = {} }
        if (phase === "run") {
            if (fin[1] && !end) end = now + 1.6
            if ((end && now > end) || now - t0 > 240) {
                phase = "ready"
                result = [1].concat(bots).map(i => [i, fin[i] || 0, x[i] || 0]).sort((a, b) => (a[1] || 999) - (b[1] || 999) || b[2] - a[2]).map(r => [r[0], r[1]])
            }
        }
        const roster = [{ id: 1, name: me.name, color: me.color, hat: me.hat, wear: me.wear, ready: phase === "run", bot: false, racing: phase === "run", points: 0 }]
        const all = no === 0 || next.length > bots.length ? next : bots
        all.forEach((b, i) => roster.push({ id: b, name: BOTS[(i * 3) % BOTS.length], color: (me.color + 3 + i * 5) % 12, hat: [1, 0, 4, 0, 0, 1, 0][i], wear: [[2, 1, 1, 0, 0], [12, 4, 3, 1, 5], [7, 2, 2, 2, 0], [11, 3, 2, 3, 1]][i % 4].map((k, j) => k * 16 + (i * 3 + j * 4) % 12), ready: i < next.length, bot: true, racing: phase === "run", points: 0 }))
        return { state: "playing", me: 1, host: true, solo: true, roster: roster,
                 race: { no: no, seed: seed + no, phase: phase, t: now - t0, left: 0, racers: [1].concat(bots), bots: next.length }, result: result, s: [], ev: [] }
    }
}
