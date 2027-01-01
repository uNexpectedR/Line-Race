#pragma once
// A room of runners. Everybody's own machine moves their own runner; the host keeps the clock, decides when a race
// starts and ends, checks what it is told, and passes it on. Built on gamekit's Room (rt/room.h).
#include <map>
#include <memory>
#include <string>
#include <vector>
#include "room.h"

namespace line {
constexpr int kMost = 20;             // people in a room
constexpr int kBots = 7;              // bots in a race at most: the host moves them all in one message
constexpr int kBot = 200;             // ids above are the host's bots
constexpr float kLength = 520;        // metres (rules.mjs LEN)

struct State {                        // one runner at one moment, 11 bytes on the wire
    float t = 0, x = 0, y = 0, v = 0, vy = 0;
    uint8_t st = 0;
    bool on = true, hold = false;
};

struct Row {                          // a line of the result: 0 s is "didn't arrive"
    int id = 0;
    float time = 0;
};

// What a finished race with other people was worth to one runner
struct Gain {
    int beaten = 0;
    bool won = false;
};
Gain gain(const std::vector<Row>& result, int id);

// bots: how many run along; -1 fills up to four runners, until the host says a number
std::unique_ptr<gk::rt::HostGame> hostRace(gk::rt::RoomOptions::HostSend send, uint32_t seed, int bots = -1);

using Finished = std::function<void(const Gain&, bool arrived)>;
std::unique_ptr<gk::rt::PlayerGame> playRace(gk::rt::RoomOptions::PlayerSend send, Finished finished);
}  // namespace line
