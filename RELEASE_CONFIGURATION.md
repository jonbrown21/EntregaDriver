# GitHub release configuration

Release builds and notarization run in GitHub Actions, using the `release` environment. This does not submit software to the Mac App Store. The separate `build.yml` workflow compiles without credentials and never publishes binaries.

## Repository or release-environment secrets

| Name | Contents |
| --- | --- |
| `APPLE_ID` | Apple account email associated with the app-specific password |
| `APPLE_APP_SPECIFIC_PASSWORD` | App-specific password generated for GitHub notarization |
| `SIGNING_P12_BASE64` | Base64-encoded signing certificate and its private key, exported as a password-protected PKCS#12 file |
| `SIGNING_P12_PASSWORD` | Password protecting that PKCS#12 file |

The signing bundle must include the Developer ID Application identity. Do not put secrets into source files, commit them, or paste them into workflow logs. This workflow does not use `NOTARY_API_KEY`, `NOTARY_KEY_ID`, or `NOTARY_ISSUER_ID`.

## Repository variables

| Name | Value for this project |
| --- | --- |
| `APPLE_TEAM_ID` | `N6M8RXD2XR` |
| `APPLICATION_IDENTITY` | `Developer ID Application: Jonathan Brown (N6M8RXD2XR)` |

The credentials script validates required settings before preparing the runner. Apple authentication is validated by `notarytool store-credentials` on that runner. Success or failure of a mock test is not evidence that real credentials have been accepted by Apple.

## Driver-specific settings

Set `INSTALLER_P12_BASE64` to a separate password-protected PKCS#12 containing Developer ID Installer and its private key, using the same `SIGNING_P12_PASSWORD`. Set `INSTALLER_IDENTITY` to `Developer ID Installer: Jonathan Brown (N6M8RXD2XR)`.

Additional secrets:

- `DRIVER_PROFILE_BASE64`: Base64-encoded Developer ID profile for `org.quicktakelab.entrega.serial`, permitting DriverKit, serial family, and USB `1645:0083`.
- `MANAGER_PROFILE_BASE64`: Base64-encoded Developer ID profile for `org.jonbrown.entrega.manager`, permitting system-extension installation.
- `STARTUP_IMAGE_BASE64`: Base64-encoded original validated startup JSON. This is private manufacturer data, not MIT-licensed project source. Supply it for public packaging only after its distribution terms are established.

The manual workflow's `startup_distribution_cleared` input records that the preceding distribution requirement has been satisfied. Production packaging validates both embedded profiles, including identity, team, expiration, distribution eligibility, and required capabilities. `--development` is only for registered local test machines and is never used by the release workflow.

The release artifact is `EntregaDriver-0.1.0-beta.1.pkg`.

Signing setup refuses to run outside a GitHub-hosted Actions runner. This prevents accidental access to a maintainer’s local keychains.
The driver and manager profiles are decoded and checked for their required capabilities before the runner creates its temporary signing keychain. An incomplete profile reports the missing capability immediately.
