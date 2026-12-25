#!/usr/bin/env python3
"""Convert a little-endian RV32 raw binary to 32-bit readmemh words."""
import argparse
from pathlib import Path

def main():
    p = argparse.ArgumentParser()
    p.add_argument("binary", type=Path)
    p.add_argument("hex", type=Path)
    p.add_argument("--size", type=int, default=4096)
    a = p.parse_args()
    data = a.binary.read_bytes()
    if not data or len(data) > a.size or len(data) % 4:
        p.error("image must be nonempty, word-aligned, and fit in Boot ROM")
    a.hex.parent.mkdir(parents=True, exist_ok=True)
    a.hex.write_text("".join(f"{int.from_bytes(data[i:i+4], 'little'):08x}\n"
                             for i in range(0, len(data), 4)))
    print(f"{len(data)//4} words -> {a.hex}")

if __name__ == "__main__":
    main()
