#pragma once
// The High Score Run: one runner on an endless line, and an eraser that comes from behind, a little faster every
// second. The score is how many metres you got. These are gamekit rules (gk/game.h): whole numbers only, a fixed tick
// and one seed, so a recorded run gives the same metres on every machine and in the verifier (verifier/).
// It feels like a race (ui/qml/rules.mjs has the same obstacles and the same runner, with fractions).
// Lengths are micrometres, speeds micrometres a tick.
#include <cstdint>
#include <string>
#include <vector>
#include "game.h"

namespace line::solo {

constexpr int kRules = 1;
constexpr int kHz = 60;
constexpr int64_t M = 1000000;
constexpr int64_t V(int64_t mmps) { return mmps * 1000 / kHz; }                  // mm/s
constexpr int64_t A(int64_t mmps2) { return mmps2 * 1000 / (kHz * kHz); }        // mm/s2
constexpr int64_t kG = A(27000), kJump = V(10400), kHead = 1750000, kStart = 2 * M;

// an input: bit 0 = running, bit 1 changes with every jump; 4 = stop here
constexpr int kHold = 1, kJumpBit = 2, kGiveUp = 4;

struct Params {
    int64_t goal = 1500, chunk = 50;      // metres: a game with a goal proves its way in chunks
    bool endless = false;                 // no goal and no proofs: this is what the scores are for
    int64_t minTicks = 60 * kHz, maxTicks = 600 * kHz;
    static Params scored() { Params p; p.endless = true; p.goal = 0; p.minTicks = 0; return p; }
    int64_t chunks() const { return endless ? 0 : goal / chunk; }
    nlohmann::json toJson() const;
    static bool fromJson(const nlohmann::json& j, Params& out);
};

enum Kind { Gap, Stamp, Wall, Storm };
struct Thing { int kind; int64_t a, b; int64_t ph; bool slow; };      // a gap from a to b; else the middle and half the width
enum State { Run = 0, Fall = 1, Trip = 2, Flat = 3, Up = 4, Zap = 6 };      // as the view numbers them
struct Event { int64_t no, tick; const char* what; int64_t x, y; };

class Game : public gk::Game {
public:
    Game(const std::string& seedHex, const Params& p);
    std::string step(int input, const std::vector<int64_t>& digests) override;
    int64_t tick() const override { return t; }
    bool over() const override { return over_; }
    bool won() const override { return won_; }
    std::string why() const override { return why_; }
    int64_t chunks() const override { return done; }
    const std::vector<gk::Queued>& queue() const override { return q; }
    uint32_t stateHash32() const override;
    nlohmann::json summary() const override { return {{"metres", metres()}, {"chunks", done}}; }

    int64_t metres() const { return far / M; }
    bool hold() const { return in & kHold; }
    const Thing* holeAt(int64_t at) const;
    const Thing* blocked(int64_t from, int64_t to) const;       // what stands in the way between the two

    Params p;
    int64_t t = 0, x = kStart, y = 0, v = 0, vy = 0, stT = 0, relT = -999, jumpT = -999, lineT = 0, threwT = -999, inv = 0, push = 0, holeB = 0;
    int64_t far = 0, rub = -25 * M, next = 0, made = 0;       // how far, where the line begins, where the next thing comes
    int st = Run, in = 0, last = -1;
    bool on = true;
    std::vector<Thing> things;
    std::vector<Event> events;            // for the view: the newest few
    int64_t done = 0, queued = 0;
private:
    void say(const char* what);
    void go(int s) { st = s; stT = 0; }
    void stand(int64_t at);
    void trip(const char* what);
    void fly();
    void run();
    void grow();
    gk::Rng rng;
    std::vector<gk::Queued> q;
    bool over_ = false, won_ = false;
    std::string why_;
    int64_t said = 0;
};

int64_t topSpeed(int64_t x);
int64_t rubSpeed(int64_t t);
int64_t stampH(const Thing& o, int64_t t);      // the underside of the stamp above the line
int64_t wallH(const Thing& o, int64_t t);       // the piece of line that shoots up
bool stormOn(const Thing& o, int64_t t);
constexpr int64_t kBeat = 156, kStormBeat = 114;      // ticks between two blows, two strikes

gk::Spec spec();      // id "line-race"; the scores are metres, more is better
}
