#include <DriverKit/IOLib.h>
#include <DriverKit/IOBufferMemoryDescriptor.h>
#include <DriverKit/IOMemoryMap.h>
#include <USBDriverKit/IOUSBHostInterface.h>
#include "EntregaSerialDriver.h"
#include "UARTConfiguration.hpp"
#include "InterruptStatus.hpp"
#include "FlowControl.hpp"
#define super IOUserUSBSerial
struct EntregaSerialDriver_IVars { IOUSBHostInterface* interface; uint32_t clock; uint32_t modemStatus; };

static kern_return_t command(IOUSBHostInterface* interface, uint8_t request, uint16_t value) {
    if (!interface) return kIOReturnNotReady;
    uint16_t transferred = 0;
    return interface->DeviceRequest(0x40, request, value, 0, 0, nullptr, &transferred, 1000);
}
bool EntregaSerialDriver::init() {
    if (!super::init()) return false;
    ivars = IONewZero(EntregaSerialDriver_IVars, 1);
    return ivars != nullptr;
}
void EntregaSerialDriver::free() {
    if (ivars) { OSSafeReleaseNULL(ivars->interface); IODelete(ivars, EntregaSerialDriver_IVars, 1); }
    super::free();
}
kern_return_t IMPL(EntregaSerialDriver, Start) {
    IOLog("Entrega: Start entered\n");
    auto interface = OSDynamicCast(IOUSBHostInterface, provider);
    if (!interface) return kIOReturnBadArgument;
    ivars->interface = interface; interface->retain();
    auto result = Start(provider, SUPERDISPATCH);
    IOLog("Entrega: superclass Start returned 0x%x\n", result);
    if (result == kIOReturnSuccess) result = RegisterService();
    IOLog("Entrega: registration returned 0x%x\n", result);
    if (result != kIOReturnSuccess) OSSafeReleaseNULL(ivars->interface);
    return result;
}
kern_return_t IMPL(EntregaSerialDriver, Stop) {
    return Stop(provider, SUPERDISPATCH);
}
kern_return_t IMPL(EntregaSerialDriver, HwActivate) {
    __atomic_store_n(&ivars->modemStatus, 0, __ATOMIC_RELEASE);
    auto result = HwActivate(SUPERDISPATCH);
    if (result != kIOReturnSuccess) return result;
    IOBufferMemoryDescriptor* data = nullptr;
    IOMemoryMap* map = nullptr;
    result = IOBufferMemoryDescriptor::Create(kIOMemoryDirectionInOut, 6, 0, &data);
    if (result == kIOReturnSuccess) result = data->CreateMapping(0, 0, 0, 0, 0, &map);
    uint16_t count = 0;
    if (result == kIOReturnSuccess) result = ivars->interface->DeviceRequest(0xc0, 0x80, 0, 0, 6, data, &count, 1000);
    if (result == kIOReturnSuccess) {
        auto bytes = reinterpret_cast<const uint8_t*>(map->GetAddress());
        if (count != 6 || (bytes[3] != 0x10 && bytes[3] != 0x18)) result = kIOReturnUnsupported;
        else ivars->clock = 1843200;
    }
    OSSafeReleaseNULL(map); OSSafeReleaseNULL(data);
    if (result == kIOReturnSuccess) result = command(ivars->interface, 0x10, 0);
    if (result != kIOReturnSuccess) HwDeactivate(SUPERDISPATCH);
    return result;
}
kern_return_t IMPL(EntregaSerialDriver, HwDeactivate) {
    auto result = HwDeactivate(SUPERDISPATCH);
    __atomic_store_n(&ivars->modemStatus, 0, __ATOMIC_RELEASE);
    return result;
}
kern_return_t IMPL(EntregaSerialDriver, HwProgramUART) {
    Entrega::UARTConfiguration value;
    if (!Entrega::configuration(ivars->clock, baudRate, nDataBits, nHalfStopBits, parity, value)) return kIOReturnUnsupported;
    const uint16_t values[] = {value.divisor, value.stop, value.data, value.parity};
    for (uint8_t request = 0; request < 4; ++request) {
        auto result = command(ivars->interface, request, values[request]);
        if (result != kIOReturnSuccess) return result;
    }
    return kIOReturnSuccess;
}
kern_return_t IMPL(EntregaSerialDriver, HwProgramBaudRate) {
    Entrega::UARTConfiguration value;
    if (!Entrega::configuration(ivars->clock, baudRate, 8, 2, 1, value)) return kIOReturnUnsupported;
    return command(ivars->interface, 0, value.divisor);
}
kern_return_t IMPL(EntregaSerialDriver, HwProgramMCR) {
    auto result = command(ivars->interface, 0x0a, dtr);
    return result == kIOReturnSuccess ? command(ivars->interface, 0x0b, rts) : result;
}
kern_return_t IMPL(EntregaSerialDriver, HwSendBreak) { return command(ivars->interface, 0x0c, sendBreak); }
// These remaining hooks require additional manufacturer mapping.
kern_return_t IMPL(EntregaSerialDriver, HwGetModemStatus) {
    if (!cts || !dsr || !ri || !dcd) return kIOReturnBadArgument;
    const uint32_t status = __atomic_load_n(&ivars->modemStatus, __ATOMIC_ACQUIRE);
    if (!(status & 0x100)) return kIOReturnNotReady;
    *cts = status & 0x10; *dsr = status & 0x20;
    *ri = status & 0x40; *dcd = status & 0x80;
    return kIOReturnSuccess;
}
kern_return_t IMPL(EntregaSerialDriver, HwResetFIFO) { return kIOReturnUnsupported; }
kern_return_t IMPL(EntregaSerialDriver, HwProgramLatencyTimer) { return kIOReturnUnsupported; }
kern_return_t IMPL(EntregaSerialDriver, HwProgramFlowControl) {
    uint16_t control;
    if (!Entrega::flowControl(arg, xon, xoff, control)) return kIOReturnUnsupported;
    return command(ivars->interface, 0x10, control);
}

void EntregaSerialDriver::handleInterruptPacket(const uint8_t* packet, uint32_t size) {
    Entrega::InterruptStatus status;
    if (!Entrega::interruptStatus(packet, size, status)) return;
    __atomic_store_n(&ivars->modemStatus, uint32_t(packet[3]) | 0x100, __ATOMIC_RELEASE);
    SetModemStatus(status.cts, status.dsr, status.ri, status.dcd);
    if (status.overrun || status.framing || status.parity || status.gotBreak)
        RxError(status.overrun, status.gotBreak, status.framing, status.parity);
}
