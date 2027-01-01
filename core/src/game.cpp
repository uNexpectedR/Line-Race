#include "game.h"
#include "search.h"
#include <sodium.h>

using nlohmann::json;
namespace line {
Game::Game(const std::string& dir, std::function<gk::rt::Discovery::Call()> node, std::unique_ptr<gk::ScoreTransport> messaging, bool silent)
    : board_(std::move(messaging), dir), sound_(silent) {
    gk::rt::RoomOptions o;
    o.game = "line_race"; o.envPrefix = "LINERACE"; o.dir = dir; if (node) o.libp2p = calm(searching(std::move(node), [this] { return board_.relays(); }, [racing = racing_, closing = closing_] { return *racing || *closing; }), racing_); o.max = kMost; o.word = "room";
    o.host = [](const json& c, bool, gk::rt::RoomOptions::HostSend send) { return hostRace(std::move(send), randombytes_random(), gk::rt::Room::num(c, "bots", -1, -1, kBots)); };
    o.play = [this](const std::string&, gk::rt::RoomOptions::PlayerSend send) { return playRace(std::move(send), [this](const Gain& g, bool arrived) { if (arrived) board_.raced(g.beaten, g.won); }); };
    room_ = std::make_unique<gk::rt::Room>(o);
}
gk::rt::Discovery::Call Game::calm(gk::rt::Discovery::Call search, std::shared_ptr<std::atomic<bool>> racing) {
    return [search = std::move(search), racing = std::move(racing)](const std::string& method, const json& args, int ms) -> json {
        if (*racing && method == "discoLookup") return {{"success", true}, {"value", json::array()}, {"error", ""}};
        return search(method, args, ms);
    };
}
std::string Game::lobby() {
    json j = json::parse(room_->lobby(), nullptr, false);
    if (!j.is_object()) j = json::object();
    j["board"] = board_.list(100);
    if (j.contains("relays")) for (const auto& r : j["relays"])                         // a public one that answers: others may be looking for it
        if (gk::rt::Addr a; r.value("up", false) && !r.value("lan", false) && !r.value("mine", false) && !r.value("allowlist", false) && gk::rt::Addr::parse(r.value("at", std::string()), a, 0)) { board_.reached(gk::rt::Discovery::encode(a)); break; }
    if (j.contains("match") && j["match"]["code"].is_string()) {                        // our own room's number, as the list of rooms writes it
        gk::rt::RoomInfo me; gk::rt::Addr at;
        if (gk::rt::Node::readCode(j["match"]["code"].get<std::string>(), me.id, at)) j["match"]["id"] = me.idText();
    }
    { std::lock_guard<std::mutex> l(m_); sound_.rest(); }
    if (j.value("state", std::string()) != "playing") *racing_ = false;
    return j.dump();
}
std::string Game::frame(const std::string& s) {
    const json q = json::parse(s, nullptr, false);
    if (q.is_object()) {
        *racing_ = q.contains("no");                                                    // the view says so in every frame of a race
        std::lock_guard<std::mutex> l(m_);
        if (q.contains("vol") && q["vol"].is_number()) sound_.volume(q["vol"].get<double>());
        if (q.contains("snd") && q["snd"].is_array()) for (auto& e : q["snd"]) if (e.is_array() && e.size() == 4 && e[0].is_number_integer() && e[1].is_number() && e[2].is_number() && e[3].is_number()) sound_.play(e[0].get<int>(), e[1].get<double>(), e[2].get<double>(), e[3].get<double>());
        if (q.contains("name") && q["name"].is_string() && q["name"] != name_) { name_ = q["name"].get<std::string>(); board_.name(name_); }
    }
    return room_->frame(s);
}
}  // namespace line
