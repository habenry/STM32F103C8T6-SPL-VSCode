"""Offline preflight for one page-aligned F103C8 application with vectors first."""

import argparse
import struct
from pathlib import Path


def ihex(path, base, limit):
    data = {}
    origin = 0
    eof = False
    with path.open(encoding="ascii") as stream:
        for line_no, raw in enumerate(stream, 1):
            line = raw.strip()
            if not line:
                continue
            if eof or not line.startswith(":") or not 11 <= len(line) <= 521:
                raise ValueError(f"line {line_no}: bad record or data after EOF")
            rec = bytes.fromhex(line[1:])
            if len(rec) * 2 + 1 != len(line) or len(rec) != rec[0] + 5 or sum(rec) & 255:
                raise ValueError(f"line {line_no}: invalid length or checksum")
            size, addr, kind = struct.unpack_from(">BHB", rec)
            payload = rec[4:-1]
            if kind == 0:
                start = origin + addr
                if addr + size > 65536 or not base <= start < start + size <= limit:
                    raise ValueError(f"line {line_no}: invalid data range at 0x{start:08X}")
                for pos, byte in enumerate(payload, start):
                    if pos in data:
                        raise ValueError(f"line {line_no}: overlapping data at 0x{pos:08X}")
                    data[pos] = byte
            elif addr or size != {1: 0, 2: 2, 3: 4, 4: 2, 5: 4}.get(kind):
                raise ValueError(f"line {line_no}: invalid control record")
            elif kind == 1:
                eof = True
            elif kind in (2, 4):
                origin = int.from_bytes(payload, "big") << (4 if kind == 2 else 16)
            # Start-address records 03/05 are not the Cortex-M reset vector.
    if not eof:
        raise ValueError("missing Intel HEX EOF record")
    return data


def check(path, base, limit):
    if not 0x08000000 <= base < limit <= 0x08010000 or (base | limit) & 0x3FF:
        raise ValueError("expected a page-aligned app region inside 64 KiB Flash")
    if path.suffix.lower() == ".hex":
        data = ihex(path, base, limit)
    elif path.suffix.lower() == ".bin":
        with path.open("rb") as stream:
            raw = stream.read(limit - base + 1)
        if len(raw) > limit - base:
            raise ValueError("BIN exceeds selected application region")
        data = dict(enumerate(raw, base))
    else:
        raise ValueError("expected .hex or .bin; check ELF/AXF load addresses separately")

    if not all(base + i in data for i in range(8)):
        raise ValueError("missing initial vectors at selected base")
    sp, reset = struct.unpack("<II", bytes(data[base + i] for i in range(8)))
    if not 0x20000000 < sp <= 0x20005000 or sp % 4:
        raise ValueError(f"invalid initial MSP 0x{sp:08X}")
    pc = reset & ~1
    if not reset & 1 or pc < base + 8 or pc not in data or pc + 1 not in data:
        raise ValueError(f"invalid Thumb reset vector or missing target: 0x{reset:08X}")
    print(f"{path.name}: {len(data)} data bytes, span [0x{base:08X}, 0x{max(data)+1:08X})")
    print(f"MSP=0x{sp:08X} Reset=0x{reset:08X} limit=0x{limit:08X} (exclusive)")
    if sp % 8:
        print("Warning: initial MSP is not 8-byte aligned; check the ABI")
    print("Range and first two vectors OK (offline only)")


def address(value):
    return int(value, 0)


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("image", type=Path)
    parser.add_argument("--base", required=True, type=address, help="confirmed vector/load address")
    parser.add_argument("--limit", type=address, default=0x08010000, help="first excluded address")
    args = parser.parse_args()
    try:
        check(args.image, args.base, args.limit)
    except (OSError, ValueError) as exc:
        parser.exit(1, f"FAIL: {exc}\n")
