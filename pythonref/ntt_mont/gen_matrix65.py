"""Generate an unrolled one-row ML-DSA product, with fixed positions for
the operands of the 64 small inverse transforms. No dynamic jump or external
call. The code only reads calldata, and writes its 2 KiB output at offset 24.
The left padding permits a full store for every 64-bit lane.
"""

from pathlib import Path
import sys
import re
from eth_utils import keccak

SRC = Path(__file__).resolve().parents[2] / "src"
core = (SRC / "ZKNOX_dilithium_core_dot.sol").read_text()
table = (SRC / "ZKNOX_NTT_dilithium_dot.sol").read_text()
hexdata = re.search(r'bytes constant _TW_DOT =\s*hex"([0-9a-f]+)"', table).group(1)
words = [int(hexdata[i : i + 64], 16) for i in range(0, len(hexdata), 64)]
assert len(words) == 144


def const(k):
    return int(re.search(r"constant _" + k + r"\s*=\s*(0x[0-9a-f]+)", core).group(1), 16)


Q = 8380417
K0 = 0x44E62F00000000000000000000000000011F13
add, mul, sub, mod, band, shr = 1, 2, 3, 6, 0x16, 0x1C
load, store, ret = 0x35, 0x52, 0xF3
# One input per z polynomial, followed by the challenge. The same
# number of key polynomials supplies a row of A and the associated t1.
if len(sys.argv) > 2:
    raise SystemExit("usage: gen_matrix65.py [44|65|87]")
level = sys.argv[1] if len(sys.argv) == 2 else "65"
cols = {"44": 5, "65": 6, "87": 8}[level]
base = cols * 4096
code = bytearray()
h = 0
fixed = {}


def op(*items):
    global h
    for x in items:
        assert x in [0x51, 9, add, mul, sub, mod, band, shr, load, store, ret]
        code.append(x)
        h -= 0 if x in (0x51, load) else 2 if x in (9, store, ret) else 1
        assert h >= 0


def push(x):
    global h
    n = (x.bit_length() + 7) // 8
    assert 0 <= n <= 32
    code.append(0x5F + n)
    code.extend(x.to_bytes(n, "big"))
    h += 1


def dup(n):
    global h
    if isinstance(n, str):
        n = h - fixed[n]
    assert 1 <= n <= min(16, h), (h, n)
    code.append(0x7F + n)
    h += 1


def swap(n):
    assert 1 <= n <= min(16, h - 1)
    code.append(0x8F + n)


def reg(name, k):
    fixed[name] = h
    push(k)


def product(n, j, odd):
    # The low 128 bits of the load hold the quartet. Reading four
    # bytes earlier moves the odd fields to the even mask. The discarded
    # high 32 product bits cannot reach either retained 64-bit lane.
    push(base + j * 1056 + 32 * (n // 2) + 32 - 16 * (n % 2) - 4 * odd)
    op(load)
    dup("DME")
    op(band)
    push(j * 4096 + n * 64 + 32 * odd)
    op(load, mul)


def group(n):
    for odd in (0, 1):
        product(n, cols - 1, odd)
        dup("DOFFE")
        op(sub)
        for j in range(cols - 1):
            product(n, j, odd)
            op(add)
        dup("DLN02")
        op(band)
    # [even, odd] -> [sum, biased difference]
    dup(2)
    dup(2)
    op(add)
    swap(2)
    dup("DBIAS")
    op(add, sub)
    p1, p2, p3 = [
        (x >> (32 * (n % 4))) & const("DMP") for x in words[96 + 3 * (n // 4) : 99 + 3 * (n // 4)]
    ]
    # y1 and y3 reduce the high 128 bits. The two other products
    # reduce the full low 256 bits, exactly like the Solidity path.
    # Fill the four lanes in reverse address order. Each MSTORE writes
    # a full zero-extended word, overwriting only still unused bytes.
    # The first word needs 24 bytes of padding to its left.
    dup("q")
    dup(3)
    dup("K0")
    op(mul, mod)
    push(32 * n + 24)
    op(store)
    dup("q")
    dup(2)
    push(p1)
    op(mul)
    push(128)
    op(shr, mod)
    push(32 * n + 16)
    op(store)
    swap(1)
    push(p2)
    op(mul)
    dup("q")
    swap(1)
    op(mod)
    push(32 * n + 8)
    op(store)
    push(p3)
    op(mul)
    push(128)
    op(shr)
    dup("q")
    swap(1)
    op(mod)
    push(32 * n)
    op(store)


assert const("DOFFO") == const("DOFFE") << 32
reg("DBIAS", const("DBIAS"))
reg("K0", K0)
reg("q", Q)
for k in ("DLN02", "DOFFE", "DME"):
    reg(k, const(k))
for n in reversed(range(64)):
    group(n)
    assert h == len(fixed)
# The 64 packed results now live in bytes [24,2072). Transform each block of
# eight, then each column. Registers from the first stage can stay buried.
U = 2**256 - 1
lanes = sum(1 << (64 * i) for i in range(4))
reg("lift8", 8 * Q * lanes)
reg("lift4", 4 * Q * lanes)
reg("lift2", 2 * Q * lanes)
reg("max", U)
reg("Qshift", Q << 192)
reg("lo", lanes * 0xFFFFFFFF)
reg("hi", U ^ (lanes * 0xFFFFFFFF))
stack = []


def pick(name):
    dup(len(stack) - stack.index(name))


def take(name):
    idx = stack.index(name)
    if idx + 1 != len(stack):
        swap(len(stack) - 1 - idx)
        stack[idx] = stack[-1]
    stack.pop()


def fetch(name, offset):
    push(offset)
    op(0x51)
    stack.append(name)


def put(offset):
    push(offset)
    op(store)


def butterfly(a, b, s, d, k=0, lift=0):
    # Right operand on top. Replace the left input by the sum and
    # consume the two originals in the biased difference.
    take(b)
    depth = len(stack) - stack.index(a) + 1
    dup(depth)
    dup(2)
    op(add)
    swap(depth)
    stack[stack.index(a)] = s
    if lift:
        dup("lift" + str(lift))
        op(add)
    op(sub)
    if k:
        # Exact Q0.64 recovery from nttInvPhaseTailTb. The upper half
        # of each lane is scaled by q and rotated by one lane.
        push(k)
        op(mul)
        dup("hi")
        op(band)
        dup("max")
        swap(1)
        dup("Qshift")
        op(9)
        dup("lo")
        op(band)
    stack.append(d)


for block in range(8):
    offset = 24 + block * 256
    w, t = words[80 + 2 * block : 82 + 2 * block]
    tw = [(x >> (64 * i)) & (2**64 - 1) for x, n in ((w, 3), (t, 4)) for i in range(n)]
    for j in range(4):
        fetch("u", offset + 64 * j)
        fetch("v", offset + 64 * j + 32)
        butterfly("u", "v", "s" + str(j), "d" + str(j), tw[3 + j], 2)
        if j % 2:
            i = j // 2
            for z, name in enumerate(("s", "d")):
                r = z + 4 * i
                butterfly(name + str(j - 1), name + str(j), r, r + 2, tw[1 + i], 4)
    for i in (3, 1, 2, 0):
        butterfly(i, i + 4, "s", "d", tw[0], 8)
        take("d")
        put(offset + 32 * (4 + i))
        take("s")
        put(offset + 32 * i)
    assert not stack and h == len(fixed)

# Exact signed products in the same order as the last octet of the
# Solidity inverse. Each y goes to its own Q0.64 output slot.
reg("lift80", 80 * Q * lanes)
# At level 87 the literal version exceeds the EIP-170 limit. Keep
# recurring inverse constants on the stack across all eight columns.
# DUPn replaces PUSH8 at the same gas cost in the column body. The
# generator checks that every use is within the 16 reachable words.
saved = (
    [
        0x16D1F44F6FF35E0,
        0xFF00000200801C07,
        0x668CF871024FB1E8,
        0x200200400C02809,
        0x200200400C02808,
        0x525C176120194411,
        0x1FFBFFBFF7FE7FB0,
    ]
    if level == "87"
    else []
)
for value in saved:
    reg(value, value)


def factor_word(value):
    if value in saved:
        dup(h - fixed[value])
    else:
        push(value)


for col in range(8):

    def offset(i):
        return 24 + 32 * col + 256 * i

    for i in (0, 1, 2, 3):
        fetch("x", offset(2 * i))
        if not i:
            dup("lift80")
            op(add)
        fetch("y", offset(2 * i + 1))
        butterfly("x", "y", "s" + str(i), "d" + str(i))
        if i % 2:
            butterfly("s" + str(i - 1), "s" + str(i), "ss" + str(i // 2), "r" + str(i // 2))
    butterfly("ss0", "ss1", "sum", "diff")
    take("diff")
    factor_word(0x16D1F44F6FF35E0)
    op(mul)
    put(offset(4))
    take("sum")
    dup("lift80")
    swap(1)
    op(sub)
    factor_word(0xFF00000200801C07)
    op(mul)
    put(offset(0))

    def shared(x, y, name, factor, minus=False):
        pick(y)
        stack.append("tmp")
        pick(x)
        stack.pop()
        op(sub if minus else add)
        factor_word(factor)
        op(mul)
        stack.append(name)

    def weighted_term(which, k, other, name, subtract=False):
        take(which)
        factor_word(k)
        op(mul)
        stack.append("tmp")
        pick(other)
        op(sub if subtract else add)
        stack[-1] = name

    shared("r0", "r1", "sy", 0x668CF871024FB1E8)
    weighted_term("r0", 0x200200400C02809, "sy", "res")
    take("res")
    put(offset(2))

    def merge(which, k, other, name):
        take(which)
        factor_word(k)
        op(mul)
        i = stack.index(other)
        if i + 1 != len(stack):
            swap(1)
            swap(len(stack) - i)
            stack[i] = stack[-1]
        op(add)
        stack[-1] = name

    merge("r1", 0x200200400C02808, "sy", "res")
    take("res")
    put(offset(6))
    butterfly("d1", "d2", "p1", "d1")
    butterfly("d0", "d3", "p0", "d0")
    shared("p0", "p1", "pq", 0x525C176120194411)
    shared("d0", "d1", "dc", 0x1FFBFFBFF7FE7FB0, True)
    weighted_term("p0", 0x7FA4B82EC240328, "pq", "y0", True)
    weighted_term("d0", 0x3FFFFF7FDFF90, "dc", "y1")
    butterfly("y0", "y1", "y+", "y-")
    take("y-")
    put(offset(7))
    take("y+")
    put(offset(1))
    merge("p1", 0x63421CC0ABF17B07, "pq", "z0")
    merge("d1", 0x3FFBFF7FE7FAFEF0, "dc", "z1")
    butterfly("z0", "z1", "z+", "z-")
    take("z-")
    put(offset(5))
    take("z+")
    put(offset(3))
    assert not stack and h == len(fixed)

push(2048)
push(24)
op(ret)
assert len(code) <= 24576, len(code)
print(
    "// SPDX-License-Identifier: MIT\n// Copyright (C) 2026 - ZKNOX\n// Generated by pythonref/ntt_mont/gen_matrix65.py.\npragma solidity ^0.8.25;"
)
name = "MATRIX" + level
print("bytes constant " + name + '_CODE = hex"' + code.hex() + '";')


# Pack repeated byte sequences for the constructor only. A byte below
# 128 gives a literal length. Larger bytes copy (tag-124) bytes from
# the absolute 16-bit offset that follows. All references are backwards
# to complete earlier fragments, compatible with MCOPY's memmove semantics.
def pack(source):
    out = bytearray()
    start = i = 0

    def flush(end):
        nonlocal start
        while start < end:
            n = min(end - start, 127)
            out.append(n)
            out.extend(source[start : start + n])
            start += n

    while i < len(source):
        n = min(131, len(source) - i)
        where = source.find(source[i : i + 8], 0, i)
        if where == -1 or n < 8:
            i += 1
            continue
        lo, hi = 8, n
        while lo < hi:
            m = (lo + hi + 1) // 2
            j = source.find(source[i : i + m], 0, i)
            if j < 0:
                hi = m - 1
            else:
                lo, where = m, j
        flush(i)
        out.append(lo + 124)
        out.extend(where.to_bytes(2, "big"))
        i += lo
        start = i
    flush(i)
    return bytes(out)


print("bytes constant " + name + '_PACKED = hex"' + pack(code).hex() + '";')
print("bytes32 constant " + name + "_HASH = 0x" + keccak(bytes(code)).hex() + ";")
print("uint256 constant " + name + "_SIZE = " + str(len(code)) + ";")
