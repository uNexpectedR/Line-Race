// The core without Basecamp, for trying and testing: answers POST /lobby, /command and /frame on this machine only.
//   bridge PORT DIR            with LINERACE_RELAYS=127.0.0.1:PORT, LINERACE_NO_DISCOVERY=1 for a closed test
//   bridge relay PORT          a relay
#include <chrono>
#include <cstdlib>
#include <arpa/inet.h>
#include <netinet/tcp.h>
#include <sys/socket.h>
#include <unistd.h>
#include <csignal>
#include <cstdio>
#include "line.h"
#include "solo_host.h"
#include "relay.h"

int main(int argc, char** argv) {
    signal(SIGPIPE, SIG_IGN);
    if (argc < 3) return 2;
    if (std::string(argv[1]) == "relay") {
        std::string why; auto w = gk::rt::udpWire((uint16_t)std::atoi(argv[2]), why); if (!w) { std::printf("%s\n", why.c_str()); return 1; }
        gk::rt::Relay r(*w, gk::rt::RelayConfig{}, nullptr);
        for (;;) { r.poll(std::chrono::duration_cast<std::chrono::milliseconds>(std::chrono::steady_clock::now().time_since_epoch()).count()); usleep(1000); }
    }
    line::Game g(argv[2], nullptr, nullptr, std::getenv("LINERACE_SILENT") != nullptr);
    auto solo = line::solo::makeHost([dir = std::string(argv[2])] { return dir; }, [] { return gk::loopback(std::make_shared<gk::LoopbackBus>()); });      // scores stay on this machine
    const int s = socket(AF_INET, SOCK_STREAM, 0); int one = 1; setsockopt(s, SOL_SOCKET, SO_REUSEADDR, &one, sizeof one);
    sockaddr_in a{}; a.sin_family = AF_INET; a.sin_port = htons((uint16_t)std::atoi(argv[1])); a.sin_addr.s_addr = htonl(INADDR_LOOPBACK);
    if (bind(s, (sockaddr*)&a, sizeof a) || listen(s, 16)) { std::perror("listen"); return 1; }
    for (;;) {
        const int c = accept(s, nullptr, nullptr); if (c < 0) continue;
        setsockopt(c, IPPROTO_TCP, TCP_NODELAY, &one, sizeof one); timeval tv{2, 0}; setsockopt(c, SOL_SOCKET, SO_RCVTIMEO, &tv, sizeof tv);
        std::string in; char b[4096]; ssize_t n; size_t head = std::string::npos, want = 0;
        while (in.size() < 200000) {
            if (head == std::string::npos && (head = in.find("\r\n\r\n")) != std::string::npos) { std::string h = in.substr(0, head); for (auto& x : h) x = (char)std::tolower(x); const size_t k = h.find("content-length:"); want = head + 4 + (k == std::string::npos ? 0 : (size_t)std::atoi(h.c_str() + k + 15)); }
            if (head != std::string::npos && in.size() >= want) break;
            if ((n = read(c, b, sizeof b)) <= 0) break; in.append(b, (size_t)n);
        }
        std::string out = "{}";
        if (head != std::string::npos) { const std::string body = in.substr(head + 4); if (!in.rfind("POST /lobby", 0)) out = g.lobby(); else if (!in.rfind("POST /command", 0)) out = g.command(body); else if (!in.rfind("POST /frame", 0)) out = g.frame(body);
            else if (!in.rfind("POST /run", 0)) { const auto q = nlohmann::json::parse(body, nullptr, false); if (q.is_array() && q.size() == 2 && q[0].is_string() && q[1].is_string()) out = line::solo::call(*solo, q[0], q[1]); } }
        out = "HTTP/1.1 200 OK\r\nContent-Type: application/json\r\nContent-Length: " + std::to_string(out.size()) + "\r\nConnection: close\r\n\r\n" + out;
        for (size_t o = 0; o < out.size();) { n = write(c, out.data() + o, out.size() - o); if (n <= 0) break; o += (size_t)n; }
        close(c);
    }
}
