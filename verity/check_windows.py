# SPDX-License-Identifier: MIT
"""Check the generated ML-DSA-65 and ML-DSA-87 scatter and norm constants."""
from pathlib import Path
import re


def bits(x):
    return [j for j in range(256) if x >> j & 1]


def scatter(expression, swap, tail=False, short65=False):
    terms = re.findall(
        r'(mul(?:mod)?)\(and\(w, (0x\w+)\), (0x\w+)(?:, (0x\w+))?\), (0x\w+)',
        expression,
    )
    expected_ops = ['mulmod', 'mulmod'] if tail else ['mul', 'mul', 'mulmod', 'mulmod']
    if short65:
        assert tail
        expected_ops = ['mul', 'mulmod']
    assert sorted(t[0] for t in terms) == expected_ops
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
    if tail:
        assert len(actual) == 80
        for bit in range(80):
            j, k = divmod(bit, 8)
            if short65:
                # The last ten bytes occupy [634,644). CALLDATALOAD(634)
                # reads zeros beyond byte 643. The second copy is shifted
                # 21 bytes down and therefore starts at byte position 10.
                src = 8 * (31 - j if j in (0, 2, 6, 8) else 10 - j) + k
            else:
                src = 8 * (11 - j if j % 2 == 0 else 9 - j) + k
            assert actual[64 * (bit // 20) + bit % 20] == src
        return
    assert len(actual) == 240
    for bit in range(240):
        src = 8 * (29 - bit // 8) + bit % 8
        if swap >> src & 1:
            src += 16
        elif src >= 16 and swap >> (src - 16) & 1:
            src -= 16
        dest = 64 * ((bit // 20) % 4) + [20, 0, 44][bit // 80] + bit % 20
        assert actual[dest] == src


def check(name, lower):
    lines = (Path(__file__).parent / f'generated/{name}.yul').read_text().splitlines()
    starts = [i for i, line in enumerate(lines) if 'let w := xor(' in line]
    assert len(starts) == 21
    for row, i in enumerate(starts):
        offsets = [int(x) for x in re.findall(r'calldataload\((\d+)\)', lines[i])]
        assert offsets == [30 * row + k for k in (2, 0, 2)]
        swap, delta = [int(x, 16) for x in re.findall(r'0x[0-9a-f]+', lines[i])]
        assert delta == 65537 and not (swap & (swap << 16))
        scatter(lines[i + 1], swap)
    if name == 'packed':
        i = next(i for i, line in enumerate(lines) if 'let w := or(' in line)
        gather = re.fullmatch(
            r'let w := or\(calldataload\((\d+)\), shr\((\d+), calldataload\((\d+)\)\)\)',
            lines[i].strip(),
        )
        assert gather
        offset, shift, copy = map(int, gather.groups())
        assert offset == copy == 634 and shift == 168
        tail_bits = 8 * (644 - offset)
        assert tail_bits <= shift <= 256 - tail_bits
        scatter(lines[i + 1], 0, tail=True, short65=True)
    else:
        i = next(i for i, line in enumerate(lines) if 'let w := add(' in line)
        left = sum(255 << (8*j) for j in range(0, 9, 2))
        right = left << 24
        expected = f'let w := add(and(calldataload(612), {left:#x}), and(calldataload(614), {right:#x}))'
        assert lines[i].strip() == expected
        scatter(lines[i + 1], 0, tail=True)
    # All four lanes use the same bounds. The tail has one field per
    # lane and retains the full mask, including its unused positions.
    lanes = sum(1 << (64 * j) for j in range(4))
    flags = [line.strip() for line in lines if 'bad := or' in line]
    assert len(flags) == 22
    for i, line in enumerate(flags):
        places = lanes if i == 21 else lanes * (1 + 2**20 + 2**44)
        bias, high = re.findall(r'0x[0-9a-f]+', line)
        assert int(bias, 16) == 2**256 - lower * places
        assert int(high, 16) == (2**20 - lower) * places
        assert line == f'bad := or(bad, and(add(fieldsZ, {bias}), sub({high}, fieldsZ)))'
    mask = lanes * (2**19 + 2**39 + 2**63)
    assert lines[-5] == f'if and(bad, {mask:#x}) {{'
    print(f'OK {name}: 21 full windows and tail without carries, 22 bounds and mask')


if __name__ == '__main__':
    if not __debug__:
        raise RuntimeError('Run without -O so assertions are enabled')
    check('packed', 197)
    check('packed87', 121)
