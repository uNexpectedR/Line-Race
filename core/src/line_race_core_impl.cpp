#include "line_race_core_impl.h"
#include <mutex>
#include "delivery_scores.h"
#include "line.h"
#include "libp2p_node.h"
#include "solo_host.h"

struct LineRaceCorePrivate {
    std::mutex m;
    std::unique_ptr<line::Game> g;
    std::unique_ptr<gk::Host> solo;

    line::Game& game(const std::string& dir) {
        std::lock_guard<std::mutex> l(m);
        if (!g) g = std::make_unique<line::Game>(dir, [] { return gk::rt::libp2pNode(false); }, gk::deliveryTransport("line_race_core"));
        return *g;
    }
};

LineRaceCoreImpl::LineRaceCoreImpl() : d(new LineRaceCorePrivate) { line::solo::findCertificates(); }
LineRaceCoreImpl::~LineRaceCoreImpl() { delete d; }
std::string LineRaceCoreImpl::lobby() { return d->game(instancePersistencePath()).lobby(); }
std::string LineRaceCoreImpl::command(const std::string& c) { return d->game(instancePersistencePath()).command(c); }
std::string LineRaceCoreImpl::frame(const std::string& i) { return d->game(instancePersistencePath()).frame(i); }
std::string LineRaceCoreImpl::run(const std::string& method, const std::string& argsJson) {
    gk::Host* h;
    {
        std::lock_guard<std::mutex> l(d->m);
        if (!d->solo) d->solo = line::solo::makeHost([this] { return instancePersistencePath(); }, [] { return gk::deliveryTransport("line_race_core"); });
        h = d->solo.get();
    }
    return line::solo::call(*h, method, argsJson);
}
