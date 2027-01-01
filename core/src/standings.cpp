#include "standings.h"
#include <sodium.h>
#include <sys/stat.h>
#include <algorithm>
#include <chrono>
#include <filesystem>
#include <fstream>
#include "wire.h"

using nlohmann::json;
namespace line {
namespace {
const char* const kTopic = "/line-race/1/standings/json";
int64_t nowMs() { return std::chrono::duration_cast<std::chrono::milliseconds>(std::chrono::system_clock::now().time_since_epoch()).count(); }
std::string hex(const unsigned char* p, size_t n) { std::string s(n * 2 + 1, 0); sodium_bin2hex(s.data(), s.size(), p, n); s.pop_back(); return s; }
bool unhex(const std::string& s, unsigned char* out, size_t n) { size_t k = 0; return s.size() == n * 2 && !sodium_hex2bin(out, n, s.data(), s.size(), nullptr, &k, nullptr) && k == n; }
std::string body(const std::string& pub, const std::string& name, int64_t score, int64_t wins, int64_t races, int64_t when) {
    return json{"line-race/standings/1", pub, name, score, wins, races, when}.dump();
}
}

Standings::Standings(std::unique_ptr<gk::ScoreTransport> t, std::string dir) : net_(std::move(t)), dir_(std::move(dir)) {
    (void)!sodium_init();
    namespace fs = std::filesystem;
    bool have = false;
    if (!dir_.empty()) {
        std::error_code ec; fs::create_directories(dir_, ec);
        { std::ifstream k(fs::path(dir_) / "runner.key", std::ios::binary); have = (bool)k.read((char*)sk_, sizeof sk_); }
        std::ifstream f(fs::path(dir_) / "standings.json");
        const json j = json::parse(f, nullptr, false);
        if (j.is_object()) {
            score_ = j.value("score", (int64_t)0); wins_ = j.value("wins", (int64_t)0); races_ = j.value("races", (int64_t)0); name_ = j.value("name", name_);
            if (j.contains("all") && j["all"].is_object()) for (auto& [k, v] : j["all"].items()) all_[k] = v;
        }
    }
    if (have) std::memcpy(pk_, sk_ + 32, 32);
    else {
        crypto_sign_keypair(pk_, sk_);
        if (!dir_.empty()) { const std::string p = (fs::path(dir_) / "runner.key").string(); std::ofstream k(p, std::ios::binary); k.write((const char*)sk_, sizeof sk_); k.close(); ::chmod(p.c_str(), 0600); }
    }
    mine_ = hex(pk_, 32); due_ = score_ > 0;
    t_ = std::thread([this] { run(); });
}
Standings::~Standings() { stop_ = true; cv_.notify_all(); if (t_.joinable()) t_.join(); }

void Standings::name(const std::string& n) { std::lock_guard<std::mutex> l(m_); const std::string c = gk::rt::cleanText(n, 48); if (!c.empty() && c != name_) { name_ = c; dirty_ = true; } }

void Standings::raced(int beaten, bool won) {
    std::lock_guard<std::mutex> l(m_);
    races_++; score_ += std::max(0, beaten); wins_ += won; dirty_ = true;
    if (beaten > 0) { due_ = true; keep(json::parse(signedPost().dump())); }
    cv_.notify_all();
}

json Standings::signedPost() const {
    const int64_t when = nowMs(); const std::string b = body(mine_, name_, score_, wins_, races_, when);
    unsigned char sig[64]; crypto_sign_detached(sig, nullptr, (const unsigned char*)b.data(), b.size(), sk_);
    return {{"pub", mine_}, {"name", name_}, {"score", score_}, {"wins", wins_}, {"races", races_}, {"when", when}, {"sig", hex(sig, 64)}};
}

json Standings::check(const std::vector<unsigned char>& bytes) {
    if (bytes.size() > 1000) return {};
    const json j = json::parse(bytes.begin(), bytes.end(), nullptr, false);
    if (!j.is_object()) return {};
    for (const char* k : {"pub", "name", "sig"}) if (!j.contains(k) || !j[k].is_string()) return {};
    for (const char* k : {"score", "wins", "races", "when"}) if (!j.contains(k) || !j[k].is_number_integer()) return {};
    const std::string pub = j["pub"], name = j["name"]; const int64_t s = j["score"], w = j["wins"], r = j["races"], t = j["when"];
    if (r < 1 || r > 10000000 || s < 1 || s > r * 19 || w < 0 || w > r || t > nowMs() + 10 * 60 * 1000) return {};
    if (name.empty() || gk::rt::cleanText(name, 48) != name) return {};
    unsigned char pk[32], sig[64]; const std::string b = body(pub, name, s, w, r, t);
    if (!unhex(pub, pk, 32) || !unhex(j["sig"], sig, 64) || crypto_sign_verify_detached(sig, (const unsigned char*)b.data(), b.size(), pk)) return {};
    return {{"pub", hex(pk, 32)}, {"name", name}, {"score", s}, {"wins", w}, {"races", r}, {"when", t}, {"sig", j["sig"]}};
}

void Standings::keep(const json& e) {
    const std::string pub = e["pub"]; auto i = all_.find(pub);
    if (i != all_.end() && i->second.value("when", (int64_t)0) >= e.value("when", (int64_t)0)) return;
    all_[pub] = e; dirty_ = true;
    while (all_.size() > 500) {
        auto low = all_.end();
        for (auto k = all_.begin(); k != all_.end(); ++k) if (k->first != mine_ && (low == all_.end() || k->second.value("score", (int64_t)0) < low->second.value("score", (int64_t)0))) low = k;
        all_.erase(low);
    }
}

// one of the twenty best whose post nobody has now: they may not have played for months, and newcomers should see them
std::string Standings::forgotten() {
    std::vector<const json*> v; for (auto& [k, e] : all_) v.push_back(&e);
    std::sort(v.begin(), v.end(), [](const json* a, const json* b) { return a->value("score", (int64_t)0) > b->value("score", (int64_t)0); });
    if (v.size() > 20) v.resize(20);
    v.erase(std::remove_if(v.begin(), v.end(), [this](const json* e) { return !e->contains("sig") || e->value("pub", "") == mine_ || heard_.count(e->value("pub", "")); }), v.end());
    if (v.empty()) return "";
    const json* e = v[randombytes_uniform((uint32_t)v.size())]; heard_.insert(e->value("pub", ""));
    return e->dump();
}

json Standings::list(int n) {
    std::lock_guard<std::mutex> l(m_);
    std::vector<const json*> v; for (auto& [k, e] : all_) v.push_back(&e);
    std::sort(v.begin(), v.end(), [](const json* a, const json* b) { const int64_t x = a->value("score", (int64_t)0), y = b->value("score", (int64_t)0); return x != y ? x > y : a->value("when", (int64_t)0) < b->value("when", (int64_t)0); });
    json o = json::array();
    for (size_t i = 0; i < v.size(); i++) {
        const bool me = v[i]->value("pub", "") == mine_;
        if ((int)i < n || me) o.push_back({{"rank", i + 1}, {"name", v[i]->value("name", "")}, {"score", v[i]->value("score", 0)}, {"ticks", v[i]->value("wins", 0)}, {"mine", me}});
    }
    return {{"status", status_}, {"entries", o}};
}

void Standings::save() {
    if (dir_.empty()) return;
    namespace fs = std::filesystem; json a = json::object(); for (auto& [k, v] : all_) a[k] = v;
    const fs::path p = fs::path(dir_) / "standings.json", t = p.string() + ".tmp"; std::error_code ec;
    { std::ofstream o(t); o << json{{"score", score_}, {"wins", wins_}, {"races", races_}, {"name", name_}, {"all", a}}.dump(); }
    fs::rename(t, p, ec);
}

void Standings::run() {
    auto on = [this](const std::string&, std::vector<unsigned char> b) { std::lock_guard<std::mutex> l(m_); if (inbox_.size() < 500) inbox_.push_back(std::move(b)); cv_.notify_all(); };
    bool up = false; int64_t upAt = 0, pastAt = 0, since = 0, sentAt = 0, askedAt = 0, shareAt = 0; int fails = 0, shares = 3; int64_t askedFrom = 0; std::shared_ptr<Past> past; std::string id;
    while (!stop_) {
        const int64_t now = nowMs(), min = minute;
        if (!up && now >= upAt) {
            std::string why; up = net_ && net_->up(kTopic, on, why); upAt = now + 1000;
            std::lock_guard<std::mutex> l(m_); status_ = up ? "online" : net_ ? why : "not available";
        }
        if (up && !past && now >= pastAt) {      // a slow Store may take half a minute: on its own, so that nobody waits for it, not even whoever closes the game
            past = std::make_shared<Past>(); askedFrom = now;
            std::thread([past, net = net_, since] {
                const bool ok = net->history(kTopic, since, [past](const std::string&, std::vector<unsigned char> b) { std::lock_guard<std::mutex> l(past->m); if (past->got.size() < 500) past->got.push_back(std::move(b)); });
                std::lock_guard<std::mutex> l(past->m); past->ok = ok; past->done = true;
            }).detach();
        }
        if (past) {
            std::unique_lock<std::mutex> p(past->m);
            if (past->done) {
                { std::lock_guard<std::mutex> l(m_); for (auto& b : past->got) inbox_.push_back(std::move(b)); }
                const bool ok = past->ok; p.unlock(); past.reset();
                if (ok) { since = askedFrom - 10 * 60 * 1000; if (!shareAt) shareAt = now + min / 3; }
                pastAt = now + (ok ? net_->historyEveryMs() : 10000);
            }
        }
        if (up && !id.empty() && now - askedAt > min / 10) {      // accepted isn't delivered: ask what became of it
            askedAt = now; std::string o = net_->outcome(id); if (o.empty() && now - sentAt > min * 3 / 2) o = "no word";      // it may never say
            if (!o.empty()) { id.clear(); if (o == "sent") fails = 0; else { fails = std::min(fails + 1, 5); std::lock_guard<std::mutex> l(m_); due_ = true; } }
        }
        std::string post, other;
        {
            std::unique_lock<std::mutex> l(m_);
            while (!inbox_.empty()) {
                const auto b = std::move(inbox_.front()); inbox_.pop_front();
                l.unlock(); const json e = check(b); l.lock();
                if (e.is_object() && !e.empty() && e["pub"] != mine_) { heard_.insert(e["pub"].get<std::string>()); keep(e); }
            }
            // at most one post a minute, and one every half hour so that newcomers find it
            if (up && score_ > 0 && ((due_ && now - sentAt > (min << fails)) || now - sentAt > 30 * 60 * 1000)) { post = signedPost().dump(); due_ = false; sentAt = now; }
            if (up && shareAt && now > shareAt && shares > 0) { other = forgotten(); shares--; shareAt = now + min / 3; }
            if (dirty_) { save(); dirty_ = false; }
        }
        if (!other.empty()) { std::string why; net_->send(kTopic, std::vector<unsigned char>(other.begin(), other.end()), why); }
        if (!post.empty()) {
            std::string why;
            if (!net_->send(kTopic, std::vector<unsigned char>(post.begin(), post.end()), why)) { std::lock_guard<std::mutex> l(m_); due_ = true; sentAt = now - 45000; status_ = why; up = false; upAt = now + 5000; }
            else { id = why; askedAt = now; }
        }
        std::unique_lock<std::mutex> l(m_);
        if (inbox_.empty() && !stop_) cv_.wait_for(l, std::chrono::milliseconds(up ? 2000 : 1000));
    }
    std::lock_guard<std::mutex> l(m_); if (dirty_) save();
}
}  // namespace line
