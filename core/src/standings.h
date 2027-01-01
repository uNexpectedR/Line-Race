#pragma once
// The all-time board. Every runner signs their own total and posts it on Logos Messaging; everybody keeps the newest
// one of each. The signature proves who says it, not that it's true: the numbers are a runner's own word.
#include <atomic>
#include <condition_variable>
#include <deque>
#include <map>
#include <memory>
#include <mutex>
#include <set>
#include <string>
#include <thread>
#include "board.h"

namespace line {
class Standings {
public:
    // dir: where the key, the totals and the board are kept ("" = memory only)
    Standings(std::unique_ptr<gk::ScoreTransport> transport, std::string dir);
    ~Standings();
    void name(const std::string& n);
    void raced(int beaten, bool won);                 // adds to this runner's total and posts it
    nlohmann::json list(int n);                       // {"status", "entries": [{rank, name, score, ticks (wins), mine}]}
    static inline std::atomic<int64_t> minute{60000};  // tests shorten it
    static nlohmann::json check(const std::vector<unsigned char>& bytes);    // {} if it isn't a proper post
private:
    void run(); void keep(const nlohmann::json& e); void save(); nlohmann::json signedPost() const; std::string forgotten();
    std::shared_ptr<gk::ScoreTransport> net_;
    struct Past { std::mutex m; std::vector<std::vector<unsigned char>> got; bool done = false, ok = false; };
    std::string dir_, name_ = "Runner", status_ = "starting", mine_;
    unsigned char pk_[32], sk_[64];
    int64_t score_ = 0, wins_ = 0, races_ = 0;
    std::map<std::string, nlohmann::json> all_;        // with their signatures, so that anybody can pass them on
    std::set<std::string> heard_;                      // whose post came by since the start
    std::deque<std::vector<unsigned char>> inbox_;
    bool due_ = false, dirty_ = false;
    std::mutex m_; std::condition_variable cv_; std::atomic<bool> stop_{false}; std::thread t_;
};
}  // namespace line
