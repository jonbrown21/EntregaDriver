# Standalone driver installer

`build_installer.py` creates one PKG containing the DriverKit approval app and embedded serial extension, the universal automatic startup service, its LaunchDaemon, and required licenses. It does not install or start anything while building. It never packages TakeTwo.

Build `Tools/build_libusb_universal.sh`, then build the manager with the desired signing configuration. Supply the original validated startup JSON separately:

```sh
python3 Installer/build_installer.py \
  --manager /path/to/EntregaManager.app \
  --startup-image /private/path/OriginalU1D8.json \
  --application-identity 'Developer ID Application: Your Name (TEAMID)' \
  --installer-identity 'Developer ID Installer: Your Name (TEAMID)' \
  --output dist/EntregaDriver-0.1.0-beta.1.pkg
```

`--keychain PATH` selects a dedicated signing keychain. `--development` explicitly builds a testing package without requiring distribution profiles. Test systems must either satisfy development provisioning requirements or use Apple's documented validation-disabled development route. The separate GitHub Actions testing workflow uses this option and publishes the SIP-disabled setup procedure; it does not claim notarization or normal SIP-enabled installation. Production packaging rejects development signatures/profiles.

After installation, open `/Applications/Entrega Driver Manager.app` and approve the driver. The manager must remain installed, but does not need to remain running. The startup service runs at boot and handles newly attached uninitialized adapters. It does not claim initialized devices or communicate with their serial peripherals. Files are root-owned under `/Library/Application Support/EntregaDriver`; the LaunchDaemon is `/Library/LaunchDaemons/org.quicktakelab.entrega-startup.plist`.

A failed startup is logged to `/var/log/entrega-driver.log` and retried only after reconnect. Startup validates every original RAM write by readback; no EEPROM writes are performed. The original manufacturer startup data is supplied separately and credited in the [README](../README.md).

The package does not silently bypass macOS driver approval or administrator authorization. Installation to a different volume does not modify the running system's services.
