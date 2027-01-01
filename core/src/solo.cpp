#include "solo.h"
#include <algorithm>

using nlohmann::json;
namespace line::solo {

json Params::toJson() const { return {{"goal", goal}, {"chunk", chunk}, {"endless", endless}, {"minTicks", minTicks}, {"maxTicks", maxTicks}}; }
bool Params::fromJson(const json& j, Params& o) {
    if (!j.is_object()) return false;
    Params p;
    if (j.contains("endless")) { if (!j["endless"].is_boolean()) return false; if (j["endless"].get<bool>()) p = scored(); }
    auto num = [&](const char* k, int64_t& to, int64_t lo, int64_t hi) {
        if (!j.contains(k)) return true;
        if (!j[k].is_number_integer()) return false;
        const int64_t n = j[k].get<int64_t>();
        if (n < lo || n > hi) return false;
        to = n; return true;
    };
    if (!num("chunk", p.chunk, 10, 1000) || !num("minTicks", p.minTicks, 0, 36000) || !num("maxTicks", p.maxTicks, 60, 36000)) return false;
    if (!num("goal", p.goal, p.endless ? 0 : p.chunk, p.endless ? 0 : 5000)) return false;
    o = p; return true;
}

static int64_t ramp(int64_t from, int64_t to, int64_t at, int64_t end) { return at >= end ? to : from + (to - from) * std::max<int64_t>(0, at) / end; }
int64_t topSpeed(int64_t x) { return ramp(V(10800), V(13000), x, 3000 * M); }
int64_t rubSpeed(int64_t t) { return t < 2 * kHz ? 0 : V(7000) + V(25) * (t - 2 * kHz) / kHz; }

static int64_t clock(const Thing& o, int64_t t) { return (t + o.ph) % (o.kind == Storm ? kStormBeat : kBeat); }
int64_t stampH(const Thing& o, int64_t t) {
    const int64_t c = clock(o, t), top = 3400000;
    if (c < 90) return top;
    if (c < 97) return top * (97 - c) / 7;
    if (c < 126) return 0;
    return top * (c - 126) / 30;
}
int64_t wallH(const Thing& o, int64_t t) {
    const int64_t c = clock(o, t), top = 2700000;
    if (c < 72) return 0;
    if (c < 81) return top * (c - 72) / 9;
    if (c < 126) return top;
    return top * (156 - c) / 30;
}
bool stormOn(const Thing& o, int64_t t) { const int64_t c = clock(o, t); return c >= 78 && c < 93; }

Game::Game(const std::string& seedHex, const Params& pp) : p(pp) { rng.seed(seedHex); next = 36 * M; grow(); }

// What comes, always further than anybody sees. Nearer together the further you get
void Game::grow() {
    while (!things.empty() && std::max(things.front().a, things.front().b) < rub - 10 * M) things.erase(things.begin());
    while (next < x + 70 * M) {
        int kind; bool two = false;
        if (made < 4) kind = (int)made;                       // the first ones teach one thing each
        else {
            int64_t k;
            do k = rng.below(6); while (k == last);
            two = k == 4; kind = k == 4 || k == 5 ? Gap : (int)k; last = (int)k;
        }
        const int64_t ph = rng.below(kind == Storm ? kStormBeat : kBeat);
        const int64_t more = rng.below(1600);
        const int64_t wide = 1000 * topSpeed(next) / topSpeed(0);      // in thousandths: at a higher speed you jump further
        if (kind == Gap && two) {
            const int64_t g = 3000 * wide, mid = 4000 * wide;
            things.push_back({Gap, next, next + g, 0, true}); things.push_back({Gap, next + g + mid, next + 2 * g + mid, 0, false});
            next += 2 * g + mid;
        } else if (kind == Gap) { const int64_t g = (3000 + more) * wide; things.push_back({Gap, next, next + g, 0, false}); next += g; }
        else if (kind == Stamp) things.push_back({Stamp, next, 1100000, ph, false});
        else if (kind == Wall) things.push_back({Wall, next, 500000, ph, false});
        else { things.push_back({Storm, next + 1500000, 2200000, ph, false}); next += 3 * M; }
        const int64_t room = rng.below(ramp(7000, 4000, next, 2500 * M));
        next += (ramp(18000, 12000, next, 2500 * M) + room) * 1000; made++;
    }
}

const Thing* Game::holeAt(int64_t at) const { for (const auto& o : things) if (o.kind == Gap && at > o.a && at < o.b) return &o; return nullptr; }
const Thing* Game::blocked(int64_t from, int64_t to) const {
    for (const auto& o : things) {
        if (o.kind != Stamp && o.kind != Wall) continue;
        const int64_t edge = o.a - o.b - 200000;
        if (from > edge || to <= edge) continue;
        if (o.kind == Stamp ? stampH(o, t) < kHead + y : wallH(o, t) > y + 300000) return &o;
    }
    return nullptr;
}

void Game::say(const char* what) { if (events.size() >= 16) events.erase(events.begin()); events.push_back({++said, t, what, x, y}); }
void Game::stand(int64_t at) { x = at; y = 0; v = 0; vy = 0; on = true; inv = 72; jumpT = -999; go(Up); }
void Game::trip(const char* what) { go(Trip); v = std::min(v, V(5000)); vy = V(4000); on = false; say(what); }
void Game::fly() {
    if (on) { y = 0; return; }
    vy -= kG; y += vy;
    if (y <= 0) { y = 0; vy = 0; on = true; }
}

void Game::run() {
    const int64_t top = topSpeed(x);
    if (on) {
        int64_t a;
        if (hold()) a = v < std::min(V(8000), top) ? A(11000) : v < top ? A(900) : A(-2000);
        else a = t - relT < 12 ? A(-3000) : A(-20000);          // a short let-go hardly costs speed
        v = std::max<int64_t>(0, v + a);
    }
    if ((on || t - lineT < 6) && t - jumpT < 9) { vy = kJump; on = false; lineT = jumpT = -999; say("jump"); }
    const int64_t px = x, nx = x + v;
    if (blocked(px, nx)) {
        if (v > V(6000)) { v = 0; trip("bonk"); return; }
        v = 0;
    } else x = nx;
    const Thing* hole = holeAt(x);
    if (on) {
        if (hole) { on = false; vy = 0; lineT = t; holeB = hole->b; } else { y = 0; lineT = t; }
    } else {
        vy -= kG; y += vy;
        if (hole) holeB = hole->b;
        if (y <= 0) {
            if (!hole && y > -600000) { y = 0; vy = 0; on = true; say("land"); }
            else if (y < -600000) { if (!hole && !holeAt(px)) holeB = std::max(holeB, x); go(Fall); say("fall"); return; }
        }
    }
    for (const auto& o : things) {
        if ((o.kind != Stamp && o.kind != Wall) || std::max(x - o.a, o.a - x) > o.b + 200000) continue;
        if (o.kind == Stamp && stampH(o, t) < kHead * 8 / 10 + y) {
            go(Flat); push = o.a + o.b + 600000 - x; v = 0; vy = 0; y = 0; on = true; say("flat"); return;
        }
        if (o.kind == Wall && wallH(o, t) > y + 50000) {        // it throws whoever stands on it
            y = wallH(o, t); vy = V(11000); on = false; v = std::max(v, V(7000));
            if (t - threwT >= 18) say("boing");
            threwT = t;
        }
    }
}

std::string Game::step(int input, const std::vector<int64_t>& digests) {
    if (over_) return "the game is over";
    if (input != -1 && (input < 0 || input > kGiveUp)) return "bad input at tick " + std::to_string(t);
    if (input == kGiveUp && !p.endless) return "only an endless run can be stopped, at tick " + std::to_string(t);
    if (input == kGiveUp) { over_ = true; why_ = "stopped"; t++; return ""; }
    for (const int64_t c : digests) {
        if (q.empty() || c != done) return "chunk " + std::to_string(c) + " out of order at tick " + std::to_string(t);
        q.erase(q.begin()); done++;
    }
    if (input != -1) {
        if ((in & kHold) && !(input & kHold)) relT = t;
        if ((in ^ input) & kJumpBit) jumpT = t;
        in = input;
    }
    stT++; if (inv > 0) inv--;
    switch (st) {
    case Run: run(); break;
    case Fall:
        vy -= kG; y += vy; x = std::max(x, std::min(x + v * 3 / 10, holeB - 300000));
        if (stT > 54) { int64_t at = holeB + 800000; while (const Thing* h = holeAt(at)) at = h->b + 800000; stand(at); }
        break;
    case Trip: {
        v = std::max<int64_t>(0, v - A(6000));
        const int64_t nx = x + v;
        if (!holeAt(nx) && !blocked(x, nx)) x = nx;
        fly(); if (stT > 51) stand(x);
        break;
    }
    case Flat: if (stT > 57) stand(x + push); break;
    case Zap:
        fly();
        if (stT > 45) { if (const Thing* h = holeAt(x)) { holeB = h->b; on = false; vy = 0; go(Fall); } else stand(x); }
        break;
    default: y = 0; on = true; if (stT > 21) go(Run);
    }
    if (st == Run && inv == 0) for (const auto& o : things)
        if (o.kind == Storm && std::max(x - o.a, o.a - x) < o.b && stormOn(o, t)) { go(Zap); v = 0; vy = std::min<int64_t>(vy, 0); say("zap"); break; }

    far = std::max(far, x - kStart);
    rub = std::max(rub + rubSpeed(t), x - 45 * M);            // it never falls far behind
    t++;
    while (queued < p.chunks() && metres() >= (queued + 1) * p.chunk) { queued++; q.push_back({t, stateHash32()}); }
    grow();
    if (rub >= x) { over_ = true; why_ = "erased"; say("erased"); }
    else if (!p.endless && done >= p.chunks() && t >= p.minTicks) { over_ = won_ = true; why_ = "goal"; }
    else if (t >= p.maxTicks) { over_ = true; why_ = "time"; }
    return "";
}

uint32_t Game::stateHash32() const {
    uint32_t h = 0x811c9dc5u;
    auto mix = [&](int64_t n) { h = (h ^ (uint32_t)n) * 16777619u; h = (h ^ (uint32_t)((uint64_t)n >> 32)) * 16777619u; };
    for (const int64_t n : {t, x, y, v, vy, stT, relT, jumpT, lineT, threwT, inv, push, holeB, far, rub, next, made, done, queued, (int64_t)st, (int64_t)in, (int64_t)last, (int64_t)on}) mix(n);
    for (const uint32_t n : rng.s) mix(n);
    for (const auto& o : things) { mix(o.kind); mix(o.a); mix(o.b); mix(o.ph); mix(o.slow); }
    return h;
}

gk::Spec spec() {
    gk::Spec s;
    s.id = "line-race"; s.rulesVersion = kRules;
    s.make = [](const std::string& seedHex, const json& params, gk::Limits& lim, std::string& why) -> std::unique_ptr<gk::Game> {
        Params p;
        if (!Params::fromJson(params.is_null() ? json::object() : params, p)) { why = "bad params"; return nullptr; }
        lim.goalChunks = p.chunks(); lim.minTicks = p.minTicks; lim.maxTicks = p.maxTicks; lim.tickHz = kHz;
        return std::make_unique<Game>(seedHex, p);
    };
    s.score = [](const gk::Game& g, int64_t& score) {
        const Game& r = static_cast<const Game&>(g);
        if (!r.p.endless || !r.over() || r.metres() < 1) return false;
        score = r.metres(); return true;
    };
    s.scoreUnit = "m";
    return s;
}
}
