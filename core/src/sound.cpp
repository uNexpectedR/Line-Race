#include "sound.h"
#include <algorithm>
#include <cmath>
#include <cstdint>
#include <functional>

namespace line {
namespace {
constexpr double kRate = 48000, kTau = 6.283185307179586;
struct Rand { uint32_t s = 7; double operator()() { s = s * 1664525u + 1013904223u; return (double)s / 2147483648.0 - 1; } };
double fade(double t, double len, double in, double out) { return std::min({1.0, t / in, std::max(0.0, (len - t) / out)}); }

std::vector<float> tone(double len, const std::function<double(double t)>& f) {
    std::vector<float> v((size_t)(len * kRate));
    for (size_t i = 0; i < v.size(); i++) v[i] = (float)f(i / kRate);
    return v;
}
std::vector<float> level(std::vector<float> v, double to) {
    float m = 1e-6f; for (float x : v) m = std::max(m, std::fabs(x));
    for (float& x : v) x *= (float)to / m;
    return v;
}
std::vector<float> plus(std::vector<float> a, const std::vector<float>& b, double at = 0, double much = 1) {
    const size_t o = (size_t)(at * kRate); if (a.size() < b.size() + o) a.resize(b.size() + o);
    for (size_t i = 0; i < b.size(); i++) a[i + o] += b[i] * (float)much;
    return a;
}
// a wooden bar struck with a soft mallet: a tone, and two higher ones that fade much sooner
std::vector<float> mallet(double hz, double len, double hard = 0.18) {
    return tone(len, [=](double t) {
        const double k = t / len;
        return (std::sin(kTau * hz * t) * std::exp(-5 * k) + hard * std::sin(kTau * 3.93 * hz * t) * std::exp(-22 * k) + hard * 0.3 * std::sin(kTau * 9.2 * hz * t) * std::exp(-60 * k)) * fade(t, len, 0.003, len * 0.3);
    });
}
// a round tone that slides from one pitch to another
std::vector<float> slide(double from, double to, double len) {
    double ph = 0;
    return tone(len, [=](double t) mutable { const double k = t / len; ph += from * std::pow(to / from, k) / kRate; return std::sin(kTau * ph) * std::exp(-2.2 * k) * fade(t, len, 0.006, len * 0.4); });
}
// air: noise with everything sharp taken out; it swells and goes. soft: 0.01 (deep) to 0.2 (a brush)
std::vector<float> air(double len, double soft, double rise = 0.3) {
    Rand r; double a = 0, b = 0;
    return tone(len, [=](double t) mutable { a += (r() - a) * soft; b += (a - b) * soft; const double k = t / len; return b / soft * std::sin(kTau / 4 * std::min(1.0, k / rise)) * std::pow(1 - k, 1.6); });
}
std::vector<float> thud(double hz, double len) {
    double ph = 0;
    return plus(tone(len, [=](double t) mutable { ph += hz * (1 + 0.6 * std::exp(-t * 45)) / kRate; return std::sin(kTau * ph) * std::exp(-5 * t / len) * fade(t, len, 0.003, len * 0.3); }), air(len * 0.5, 0.05, 0.05), 0, 0.15);
}
}  // namespace

std::vector<float> made(int n) {                       // the notes are all from one scale (C D E G A), so they go together
    switch (n) {
    case kJump: return level(slide(330, 494, 0.10), 0.26);
    case kLand: return level(thud(88, 0.10), 0.28);
    case kFall: return level(slide(440, 165, 0.42), 0.38);
    case kHit: return level(plus(thud(110, 0.2), mallet(196, 0.24), 0, 0.5), 0.5);
    case kBonk: return level(plus(mallet(262, 0.24, 0.3), thud(131, 0.12), 0, 0.6), 0.48);
    case kSquash: return level(plus(slide(262, 98, 0.24), thud(82, 0.2), 0.02, 0.7), 0.45);
    case kBounce: return level(plus(slide(196, 392, 0.16), slide(294, 587, 0.2), 0.11), 0.4);
    case kRub: return level(plus(air(0.13, 0.16), air(0.15, 0.16), 0.13), 0.24);
    case kWave: return level(air(0.6, 0.04, 0.5), 0.34);
    case kZapped: return level(plus(tone(0.3, [](double t) { return std::sin(kTau * 220 * t + 1.2 * std::sin(kTau * 55 * t)) * (0.6 + 0.4 * std::sin(kTau * 26 * t)) * fade(t, 0.3, 0.006, 0.18); }), air(0.2, 0.14, 0.1), 0, 0.2), 0.34);
    case kPop: return level(slide(440, 784, 0.07), 0.34);
    case kBeep: return level(mallet(523.25, 0.26), 0.4);
    case kGo: return level(plus(mallet(784, 0.55), mallet(1046.5, 0.55), 0, 0.5), 0.44);
    case kWin: {
        std::vector<float> v; const double hz[] = {523.25, 659.26, 784, 1046.5};
        for (int i = 0; i < 4; i++) v = plus(v, mallet(hz[i], i == 3 ? 0.8 : 0.4), i * 0.11);
        return level(v, 0.46);
    }
    case kNote: return level(mallet(392, 0.4), 0.36);
    case kStamp: return level(thud(62, 0.3), 0.55);
    case kClick: return level(mallet(587, 0.07, 0.1), 0.26);
    case kBang: return level(plus(plus(slide(784, 262, 0.07), thud(104, 0.16), 0, 0.9), air(0.12, 0.12, 0.05), 0, 0.25), 0.5);      // a cork
    case kPuff: {                                      // a cushion somebody sits down on
        double ph = 0, lp = 0;
        return level(tone(0.32, [=](double t) mutable { ph += (92 - 70 * t + 6 * std::sin(kTau * 7 * t)) / kRate; ph -= std::floor(ph); lp += (std::exp(-6 * ph) - 0.17 - lp) * 0.06; return lp * fade(t, 0.32, 0.015, 0.16); }), 0.34);
    }
    case kThunder: return level(plus(air(1.5, 0.012, 0.12), air(1.1, 0.012, 0.3), 0.35, 0.6), 0.42);      // far away
    default: return level(slide(220, 440, 0.2), 0.36);
    }
}

Sound::Sound(bool silent) : silent_(silent) { for (int i = 0; i < kNoises; i++) all_.push_back(std::make_shared<const std::vector<float>>(made(i))); }
Sound::~Sound() { out_.reset(); }
void Sound::volume(double v) { std::lock_guard<std::mutex> l(m_); vol_ = std::clamp(v, 0.0, 1.0); vol_ *= vol_; }
void Sound::play(int what, double loud, double side, double pitch) { if (what >= 0 && what < kNoises) put(all_[(size_t)what], loud, side, pitch); }
void Sound::put(Wave wave, double loud, double side, double pitch) {
    if (!std::isfinite(loud) || !std::isfinite(side) || !std::isfinite(pitch)) return;
    {
        std::lock_guard<std::mutex> l(m_);
        if (vol_ <= 0 || on_.size() >= 24) return;
        const float g = (float)std::clamp(loud, 0.0, 1.0), s = (float)std::clamp(side, -1.0, 1.0);
        on_.push_back({std::move(wave), 0, std::clamp(pitch, 0.5, 2.0), g * std::min(1.f, 1 - s * 0.7f), g * std::min(1.f, 1 + s * 0.7f)}); quiet_ = 0;
    }
    if (!out_ && !silent_) out_ = openSpeaker([this](float* o, int n) { mix(o, n); });
}
void Sound::rest() { bool off; { std::lock_guard<std::mutex> l(m_); off = quiet_ > 20 * 48000; } if (off) out_.reset(); }
void Sound::mix(float* o, int n) {
    std::fill(o, o + n * 2, 0.f); std::lock_guard<std::mutex> l(m_);
    for (auto& v : on_) for (int i = 0; i < n; i++) {
        const size_t k = (size_t)v.at; if (k + 1 >= v.s->size()) break;
        const float f = (float)(v.at - (double)k), x = (*v.s)[k] * (1 - f) + (*v.s)[k + 1] * f; o[i * 2] += x * v.l; o[i * 2 + 1] += x * v.r; v.at += v.step;
    }
    on_.erase(std::remove_if(on_.begin(), on_.end(), [](const Voice& v) { return (size_t)v.at + 1 >= v.s->size(); }), on_.end());
    quiet_ = on_.empty() ? quiet_ + n : 0;
    for (int i = 0; i < n * 2; i++) o[i] = (float)std::tanh(o[i] * vol_ * 1.3);
}
}  // namespace line
