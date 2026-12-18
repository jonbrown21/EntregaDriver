EntregaDriver 0.1.0 beta 1 provides a standalone DriverKit serial port for Entrega U1-D8 adapters, an approval manager, and automatic adapter startup in one installer. TakeTwo is not required.

Build 6 adds RTS/CTS, fixed-character XON/XOFF, CTS/DSR/RI/DCD input status, and parity/framing/overrun/break reporting. These changes were checked against the original host driver and startup image and tested offline. They are not newly claimed as electrical hardware validation.

Earlier serial builds have been physically tested on Apple Silicon with macOS 27.2.1. Intel, older macOS releases, additional peripheral types, and complete flow-control/modem support are not verified. See the README for the precise support boundary.

Install the PKG, open **Entrega Driver Manager**, and follow the macOS driver approval guide. Connect your U1-D8 and select its serial port in your application. Adapter startup is automatic; no separate command is required.

This is an early beta. Use at your own risk. Keep backups of valuable data.
