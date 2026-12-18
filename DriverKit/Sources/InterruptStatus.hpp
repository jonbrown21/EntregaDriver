#pragma once
#include <stdint.h>
namespace Entrega {
struct InterruptStatus {
    bool overrun, framing, parity, gotBreak;
    bool cts, dsr, ri, dcd;
};
// Original firmware 0x10c7 writes [port, reserved, line status, modem status].
// U1-D8 is port 0. 0x114b normalizes input pins to UART MSR bits 4–7;
// 0x1183 adds change bits in the low nibble. Error flags use UART LSR bits.
inline bool interruptStatus(const uint8_t* packet, uint32_t size, InterruptStatus& result) {
    if (!packet || size != 4 || packet[0] != 0 || packet[1] != 0) return false;
    const uint8_t line = packet[2], modem = packet[3];
    result = {bool(line & 2), bool(line & 8), bool(line & 4), bool(line & 16),
              bool(modem & 16), bool(modem & 32), bool(modem & 64), bool(modem & 128)};
    return true;
}
}
