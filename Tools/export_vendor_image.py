#!/usr/bin/env python3
"""Convert a user's original U1-D8 driver data fork to validated JSON; no USB access."""
import argparse
import hashlib
import json
from pathlib import Path
from extract_portgear_firmware import extract_records
p = argparse.ArgumentParser(description=__doc__)
p.add_argument("driver")
p.add_argument("output")
a = p.parse_args()
source = Path(a.driver)
if hashlib.sha256(source.read_bytes()).hexdigest() != "89bb2a35ae9defe88613cd1826efddf3634a4afff2af90af031e3a1efbc5e6b0":
    p.error("Wrong original U1-D8 driver hash")
records = extract_records(source)
with open(a.output, "x") as output:
    json.dump([{"address": address, "bytes": list(data)} for address, data in records], output)
print("Exported 300 original records / 4654 bytes; no USB access")
