#!/bin/bash
set -euo pipefail
root="$(cd "$(dirname "$0")/.." && pwd)"
archive="$root/Vendor/Source/libusb-1.0.30.tar.bz2"
expected=fea36f34f9156400209595e300840767ab1a385ede1dc7ee893015aea9c6dbaf
actual="$(shasum -a 256 "$archive" | awk '{print $1}')"
[[ "$actual" == "$expected" ]] || { echo 'libusb source checksum mismatch' >&2; exit 1; }
build="$(mktemp -d /private/tmp/entrega-universal.XXXXXX)"
trap 'rm -rf "$build"' EXIT
export MACOSX_DEPLOYMENT_TARGET=13.0
for arch in arm64 x86_64; do
    mkdir "$build/$arch"
    tar -xjf "$archive" -C "$build/$arch"
    cd "$build/$arch/libusb-1.0.30"
    build_triplet="$(./config.guess)"
    CC="clang -arch $arch" lt_cv_sys_max_cmd_len=65536 ./configure --build="$build_triplet" --host="$arch-apple-darwin" --disable-static --enable-shared --prefix="$build/$arch/install"
    make -j4
    make install
done
lipo -create "$build/arm64/install/lib/libusb-1.0.0.dylib" "$build/x86_64/install/lib/libusb-1.0.0.dylib" -output "$build/libusb-1.0.dylib"
install_name_tool -id @rpath/libusb-1.0.dylib "$build/libusb-1.0.dylib"
codesign --force --sign - "$build/libusb-1.0.dylib"
cp "$build/libusb-1.0.dylib" "$root/Vendor/libusb-1.0.dylib"
lipo -info "$root/Vendor/libusb-1.0.dylib"
