# SPDX-License-Identifier: MIT
"""Check all 21 twelve-field windows in the generated ML-DSA-65 decoder."""
from pathlib import Path
import re


def bits(x):
    return [j for j in range(256) if x >> j & 1]


def scatter(expression, swap):
    terms = re.findall(
        r'(mul(?:mod)?)\(and\(w, (0x\w+)\), (0x\w+)(?:, (0x\w+))?\), (0x\w+)',
        expression,
    )
    assert sorted(t[0] for t in terms) == ['mul', 'mul', 'mulmod', 'mulmod']
    actual = {}
    for op, mask, multiplier, modulus, keep in terms:
        assert bool(modulus) == (op == 'mulmod')
        width = 244 if modulus else 256
        assert not modulus or int(modulus, 16) == 2**width - 1
        copies = [[] for _ in range(width)]
        for src in bits(int(mask, 16)):
            for offset in bits(int(multiplier, 16)):
                if modulus or src + offset < width:
                    copies[(src + offset) % width].append(src)
        # Bound each incoming carry by enabling every possible copy.
        # MUL truncates high bits. MULMOD wraps them to position zero.
        carry = [0] * width
        while True:
            prev = carry[:]
            for i, sources in enumerate(copies):
                if modulus or i + 1 < width:
                    carry[(i + 1) % width] = (len(sources) + carry[i]) // 2
            if carry == prev:
                break
        if modulus:
            # At least one bit remains clear even under that upper bound.
            assert any(not c and not h for c, h in zip(copies, carry))
        for dst in bits(int(keep, 16)):
            assert not carry[dst] and dst not in actual
            src, = copies[dst]
            actual[dst] = src
    assert len(actual) == 240
    for bit in range(240):
        src = 8 * (29 - bit // 8) + bit % 8
        if swap >> src & 1:
            src += 16
        elif src >= 16 and swap >> (src - 16) & 1:
            src -= 16
        dest = 64 * ((bit // 20) % 4) + [20, 0, 44][bit // 80] + bit % 20
        assert actual[dest] == src


def check():
    lines = (Path(__file__).parent / 'generated/packed.yul').read_text().splitlines()
    starts = [i for i, line in enumerate(lines) if 'let w := xor(' in line]
    assert len(starts) == 21
    for row, i in enumerate(starts):
        offsets = [int(x) for x in re.findall(r'calldataload\((\d+)\)', lines[i])]
        assert offsets == [30 * row + k for k in (2, 0, 2)]
        swap, delta = [int(x, 16) for x in re.findall(r'0x[0-9a-f]+', lines[i])]
        assert delta == 65537 and not (swap & (swap << 16))
        scatter(lines[i + 1], swap)
    print('OK: 21 full windows, 240 bit positions each, single sources and no incoming carries')


if __name__ == '__main__':
    if not __debug__:
        raise RuntimeError('Run without -O so assertions are enabled')
    check()
