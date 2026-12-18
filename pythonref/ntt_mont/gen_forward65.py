"""Generate one unrolled forward ML-DSA-65 NTT from the pass-10 constants.
Calldata contains 64 packed words. Return 128 words, in even/odd split order.
The generator mirrors nttFwMontPackedDotTb. The local EVM stack model
tracks the operands consumed by DUP/SWAP and checks the boundary between
octets. Calldata and memory accesses have constant offsets. The generated
runtime contains no jump, storage access, external call or dynamic offset.
"""

from pathlib import Path
import re

SRC = Path(__file__).resolve().parents[2] / "src"
table = (SRC / "ZKNOX_NTT_dilithium_dot.sol").read_text()
hexdata = re.search(r'bytes constant _TW_DOT =\s*hex"([0-9a-f]+)"', table).group(1)
words = [int(hexdata[i : i + 64], 16) for i in range(0, len(hexdata), 64)]
assert len(words) == 144


def const(k):
    return int(re.search(r"constant _" + k + r"\s*=\s*(0x[0-9a-f]+)", table).group(1), 16)


Q = 8380417
M = const("DOT_M32")
ALL = (1 << 256) - 1
add, mul, sub, mod, mulm, band, bor, bxor, shl = 1, 2, 3, 6, 9, 0x16, 0x17, 0x18, 0x1B
load, pop, read, store, ret = 0x35, 0x50, 0x51, 0x52, 0xF3
code = bytearray()
stack = []
regs = {}


def op(*items):
    for x in items:
        assert x in (add, mul, sub, mod, mulm, band, bor, bxor, shl, load, pop, read, store, ret)
        code.append(x)
        n = 1 if x in (load, read, pop) else 3 if x == mulm else 2
        assert len(stack) >= n
        del stack[-n:]
        if x not in (store, ret, pop):
            stack.append(None)


def push(x):
    n = (x.bit_length() + 7) // 8
    assert 0 <= n <= 32
    code.append(0x5F + n)
    code.extend(x.to_bytes(n, "big"))
    stack.append(None)


def index(name):
    return len(stack) - stack.index(name)


def name(*labels):
    stack[-len(labels) :] = labels


def dup(n):
    if isinstance(n, str):
        i = index(n)
        if i > 16 and n in regs:
            push(regs[n])
            return
        n = i
    assert 1 <= n <= min(16, len(stack)), (n, stack)
    code.append(0x7F + n)
    stack.append(None)


def swap(n):
    if not isinstance(n, int):
        n = index(n) - 1
        if n == 0:
            return
    assert 1 <= n <= min(16, len(stack) - 1), (n, stack)
    code.append(0x8F + n)
    stack[-n - 1], stack[-1] = stack[-1], stack[-n - 1]


def reg(label, value):
    push(value)
    name(label)
    regs[label] = value


def pair():
    # [a,b] -> [a+b,a-b]
    dup(2)
    dup(2)
    op(add)
    swap(2)
    op(sub)


def phase(prepared=False):
    # Extract the high halves and cyclically rotate their product by q.
    # prepared=True means the divisor 2^256-1 is already under the input.
    dup("high")
    op(band)
    if not prepared:
        dup("all")
        swap(1)
    dup("scale")
    op(mulm)
    dup("low")
    op(band)


def save(offset):
    push(offset)
    op(store)


def align(a, b):
    # Bring a then b to the top, retaining the relative register names.
    if index(a) == 2:
        swap(b)
    elif index(b) == 2:
        swap(a)
        swap(1)
    else:
        swap(a)
        swap(1)
        swap(b)
    assert stack[-2:] == [a, b]


def first(j):
    # First pass across the eight packed words at j, j+8, ..., j+56.
    # Place its 64 outputs at [2048,4096) in scratch memory.
    def x(i):
        push(32 * j + 256 * i)
        op(load)
        if i == 0:
            dup("lift")
            op(add)
        if i in (1, 2):
            dup("pre")
            op(add)

    def write(v, i):
        name("t")
        align(v, "t")
        pair()
        save(2048 + 32 * j + 256 * (2 * i + 1))
        save(2048 + 32 * j + 256 * 2 * i)

    x(0)
    dup("all")
    x(4)
    push(0x92E0BB0900CA2087)
    op(mul)
    dup("bias")
    op(add)
    phase(True)
    pair()
    name("s0", "s1")
    x(2)
    x(6)
    pair()
    push(0x10020060140441)
    op(mul)
    swap(1)
    push(0x72F78CFD503A13E5)
    op(mul)
    swap(1)
    pair()
    name("sum", "difference")
    phase()
    name("r1")
    align("s1", "r1")
    pair()
    name("v2", "v3")
    swap("sum")
    phase()
    name("r0")
    align("s0", "r0")
    pair()
    name("v0", "v1")
    # The reflected odd rows have two common weighted sums.
    x(3)
    x(5)
    pair()
    x(1)
    x(7)
    pair()
    name("p1", "x3", "p0", "x1")
    H, K = 0x40100380C029, 0x400400801805011
    U, V, W = 0x9E3421CC0ABF17B1, 0xA3E89EDFE6BBEF2F, 0x61CBDE33F540E850
    dup("x1")
    push(H)
    op(mul)
    dup("x3")
    push(K)
    op(mul, add)
    name("y1")
    align("x1", "x3")
    push(H)
    op(mul)
    swap(1)
    push(K)
    op(mul, sub)
    name("z1")
    dup("p0")
    push(U)
    op(mul)
    dup("p1")
    push(V)
    op(mul, add)
    name("y0")
    align("p0", "p1")
    push(W)
    op(mul)
    swap(1)
    push(V)
    op(mul, add)
    name("z0")
    align("z0", "z1")
    pair()
    name("tz1", "tz2")
    phase()
    write("v2", 2)
    swap("tz1")
    phase()
    write("v1", 1)
    align("y0", "y1")
    pair()
    name("ty3", "ty0")
    phase()
    write("v0", 0)
    swap("ty3")
    phase()
    write("v3", 3)


def dot(n):
    k = words[16 + n]
    # [W, q, U, q, K] leaves both factors in reduction order for the
    # second evaluation. Compute the even result using copies.
    dup("q")
    push((k >> 32) & M)
    dup("q")
    push(k & M)
    dup("q")
    dup(6)
    dup(5)
    op(mul, mod)
    push(64)
    op(shl)
    dup("q")
    dup(7)
    dup(4)
    op(mul, mod, bor)
    save(n * 64)
    swap(4)
    dup("flip")
    op(bxor)
    dup("delta")
    op(sub)
    swap(4)
    # [Wneg, q, U, q, K] -> [Wneg, q, U, low] -> [low, q, U, Wneg].
    dup(5)
    op(mul, mod)
    swap(3)
    op(mul, mod)
    push(64)
    op(shl, bor)
    save(n * 64 + 32)


def middle(j):
    # Read [2048+256j,2304+256j) completely before the first output
    # write. Writes end at 512(j+1), never beyond 2304+256j for j <= 7.
    roots = [
        (v >> (64 * i)) & ((1 << 64) - 1) for v, c in zip(words[2 * j :], (3, 4)) for i in range(c)
    ]

    def x(k):
        push(2048 + j * 256 + k * 32)
        op(read)

    for k in (0, 1):
        x(k)
        dup("all")
        x(k + 4)
        push(roots[0])
        op(mul)
        phase(True)
        pair()
        x(k + 2)
        dup("all")
        x(k + 6)
        push(roots[0])
        op(mul)
        phase(True)
        pair()
        # [a0,b0,a2,b2]
        push(roots[2])
        op(mul)
        phase()
        name("b2")
        swap(1)
        push(roots[1])
        op(mul)
        phase()
        name("a2")
        stack[-4:-2] = ["a0", "b0"]
        align("a0", "a2")
        pair()
        name((k, 0), (k, 1))
        align("b0", "b2")
        pair()
        name((k, 2), (k, 3))
    # This ordering leaves fewer displaced terms to swap back.
    for k in (3, 1, 2, 0):
        align((0, k), (1, k))
        push(roots[3 + k])
        op(mul)
        phase()
        pair()
        dot(j * 8 + 2 * k + 1)
        dot(j * 8 + 2 * k)


reg("lift", const("Q4_7"))
reg("pre", const("FW_PRE"))
reg("bias", const("FW_BIAS"))
reg("high", ALL ^ M)
reg("scale", Q << 192)
reg("all", ALL)
reg("low", M)
for j in range(8):
    first(j)
    assert list(regs) == stack
reg("q", Q)
reg("flip", const("DOT_X13"))
reg("delta", const("DOT_D13"))
for j in range(8):
    middle(j)
    assert list(regs) == stack
push(4096)
push(0)
op(ret)
assert len(code) <= 12000, len(code)
print(
    "// SPDX-License-Identifier: MIT\n// Copyright (C) 2026 - ZKNOX\n// Generated by pythonref/ntt_mont/gen_forward65.py.\npragma solidity ^0.8.25;"
)
print('bytes constant FORWARD65_CODE = hex"' + code.hex() + '";')
