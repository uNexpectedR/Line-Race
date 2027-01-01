#include "score.h"
#include <algorithm>
#include <chrono>
#include <filesystem>
// The room's rules with 20 players over a pretend bad line: 60 ms and more, one packet in ten lost
#include <cmath>
#include <cstdio>
#include <deque>
#include <random>
#include "race.h"
#include "sound.h"
#include "standings.h"
#include "line.h"
#include "search.h"
using namespace line;
using gk::rt::Bytes;
using gk::rt::Writer;
using nlohmann::json;

static int bad = 0;
#define CHECK(x) do { if (!(x)) { bad++; std::printf("FAILED line %d: %s\n", __LINE__, #x); } } while (0)

struct Bus : gk::ScoreTransport {      // a pretend Logos Messaging
    static std::vector<OnMessage>& ears() { static std::vector<OnMessage> e; return e; }
    static std::mutex& m() { static std::mutex x; return x; }
    bool up(const std::string&, OnMessage on, std::string&) override { std::lock_guard<std::mutex> l(m()); ears().push_back(on); return true; }
    bool send(const std::string&, const std::vector<unsigned char>& b, std::string&) override { std::lock_guard<std::mutex> l(m()); for (auto& e : ears()) e("", b); return true; }
};

struct Net {
    struct Fly { int64_t at; int to; int from; Bytes b; bool rel; };
    int64_t now = 100000; std::deque<Fly> air; std::mt19937 rng{3}; std::map<int, int64_t> last;
    std::unique_ptr<gk::rt::HostGame> host; std::map<int, std::unique_ptr<gk::rt::PlayerGame>> p; std::map<int, json> q, f; std::map<int, Gain> won;
    long hostBytes = 0; size_t biggest = 0;
    Net() { host = hostRace([this](int to, const Bytes& b, bool rel) { if (to) hostBytes += (long)b.size() + 40; biggest = std::max(biggest, b.size()); fly(to, -1, b, rel); }, 5); }
    void fly(int to, int from, const Bytes& b, bool rel) {
        const int peer = from < 0 ? to : from;
        if (peer && !rel && rng() % 10 == 0) return;
        int64_t at = peer ? now + 60 + rng() % 30 : now;
        if (rel) { if (peer && rng() % 10 == 0) at += 150; const int k = to * 1000 + from; at = std::max(at, last[k]); last[k] = at; }      // in order
        if (!peer) { deliver({at, to, from, b, rel}); return; }
        air.push_back({at, to, from, b, rel});
    }
    void deliver(const Fly& x) { if (x.from < 0) { if (p.count(x.to)) p[x.to]->message(x.b.data(), x.b.size(), x.rel, now); } else host->message(x.from, x.b.data(), x.b.size(), x.rel, now); }
    void join(int k) {
        p[k] = playRace([this, k](const Bytes& b, bool rel) { fly(-1, k, b, rel); }, [this, k](const Gain& g, bool) { won[k] = g; });
        q[k] = {{"name", "P" + std::to_string(k)}, {"color", k % 12}, {"hat", k % 10}, {"ready", false}, {"rv", -1}}; p[k]->hello();
    }
    void leave(int k) { p.erase(k); q.erase(k); host->gone(k); }
    void step(int ms, const std::function<void(int, json&)>& hands = {}) {
        for (int e = 0; e < ms; e += 10) {
            now += 10;
            for (size_t i = 0; i < air.size();) if (air[i].at <= now) { Fly x = air[i]; air.erase(air.begin() + (long)i); deliver(x); } else i++;
            host->poll(now);
            for (auto& [k, g] : p) {
                g->poll(now);
                if (now % 50 == 0 && g->in()) {
                    json a = q[k]; if (hands) hands(k, a); g->hands(a); json j = g->frame(now, a); if (!f[k].is_object()) f[k] = json::object();
                    if (!j.contains("roster") && f[k].contains("roster")) j["roster"] = f[k]["roster"];
                    q[k]["rv"] = j["rv"]; for (const char* x : {"ev", "said"}) { json all = f[k].value(x, json::array()); for (auto& e2 : j[x]) all.push_back(e2); j[x] = all; }
                    f[k] = j;
                }
            }
        }
    }
    bool racing(int k) { return f[k]["race"]["phase"] == "run"; }
};

int main() {
    {   // twenty join, the twenty-first doesn't
        Net n; for (int k = 0; k < 20; k++) n.join(k);
        n.step(1500); int in = 0; for (auto& [k, g] : n.p) in += g->in(); CHECK(in == 20); CHECK(n.host->players() == 20);
        n.join(20); n.step(1000); CHECK(!n.p[20]->in() && n.p[20]->refused() == "that room is full"); n.leave(20);
        CHECK(n.f[7]["roster"].size() == 20);
        for (auto& [k, x] : n.q) { std::string s; for (int i = 0; i < 16; i++) s += "\xE8\xB7\x91"; x["name"] = s; x["wear"] = {255, 80 + k % 12, 64, 255, 255}; }
        n.step(1500); std::printf("biggest packet with the longest names: %zu bytes\n", n.biggest); CHECK(n.biggest < 1100);
        { json r; for (auto& x : n.f[7]["roster"]) if (x["id"] == n.f[3]["me"]) r = x; CHECK(r["wear"] == json({243, 83, 64, 51, 51})); } CHECK(n.f[0]["host"] == true && n.f[1]["host"] == false);
        // nobody ready: nothing starts. One isn't ready: ten seconds, then the race goes without them
        n.step(15000); CHECK(!n.racing(0));
        for (int k = 0; k < 19; k++) n.q[k]["ready"] = true;
        n.step(5000); CHECK(!n.racing(3)); CHECK(n.f[3]["race"]["left"] >= 4 && n.f[3]["race"]["left"] <= 6);
        n.step(6000); CHECK(n.racing(3) && n.racing(19)); CHECK(n.f[0]["race"]["racers"].size() == 19);
        // everybody's clock agrees
        double lo = 1e9, hi = -1e9; n.step(3000); for (auto& [k, j] : n.f) { const double t = j["race"]["t"]; lo = std::min(lo, t); hi = std::max(hi, t); }
        CHECK(hi - lo < 0.06); std::printf("clocks of 20 players: %.0f ms apart\n", (hi - lo) * 1000);
        // positions travel; one message goes to everybody
        n.hostBytes = 0; const int no = n.f[0]["race"]["no"]; const int64_t from = n.now;
        auto hands = [&](int k, json& a) { if (!n.f[k].contains("race") || !n.racing(k) || k == 19) return; const double t = n.f[k]["race"]["t"]; a["no"] = no; a["me"] = {n.f[k]["me"], t, 9.0 * t + k * 0.1, 1.5, 9.0, 0, 0, 1, 1}; };
        n.step(10000, hands);
        const double kb = (double)n.hostBytes / (double)(n.now - from); std::printf("the host sends %.0f kB/s to 19 players, biggest packet %zu bytes\n", kb, n.biggest); CHECK(kb < 150 && n.biggest < 1100);
        n.p[4]->chat("hello \xE2\x80\xAE there"); n.step(800, hands); CHECK(n.f[9]["said"].size() == 1 && n.f[4]["said"].size() == 1); CHECK(n.f[9]["said"][0][1] == "hello  there" || n.f[9]["said"][0][1] == "hello there");
        for (int i = 0; i < 30; i++) n.p[5]->chat("spam"); n.step(800, hands); CHECK(n.f[9]["said"].size() <= 6);
        // cheating: arriving after ten seconds, moving somebody else, a hole as long as the track
        const int me = n.f[2]["me"], other = n.f[3]["me"]; const size_t before = n.f[9]["ev"].size(); const double t = n.f[2]["race"]["t"];
        json a = n.q[2]; a["no"] = no; a["ev"] = {{me, 15, 10.0, 0, t}, {other, 15, t, 0, t}, {me, 3, (double)me, 0, t}, {me, 3, 250, 0, t}, {me, 5, 9000, 0, t}, {me, 0, 5.0, 400.0, t}, {me, 0, "x", nullptr, 1e300}, {me, 77, 0, 0, 0}}; n.p[2]->hands(a); n.step(500, hands); CHECK(n.f[9]["ev"].size() == before);
        a["ev"] = {{me, 0, 50.0, 53.2, n.f[2]["race"]["t"].get<double>() + 0.5}}; n.p[2]->hands(a); n.step(500, hands); CHECK(n.f[9]["ev"].size() == before + 1);
        // a gun, a cloud and thunder get through to everybody
        for (const auto& e : std::vector<std::pair<int, double>>{{3, other}, {4, 60.0}, {5, 70.0}}) { n.step(900, hands); a["ev"] = {{me, e.first, e.second, 0, n.f[2]["race"]["t"].get<double>() + 0.7}}; n.p[2]->hands(a); n.step(500, hands); }
        CHECK(n.f[9]["ev"].size() == before + 4);
        // somebody comes in the middle: told what race it is, but not in it
        n.leave(18); n.join(30); n.step(1000, hands); CHECK(n.p[30]->in() && n.racing(30)); bool runs = false; for (auto& x : n.f[30]["race"]["racers"]) runs |= x == n.f[30]["me"]; CHECK(!runs);
        // they arrive one after the other (the first one's news is more than four seconds late); the last three never do
        std::set<int> done;
        auto end = [&](int k, json& a2) { hands(k, a2); const double c = n.f[k]["race"]["t"]; if (k < 16 && n.racing(k) && c > 45 + k * 0.5 && !done.count(k)) { done.insert(k); a2["ev"] = {{n.f[k]["me"], 15, k ? c : c - 5.5, 0, c}}; } };
        for (int i = 0; i < 120 && n.racing(0); i++) n.step(1000, end);
        n.step(500); CHECK(!n.racing(0) && !n.racing(30)); CHECK(n.f[1]["result"].size() == 19 && n.f[1]["result"][0][0] == n.f[0]["me"]); CHECK(n.f[1]["result"][16][1] == 0.0);
        CHECK(n.won[0].won && n.won[0].beaten == 18); CHECK(n.won[15].beaten == 3 && !n.won[15].won); CHECK(n.won[17].beaten == 0); CHECK(!n.won.count(30));
        for (auto& [k, g] : n.p) n.q[k]["ready"] = true; n.step(1000); CHECK(n.racing(30)); CHECK(n.f[30]["race"]["racers"].size() == 20); CHECK(n.f[30]["race"]["no"] == no + 1);
    }
    {   // alone: starts at once, with three bots; nonsense from the net doesn't hurt
        Net n; n.join(0); n.step(300); n.q[0]["ready"] = true; n.step(100); CHECK(n.racing(0) && n.f[0]["race"]["racers"].size() == 4);
        std::mt19937 r(9); for (int i = 0; i < 200000; i++) { Bytes b(r() % 60); for (auto& x : b) x = (uint8_t)r(); if (!b.empty()) b[0] = (uint8_t)(1 + r() % 18); n.host->message((int)(r() % 40), b.data(), b.size(), r() % 2, n.now); n.p[0]->message(b.data(), b.size(), r() % 2, n.now); }
        n.step(500); std::printf("200000 packets of nonsense: still running\n");
    }
    {   // the host says how many bots run; nobody else can
        Net n; n.join(0); n.join(1); n.step(500); CHECK(n.f[1]["race"]["bots"] == 2); CHECK(n.host->info() == "ready 2");
        n.q[1]["crew"] = 7; n.step(500); CHECK(n.f[1]["race"]["bots"] == 2);
        const Bytes sly{6, 7}; n.host->message(1, sly.data(), sly.size(), true, n.now); n.step(300); CHECK(n.f[1]["race"]["bots"] == 2);
        n.q[0]["crew"] = 7; n.step(500); CHECK(n.f[1]["race"]["bots"] == 7 && n.f[1]["roster"].size() == 9);
        n.q[0]["ready"] = n.q[1]["ready"] = true; n.step(1500); CHECK(n.racing(1) && n.f[1]["race"]["racers"].size() == 9); CHECK(n.host->info() == "racing 7");
        n.q[0]["crew"] = 0; n.step(500); CHECK(n.f[1]["race"]["racers"].size() == 9 && n.f[1]["race"]["bots"] == 0);
        int leaving = 0; for (auto& x : n.f[1]["roster"]) leaving += x["bot"] == true && x["ready"] == false; CHECK(leaving == 7);
    }
    {   // the search for relays waits during a race, everything else goes through
        int n = 0; auto on = std::make_shared<std::atomic<bool>>(false);
        auto f = Game::calm([&](const std::string&, const json&, int) -> json { n++; return {{"success", true}, {"value", json::array({1})}}; }, on);
        CHECK(f("discoLookup", {}, 1)["value"].size() == 1 && n == 1); *on = true; CHECK(f("discoLookup", {}, 1)["value"].empty() && n == 1); f("discoStartAdvertising", {}, 1); CHECK(n == 2); *on = false; f("discoLookup", {}, 1); CHECK(n == 3);
    }
    {   // a node that knows nobody is replaced; a relay from others is handed on once; neither goes on when it's time to stop
        using Call = gk::rt::Discovery::Call; const json none = {{"success", true}, {"value", json::array()}, {"error", ""}}, one = {{"success", true}, {"value", json::array({{{"peerId", "x"}}})}, {"error", ""}};
        std::atomic<int> made{0}, begun{0}; std::atomic<bool> stop{false}; std::mutex tm; std::vector<std::string> told;
        auto make = [&]() -> Call { const int k = ++made; return [&, k](const std::string& m, const json&, int) -> json { begun += m == "start"; return m == "discoLookup" && k >= 2 ? one : none; }; };
        auto dead = [&]() -> Call { ++made; return [&](const std::string&, const json&, int) -> json { return none; }; };
        auto tell = [&] { std::lock_guard<std::mutex> l(tm); return told; }; auto quiet = [&] { return (bool)stop; };
        auto begin = [](const Call& c) { c("createNode", {"{}"}, 1); c("start", json::array(), 1); c("discoRegisterInterest", {"/gamekit/relay/1"}, 1); };
        { Call c = line::searching(make, tell, quiet, 500); begin(c); CHECK(c("discoLookup", {"/gamekit/relay/1", ""}, 5000)["value"].size() == 1); CHECK(made == 2 && begun == 2); c("discoLookup", {"/gamekit/relay/1", ""}, 1000); CHECK(made == 2); }
        const std::string at = gk::rt::Discovery::encode({0x05050505u, 47700});
        { Call c = line::searching(dead, tell, quiet, 60000); begin(c); std::thread later([&] { std::this_thread::sleep_for(std::chrono::milliseconds(700)); std::lock_guard<std::mutex> l(tm); told = {at}; });
          const json v = c("discoLookup", {"/gamekit/relay/1", ""}, 5000)["value"]; later.join(); CHECK(v.size() == 1 && v[0]["services"][0]["id"] == "/gamekit/relay/1");
          CHECK(c("discoLookup", {"/gamekit/relay/1", ""}, 500)["value"].empty()); stop = true; const auto t = std::chrono::steady_clock::now(); c("discoLookup", {"/gamekit/relay/1", ""}, 20000); CHECK(std::chrono::steady_clock::now() - t < std::chrono::milliseconds(300)); stop = false; }
        // the whole way: Ada reaches a relay, Bob's search finds nothing, and Bob gets it over Messaging
        Standings::minute = 900; { Standings ada(std::make_unique<Bus>(), ""), bob(std::make_unique<Bus>(), ""); ada.reached(at);
          gk::rt::Discovery d(line::searching(dead, [&] { return bob.relays(); }, quiet, 60000), gk::rt::Discovery::Config{}); int ms = 0; while (d.relays().empty() && ms < 9000) { std::this_thread::sleep_for(std::chrono::milliseconds(50)); ms += 50; }
          std::printf("a relay passed on over Messaging arrived after %d ms\n", ms); CHECK(d.relays().size() == 1 && gk::rt::Discovery::encode(d.relays()[0]) == at); stop = true; }
        Standings::minute = 60000; { std::lock_guard<std::mutex> g(Bus::m()); Bus::ears().clear(); }
        auto ok = [](const std::string& s) { std::string a; int64_t w; return Standings::relay({s.begin(), s.end()}, a, w); }; const int64_t now = std::chrono::duration_cast<std::chrono::milliseconds>(std::chrono::system_clock::now().time_since_epoch()).count();
        auto say = [&](uint32_t ip, int port, int64_t when) { return json{{"relay", gk::rt::Discovery::encode({ip, (uint16_t)port})}, {"when", when}}.dump(); };
        CHECK(ok(say(0x05050505u, 47700, now))); for (uint32_t ip : {0x7F000001u, 0x0A000001u, 0xC0A80101u, 0xAC100001u, 0xA9FE0001u, 0x64400001u, 0xE0000001u}) CHECK(!ok(say(ip, 47700, now)));
        CHECK(!ok(say(0x05050505u, 53, now)) && !ok(say(0x05050505u, 47700, now - 4 * 24 * 3600 * 1000LL)) && !ok(say(0x05050505u, 47700, now + 3600 * 1000)) && !ok("{\"relay\":5}") && !ok("[]"));
        CHECK(Standings::check({at.begin(), at.end()}).empty());
    }
    {   // the board: totals grow, forgeries don't count
        CHECK(Standings::check({'{', '}'}).empty()); Standings a(std::make_unique<Bus>(), ""), b(std::make_unique<Bus>(), ""); a.name("Ada"); std::this_thread::sleep_for(std::chrono::milliseconds(300));
        a.raced(4, true); std::vector<unsigned char> seen; { std::lock_guard<std::mutex> l(Bus::m()); Bus::ears().push_back([&](const std::string&, std::vector<unsigned char> x) { seen = x; }); }
        std::this_thread::sleep_for(std::chrono::milliseconds(2600)); json l = b.list(10)["entries"]; CHECK(l.size() == 1 && l[0]["name"] == "Ada" && l[0]["score"] == 4 && l[0]["ticks"] == 1 && l[0]["mine"] == false); CHECK(a.list(10)["entries"][0]["mine"] == true);
        a.raced(3, false); CHECK(a.list(10)["entries"][0]["score"] == 7);
        CHECK(!Standings::check(seen).empty()); json f = json::parse(seen.begin(), seen.end(), nullptr, false); if (f.is_object()) { f["score"] = 19; const std::string s = f.dump(); CHECK(Standings::check({s.begin(), s.end()}).empty()); } { std::lock_guard<std::mutex> g(Bus::m()); Bus::ears().clear(); }
    }
    {   // base64 with and without its padding, as Delivery sends both
        for (const char* s : {"QUI=", "QUI", "QQ==", "QQ", "QUJD"}) { std::vector<unsigned char> v; CHECK(gk::fromBase64(s, v) && !v.empty() && v[0] == 'A'); }
        std::vector<unsigned char> v; CHECK(!gk::fromBase64("Q*I", v) && !gk::fromBase64("Q", v));
    }
    {   // a champion nobody has posted for long is passed on by who remembers them, still with their own signature; a lost post goes out again
        Standings::minute = 300; namespace fs = std::filesystem; const fs::path d = fs::temp_directory_path() / ("lr-board-" + std::to_string(std::random_device{}())); auto nap = [](int ms) { std::this_thread::sleep_for(std::chrono::milliseconds(ms)); };
        { Standings keeper(std::make_unique<Bus>(), d.string()); nap(200); { Standings champ(std::make_unique<Bus>(), ""); champ.name("Champ"); nap(200); champ.raced(9, true); nap(1500); } CHECK(keeper.list(5)["entries"].size() == 1); }
        { std::lock_guard<std::mutex> g(Bus::m()); Bus::ears().clear(); }
        { Standings fresh(std::make_unique<Bus>(), ""); nap(200); CHECK(fresh.list(5)["entries"].empty()); Standings again(std::make_unique<Bus>(), d.string()); nap(4500); const json l = fresh.list(5)["entries"]; CHECK(l.size() == 1 && l[0]["name"] == "Champ" && l[0]["score"] == 9); }
        { std::lock_guard<std::mutex> g(Bus::m()); Bus::ears().clear(); }
        struct Lossy : Bus { std::atomic<int>& n; explicit Lossy(std::atomic<int>& c) : n(c) {} bool send(const std::string&, const std::vector<unsigned char>&, std::string& why) override { why = "id" + std::to_string(++n); return true; } std::string outcome(const std::string& id) override { return id == "id1" ? "lost" : "sent"; } };
        std::atomic<int> n{0}; { Standings s(std::make_unique<Lossy>(n), ""); nap(200); s.raced(2, false); nap(7000); } CHECK(n == 2);
        // nobody ever says what became of the first one: it goes out again too
        struct Mute : Lossy { using Lossy::Lossy; std::string outcome(const std::string& id) override { return id == "id1" ? "" : "sent"; } };
        n = 0; { Standings s(std::make_unique<Mute>(n), ""); nap(200); s.raced(2, false); nap(7000); } CHECK(n == 2);
        { std::lock_guard<std::mutex> g(Bus::m()); Bus::ears().clear(); } Standings::minute = 60000; std::error_code ec; fs::remove_all(d, ec);
    }
    {   // a Store that takes its time: nobody waits for it when the game closes, and live scores still come
        struct Slow : Bus { bool history(const std::string&, int64_t, OnMessage) override { std::this_thread::sleep_for(std::chrono::seconds(3)); return true; } };
        auto nap = [](int ms) { std::this_thread::sleep_for(std::chrono::milliseconds(ms)); }; int64_t took = 0;
        { Standings s(std::make_unique<Slow>(), ""), o(std::make_unique<Bus>(), ""); o.name("Eve"); nap(300); o.raced(5, true); nap(2500); CHECK(s.list(5)["entries"].size() == 1); }
        { auto s = std::make_unique<Standings>(std::make_unique<Slow>(), ""); nap(300); const auto t = std::chrono::steady_clock::now(); s.reset(); took = std::chrono::duration_cast<std::chrono::milliseconds>(std::chrono::steady_clock::now() - t).count(); }
        CHECK(took < 500); nap(3200); std::lock_guard<std::mutex> g(Bus::m()); Bus::ears().clear();
    }
    {   // the sounds: heard, never too loud, no jump at the end
        for (int i = 0; i < kNoises; i++) { auto v = made(i); float m = 0; for (float x : v) { if (!std::isfinite(x)) m = 9; m = std::max(m, std::fabs(x)); } CHECK(m > 0.2f && m <= 0.6f); CHECK(std::fabs(v.back()) < 0.02f && std::fabs(v[0]) < 0.02f); CHECK(v.size() < 48000 * 2);
            double all = 0, sharp = 0, step = 0; for (size_t k = 1; k < v.size(); k++) { const double d = v[k] - v[k - 1]; all += v[k] * v[k]; sharp += d * d; step = std::max(step, std::fabs(d)); }
            const double hz = std::sqrt(sharp / all) * 48000 / 6.2832; std::printf("%d:%.0f Hz %.2f s  ", i, hz, (double)v.size() / 48000); CHECK(hz < 1600 && step < 0.12); }      // nothing shrill, no clicks
        std::printf("\n");
        Sound s(true); s.volume(1); for (int i = 0; i < 24; i++) s.play(i % kNoises, 1, 0, 1); std::vector<float> o(9600); s.mix(o.data(), 4800); float m = 0; for (float x : o) m = std::max(m, std::fabs(x)); CHECK(m > 0.2f && m <= 1.f);
    }
    std::printf(bad ? "%d checks FAILED\n" : "all good\n", bad); return bad ? 1 : 0;
}
