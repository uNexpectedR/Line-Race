#pragma once
// What the view talks to: rooms (gamekit's Room), the race in them, the sounds and the all-time board.
#include <atomic>
#include <functional>
#include <memory>
#include <string>
#include "race.h"
#include "sound.h"
#include "standings.h"

namespace line {
class Game {
public:
    Game(const std::string& dir, gk::rt::Discovery::Call libp2p, std::unique_ptr<gk::ScoreTransport> messaging, bool silent = false);
    std::string lobby();
    std::string command(const std::string& c) { return room_->command(c); }
    std::string frame(const std::string& q);
    // the search for relays, which is hard work for a slow machine, waits while a race is on
    static gk::rt::Discovery::Call calm(gk::rt::Discovery::Call search, std::shared_ptr<std::atomic<bool>> racing);
private:
    Standings board_; Sound sound_; std::unique_ptr<gk::rt::Room> room_; std::string name_; std::mutex m_;
    std::shared_ptr<std::atomic<bool>> racing_ = std::make_shared<std::atomic<bool>>(false);
};
}  // namespace line
