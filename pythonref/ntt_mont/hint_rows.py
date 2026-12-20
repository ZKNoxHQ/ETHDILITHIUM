# SPDX-License-Identifier: MIT
# Copyright (C) 2026 - ZKNOX
"""Stack-only operations shared by the three fused hint decoders."""


from pathlib import Path


def header(level):
    """Verity prefix leaving [order mask, counts, widths, invalid]."""
    root = Path(__file__).resolve().parents[2]
    return (root / f"verity/generated/hintHeader{level}.hex").read_text().strip()


def wide_rows(op, dest, address, *, two_chunks=False):
    # On a wide frame every row arrives as [ret, n, end]. Decode long
    # rows in 31-byte chunks with one byte shared by adjacent chunks.
    # Keep all temporaries on the stack, so only output masks grow memory.
    dest('long')
    op('6020 82 10')
    address('short')
    op('57')
    # Copy the order mask. In each nested row call the mask and one
    # must be exactly four slots apart, as in the direct short path.
    op('87 91 5f')  # ret mask end n acc
    if not two_chunks:
        op('91 90')  # ret mask acc end n
        dest('again')
        op('90 91')
    op('85')  # ret mask end n acc one
    address('chunk')
    op('60f8 85')
    address('row')
    op('56')
    dest('chunk')
    op('50 90 50 17')  # ret mask end n acc'
    op('91 601e 90 03 90 601e 90 03')  # ret mask acc' end-30 n-30
    if not two_chunks:
        op('601f 81 11')
        address('again')
        op('57')
    op('85')  # ret mask acc end n one
    address('head')
    op('82 6003 1b 84')
    address('row')
    op('56')
    dest('head')
    # Drop the dead calldata word, n, one and end. The caller drops the
    # spare mask as it would the dead calldata word of a direct short row.
    op('50 92 50 50 50 17 91 56')


def previous_header(level):
    """Reconstruct the archived V13 stack order for upgrade tests."""
    row_flags = "80" * {44: 4, 65: 6, 87: 8}[int(level)]
    push = f"{95 + len(row_flags) // 2:02x}" + row_flags
    new = "81601f1a818317" + push + "16"
    old = "808217" + push + "1682601f1a90"
    value = header(level)
    assert value.count(new) == 1
    return value.replace(new, old)
