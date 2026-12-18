EntregaDriver 0.1.0 beta 1 — development build 6

Standalone Entrega U1-D8 serial driver, setup manager, and automatic adapter startup. TakeTwo is not required. Includes Intel and Apple Silicon binaries.

### Download and installation status

The PKG is signed with Developer ID Installer. The embedded driver and manager use development signing and device-limited provisioning profiles. This package is **not notarized**. It is the development package prepared for the registered test Macs, not a generally installable distribution build. Administrator approval alone does not expand those profiles to other Macs.

On a registered test Mac, install the PKG, open Entrega Driver Manager, and follow its System Settings approval guide. For other Macs, build from source with your own development signing and profiles using BUILDING.md. The public distribution profile request is pending with Apple.

### Included

- Standard macOS serial port for Entrega U1-D8.
- RTS/CTS, standard XON/XOFF, modem input status, and UART error reporting.
- Manager build 4 and driver build 6.
- Original Entrega / PortGear / Xircom adapter startup code, unchanged, with attribution in README.

Serial-port creation and QuickTake 150 transfers passed on earlier serial builds. Build 6 flow/status changes passed offline tests; complete electrical and cold-plug acceptance remains outstanding. No claim of testing every peripheral or Mac.

Free independent hobbyist beta. Use at your own risk. Keep backups of valuable data.
