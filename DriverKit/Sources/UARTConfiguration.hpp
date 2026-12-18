#pragma once
#include <stdint.h>
namespace Entrega {
struct UARTConfiguration { uint16_t divisor; uint8_t stop, data, parity; };
// Apple serial parity constants: none=1, odd=2, even=3.
// Only documented format encodings are accepted; never guess a vendor request.
inline bool configuration(uint32_t clock, uint32_t baud, uint8_t bits,
                          uint8_t halfStops, uint8_t parity, UARTConfiguration& out) {
    if (!baud || bits < 5 || bits > 8 || (halfStops != 2 && halfStops != 3 && halfStops != 4) || parity < 1 || parity > 3) return false;
    if ((halfStops == 3 && bits != 5) || (halfStops == 4 && bits == 5)) return false;
    const uint64_t denominator = uint64_t(baud) * 16;
    if (clock % denominator) return false;
    const uint64_t divisor = clock / denominator;
    if (!divisor || divisor > 65535) return false;
    out = {uint16_t(divisor), uint8_t(halfStops == 2 ? 0 : 1), uint8_t(bits - 5), uint8_t(parity == 1 ? 0 : parity == 2 ? 2 : 1)};
    return true;
}
}
