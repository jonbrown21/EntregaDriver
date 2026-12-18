#pragma once
#include <stdint.h>
namespace Entrega {
// Apple IOSerialFamily auto-flow flags: DTR=0x02, CTS=0x20.
// Original U1-D8 HAL_SetFlowControl (PPC 0x2fc0): classic fCTS
// sets control bits 0x11, fDTR (control selector 14) sets 0x08.
// RTS automatic receive throttling and software flow are not inferred from
// these flags: their distinct semantics need additional device mapping.
inline bool flowControl(uint32_t flags, uint16_t& control) {
    if (flags & ~uint32_t(0x22)) return false;
    control = ((flags & 0x20) ? 0x11 : 0) | ((flags & 0x02) ? 0x08 : 0);
    return true;
}
}
