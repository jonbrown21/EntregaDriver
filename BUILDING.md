# Building EntregaDriver

These instructions compile the source. They do not make the existing downloadable development package work on another Mac. To run a locally built driver, the developer must sign both the manager and driver with their own team and appropriate development profiles that include the test Mac. That produces a different signed build. Entering an administrator password approves activation; it does not change which Macs a provisioning profile authorizes.

Use a current Xcode with DriverKit and Icon Composer support. The production startup service has no Python dependency; Python 3 is used for build-time packaging and optional extraction only.

```sh
bash Tools/build_libusb_universal.sh
swift build -c release
xcodebuild -project DriverKit/EntregaSerial.xcodeproj \
  -scheme EntregaManager -configuration Release CODE_SIGNING_ALLOWED=NO \
  'ARCHS=arm64 x86_64' ONLY_ACTIVE_ARCH=NO build
```

The command above compiles without signing and is not an installable distribution. Development signing requires your team and an appropriate DriverKit development profile. The checked-in configuration names the original development profile; override signing settings for your own team. Release configuration uses `ENTREGA_DRIVER_PROFILE` and `ENTREGA_MANAGER_PROFILE` rather than development profiles.

See [installer instructions](Installer/README.md) for the unified package and [release requirements](RELEASE_PLAN.md) for signing and notarization. Manufacturer startup bytes are deliberately not present in this repository. The original image is a separate packaging input validated by checksum; it is not licensed under this project's MIT license.

## GitHub builds and releases

The **Build public source** workflow compiles the public checkout for Apple Silicon and Intel without signing credentials, private startup data, or attached hardware. A successful build confirms compilation, not hardware behavior or notarization.

The separate, manually started **Signed and notarized driver beta** workflow signs on a GitHub-hosted Mac, submits the package to Apple's notary service using an **app-specific password**, staples the accepted ticket, verifies it with Gatekeeper, and publishes the verified result as a GitHub release. No App Store Connect API key is used. Notarization reports are retained as workflow artifacts, including Apple's rejection details when available. Signing material is removed from the temporary runner keychain when the job ends.

Maintainer setup is documented in [the release configuration](RELEASE_CONFIGURATION.md). An unsigned CI build or locally signed development installer is not a notarized public release.

