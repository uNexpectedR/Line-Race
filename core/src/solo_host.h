#pragma once
// The High Score Run for the view: gamekit's own methods (gk/host.h), with our keys and our picture.
#include <functional>
#include <memory>
#include "host.h"

namespace line::solo {
// The packaged libcurl only looks for certificates where Nix keeps them: tells it where this system does.
// Once, before anything uses the network; what the user has set stays
void findCertificates();
std::unique_ptr<gk::Host> makeHost(std::function<std::string()> dataDir = nullptr, std::function<std::unique_ptr<gk::ScoreTransport>()> transport = nullptr);
// one of the methods the view may use, with its arguments as a JSON list of texts
std::string call(gk::Host& h, const std::string& method, const std::string& argsJson);
}
