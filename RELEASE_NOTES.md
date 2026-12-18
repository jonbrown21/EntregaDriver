EntregaDriver 0.1.0 beta 1 provides a standalone DriverKit serial port for Entrega U1-D8 adapters, an approval manager, and automatic adapter startup in one installer. TakeTwo is not required.

Build 6 adds RTS/CTS, fixed-character XON/XOFF, CTS/DSR/RI/DCD input status, and parity/framing/overrun/break reporting. These changes were checked against the original host driver and startup image and tested offline. They are not newly claimed as electrical hardware validation.

Earlier serial builds have been physically tested on Apple Silicon with macOS 27.2.1. Intel, older macOS releases, additional peripheral types, and complete flow-control/modem support are not verified. See the README for the precise support boundary.

Draft: do not publish until the production DriverKit profile, notarization, startup-data distribution terms, and unified-install/cold-plug acceptance are complete.
