<p align="center"><img src="DriverKit/Manager/Entrega.png" width="160" alt="Entrega U1-D8"></p>
<h1 align="center">EntregaDriver</h1>
<p align="center">
<img src="https://img.shields.io/badge/status-0.1.0_beta-orange" alt="Beta">
<img src="https://img.shields.io/badge/platform-macOS-blue" alt="macOS">
<img src="https://img.shields.io/badge/architecture-arm64%20%2B%20x86__64-blue" alt="Universal binary">
<a href="LICENSE"><img src="https://img.shields.io/badge/license-MIT-green" alt="MIT"></a>
</p>

A standalone macOS serial driver for the **Entrega U1-D8 USB to Mini-DIN-8 adapter**. It publishes ordinary `/dev/cu.*` and `/dev/tty.*` serial devices through Apple's USBSerialDriverKit. Applications use the normal serial APIs; TakeTwo is not required to use or keep the port running.

**Beta status:** native port creation, POSIX configuration, and two-way QuickTake 150 transfers have been verified on an Apple Silicon Mac running macOS 27.2.1. A unified local installer is built. Public notarized distribution is pending the DriverKit distribution profile, release validation, and resolution of the manufacturer startup-data distribution terms. No public ready-to-install binary is advertised yet.

## Installation experience

The complete package installs **Entrega Driver Manager**, the embedded serial extension, and the adapter's automatic startup service. Open the manager once and approve Entrega Serial under **System Settings → General → Login Items & Extensions → Driver Extensions**. After approval, connect the adapter and select its serial port in your application.

No camera application or manual initialization command is part of normal use. The adapter's manufacturer-designed startup loads volatile RAM after USB power loss; it does not flash EEPROM or permanently modify the adapter. This is handled internally by the installed driver service. Once initialized, the service leaves the adapter to the serial extension.

A printer, modem, camera, or other peripheral still needs compatible software, wiring, and serial settings. A serial adapter does not identify every attached device or translate its application protocol automatically.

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

## Build

Use a current Xcode with DriverKit and Icon Composer support. The production startup service has no Python dependency; Python 3 is used for build-time packaging and optional extraction only.

```sh
bash Tools/build_libusb_universal.sh
swift build -c release
xcodebuild -project DriverKit/EntregaSerial.xcodeproj \
  -scheme EntregaManager -configuration Debug build
```

Development signing requires your team and an appropriate DriverKit development profile. The checked-in configuration names the original development profile; override signing settings for your own team. Release configuration uses `ENTREGA_DRIVER_PROFILE` and `ENTREGA_MANAGER_PROFILE` rather than development profiles.

See [installer instructions](Installer/README.md) for the unified package and [release requirements](RELEASE_PLAN.md) for signing and notarization. Manufacturer startup bytes are deliberately not present in this repository. The original image is a separate packaging input validated by checksum; it is not licensed under this project's MIT license.

## Attribution and license

New code is [MIT licensed](LICENSE). The USB startup helper uses [libusb](https://libusb.info/), LGPL-2.1-or-later; its complete source and license accompany the installed dynamic library. USB behavior was researched from the original Entrega/PortGear host driver. Linux's `keyspan_pda` implementation informed early research but its alternate firmware is not this driver's working transport. See [provenance](PROVENANCE.md).

[TakeTwo](https://github.com/jonbrown21/TakeTwo) is a separate photo-transfer application and one client of this serial driver.

**Use at your own risk.** This is an independent hobbyist project, without warranty or affiliation with Apple, Entrega, or Xircom. Keep backups of important data.
