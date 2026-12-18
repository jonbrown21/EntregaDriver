# Entrega serial extension

This directory contains the native macOS DriverKit serial extension and its approval manager. For normal installation, start with the [project README](../README.md). For compilation and signing, see [Building EntregaDriver](../BUILDING.md).

## Components

- **EntregaSerialDriver** subclasses `IOUserUSBSerial` and uses Apple's bulk transfer queues to expose ordinary macOS serial ports.
- **Entrega Driver Manager** requests activation through the SystemExtensions API, guides the user through macOS approval, and reports the adapter's serial-port availability. It does not need to stay open afterward.
- The separate startup service supplied by the [installer](../Installer/README.md) prepares an uninitialized adapter automatically. The serial extension owns the initialized interface. This follows the original manufacturer driver's startup design.

The driver is independent of TakeTwo and contains no camera or printer protocol commands.

## Device matching and bundle layout

The serial extension matches Entrega USB vendor `0x1645`, initialized product `0x0083`, configuration 1, interface 0. The startup service handles the initial `0x8083` identity and releases the device before the serial extension takes over.

The manager bundle identifier is `org.jonbrown.entrega.manager`. The extension identifier and executable name are `org.quicktakelab.entrega.serial`. The manager embeds the extension under `Contents/Library/SystemExtensions/`. DriverKit uses a flat `.dext` bundle: its executable, `Info.plist`, and embedded provisioning profile sit at the bundle root.

## Serial behavior

The implementation supports:

- Exact-divisor baud configuration for the reported UART clock.
- Five through eight data bits; no, odd, or even parity; supported one, one-and-a-half, or two stop-bit combinations.
- Manual DTR and RTS control and break signaling.
- Independent RTS and CTS automatic flow control.
- Transmit and receive XON/XOFF using the adapter's fixed `0x11` and `0x13` characters.
- CTS, DSR, RI, and DCD status, plus parity, framing, overrun, and break reporting.

Automatic DTR/DSR flow, custom software-flow characters, FIFO purge, and programmable latency are not exposed by this implementation. Unsupported requests return an error rather than reporting a change that the hardware did not perform.

Mapping and validation helpers are in `Sources/UARTConfiguration.hpp`, `Sources/FlowControl.hpp`, and `Sources/InterruptStatus.hpp`. The accepted interrupt packet is four bytes: port, reserved byte, line status, and modem status. U1-D8 accepts port zero and reserved byte zero.

## Signing and distribution

Debug configuration uses development signing. Release configuration uses Developer ID signing and the `ENTREGA_DRIVER_PROFILE` and `ENTREGA_MANAGER_PROFILE` build settings. Set the development team and profiles for your own account when building a fork.

The profile must authorize the driver's actual DriverKit, serial-family, and USB transport entitlements. A development profile cannot be substituted for a public distribution profile. See [Apple's DriverKit provisioning instructions](https://developer.apple.com/documentation/driverkit/requesting-entitlements-for-driverkit-development) and the project's [release configuration](../RELEASE_CONFIGURATION.md).

The manager uses the normal macOS driver approval process. Users should not disable SIP or reduce system security to install a public release.

## Verification

Native serial-port creation, POSIX configuration, and two-way QuickTake 150 transfers were physically verified on Apple Silicon with macOS 27.2.1. Full-image transfer through the system serial port matched the earlier direct-USB capture byte for byte; camera transfers were exercised at 9600, 19200, 38400, and 57600 baud.

Build 6's flow-control and status-reporting additions have source-derived and offline validation, not new electrical validation. The latest offline sweep passed 131,790 flow/status/UART cases. GitHub's public-source build compiles the manager and extension for Apple Silicon and Intel. These results do not establish Intel runtime behavior, other peripherals, or final installed-package cold-plug behavior.
