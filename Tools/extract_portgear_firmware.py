#!/usr/bin/env python3
"""Extract EZ-USB RAM writes from a classic Mac PortGear AnchorDriver PEF.

Input is the data fork of AnchorDriver(U1D8) from pgmac_202.sit. This only
reads an installer file; it never touches the USB adapter.
"""
import argparse
from pathlib import Path
import struct


def unpack_pattern_data(source, expected_size):
    position = 0
    output = bytearray()

    def number():
        nonlocal position
        value = 0
        while True:
            byte = source[position]
            position += 1
            value = (value << 7) | (byte & 0x7F)
            if not byte & 0x80:
                return value

    while len(output) < expected_size:
        instruction = source[position]
        position += 1
        opcode, count = instruction >> 5, instruction & 31
        if count == 0:
            count = number()
        if opcode == 0:
            output.extend(bytes(count))
        elif opcode == 1:
            output.extend(source[position:position + count])
            position += count
        elif opcode == 2:
            repeats = number() + 1
            block = source[position:position + count]
            position += count
            output.extend(block * repeats)
        elif opcode in (3, 4):
            custom_size, repeats = number(), number()
            common = source[position:position + count] if opcode == 3 else bytes(count)
            if opcode == 3:
                position += count
            for _ in range(repeats):
                output.extend(common)
                output.extend(source[position:position + custom_size])
                position += custom_size
            output.extend(common)
        else:
            raise ValueError(f"unsupported PEF pattern opcode {opcode}")
    if len(output) != expected_size or position != len(source):
        raise ValueError("PEF data size mismatch")
    return bytes(output)


def extract_records(path):
    pef = Path(path).read_bytes()
    if pef[:12] != b"Joy!peffpwpc":
        raise ValueError("expected a PowerPC PEF data fork")
    # Section 1 is the AnchorDriver's pattern-initialized data.
    _, _, _, expanded_size, packed_size, offset, kind, _, _, _ = struct.unpack_from(
        ">6I4B", pef, 40 + 28
    )
    if kind != 2:
        raise ValueError("expected pattern-initialized PEF section 1")
    data = unpack_pattern_data(pef[offset:offset + packed_size], expanded_size)
    if data[0x25F4:0x2600].find(bytes.fromhex("16 45 80 83")) < 0:
        raise ValueError("this is not the U1D8 AnchorDriver (1645:8083)")
    records = []
    for start in range(0x508, 0x25D8, 28):
        length, address, reserved = struct.unpack_from(">III", data, start)
        if not 1 <= length <= 16 or reserved or address + length > 0x10000:
            raise ValueError(f"invalid firmware record at {start:#x}")
        records.append((address, data[start + 12:start + 12 + length]))
    if records[0] != (0, b"\x02\x05\xD8"):
        raise ValueError("missing 8051 reset vector")
    if len(records) != 300 or sum(len(block) for _, block in records) != 4654:
        raise ValueError("unexpected U1D8 firmware record count")
    return records


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("driver", help="path to the AnchorDriver(U1D8) data fork")
    parser.add_argument("--output", help="optional output path for address:hex records")
    args = parser.parse_args()
    records = extract_records(args.driver)
    lines = [f"{address:04x}:{block.hex()}" for address, block in records]
    if args.output:
        Path(args.output).write_text("\n".join(lines) + "\n")
    print(f"U1D8 firmware: {len(records)} records, {sum(map(lambda r: len(r[1]), records))} bytes")


if __name__ == "__main__":
    main()
