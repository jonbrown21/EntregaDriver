#pragma once
#include <stdint.h>
namespace Entrega {
struct LineErrors { bool overrun, framing, parity; };
// Original U1-D8 host interrupt completion at PPC 0x0b34–0x0b90:
// a four-byte notification carries line status in byte 0; bits 1/2/3
// are overrun/parity/framing. Bulk receive data has no status prefix.
inline bool lineErrors(const uint8_t* packet, uint32_t size, LineErrors& result) {
    if (!packet || size != 4) return false;
    result = {bool(packet[0] & 2), bool(packet[0] & 8), bool(packet[0] & 4)};
    return true;
}
}
