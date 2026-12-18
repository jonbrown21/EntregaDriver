<p align="center"><img src="DriverKit/Manager/Entrega.png" width="160" alt="Entrega U1-D8"></p>
<h1 align="center">EntregaDriver</h1>
<p align="center">
<a href="https://github.com/jonbrown21/EntregaDriver/actions/workflows/build.yml"><img src="https://github.com/jonbrown21/EntregaDriver/actions/workflows/build.yml/badge.svg" alt="Build public source"></a>
<img src="https://img.shields.io/badge/status-0.1.0_beta-orange" alt="Beta">
<img src="https://img.shields.io/badge/platform-macOS-blue" alt="macOS">
<img src="https://img.shields.io/badge/architecture-arm64%20%2B%20x86__64-blue" alt="Universal binary">
<a href="LICENSE"><img src="https://img.shields.io/badge/license-MIT-green" alt="MIT"></a>
</p>

Have an **Entrega U1-D8** tucked away with your old Mac cables? EntregaDriver gives this USB-to-Mini-DIN-8 adapter a standard serial port on modern macOS.

Use it with software that talks to serial devices. [TakeTwo](https://github.com/jonbrown21/TakeTwo), a photo-transfer app for Apple QuickTake cameras, is one example—not a requirement. The driver operates independently of the photo app.

## Is this the driver for your adapter?

This project supports the **Entrega U1-D8**. It is not a universal driver for every USB-to-serial chipset or every Entrega model. If you have an FTDI, Prolific, Keyspan, or another adapter, use the macOS driver appropriate to that product instead; you do not need this package to try TakeTwo with another working serial adapter.

Your peripheral still needs the right cable, serial settings, and compatible application. Providing a serial port does not replace printer software, modem software, or a camera-transfer app.

## Download and setup

**[Download 0.1.0 beta 1 — development PKG](https://github.com/jonbrown21/EntregaDriver/releases/download/v0.1.0-beta.1/EntregaDriver-0.1.0-beta.1-development.pkg)** · [Release notes](https://github.com/jonbrown21/EntregaDriver/releases/tag/v0.1.0-beta.1)

The installer is Developer ID Installer signed but **not notarized**. Its manager and driver have development profiles limited to registered test Macs. Administrator approval does not add another Mac to those profiles. On other Macs, use your own development signing and profiles following [BUILDING.md](BUILDING.md). A generally installable distribution package will be a separate release once its profiles are available.

The installer includes the driver and Entrega Driver Manager:

1. Install the EntregaDriver package.
2. Open **Entrega Driver Manager** and follow its approval guide in System Settings.
3. Connect the U1-D8. The manager reports when its serial port is available.
4. Select that port in your serial application and use the settings required by your peripheral.

Once installed and approved, the driver prepares the adapter automatically whenever you connect it.

## Beta compatibility

The driver targets macOS 13 and later, with Apple Silicon and Intel builds. Physical verification so far is on **Apple Silicon running macOS 27.2.1**. Other systems and peripherals need further testing.

Native serial-port creation and two-way QuickTake 150 transfers have succeeded. The latest flow-control and status-reporting changes have offline test coverage but have not yet been verified electrically on attached hardware. See the details below before relying on the beta for a particular device.

## Compatibility and verification

| Item | Status |
| --- | --- |
| Entrega U1-D8, USB `1645:8083` / `1645:0083` | Supported device identity |
| macOS deployment target | macOS 13 or later; runtime verified on 27.2.1 only |
| Apple Silicon | Physically tested |
| Intel | Universal binaries build; hardware untested |
| Standard serial-port open and baud configuration | Verified at 300, 1200, 2400, 4800, 9600, 19200, 38400, 57600, 115200 |
| Camera data transfers | Verified at 9600–57600 on QuickTake 150 |
| Data bits, parity, stop bits, DTR/RTS, break | Implemented from original host-driver mapping; electrical coverage is incomplete |
| RTS/CTS and standard XON/XOFF flow control | Firmware-mapped implementation; offline-tested, not electrically verified |
| CTS/DSR/RI/DCD inputs and parity/framing/overrun/break reporting | Manufacturer interrupt format implemented and offline-tested |
| Automatic DTR/DSR flow, custom XON/XOFF characters, FIFO purge, programmable latency | Not exposed by this U1-D8 implementation; unsupported requests are explicitly rejected |
| Cold plug after installing the unified package | Final physical acceptance pending |
| Other Entrega models / generic printer or modem interoperability | Not tested |

## Build and contribute

See [Building EntregaDriver](BUILDING.md) for source builds, [installer documentation](Installer/README.md) for packaging, and [release configuration](RELEASE_CONFIGURATION.md) for maintainer signing setup. End users will not need Xcode or these build steps to use a released installer.

## Attribution and license

EntregaDriver is a free, independent hobbyist project that helps owners use existing Entrega U1-D8 adapters on modern Macs.

Original adapter startup code and host-driver references come from **Entrega / PortGear / Xircom**. Credit belongs to their original authors. The installer uses the original adapter startup code unchanged; this project does not manufacture or reproduce the adapter hardware. The [original PortGear installer](https://www.macintoshrepository.org/39754-portgear-installer) is preserved by Macintosh Repository.

New project code is [MIT licensed](LICENSE); that license does not relicense the original manufacturer component. The USB startup helper uses [libusb](https://libusb.info/), LGPL-2.1-or-later; its complete source and license accompany the installed dynamic library. Linux's `keyspan_pda` implementation informed early research but its alternate firmware is not used. See [provenance](PROVENANCE.md).

[TakeTwo](https://github.com/jonbrown21/TakeTwo) is a separate photo-transfer application and one client of this serial driver.

**Use at your own risk.** This is an independent hobbyist project, without warranty or affiliation with Apple, Entrega, or Xircom. Keep backups of important data.
