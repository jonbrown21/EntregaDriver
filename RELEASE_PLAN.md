# 0.1.0 beta release requirements

The public product is one standalone serial-driver PKG. TakeTwo is a separate consumer of its standard macOS serial port.

Completed locally: USBSerialDriverKit extension, activation UI, original adapter RAM startup with validation, a unified package builder, universal startup binaries, standard serial-port verification, and Developer ID Application/Installer signing identities.

Outstanding before a public binary release:

- Apple-approved Developer ID DriverKit distribution profile for `org.quicktakelab.entrega.serial`, with DriverKit, serial-family and USB transport entitlements; manager distribution profile for `org.jonbrown.entrega.manager` if required by signing. A development profile is insufficient.
- GitHub notarization secrets (`APPLE_ID` and `APPLE_APP_SPECIFIC_PASSWORD`), signing PKCS#12 secrets, and production profiles as described in [release configuration](RELEASE_CONFIGURATION.md). No API key or local notarization setup is used.
- Documented distribution terms or a legally usable alternative for the original manufacturer startup data. These bytes are not included in source control.
- Install the complete package with administrator authorization, approve the extension, physically unplug/replug the adapter, and verify the serial port with TakeTwo closed.
- Physical coverage of the implemented RTS/CTS, standard XON/XOFF and modem-status paths beyond offline firmware mapping. Optional automatic DTR/DSR, custom software-flow characters, FIFO purge and programmable latency remain explicitly unsupported.

The release workflow is manual, signs and notarizes supplied production artifacts, and publishes the prerelease only after notarization, stapling, and Gatekeeper checks succeed. Resolve the requirements above before dispatching it. Private images, signing material, personal camera files, research captures, test scripts, and AI instruction files do not belong in the repositories.
