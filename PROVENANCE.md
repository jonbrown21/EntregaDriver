# Provenance and dependency inventory

The C++ DriverKit extension, Swift startup service, manager, and C bridge were written in this project. USB request numbers, UART clock selection, original startup order and framing were recovered from the original U1-D8 PortGear drivers and checked on the physical device. The original manufacturer image is not included in this source repository; installer packaging takes it as a separate input.

- Original PortGear installer reference: https://www.macintoshrepository.org/39754-portgear-installer
- Expected AnchorDriver(U1D8) data-fork SHA-256: `89bb2a35ae9defe88613cd1826efddf3634a4afff2af90af031e3a1efbc5e6b0`.
- Expected flattened firmware bytes SHA-256: `894aebd0189e88e61040c6ac7efd2086866278b7d0c6f9336deda7ef3d0aded2`.
- Expected address/length/payload record digest: `3075cef7c0df9f6a8bbbb13108d5d4a5546bc7de78dd11034f864e2387de3d70`. Each record hashes UInt16 big-endian address, UInt8 length, then payload, in original order.
- Linux `keyspan_pda.c` and Brian Warner's `xircom_pgs.S` supplied the initial open-source investigation: https://github.com/torvalds/linux/blob/master/drivers/usb/serial/keyspan_pda.c and https://chromium.googlesource.com/chromiumos/third_party/linux-firmware/+/HEAD/keyspan_pda/xircom_pgs.S . Their alternate firmware/framing is not used by this native driver. Their source is not included in this package.
- JQuickTake by Crazylegs provides the camera protocol behavioral reference: https://github.com/Crazylegstoo/JQuickTake . Camera commands belong to the separate QuickTakeCore project, not this driver package.
- libusb: https://github.com/libusb/libusb/releases/tag/v1.0.30 . Official source archive https://github.com/libusb/libusb/releases/download/v1.0.30/libusb-1.0.30.tar.bz2 . SHA-256 `fea36f34f9156400209595e300840767ab1a385ede1dc7ee893015aea9c6dbaf`.

`Vendor/Source/libusb-1.0.30.tar.bz2` supplies the complete upstream source and notices. `Tools/build_libusb.sh` reproduces our dynamic library from it, changing only its install name to `@rpath/libusb-1.0.dylib` and adding a local ad-hoc signature. `Sources/CEntregaUSB/include/libusb.h` is the upstream public header. Both are LGPL-2.1-or-later; see `Vendor/LIBUSB-LICENSE.txt` and the source archive. The application links dynamically, and the library can be rebuilt/replaced; re-sign the local application after replacement.

## Original installer notice review

The original installer’s decoded TEXT2000 resource begins: “The following software license applies to Apple Serial Drivers contained in this product.” Its license is scoped to those Apple components. That text alone does not establish terms for the separate U1-D8 adapter startup image. The original manufacturer image is not covered by this project’s MIT license; it remains an external packaging input. No original Apple serial-driver executable is bundled in this project.
