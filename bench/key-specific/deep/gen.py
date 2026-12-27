#!/usr/bin/env python3
# SPDX-License-Identifier: MIT
# Copyright (C) 2026 - ZKNOX
"""Forward kernels of the G3 layouts (Bogota profile, EIP-8024).

Run from bench/key-specific:

    python3 deep/gen.py
    python3 tail/build.py DFQ65G3 DFX44G3 DFX87G3

Writes deep/generated/forward{44,65,87}.hex, the forward kernel of 65 and
the 44 and 87 engines with their temporaries on the stack, and
deep/generated/forward.json: the jump operands the linker relocates and the
facts of each translation.
"""
import json
import sys
from pathlib import Path

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE))
from forward import forwards  # noqa: E402


def main():
    out = HERE / 'generated'
    out.mkdir(exist_ok=True)
    table = {}
    for level, (code, rels, facts) in forwards().items():
        (out / f'forward{level}.hex').write_text(code.hex() + '\n')
        table[str(level)] = dict(rels=rels, **facts)
        print(f"forward{level}: {facts['size']} bytes (+{facts['grown']}), response path {facts['gas']} -> "
              f"{facts['gas'] - facts['saved']} gas, {facts['resident']} words on the stack, "
              f"{facts['dupn']} DUPN, {facts['swapn']} SWAPN, {facts['exchange']} EXCHANGE, deepest item {facts['deepest']}")
    (out / 'forward.json').write_text(json.dumps(table, indent=1, sort_keys=True) + '\n')


if __name__ == '__main__':
    main()
