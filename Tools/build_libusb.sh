#!/bin/bash
set -euo pipefail
root="$(cd "$(dirname "$0")/.." && pwd)"
archive="$root/Vendor/Source/libusb-1.0.30.tar.bz2"
expected=fea36f34f9156400209595e300840767ab1a385ede1dc7ee893015aea9c6dbaf
actual="$(shasum -a 256 "$archive" | awk '{print $1}')"
[[ "$actual" == "$expected" ]] || { echo 'libusb source checksum mismatch' >&2; exit 1; }
build="$(mktemp -d /private/tmp/entrega-libusb.XXXXXX)"
tar -xjf "$archive" -C "$build"
cd "$build/libusb-1.0.30"
export MACOSX_DEPLOYMENT_TARGET=13.0
lt_cv_sys_max_cmd_len=65536 ./configure --disable-static --enable-shared --prefix="$build/install"
make -j4
make install
cp "$build/install/lib/libusb-1.0.0.dylib" "$root/Vendor/libusb-1.0.dylib"
install_name_tool -id @rpath/libusb-1.0.dylib "$root/Vendor/libusb-1.0.dylib"
codesign --force --sign - "$root/Vendor/libusb-1.0.dylib"
cp libusb/libusb.h "$root/Sources/CEntregaUSB/include/libusb.h"
cp COPYING "$root/Vendor/LIBUSB-LICENSE.txt"
printf 'Built libusb from the included source in %s\n' "$build"
