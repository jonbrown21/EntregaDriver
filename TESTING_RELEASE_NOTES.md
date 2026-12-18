# EntregaDriver 0.1.0 beta 2 — Testing release

**Beta development — for testing on compatible Macs with System Integrity Protection (SIP) disabled. Use at your own risk.**

Download **EntregaDriver-0.1.0-beta.2-testing.pkg** below. This standalone Entrega U1-D8 driver provides a standard macOS serial port. TakeTwo is not required. Requires macOS 13 or later; includes Apple Silicon and Intel binaries.

We are working on obtaining Apple's distribution entitlements so a future release can run with SIP enabled. This testing route does not require enrolling your test Mac in our Apple Developer account.

## Testing installation

1. Start macOS Recovery. **Apple Silicon:** shut down, hold the power button until startup options appear, then choose **Options → Continue**. **Intel:** restart while holding **Command-R**.
2. Choose **Utilities → Terminal** and run:

   ```sh
   csrutil disable
   ```

   Authenticate if requested, then restart normally.
3. Download and install the PKG. If macOS blocks opening it, review the blocked-installer entry in **System Settings → Privacy & Security** and use **Open Anyway** for this downloaded package.
4. Open **Entrega Driver Manager** in **Applications**, start setup, and follow the macOS driver approval guide.
5. Connect the Entrega U1-D8 and check that the manager reports its serial port. Select that port in your serial application.

The installer does not disable SIP for you. `systemextensionsctl developer on` only relaxes the application-location check; it is unnecessary with the manager in Applications.

## Restore protections after testing

Return to Recovery → Utilities → Terminal and run:

```sh
csrutil enable
```

Restart. This testing driver may no longer load with SIP enabled. Disabling SIP reduces system protections; use a test system and restore protections afterward. See Apple's [development-testing instructions](https://developer.apple.com/documentation/driverkit/debugging-and-testing-system-extensions) and [SIP instructions](https://developer.apple.com/documentation/security/disabling-and-enabling-system-integrity-protection).

## Build and verification

Built, signed, and packaged in GitHub Actions. The manager, driver, and startup service contain Intel and Apple Silicon binaries. The workflow checks code signatures, package signing, and architectures and supplies SHA256SUMS.txt.

The binaries use Developer ID signing; this testing package has no approved distribution provisioning profiles and is **not notarized**. Signing is not a claim of distribution entitlement approval.

Native serial-port creation and QuickTake 150 transfers have succeeded on the development Mac. Installation through the SIP-disabled route on another Mac has not yet been physically verified. Flow-control/status changes have offline coverage; complete electrical and cold-plug acceptance remains outstanding.

Free independent hobbyist project, supplied without warranty. Original adapter startup code is credited to Entrega / PortGear / Xircom in the README. Keep backups of valuable data.
