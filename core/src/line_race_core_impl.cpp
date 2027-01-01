#include "line_race_core_impl.h"
#include <mutex>
#include "delivery_scores.h"
#include "game.h"
#include "libp2p_node.h"

struct LineRaceCorePrivate {
    std::mutex m;
    std::unique_ptr<line::Game> g;

    line::Game& game(const std::string& dir) {
        std::lock_guard<std::mutex> l(m);
        if (!g) g = std::make_unique<line::Game>(dir, [] { return gk::rt::libp2pNode(false); }, gk::deliveryTransport("line_race_core"));
        return *g;
    }
};

LineRaceCoreImpl::LineRaceCoreImpl() : d(new LineRaceCorePrivate) {}
LineRaceCoreImpl::~LineRaceCoreImpl() { delete d; }
std::string LineRaceCoreImpl::lobby() { return d->game(instancePersistencePath()).lobby(); }
std::string LineRaceCoreImpl::command(const std::string& c) { return d->game(instancePersistencePath()).command(c); }
std::string LineRaceCoreImpl::frame(const std::string& i) { return d->game(instancePersistencePath()).frame(i); }
