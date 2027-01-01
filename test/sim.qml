import QtQml
import "../ui/qml/rules.mjs" as R

// Races of bots only (seeds: qml sim.qml -- FROM COUNT): does everybody arrive, how long does it take, who wins, what goes wrong
QtObject {
    Component.onCompleted: {
        const skill = [0.95, 0.9, 0.85, 0.78], wins = [0, 0, 0, 0], times = [[], [], [], []], ev = {}
        let stuck = 0, spread = 0, same = true
        const arg = Qt.application.arguments.slice(-2).map(Number), FROM = arg[0] || 1, N = arg[1] || 25
        function race(seed) {
            const w = R.makeWorld(seed, [1, 2, 3, 4].map(i => ({ id: i, mine: true }))), bots = skill.map((s, i) => R.makeBot(i + 1, s, seed))
            while (w.players.some(p => !p.fin) && w.t < 200) { const i = {}; for (const b of bots) i[b.id] = R.botInput(w, b); R.step(w, i) }
            return w
        }
        for (let s = FROM; s < FROM + N; s++) {
            const w = race(s)
            if (w.players.some(p => !p.fin)) { stuck++; console.log("stuck, seed", s, JSON.stringify(w.players.map(p => [p.x.toFixed(1), p.st]))) }
            for (const p of w.players) { times[p.id - 1].push(p.fin); if (p.place === 1) wins[p.id - 1]++ }
            const f = w.players.map(p => p.fin); spread += Math.max(...f) - Math.min(...f)
            for (const e of w.ev) ev[e.k] = (ev[e.k] || 0) + 1
        }
        for (let s = FROM; s < FROM + 2; s++) if (JSON.stringify(race(s).players) !== JSON.stringify(race(s).players)) same = false
        for (let i = 0; i < 4; i++) {
            times[i].sort((a, b) => a - b)
            console.log("skill", skill[i], "wins", wins[i], "time", times[i][0].toFixed(1), times[i][N >> 1].toFixed(1), times[i][N - 1].toFixed(1))
        }
        for (const k in ev) ev[k] = +(ev[k] / N / 4).toFixed(2)
        console.log("stuck", stuck, "| first to last", (spread / N).toFixed(1), "s | same seed same race:", same)
        console.log("per runner and race:", JSON.stringify(ev))
        Qt.exit(stuck || !same ? 1 : 0)
    }
}
