#!/usr/bin/env python3
# SPDX-License-Identifier: MIT
"""Check the bit permutation and norm masks in the ML-DSA-44 Verity output.

This is a deterministic check on the generated Yul. Run check_packed.py 44
to exercise both versions of the EVM code and the whole fused transform.
"""
from pathlib import Path
import re

U = 1 << 18
LANES = sum(1 << (64*i) for i in range(4))
MOD = (1 << 256) - 1
LOW, HIGH = 79, U - 79
PRODUCT = re.compile(r"and\((mul(?:mod)?)\(and\(w,(0x[0-9a-f]+)\),(0x[0-9a-f]+)(?:,(0x[0-9a-f]+))?\),(0x[0-9a-f]+)\)")
SHIFTS = (26, 0, 44)


def bit_positions(n):
    return [i for i in range(256) if n >> i & 1]


def product_map(source, factor, modulus, keep):
    assert modulus in (0, MOD)
    # In a product modulo 2^256-1, a bit originally at j contributes
    # to (j+s) mod 256 for each selected shift s. Set every source bit
    # to one to bound all incoming carries by monotonicity.
    arrivals = [[] for _ in range(256)]
    for j in bit_positions(source):
        for s in bit_positions(factor):
            if modulus or j+s < 256:
                arrivals[(j+s) % 256].append(j)
    carry = [0]*256
    for _ in range(257):
        updated = [(len(arrivals[i-1]) + carry[i-1]) // 2 for i in range(256)]
        if not modulus:
            updated[0] = 0
        if updated == carry:
            break
        carry = updated
    else:
        raise AssertionError("end-around carry did not stabilize")
    # At least one bit must remain clear, ruling out the representation
    # with all ones for the residue zero, even for subsets of active bits.
    assert any(not entries and not c for entries, c in zip(arrivals, carry))
    for k in bit_positions(keep):
        assert len(arrivals[k]) == 1 and not carry[k], ("contaminated bit", k)
        yield k, arrivals[k][0]


def check_scatter(line, count):
    terms = PRODUCT.findall(line)
    assert len(terms) == (4 if count == 12 else 2)
    assert PRODUCT.sub("x", line) == "letfieldsZ:=" + "add(x,"*(len(terms)-1) + "x" + ")"*(len(terms)-1)
    mapping = {}
    for op, *term in terms:
        assert bool(term[2]) == (op == 'mulmod')
        for target, source in product_map(*(int(x or "0", 16) for x in term)):
            assert target not in mapping, ("overlapping product targets", target)
            mapping[target] = source
    expected = {}
    for bit in range(18*count):
        i, b = divmod(bit, 18)
        if count == 12:
            # The gather reverses each three-byte substring.
            triple, r = divmod(bit, 24)
            source = 8*(25 - 3*triple) + r
        else:
            # CALLDATALOAD at byte 573 contains exactly nine bytes.
            # The two source slices are disjoint including dirty prefixes.
            j, r = divmod(bit, 8)
            source = 8*(31-j) + r
            if j not in (1, 4, 5, 7):
                source -= 172
        expected[64*(i % 4) + (SHIFTS[i//4] if count == 12 else 0) + b] = source
    assert mapping == expected


def check_norm():
    # In the first field, the sum gets bias HIGH. On valid input it
    # contributes carry 1, the difference borrow 0. The middle field begins after an
    # eight-bit gap. The top field uses HIGH-1 plus the incoming carry.
    # For the first out-of-range field, the XOR bit at the next boundary
    # changes regardless of any higher fields, since their parities cancel.
    for f in range(U):
        carry = (f + HIGH) >> 18
        borrow = int(HIGH < f)
        assert bool(carry ^ borrow) == (LOW <= f <= HIGH)
    # Check the tail bias in isolation, including the two unoccupied slots.
    hi = HIGH*(1+2**26+2**44)
    tail = hi + U - 2**44 + 2**62 + 80*(2**26+2**44)
    for f in range(U):
        flags = ((f+tail) ^ (hi-f)) & (U+2**44+2**62)
        assert (flags == 0) == (LOW <= f <= HIGH)


def main():
    if not __debug__:
        raise RuntimeError("Run without -O so assertions are enabled")
    lines = (Path(__file__).parent / "generated/packed44.yul").read_text().splitlines()
    # Normalize Yul hexadecimal literals and whitespace for comparison.
    lines = [re.sub(r"0x[0-9a-f]+", lambda m: hex(int(m[0], 16)), "".join(s.split())) for s in lines]
    swaps = sum(255 << (8*(25-3*i)) for i in range(9))
    assert not swaps & (swaps << 16) and swaps << 16 <= MOD
    assert lines.pop(0) == "letbad:=0"
    for i in range(22):
        n = 12 if i < 21 else 4
        p = 27*i
        assert lines.pop(0) == "{"
        if n == 4:
            assert 72 <= 172 <= 256-72
            assert lines.pop(0) == "letw:=or(calldataload(573),shr(172,calldataload(573)))"
        else:
            left, mid = f"calldataload({p})", f"calldataload({p+2})"
            assert lines.pop(0) == f"letw:=xor({mid},mul(and(xor({left},{mid}),{swaps:#x}),0x10001))"
        check_scatter(lines.pop(0), n)
        for j in range(n//4):
            k = 3*i+j
            multiple = 7 if k < 8 else 2048 if k < 24 else 0
            lift = ((multiple+1)*8380417 + (1 << 17))*LANES
            if 32 <= k < 34:
                lift += ((LANES << 33)*pow(0x92E0BB0900CA2087, -1, 1 << 256)) & MOD
            value = "fieldsZ"
            if n == 12:
                if SHIFTS[j]:
                    value = f"shr({SHIFTS[j]},fieldsZ)"
                value = f"and({value},{(U-1)*LANES:#x})"
            assert lines.pop(0) == f"mstore({32+32*k},sub({lift:#x},{value}))"
        hi = HIGH*(1+2**26+2**44)
        bias = hi+U-2**44+2**62 + (80*(2**26+2**44) if n == 4 else 0)
        assert lines.pop(0) == f"bad:=or(bad,xor(add(fieldsZ,{bias*LANES:#x}),sub({hi*LANES:#x},fieldsZ)))"
        assert lines.pop(0) == "}"
    assert lines == [f"ifand(bad,{(U+2**44+2**62)*LANES:#x}){{", "mstore(0,1)", "return(0,32)", "}", "return(32,2048)"]
    check_norm()
    print("ML-DSA-44: all 4,608 bits mapped without carries, 64 lifted words, all 262,144 field and tail norm cases")


if __name__ == "__main__":
    main()
