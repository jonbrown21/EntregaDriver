#pragma once
#include <stdint.h>
namespace Entrega {
// Apple serial auto flags: RTS=4, TX XON/XOFF=8, RX XON/XOFF=16, CTS=32.
// U1-D8 firmware: 0x119c tests control bit0 for CTS; 0x11f5 tests
// bit4 for RTS; 0x00aa tests bit7 for received XON/XOFF; 0x11ec tests
// bit8 for generated XON/XOFF. Characters are fixed at 0x11/0x13.
// DTR auto-handshake exists in the vendor's external-UART branch, but
// not in the U1-D8 internal-UART branch. Do not advertise it here.
inline bool flowControl(uint32_t flags, uint8_t xon, uint8_t xoff, uint16_t& control) {
    if (flags & ~uint32_t(0x3c)) return false;
    if ((flags & 0x18) && (xon != 0x11 || xoff != 0x13)) return false;
    control = ((flags & 0x20) ? 0x01 : 0) | ((flags & 0x04) ? 0x10 : 0)
            | ((flags & 0x08) ? 0x80 : 0) | ((flags & 0x10) ? 0x100 : 0);
    return true;
}
}
