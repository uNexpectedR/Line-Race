#include "solo_bot.h"
#include <algorithm>
using namespace line::solo;

int soloBot(const gk::Game& gg, int care) {
    const Game& g = static_cast<const Game&>(gg);
    const int stay = g.in & kJumpBit;
    if (g.st != Run) return stay | kHold;
    int64_t target = V(99000); bool jump = false;
    auto brake = [&](int64_t to) { const double v = (double)g.v * kHz / M, w = (double)to * kHz / M; return (int64_t)(((v * v - w * w) / 40 + v * 0.1) * M); };
    for (const auto& o : g.things) {
        if ((o.a / 1000 * 7919) % 100 >= care) continue;                // not looking
        if (o.kind == Gap) {
            const int64_t d = o.a - g.x;
            if (d < -100000 || d > 16 * M) continue;
            if (o.slow && d < brake(V(6400)) + 600000) target = std::min(target, V(6400));
            if (g.on && d < 450000) jump = true;
            continue;
        }
        const int64_t d = o.a - o.b - 200000 - g.x;
        if (d < 0 || d > 16 * M) continue;
        const int64_t v = std::max(g.v, V(5000)), ta = d / v, tb = ta + (2 * o.b + 700000) / v;
        bool safe = true;
        for (int64_t s = g.t + ta - 5; s <= g.t + tb + 5; s++)
            if (o.kind == Storm ? stormOn(o, s) : o.kind == Stamp ? stampH(o, s) < kHead + 150000 : wallH(o, s) > 20000) safe = false;
        if (!safe && d < brake(0) + 1100000) target = 0;
    }
    return (g.v < target ? kHold : 0) | (jump ? stay ^ kJumpBit : stay);
}
