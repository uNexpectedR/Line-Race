#pragma once
// The game's sounds, worked out here: no files. Soft and short: mallet notes, round slides, thuds and air. No voices.
#include <memory>
#include <mutex>
#include <vector>
#include "speaker.h"

namespace line {
enum Noise { kJump, kLand, kFall, kHit, kBonk, kSquash, kBounce, kRub, kWave, kZapped, kPop, kBeep, kGo, kWin, kNote, kStamp, kClick, kSpringy, kBang, kPuff, kThunder, kNoises };
std::vector<float> made(int what);                     // one sound, 48000 samples a second, between -1 and 1

class Sound {
public:
    explicit Sound(bool silent = false);
    ~Sound();
    void play(int what, double loud, double side, double pitch);
    void volume(double v);                             // 0 to 1
    void rest();                                       // now and then: lets the speakers go when nothing has been heard for a while
    void mix(float* out, int samples);
private:
    using Wave = std::shared_ptr<const std::vector<float>>;
    struct Voice { Wave s; double at, step; float l, r; };
    void put(Wave s, double loud, double side, double pitch);
    std::vector<Wave> all_; std::vector<Voice> on_; double vol_ = 0.1; long quiet_ = 0; bool silent_;
    std::mutex m_; std::unique_ptr<Speaker> out_;
};
}  // namespace line
