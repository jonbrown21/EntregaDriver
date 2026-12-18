#!/usr/bin/env python3
"""Package the standalone serial driver. Never installs or accesses USB.

The manager must already be built and signed. Manufacturer startup data is an
explicit external input, never downloaded or included in this source repository.
"""
import argparse
import hashlib
import json
from pathlib import Path
import plistlib
import shutil
import subprocess
import tempfile
from distribution_profile import validate_profile


def run(*args):
    subprocess.run([str(a) for a in args], check=True)


def validate_architectures(binary):
    architectures = set(subprocess.check_output(["lipo", "-archs", str(binary)], text=True).split())
    if not {"arm64", "x86_64"}.issubset(architectures):
        raise ValueError(f"Universal installer requires arm64 and x86_64 in {binary.name}; found {sorted(architectures)}")


def validate_image(path):
    records = json.loads(path.read_text())
    assert len(records) == 300, "Wrong startup record count"
    payload = bytearray()
    addressed = bytearray()
    used = set()
    for r in records:
        address, data = r["address"], bytes(r["bytes"])
        assert 1 <= len(data) <= 16 and 0 <= address < address + len(data) <= 0x1b40
        positions = set(range(address, address + len(data)))
        assert not used.intersection(positions), "Overlapping records"
        used.update(positions)
        payload.extend(data)
        addressed.extend(address.to_bytes(2, "big") + bytes([len(data)]) + data)
    assert len(payload) == 4654
    assert hashlib.sha256(payload).hexdigest() == "894aebd0189e88e61040c6ac7efd2086866278b7d0c6f9336deda7ef3d0aded2"
    assert hashlib.sha256(addressed).hexdigest() == "3075cef7c0df9f6a8bbbb13108d5d4a5546bc7de78dd11034f864e2387de3d70"


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--manager", type=Path, required=True)
    parser.add_argument("--startup-image", type=Path, required=True)
    parser.add_argument("--output", type=Path, required=True)
    parser.add_argument("--application-identity", required=True)
    parser.add_argument("--installer-identity", required=True)
    parser.add_argument("--keychain", type=Path)
    parser.add_argument("--development", action="store_true", help="Build a testing package without distribution-profile validation; requires a development-compatible test system")
    args = parser.parse_args()
    root = Path(__file__).resolve().parents[1]
    keychain_args = ["--keychain", str(args.keychain)] if args.keychain else []
    manager = args.manager.resolve()
    validate_image(args.startup_image)
    run("codesign", "--verify", "--deep", "--strict", manager)
    dext = manager / "Contents/Library/SystemExtensions/org.quicktakelab.entrega.serial.dext"
    assert dext.is_dir(), "Manager must embed the Entrega serial driver"
    for bundle, contents in ((manager, manager / "Contents"), (dext, dext)):
        info = plistlib.loads((contents / "Info.plist").read_bytes())
        executable = contents / "MacOS" / info["CFBundleExecutable"] if bundle == manager else contents / info["CFBundleExecutable"]
        validate_architectures(executable)
    if not args.development:
        for bundle in (dext, manager):
            signature = subprocess.check_output(["codesign", "-dv", "--verbose=4", str(bundle)], stderr=subprocess.STDOUT).decode()
            assert "Authority=Developer ID Application:" in signature, "Distribution requires Developer ID signatures"
            assert "runtime" in signature, "Distribution requires hardened runtime"
            contents = bundle if bundle == dext else bundle / "Contents"
            info = plistlib.loads((contents / "Info.plist").read_bytes())
            signed = plistlib.loads(subprocess.check_output(
                ["codesign", "-d", "--entitlements", ":-", str(bundle)], stderr=subprocess.DEVNULL))
            team = signed.get("com.apple.developer.team-identifier")
            if not team:
                raise SystemExit("Signed bundle is missing its team identifier")
            profile = plistlib.loads(subprocess.check_output(
                ["security", "cms", "-D", "-i", str(contents / "embedded.provisionprofile")]))
            validate_profile(profile, info["CFBundleIdentifier"], team, driver=(bundle == dext))
    args.output.parent.mkdir(parents=True, exist_ok=True)
    with tempfile.TemporaryDirectory(prefix="entrega-package-") as temporary:
        stage = Path(temporary)
        payload = stage / "payload"
        support = payload / "Library/Application Support/EntregaDriver"
        support.mkdir(parents=True)
        apps = payload / "Applications"
        apps.mkdir()
        shutil.copytree(manager, apps / "Entrega Driver Manager.app", symlinks=True)
        for arch in ("arm64", "x86_64"):
            scratch = stage / arch
            run("swift", "build", "--package-path", root, "--scratch-path", scratch,
                "--disable-sandbox", "-c", "release", "--arch", arch, "--product", "entrega-driver")
            binaries = list(scratch.glob("**/release/entrega-driver"))
            assert binaries, "Startup service build is missing"
            shutil.copy2(binaries[0], stage / f"driver-{arch}")
        executable = support / "entrega-driver"
        run("lipo", "-create", stage / "driver-arm64", stage / "driver-x86_64", "-output", executable)
        run("install_name_tool", "-delete_rpath", root / "Vendor", "-add_rpath", "@executable_path", executable)
        shutil.copy2(root / "Vendor/libusb-1.0.dylib", support)
        shutil.copy2(args.startup_image, support / "OriginalU1D8.json")
        # libusb's complete corresponding source accompanies the dynamic library.
        licenses = support / "Licenses"
        licenses.mkdir()
        shutil.copy2(root / "LICENSE", licenses / "EntregaDriver-LICENSE.txt")
        shutil.copy2(root / "Vendor/LIBUSB-LICENSE.txt", licenses)
        shutil.copy2(root / "Vendor/Source/libusb-1.0.30.tar.bz2", licenses)
        for name in ("libusb-1.0.dylib", "entrega-driver"):
            binary = support / name
            validate_architectures(binary)
            binary.chmod(0o755)
            run("codesign", "--force", "--options", "runtime", "--timestamp", "--sign", args.application_identity, *keychain_args, binary)
            run("codesign", "--verify", "--strict", binary)
        launch = payload / "Library/LaunchDaemons"
        launch.mkdir(parents=True)
        label = "org.quicktakelab.entrega-startup"
        base = "/Library/Application Support/EntregaDriver"
        (launch / f"{label}.plist").write_bytes(plistlib.dumps({
            "Label": label,
            "ProgramArguments": [base + "/entrega-driver", "watch", base + "/OriginalU1D8.json"],
            "RunAtLoad": True, "KeepAlive": True, "ThrottleInterval": 30,
            "ProcessType": "Background", "StandardErrorPath": "/var/log/entrega-driver.log",
        }))
        scripts = stage / "scripts"
        scripts.mkdir()
        post = scripts / "postinstall"
        post.write_text('''#!/bin/sh
set -eu
[ "$3" = "/" ] || exit 0
/bin/launchctl bootout system/org.quicktakelab.entrega-startup 2>/dev/null || true
/bin/launchctl bootstrap system /Library/LaunchDaemons/org.quicktakelab.entrega-startup.plist
''')
        post.chmod(0o755)
        components = stage / "components.plist"
        run("pkgbuild", "--analyze", "--root", payload, components)
        items = plistlib.loads(components.read_bytes())
        for item in items:
            item["BundleIsRelocatable"] = False
        components.write_bytes(plistlib.dumps(items))
        run("pkgbuild", "--root", payload, "--component-plist", components,
            "--scripts", scripts, "--identifier", "org.quicktakelab.entrega.driver",
            "--version", "0.1.0", "--install-location", "/", "--ownership", "recommended",
            "--sign", args.installer_identity, *keychain_args, args.output.resolve())
        run("pkgutil", "--check-signature", args.output.resolve())
    print(f"Created {args.output}. Open Entrega Driver Manager after installation to approve the driver.")
    if args.development:
        print("TESTING PACKAGE: distribution profiles were not validated; not a notarized distribution.")


if __name__ == "__main__":
    main()
