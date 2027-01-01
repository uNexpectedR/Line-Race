// The two helpers gk/delivery_node.cpp wants from gamekit's score.cpp, without the rest of it (replays, beacons, curl)
#include <sodium.h>
#include "score.h"

namespace gk {
std::string toBase64(const std::vector<unsigned char>& b) {
    std::string s(sodium_base64_ENCODED_LEN(b.size(), sodium_base64_VARIANT_ORIGINAL), 0);
    sodium_bin2base64(s.data(), s.size(), b.data(), b.size(), sodium_base64_VARIANT_ORIGINAL);
    s.pop_back();
    return s;
}
bool fromBase64(const std::string& s, std::vector<unsigned char>& out) {
    for (int v : {sodium_base64_VARIANT_ORIGINAL, sodium_base64_VARIANT_ORIGINAL_NO_PADDING}) {      // live messages come without the "=" at the end
        out.resize(s.size() / 4 * 3 + 3);
        size_t n = 0; const char* end = nullptr;
        if (!sodium_base642bin(out.data(), out.size(), s.data(), s.size(), nullptr, &n, &end, v) && end == s.data() + s.size()) { out.resize(n); return true; }
    }
    out.clear(); return false;
}
}  // namespace gk
