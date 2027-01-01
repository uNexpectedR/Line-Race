#include "solo_host.h"
#include "solo.h"
#include <cstdlib>
#include <fstream>

using nlohmann::json;
namespace line::solo {

void findCertificates() {
    if (std::getenv("SSL_CERT_FILE") || std::getenv("NIX_SSL_CERT_FILE")) return;
    for (const char* f : {"/etc/ssl/certs/ca-certificates.crt", "/etc/pki/tls/certs/ca-bundle.crt", "/etc/ssl/ca-bundle.pem", "/etc/ssl/cert.pem"})
        if (std::ifstream(f).good()) { setenv("SSL_CERT_FILE", f, 0); return; }
}

std::unique_ptr<gk::Host> makeHost(std::function<std::string()> dataDir, std::function<std::unique_ptr<gk::ScoreTransport>()> transport) {
    gk::HostConfig c;
    c.spec = spec(); c.envPrefix = "LINERACE_RUN"; c.dataDir = std::move(dataDir); c.scoreTransport = std::move(transport);
    c.defaultParams = Params().toJson(); c.scoreParams = Params::scored().toJson();
    // {"hold": running?, "jumps": how many jumps so far, "stop": end it here}
    c.input = [](const json& q) {
        if (!q.is_object() || !q.contains("hold") || !q["hold"].is_boolean() || !q.contains("jumps") || !q["jumps"].is_number_integer()) return -1;
        if (q.contains("stop") && q["stop"] == true) return kGiveUp;
        return (q["hold"].get<bool>() ? kHold : 0) | (q["jumps"].get<int64_t>() & 1 ? kJumpBit : 0);
    };
    // {"made": what the view has already, "ev": the last event it knows} -> metres and seconds
    c.pictureView = [](const gk::Game& gg, const json& q, json& out) {
        const Game& g = static_cast<const Game&>(gg);
        auto m = [](int64_t um) { return (double)um / M; };
        auto num = [&](const char* k) { return q.is_object() && q.contains(k) && q[k].is_number_integer() ? q[k].get<int64_t>() : (int64_t)-1; };
        out["t"] = (double)g.t / kHz; out["metres"] = g.metres(); out["rub"] = m(g.rub); out["rubV"] = (double)rubSpeed(g.t) * kHz / M;
        out["me"] = {m(g.x), m(g.y), (double)g.v * kHz / M, (double)g.vy * kHz / M, g.st, g.on, g.hold()};
        out["made"] = g.made;
        if (num("made") != g.made) {
            json l = json::array();
            for (const auto& o : g.things) l.push_back({o.kind, m(o.a), m(o.b), (double)o.ph / (o.kind == Storm ? kStormBeat : kBeat)});
            out["things"] = l;
        }
        json ev = json::array(); const int64_t had = num("ev");
        for (const auto& e : g.events) if (e.no > had) ev.push_back({e.no, e.what, (double)e.tick / kHz, m(e.x), m(e.y)});
        out["ev"] = ev;
    };
    return std::make_unique<gk::Host>(std::move(c));
}

std::string call(gk::Host& h, const std::string& method, const std::string& argsJson) {
    const json a = json::parse(argsJson, nullptr, false); std::vector<std::string> v;
    if (a.is_array()) for (const auto& x : a) if (x.is_string()) v.push_back(x.get<std::string>());
    auto arg = [&](size_t i) { return i < v.size() ? v[i] : std::string(); };
    if (method == "newGame") return h.newGame(arg(0));
    if (method == "frame") return h.frame(arg(0), arg(1));
    if (method == "abandon") return h.abandon(arg(0));
    if (method == "record") return h.record(arg(0));
    if (method == "postScore") return h.postScore(arg(0));
    if (method == "leaderboard") return h.leaderboard(100);
    if (method == "setNickname") return h.setNickname(arg(0));
    return json{{"ok", false}, {"error", "no such method"}}.dump();
}
}
