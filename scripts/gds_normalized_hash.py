#!/usr/bin/env python3
import hashlib
import struct
import sys

DATE_RECORDS = {0x01, 0x05}  # BGNLIB, BGNSTR

def normalized(path):
    raw = open(path, "rb").read()
    out = bytearray()
    i = 0
    counts = {}
    while i < len(raw):
        if i + 4 > len(raw):
            raise SystemExit(f"truncated header at {i}")
        n = struct.unpack(">H", raw[i:i + 2])[0]
        if n < 4 or i + n > len(raw):
            raise SystemExit(f"invalid record length {n} at {i}")
        rec = bytearray(raw[i:i + n])
        rtype = rec[2]
        counts[rtype] = counts.get(rtype, 0) + 1
        if rtype in DATE_RECORDS:
            rec[4:] = b"\x00" * (n - 4)
        out.extend(rec)
        i += n
    return {
        "raw_sha256": hashlib.sha256(raw).hexdigest(),
        "normalized_sha256": hashlib.sha256(out).hexdigest(),
        "bgnlib_count": counts.get(0x01, 0),
        "bgnstr_count": counts.get(0x05, 0),
    }

if __name__ == "__main__":
    if len(sys.argv) < 2:
        raise SystemExit("usage: gds_normalized_hash.py GDS [GDS ...]")
    normalized_hashes = []
    for path in sys.argv[1:]:
        result = normalized(path)
        normalized_hashes.append(result["normalized_sha256"])
        print(f"FILE={path}")
        print(f"RAW_SHA256={result['raw_sha256']}")
        print(f"NORMALIZED_SHA256={result['normalized_sha256']}")
        print(f"BGNLIB_COUNT={result['bgnlib_count']}")
        print(f"BGNSTR_COUNT={result['bgnstr_count']}")
    if len(normalized_hashes) > 1:
        print("NORMALIZED_MATCH=" + ("PASS" if len(set(normalized_hashes)) == 1 else "FAIL"))
