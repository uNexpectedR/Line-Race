#include "race.h"
#include <algorithm>
#include <array>
#include <cmath>
#include <set>

using gk::rt::Bytes;
using gk::rt::Reader;
using gk::rt::Writer;
using nlohmann::json;

namespace line {
namespace {
constexpr uint8_t kProto = 4;
enum Up : uint8_t { kHello = 1, kMe, kDid, kSay, kPing, kCrew };
enum Down : uint8_t { kWelcome = 10, kRoster, kRace, kSnap, kNews, kSaid, kPong, kNo };
enum Did : uint8_t { kEraser, kBump, kSpring, kGun, kFart, kBolt, kFall, kFlat, kHit, kBonk, kBoing, kShot, kZap, kStink, kDodge, kFin, kDids };
constexpr int kCount = 3000, kHurry = 10000, kLate = 20000, kTooLong = 240000;      // ms

void put(Writer& w, int id, const State& s) {
    auto u = [](float v, float by, float lo, float hi) { return std::lround(std::clamp(v * by, lo, hi)); };
    w.u8((uint8_t)id).u16((uint16_t)u(s.t + 4, 250, 0, 65535)).u16((uint16_t)u(s.x + 20, 100, 0, 65535));
    w.u16((uint16_t)(int16_t)u(s.y, 100, -32000, 32000)).u8((uint8_t)u(s.v, 10, 0, 255)).u8((uint8_t)(int8_t)u(s.vy, 6, -127, 127));
    w.u8((uint8_t)((s.st & 7) | (s.on ? 8 : 0) | (s.hold ? 16 : 0)));
}
int take(Reader& r, State& s) {
    const int id = r.u8();
    s.t = r.u16() / 250.f - 4; s.x = r.u16() / 100.f - 20; s.y = (int16_t)r.u16() / 100.f; s.v = r.u8() / 10.f; s.vy = (int8_t)r.u8() / 6.f;
    const uint8_t b = r.u8();
    s.st = std::min(b & 7, 6); s.on = b & 8; s.hold = b & 16;
    return id;
}
json out(int id, const State& s) {
    auto two = [](float v) { return std::round(v * 100) / 100.0; };
    return {id, std::round(s.t * 1000) / 1000.0, two(s.x), two(s.y), two(s.v), two(s.vy), s.st, s.on ? 1 : 0, s.hold ? 1 : 0};
}
struct Face {
    std::string name = "Runner";
    uint8_t color = 0, hat = 0;
    std::array<uint8_t, 5> wear{};                   // hair (128 more: a girl), top, bottoms, shoes, back: the kind times 16 plus the color
    bool ready = false;
};
constexpr int kName = 44;                            // bytes: 20 of the longest still fit one message
uint8_t cloth(int part, int n) { constexpr int kinds[] = {8, 6, 5, 4, 6}; return (uint8_t)(((n >> 4) & (part ? 15 : 7)) % kinds[part] * 16 + (n & 15) % 12 + (part ? 0 : n & 128)); }
void put(Writer& w, const Face& f) { w.str(f.name, kName).u8(f.color).u8(f.hat).u8(f.ready); for (uint8_t x : f.wear) w.u8(x); }
Face face(Reader& r) {
    Face f;
    f.name = gk::rt::cleanText(r.str(kName), kName);
    if (f.name.empty()) f.name = "Runner";
    f.color = r.u8() % 12; f.hat = r.u8() % 10; f.ready = r.u8() != 0;
    for (int i = 0; i < 5; i++) f.wear[(size_t)i] = cloth(i, r.u8());
    return f;
}
const char* const kNames[] = {"Bolt", "Nova", "Turbo", "Luna", "Blaze", "Ruby", "Dash", "Echo"};      // every other one is a girl

// ---- the host

struct Host : gk::rt::HostGame {
    struct Peer {
        int id = 0;
        Face face;
        int64_t itemAt = -9999, saidAt = -9999;
        int said = 0;
    };
    gk::rt::RoomOptions::HostSend send;
    uint32_t seed;
    std::map<int, Peer> peers;                       // by connection; 0 is this machine's own player
    bool racing = false, dirty = true;
    int no = 0, crew;                                // bots: a number, or -1 for up to four runners
    const int look;                                  // who the bots are: the same ones for as long as the room is open
    int64_t t0 = 0, hurry = 0, end = 0, snapAt = 0, now_ = 0;
    std::vector<int> racers;
    std::map<int, State> at;
    std::map<int, float> fin;
    std::vector<Row> result;

    Host(gk::rt::RoomOptions::HostSend s, uint32_t seed_, int bots_) : send(std::move(s)), seed(seed_), crew(bots_), look((int)(seed_ % 1000)) {}
    int bots(int people) const { return std::clamp(crew < 0 ? 4 - people : crew, 0, std::min(kBots, std::max(0, kMost - people))); }

    void all(const Bytes& b, bool rel, int but = -1) { for (auto& [p, q] : peers) if (p != but) send(p, b, rel); }
    float clock(int64_t now) const { return (now - t0) / 1000.f; }
    bool runs(int id) const { return std::find(racers.begin(), racers.end(), id) != racers.end(); }
    int peerOf(int id) const { for (auto& [p, q] : peers) if (q.id == id) return p; return -1; }

    int players() const override { return std::max<int>(1, (int)peers.size()); }
    std::string info() const override {              // "racing 3": with three bots
        const int n = racing ? (int)std::count_if(racers.begin(), racers.end(), [](int id) { return id > kBot; }) : bots((int)peers.size());
        return std::string(racing ? "racing " : "ready ") + std::to_string(n);
    }

    void message(int peer, const uint8_t* p, size_t n, bool rel, int64_t now) override {
        now_ = now;
        Reader r(p, n);
        const uint8_t what = r.u8();
        auto it = peers.find(peer);
        if (what == kHello) {
            const uint8_t proto = r.u8();
            const Face f = face(r);
            if (!r.ok) return;
            if (it != peers.end()) { it->second.face = f; dirty = true; return; }
            if (proto != kProto || (int)peers.size() >= kMost) {
                Writer w; w.u8(kNo).str(proto != kProto ? "that room plays another version of the game" : "that room is full", 80);
                send(peer, w.b, true);
                return;
            }
            Peer q;
            q.face = f;
            for (q.id = 1; peerOf(q.id) >= 0 || (racing && runs(q.id)); q.id++) {}    // a runner who left keeps the number until the race ends
            peers[peer] = q; dirty = true;
            Writer w; w.u8(kWelcome).u8((uint8_t)q.id).u8(peer == 0);
            send(peer, w.b, true);
            roster(); race(peer);
            return;
        }
        if (it == peers.end()) return;
        Peer& me = it->second;
        if (what == kMe) {
            const uint8_t race = r.u8(), k = r.u8();
            for (int i = 0; i < k && i < 8; i++) {
                State s;
                const int id = take(r, s);
                if (!r.ok || !racing || race != (uint8_t)no || !runs(id) || !(id == me.id || (peer == 0 && id > kBot))) continue;
                s.t = std::min(s.t, clock(now) + 0.2f);
                at[id] = s;
            }
        } else if (what == kDid) {
            const uint8_t race = r.u8(), id = r.u8(), k = r.u8();
            float a = r.f32(); const float b = r.f32(), t = r.f32();
            if (!r.ok || !racing || race != (uint8_t)no || k >= kDids || !runs(id) || !(id == me.id || (peer == 0 && id > kBot))) return;
            if (k == kFin && racing) a = std::max(a, clock(now) - 4);      // late news from a broken line: still arrived, but not much earlier than now
            if (!std::isfinite(a) || !std::isfinite(b) || !std::isfinite(t) || !fair(me, id, k, a, b, t, now)) return;
            if (k == kFin) fin.emplace(id, a);
            Writer w; w.u8(kNews).u8((uint8_t)no).u8(id).u8(k).f32(a).f32(b).f32(t);
            all(w.b, true, peer);
        } else if (what == kSay) {
            const std::string s = gk::rt::cleanText(r.str(120), 120);
            if (!r.ok || s.empty()) return;
            if (now - me.saidAt > 5000) { me.saidAt = now; me.said = 0; }
            if (++me.said > 5) return;                           // five messages in five seconds are enough
            Writer w; w.u8(kSaid).u8((uint8_t)me.id).str(s, 120);
            all(w.b, true);
        } else if (what == kCrew) {
            const int n = r.u8();
            if (r.ok && peer == 0 && n <= kBots && n != crew) { crew = n; dirty = true; }
        } else if (what == kPing) {
            const uint32_t back = r.u32();
            if (!r.ok) return;
            Writer w; w.u8(kPong).u32(back).u8((uint8_t)no).u32((uint32_t)(int32_t)(now - t0));
            send(peer, w.b, false);
        }
        (void)rel;
    }

    // could that have happened?
    bool fair(Peer& me, int id, int k, float a, float b, float t, int64_t now) const {
        const float c = clock(now);
        if (k <= kBolt) {
            if (std::fabs(t - c) > 2.5f || (id < kBot && now - me.itemAt < 700)) return false;
            if (k == kEraser && !(a > 0 && b > a && b - a < 4 && b < kLength)) return false;
            if ((k == kBump || k == kFart || k == kBolt) && !(a > -10 && a < kLength + 20)) return false;
            if (k == kGun && a != 0 && !(a > 0 && a < 256 && (int)a != id && runs((int)a))) return false;      // 0: into the air
            if (id < kBot) me.itemAt = now;
        }
        if (k == kFin) return !fin.count(id) && a > kLength / 13.5f && a < c + 1 && a > c - 4.1f;
        return true;
    }

    void gone(int peer) override {
        auto i = peers.find(peer);
        if (i == peers.end()) return;
        peers.erase(i); dirty = true;
    }

    void poll(int64_t now) override {
        now_ = now;
        int ready = 0, people = (int)peers.size();
        for (auto& [p, q] : peers) ready += q.face.ready;
        if (!racing) {
            if (!ready) hurry = 0;
            else if (!hurry) hurry = now + kHurry;
            if (ready && (ready == people || now >= hurry)) start(now);
        } else {
            // it ends when everybody who is still here has arrived, or some time after the first one has
            bool open = false, first = false;
            for (int id : racers) if (id < kBot) { if (fin.count(id)) first = true; else if (peerOf(id) >= 0) open = true; }
            if (!open && !end) end = now + 1600;
            else if (first && !end) end = now + kLate;
            else if (!open && end > now + 1600) end = now + 1600;
            if ((end && now >= end) || now - t0 > kTooLong) stop();
        }
        if (dirty) roster();
        if (now - snapAt >= 66) {
            snapAt = now;
            Writer w; w.u8(kSnap).u8((uint8_t)no).u8(!racing && hurry ? (uint8_t)std::clamp<int64_t>((hurry - now + 999) / 1000, 1, 255) : 0);
            w.u8(racing ? (uint8_t)at.size() : 0);
            if (racing) for (auto& [id, s] : at) put(w, id, s);
            all(w.b, false);
        }
    }

    void start(int64_t now) {
        racing = true; no++; seed = seed * 1664525u + 1013904223u; t0 = now + kCount; hurry = end = 0;
        racers.clear(); at.clear(); fin.clear(); result.clear();
        for (auto& [p, q] : peers) if (q.face.ready) { racers.push_back(q.id); q.face.ready = false; }
        for (int i = 0, n = bots((int)racers.size()); i < n; i++) racers.push_back(kBot + 1 + i);
        dirty = true; roster();
        for (auto& [p, q] : peers) race(p);
    }

    void stop() {
        racing = false; end = 0;
        for (int id : racers) result.push_back({id, fin.count(id) ? fin[id] : 0});
        std::stable_sort(result.begin(), result.end(), [&](const Row& a, const Row& b) {
            if ((a.time > 0) != (b.time > 0)) return a.time > 0;
            return a.time > 0 ? a.time < b.time : at[a.id].x > at[b.id].x;
        });
        for (auto& [p, q] : peers) q.face.ready = false;
        dirty = true; roster();
        for (auto& [p, q] : peers) race(p);
    }

    void roster() {
        dirty = false;
        Writer w; int n = 0; const size_t count = 1;
        w.u8(kRoster).u8(0);
        auto line = [&](int id, const Face& f) { w.u8((uint8_t)id); put(w, f); n++; };
        for (auto& [p, q] : peers) line(q.id, q.face);
        // the bots of this race or its result, and those of the next one (ready). People's names come first if a message gets full
        const int next = bots((int)peers.size());
        for (int i = 0; i < kBots && w.b.size() < 1060; i++) if (i < next || runs(kBot + 1 + i)) {
            const int id = kBot + 1 + i;
            line(id, Face{kNames[(look * 2 + i * 3) % 8], (uint8_t)((1 + look + i * 5) % 12), (uint8_t)(i == 1 ? 4 : i == 0 ? 1 : 0), {cloth(0, i % 2 * 128 + (1 + (look + i) % 4) * 16 + (look * 5 + i * 3) % 12), cloth(1, (1 + (look + i) % 3) * 16 + (look + i * 5) % 12), cloth(2, 16 + (look * 3 + i) % 12)}, i < next});
        }
        w.b[count] = (uint8_t)n;
        w.u8((uint8_t)next);
        all(w.b, true);
    }

    void race(int peer) {
        Writer w; w.u8(kRace).u8((uint8_t)no).u32(seed).u8(racing).u32((uint32_t)(int32_t)(now_ - t0)).u8((uint8_t)racers.size());
        for (int id : racers) w.u8((uint8_t)id);
        w.u8((uint8_t)result.size());
        for (auto& x : result) w.u8((uint8_t)x.id).f32(x.time);
        w.u8((uint8_t)(racing ? fin.size() : 0));                // for who comes in the middle: who has arrived
        if (racing) for (auto& [id, t] : fin) w.u8((uint8_t)id).f32(t);
        send(peer, w.b, true);
    }

    nlohmann::json log() const override { return {{"people", peers.size()}, {"race", no}, {"racing", racing}}; }
};

// ---- a player

struct Player : gk::rt::PlayerGame {
    gk::rt::RoomOptions::PlayerSend send;
    Finished finished;
    Face face_;
    int id = 0, rv = 1, no = 0, bots = 0, crew = -1;
    bool host = false, racing = false;
    std::string no_;
    uint32_t seed = 0;
    int left = 0;
    int64_t t0 = 0, pingAt = 0, now_ = 0;
    int best = 1 << 30; int64_t bestAt = 0;                      // the quickest answer to a ping tells the time best
    std::vector<int> racers;
    std::vector<Row> result;
    std::map<int, Face> faces;
    std::map<int, State> at; std::set<int> fresh;
    json news = json::array(), said = json::array();

    Player(gk::rt::RoomOptions::PlayerSend s, Finished f) : send(std::move(s)), finished(std::move(f)) {}

    void hello() override { Writer w; w.u8(kHello).u8(kProto); put(w, face_); send(w.b, true); }
    bool in() const override { return id > 0; }
    std::string refused() const override { return no_; }
    void letGo() override {}

    void message(const uint8_t* p, size_t n, bool, int64_t now) override {
        now_ = now;
        Reader r(p, n);
        const uint8_t what = r.u8();
        if (what == kWelcome) { const int i = r.u8(); const bool h = r.u8(); if (r.ok) { id = i; host = h; } }
        else if (what == kNo) { no_ = gk::rt::cleanText(r.str(80), 80); if (no_.empty()) no_ = "that room is closed"; }
        else if (what == kRoster) {
            std::map<int, Face> f; const int k = r.u8();
            for (int i = 0; i < k && i < 40; i++) { const int who = r.u8(); f[who] = face(r); }
            if (r.ok) { faces = std::move(f); rv++; const int b = r.u8(); if (r.ok) bots = std::min(b, kBots); }
        } else if (what == kRace) {
            const int n0 = r.u8(); const uint32_t s = r.u32(); const bool on = r.u8(); const int32_t c = (int32_t)r.u32();
            std::vector<int> who; std::vector<Row> res; json arrived = json::array();
            for (int i = 0, k = r.u8(); i < k && r.ok; i++) who.push_back(r.u8());
            for (int i = 0, k = r.u8(); i < k && r.ok; i++) { Row x; x.id = r.u8(); x.time = r.f32(); if (!std::isfinite(x.time)) x.time = 0; res.push_back(x); }
            for (int i = 0, k = r.u8(); i < k && r.ok; i++) { const int a = r.u8(); const float t = r.f32(); if (std::isfinite(t)) arrived.push_back({a, kFin, t, 0, t}); }
            if (!r.ok || who.size() > 40) return;
            const bool over = racing && !on;
            if (on && (!racing || n0 != no)) { at.clear(); fresh.clear(); news = arrived; t0 = now - c; best = 1 << 30; pingAt = 0; }
            no = n0; seed = s; racing = on; racers = who; result = res;
            if (over) {
                bool arrivedMe = false, was = false;
                for (auto& x : res) if (x.id == id) { was = true; arrivedMe = x.time > 0; }
                if (was && finished) finished(gain(res, id), arrivedMe);
            }
        } else if (what == kSnap) {
            const int n0 = r.u8(); left = r.u8();
            for (int i = 0, k = r.u8(); i < k && r.ok; i++) {
                State s; const int who = take(r, s);
                if (!r.ok || !racing || n0 != no || who == id || (host && who > kBot)) continue;
                auto o = at.find(who);
                if (o == at.end() || s.t > o->second.t) { at[who] = s; fresh.insert(who); }
            }
        } else if (what == kNews) {
            const int n0 = r.u8(), who = r.u8(), k = r.u8(); const float a = r.f32(), b = r.f32(), t = r.f32();
            if (r.ok && racing && n0 == no && k < kDids && std::isfinite(a) && std::isfinite(b) && std::isfinite(t) && news.size() < 200) news.push_back({who, k, a, b, t});
        } else if (what == kSaid) {
            const int who = r.u8(); const std::string s = gk::rt::cleanText(r.str(120), 120);
            if (r.ok && !s.empty() && said.size() < 50) said.push_back({who, s});
        } else if (what == kPong) {
            const uint32_t sent = r.u32(); const int n0 = r.u8(); const int32_t c = (int32_t)r.u32();
            const int rtt = (int)((uint32_t)now - sent);
            if (!r.ok || !racing || n0 != no || rtt < 0 || rtt > 3000) return;
            if (rtt <= best || now - bestAt > 8000) { best = rtt; bestAt = now; t0 = now - c - rtt / 2; }
        }
    }

    void poll(int64_t now) override {
        now_ = now;
        if (id && now - pingAt > (best > 100000 ? 200 : 1000)) { pingAt = now; Writer w; w.u8(kPing).u32((uint32_t)now); send(w.b, false); }
    }

    void hands(const json& q) override {
        auto num = [](const json& a, size_t i) { return a.is_array() && i < a.size() && a[i].is_number() ? (float)std::clamp(a[i].get<double>(), -1e6, 1e6) : 0.f; };
        Face f = face_;
        if (q.contains("name") && q["name"].is_string()) f.name = gk::rt::cleanText(q["name"].get<std::string>(), kName);
        if (f.name.empty()) f.name = "Runner";
        f.color = (uint8_t)gk::rt::Room::num(q, "color", 0, 0, 11); f.hat = (uint8_t)gk::rt::Room::num(q, "hat", 0, 0, 9);
        if (q.contains("wear") && q["wear"].is_array()) for (int i = 0; i < 5; i++) f.wear[(size_t)i] = cloth(i, (int)std::clamp(num(q["wear"], (size_t)i), 0.f, 255.f));
        f.ready = !racing && q.contains("ready") && q["ready"].is_boolean() && q["ready"].get<bool>();
        if (f.name != face_.name || f.color != face_.color || f.hat != face_.hat || f.wear != face_.wear || f.ready != face_.ready) { face_ = f; hello(); }
        if (const int c = gk::rt::Room::num(q, "crew", -1, -1, kBots); host && c >= 0 && c != crew) { crew = c; Writer w; w.u8(kCrew).u8((uint8_t)c); send(w.b, true); }
        if (!racing || gk::rt::Room::num(q, "no", -1, -1, 255) != no) return;
        Writer w; w.u8(kMe).u8((uint8_t)no); int n = 0; w.u8(0);
        auto one = [&](const json& a) {
            if (!a.is_array() || a.size() < 9 || n >= 8) return;
            State s; s.t = num(a, 1); s.x = num(a, 2); s.y = num(a, 3); s.v = num(a, 4); s.vy = num(a, 5);
            s.st = (uint8_t)std::clamp(num(a, 6), 0.f, 6.f); s.on = num(a, 7) != 0; s.hold = num(a, 8) != 0;
            put(w, (int)std::clamp(num(a, 0), 0.f, 255.f), s); n++;
        };
        if (q.contains("me")) one(q["me"]);
        if (host && q.contains("bots") && q["bots"].is_array()) for (auto& b : q["bots"]) one(b);
        w.b[2] = (uint8_t)n;
        if (n) send(w.b, false);
        if (q.contains("ev") && q["ev"].is_array()) for (auto& e : q["ev"]) if (e.is_array() && e.size() >= 5) {
            Writer d; d.u8(kDid).u8((uint8_t)no).u8((uint8_t)std::clamp(num(e, 0), 0.f, 255.f)).u8((uint8_t)std::clamp(num(e, 1), 0.f, 255.f)).f32(num(e, 2)).f32(num(e, 3)).f32(num(e, 4));
            send(d.b, true);
        }
    }

    void chat(const std::string& s) override { const std::string c = gk::rt::cleanText(s, 120); if (c.empty()) return; Writer w; w.u8(kSay).str(c, 120); send(w.b, true); }

    json frame(int64_t now, const json& q) override {
        json j = {{"me", id}, {"host", host}, {"rv", rv}};
        json who = json::array(), res = json::array(), s = json::array();
        for (int i : racers) who.push_back(i);
        for (auto& x : result) res.push_back({x.id, std::round(x.time * 10) / 10.0});
        if (racing) for (int i : fresh) s.push_back(out(i, at[i]));
        fresh.clear();
        j["race"] = {{"no", no}, {"seed", seed % 1000000}, {"phase", racing ? "run" : "ready"}, {"t", (now - t0) / 1000.0}, {"left", left}, {"racers", who}, {"bots", bots}};
        j["result"] = res; j["s"] = s; j["ev"] = news; j["said"] = said; news = json::array(); said = json::array();
        if (gk::rt::Room::num(q, "rv", -1, -1, 1 << 30) != rv) {
            json l = json::array();
            for (auto& [i, f] : faces) l.push_back({{"id", i}, {"name", f.name}, {"color", f.color}, {"hat", f.hat}, {"wear", f.wear}, {"ready", f.ready}, {"bot", i > kBot}});
            j["roster"] = l;
        }
        return j;
    }
};
}  // namespace

Gain gain(const std::vector<Row>& result, int id) {
    Gain g; bool seen = false, before = false;
    for (auto& x : result) {
        if (x.id > kBot) continue;
        if (x.id == id) { if (x.time <= 0) return {}; seen = true; }
        else if (seen) g.beaten++;
        else before = true;
    }
    g.won = seen && !before && g.beaten > 0;
    return g;
}

std::unique_ptr<gk::rt::HostGame> hostRace(gk::rt::RoomOptions::HostSend send, uint32_t seed, int bots) { return std::make_unique<Host>(std::move(send), seed, bots); }
std::unique_ptr<gk::rt::PlayerGame> playRace(gk::rt::RoomOptions::PlayerSend send, Finished f) { return std::make_unique<Player>(std::move(send), std::move(f)); }
}  // namespace line
