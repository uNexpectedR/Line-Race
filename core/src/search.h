#pragma once
// A search for relays that doesn't get stuck. A node asks the few peers it happened to meet at its start; if none of
// them knows a relay, asking them again may not help. So a search that stays empty goes on with a fresh node, and with
// the relays other players passed on.
#include <chrono>
#include <functional>
#include <memory>
#include <mutex>
#include <set>
#include <string>
#include <thread>
#include <vector>
#include "score.h"
#include "discovery.h"

namespace line {
// make: a new node. told: relays from others, as Discovery::encode() writes them. quiet: true while nothing should be looked up, or everything is closing
inline gk::rt::Discovery::Call searching(std::function<gk::rt::Discovery::Call()> make, std::function<std::vector<std::string>()> told, std::function<bool()> quiet, int freshAfterMs = 12000) {
    using nlohmann::json; using Clock = std::chrono::steady_clock;
    struct State { std::mutex m; std::shared_ptr<gk::rt::Discovery::Call> node; json made, wants; Clock::time_point born; std::set<std::string> tried; bool found = false, renewing = false, advertising = false; };
    auto s = std::make_shared<State>(); s->node = std::make_shared<gk::rt::Discovery::Call>(make()); s->born = Clock::now();
    return [s, make = std::move(make), told = std::move(told), quiet = std::move(quiet), freshAfterMs](const std::string& method, const json& args, int ms) -> json {
        const auto node = [&] { std::lock_guard<std::mutex> l(s->m); return s->node; };
        if (method != "discoLookup") {
            json r = (*node())(method, args, ms); std::lock_guard<std::mutex> l(s->m);
            if (method == "createNode") { s->made = args; s->born = Clock::now(); }
            if (method == "discoRegisterInterest") s->wants = args;
            if (method == "discoStartAdvertising") s->advertising = true;       // others find us through this node: it stays
            return r;
        }
        const auto until = Clock::now() + std::chrono::milliseconds(ms * 4 / 5);
        for (;;) {
            json r = (*node())(method, args, ms); bool renew = false;
            {
                std::lock_guard<std::mutex> l(s->m);
                if (r.is_object() && r.contains("value") && r["value"].is_array() && !r["value"].empty()) s->found = true;
                if (s->found || s->advertising || quiet()) return r;
                json v = json::array();                 // each is handed on once, in the shape of a search's answer
                for (const auto& at : told()) if (s->tried.insert(at).second) v.push_back({{"peerId", ""}, {"services", json::array({{{"id", args[0]}, {"data", gk::toBase64({at.begin(), at.end()})}}})}});
                if (!v.empty()) return {{"success", true}, {"value", v}, {"error", ""}};
                if (!s->renewing && s->made.is_array() && Clock::now() - s->born > std::chrono::milliseconds(freshAfterMs)) renew = s->renewing = true;
            }
            if (renew) {
                auto next = std::make_shared<gk::rt::Discovery::Call>(make());
                const json c = (*next)("createNode", s->made, 20000); const bool ok = c.is_object() && c.value("success", false);
                if (ok) { (*next)("start", json::array(), 30000); if (s->wants.is_array()) (*next)("discoRegisterInterest", s->wants, 15000); }
                std::lock_guard<std::mutex> l(s->m); if (ok) s->node.swap(next); s->born = Clock::now(); s->renewing = false;
            }
            if (Clock::now() >= until || quiet()) return r;
            std::this_thread::sleep_for(std::chrono::milliseconds(300));
        }
    };
}
}
