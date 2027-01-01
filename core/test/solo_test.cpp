// The High Score Run: gamekit's test kit (replay, tampering, claims), then honest and faked scores, and the methods
// the view calls. usage: solo_test [games] [--show]
#include <sodium.h>
#include <chrono>
#include <cstdio>
#include <cstdlib>
#include <cstring>
#include <set>
#include <thread>
#include "check.h"
#include "score.h"
#include "solo.h"
#include "solo_bot.h"
#include "solo_host.h"
#include "testkit.h"
using namespace line::solo; using nlohmann::json;
static int fails = 0;
#define CHECK(c) do { if (!(c)) { fails++; std::printf("FAIL %s:%d %s\n", __FILE__, __LINE__, #c); } } while (0)

static gk::test::Options options(const json& params, int care) { gk::test::Options o; o.params = params; o.pow = gk::Pow{3, 64}; o.bot = [care](const gk::Game& g) { return soloBot(g, care); }; return o; }

static void scores(int n) {
    const gk::Spec sp = spec(); const json ep = Params::scored().toJson(); size_t big = 0; int cut = 0, harmless = 0, copied = 0, lucky = 0; int64_t longest = 0;
    for (int i = 0; i < n; i++) {
        gk::Beacon b; b.id = 777 + i; b.tsMs = 1000000; randombytes_buf(b.hash, 32);
        unsigned char pk[32], sk[64]; crypto_sign_keypair(pk, sk);
        auto o = options(ep, std::vector<int>{100, 90, 75, 50}[i % 4]);
        if (i == 5) o.bot = [](const gk::Game& g) { return g.tick() == 900 ? kGiveUp : soloBot(g); };
        const auto pl = gk::test::play(sp, gk::gameSeed(sp.id, b, pk), o);
        const json c = gk::checkGame(sp, pl.seed, ep, o.pow, pl.rec, true, true); const int64_t m = c["summary"].value("metres", (int64_t)0);
        std::printf("run %d: %lld m in %lld s, %s, record %zu bytes\n", i, (long long)m, (long long)(pl.ticks / kHz), c.value("why", "").c_str(), pl.rec.toBin().size());
        big = std::max(big, pl.rec.toBin().size()); CHECK(c.value("ok", false) && m > 0);
        auto lookup = [&](uint64_t id, gk::Beacon& out, std::string& why, bool& un) { un = false; if (id != b.id) { why = "?"; return false; } out = b; return true; };
        auto good = [&](const json& msg, const json& params) { return gk::verifyScore(sp, params, o.pow, msg, lookup).value("ok", false); };
        const json msg = gk::makeScore(sp, b, pk, sk, pl.rec, m, pl.ticks, 7, "Ada");
        CHECK(good(msg, ep)); CHECK(!good(msg, Params().toJson()));
        json f = msg; f["score"] = m + 1; CHECK(!good(f, ep));
        CHECK(!good(gk::makeScore(sp, b, pk, sk, pl.rec, m + 1, pl.ticks, 7, "Ada"), ep));            // signed, and still not true
        // every single press taken out in turn, and the same presses on twenty other people's lines: refused, unless the run
        // really gets just as far that way (a press while lying flat changes nothing). Worked out here without the checker.
        auto really = [&](const gk::Record& r, const std::string& seed) {
            Game g(seed, Params::scored()); size_t at = 0;
            while (!g.over() && g.tick() < r.end) { int in = -1; if (at < r.inputs.size() && r.inputs[at].first == g.tick()) in = r.inputs[at++].second; if (!g.step(in, {}).empty()) return false; }
            return g.over() && g.tick() == r.end && at == r.inputs.size() && g.metres() == m;
        };
        for (size_t k = 0; k < pl.rec.inputs.size(); k++) {
            gk::Record r = pl.rec; r.inputs.erase(r.inputs.begin() + (long)k); const bool same = really(r, pl.seed);
            CHECK(good(gk::makeScore(sp, b, pk, sk, r, m, pl.ticks, 7, "Ada"), ep) == same); cut++; harmless += same;
        }
        for (int k = 0; k < 20; k++) {
            unsigned char pk2[32], sk2[64]; crypto_sign_keypair(pk2, sk2); const bool same = really(pl.rec, gk::gameSeed(sp.id, b, pk2));
            CHECK(good(gk::makeScore(sp, b, pk2, sk2, pl.rec, m, pl.ticks, 7, "Eve"), ep) == same); copied++; lucky += same; if (same) longest = std::max(longest, pl.ticks);
        }
    }
    std::printf("largest record of a scored run: %zu bytes\n", big);
    std::printf("one press taken out, %d times: %d refused, %d made no difference to the run\n", cut, cut - harmless, harmless); CHECK(harmless * 4 < cut);
    std::printf("copied onto another line, %d times: %d refused, %d really got as far there (the longest %lld s)\n", copied, copied - lucky, lucky, (long long)(longest / kHz)); CHECK(lucky * 2 < copied);
}

// what can be run can be passed: a careful player gets far on every line, and doing nothing ends soon
static void fair(int n) {
    int64_t least = 1 << 30, most = 0, sum = 0; int early = 0;
    for (int i = 0; i < n; i++) {
        Game g(gk::test::randomSeed(), Params::scored()); while (!g.over()) { const std::string e = g.step(soloBot(g), {}); if (!e.empty()) { CHECK(false); break; } }
        least = std::min(least, g.metres()); most = std::max(most, g.metres()); sum += g.metres(); early += g.metres() < 500; CHECK(g.why() == "erased");
    }
    std::printf("careful player, %d lines: %lld to %lld m, %lld on average, %d under 500 m\n", n, (long long)least, (long long)most, (long long)(sum / n), early); CHECK(early * 20 <= n);
    Game idle(gk::test::randomSeed(), Params::scored()); while (!idle.over()) idle.step(0, {}); std::printf("doing nothing ends after %lld s\n", (long long)(idle.tick() / kHz)); CHECK(idle.tick() < 10 * kHz && idle.metres() == 0);
    Game blind(gk::test::randomSeed(), Params::scored()); while (!blind.over()) blind.step(kHold, {}); std::printf("only holding the key: %lld m\n", (long long)blind.metres()); CHECK(blind.metres() < least);
    CHECK(!Game(gk::test::randomSeed(), Params()).step(kGiveUp, {}).empty()); CHECK(!Game(gk::test::randomSeed(), Params()).step(9, {}).empty());
}

static void methods() {
    auto h = makeHost(); json g = json::parse(h->newGame(R"({"practice":true,"scored":true})")); const std::string id = g.value("gameId", "");
    CHECK(g.value("ok", false) && g["params"].value("endless", false)); json f; int64_t ev = 0, made = -1; double x = 0; std::set<std::string> heard;
    for (int i = 0; i < 120; i++) {
        f = json::parse(h->frame(id, json{{"hold", true}, {"jumps", i / 60}, {"made", made}, {"ev", ev}}.dump())); CHECK(f.value("ok", false));
        if (f.contains("things")) CHECK(made != f["made"] && f["things"].size() > 1);
        made = f["made"]; for (const auto& e : f["ev"]) { CHECK(e[0] == ev + 1); ev = e[0]; heard.insert(e[1].get<std::string>()); }
        CHECK(f["me"][0].get<double>() >= x); x = f["me"][0]; std::this_thread::sleep_for(std::chrono::milliseconds(16));
    }
    CHECK(x > 8 && heard.count("jump") && heard.count("land"));
    for (int i = 0; i < 60 && !(f.value("over", false) && f["check"]["state"] == "done"); i++) { f = json::parse(h->frame(id, R"({"hold":false,"jumps":1,"stop":true})")); std::this_thread::sleep_for(std::chrono::milliseconds(16)); }
    CHECK(f.value("over", false) && f["check"]["result"].value("ok", false) && f["why"] == "stopped");
    CHECK(json::parse(h->frame(id, "nonsense")).is_object()); CHECK(!json::parse(h->postScore(id)).value("ok", true));
}

int main(int argc, char** argv) {
    if (sodium_init() < 0) return 2;
    auto o = options(Params().toJson(), 100); o.params["goal"] = 400; o.params["minTicks"] = 600; o.games = argc > 1 ? std::atoi(argv[1]) : 6; o.scoreParams = Params::scored().toJson(); o.show = argc > 2;
    if (const char* v = std::getenv("WRITE_VECTORS")) o.vectorsOut = v;
    gk::test::report(spec(), options(Params().toJson(), 100), 3, "a goal of 1500 m"); fails += gk::test::run(spec(), o);
    scores(8); fair(400); methods();
    std::printf(fails ? "%d solo checks FAILED\n" : "solo: all good\n", fails); return fails ? 1 : 0;
}
