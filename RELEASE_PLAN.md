# 0.1.0 beta release requirements

The public product is one standalone serial-driver PKG. TakeTwo is a separate consumer of its standard macOS serial port.

Completed locally: USBSerialDriverKit extension, activation UI, original adapter RAM startup with validation, a unified package builder, universal startup binaries, standard serial-port verification, and Developer ID Application/Installer signing identities.

Outstanding before a public binary release:

- Apple-approved Developer ID DriverKit distribution profile for `org.quicktakelab.entrega.serial`, with DriverKit, serial-family and USB transport entitlements; manager distribution profile for `org.jonbrown.entrega.manager` if required by signing. A development profile is insufficient.
- Notarization credentials (App Store Connect API key or a local notarytool keychain profile).
- Documented distribution terms or a legally usable alternative for the original manufacturer startup data. These bytes are not included in source control.
- Install the complete package with administrator authorization, approve the extension, physically unplug/replug the adapter, and verify the serial port with TakeTwo closed.
- Hardware flow control/modem-status implementation and peripheral coverage beyond the demonstrated serial modes. Do not call unsupported features verified.

The release workflow is manual, signs and notarizes supplied production artifacts, and creates a draft prerelease. Keep the draft unpublished until acceptance is complete. Private images, signing material, personal camera files, research captures, test scripts, and AI instruction files do not belong in the repositories.
