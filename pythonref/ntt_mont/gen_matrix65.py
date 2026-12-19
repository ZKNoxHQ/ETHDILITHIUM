"""Generate a one-row ML-DSA product with fixed positions for the operands
of the 64 small inverse transforms. The code reads calldata, forms a 2 KiB
phase row at offset 24 and applies hints in place. The left padding permits
a full store for every 64-bit lane. Each kernel returns packed bytes at 0,
192 for ML-DSA-44 and 128 for the other levels. No external calls. Only
ML-DSA-87 loops, with one constant jump target and four iterations.
"""

from pathlib import Path
import sys
import re
from eth_utils import keccak
from pack_kernel import pack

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
# EIP-170 limits the number of constants we can materialize with PUSH.
# Keeping block 1 forces spills during block 0. At level 87 we reserve
# stack slots for shared multiplication constants instead of live blocks.
kept = {"44": 1, "65": 2, "87": 0}[level]
code = bytearray()
h = 0
fixed = {}
constants = {}


def op(*items):
    global h
    for x in items:
        assert x in [
            0x51, 9, 0x17, 0x18, 0x1A, 0x1B, 0x57, 0x5B, add, mul, sub, mod, band, shr, load, store, ret
        ]
        code.append(x)
        h -= 0 if x in (0x51, 0x5B, load) else 2 if x in (9, 0x57, store, ret) else 1
        assert h >= 0


def push(x, min_width=0):
    global h
    n = max(min_width, (x.bit_length() + 7) // 8)
    assert 0 <= n <= 32
    code.append(0x5F + n)
    code.extend(x.to_bytes(n, "big"))
    h += 1


def dup(n):
    global h
    if isinstance(n, str):
        if h - fixed[n] > 16 and n in constants:
            push(constants[n])
            return
        n = h - fixed[n]
    assert 1 <= n <= min(16, h), (h, n)
    code.append(0x7F + n)
    h += 1


def swap(n):
    assert 1 <= n <= min(16, h - 1)
    code.append(0x8F + n)


def reg(name, k):
    fixed[name] = h
    constants[name] = k
    push(k)


def reg_shift(name, prev, bits, left=False):
    fixed[name] = h
    constants[name] = constants[prev] << bits if left else constants[prev] >> bits
    dup(prev)
    push(bits)
    op(0x1B if left else shr)


def live(name):
    # A runtime value must remain accessible. Fall back to PUSH only
    # for compile-time constants, never for a pointer or a hint mask.
    fixed[name] = h - 1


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
    # The first 56 groups have the same instruction layout. Four
    # immediates need one leading zero to keep all templates aligned.
    width = 19 if level == "65" and n >= 8 else 0
    for odd in (0, 1):
        # Reserve the moduli for y3 and y2 under the even and odd
        # products respectively. The last two MODs consume them.
        dup("q")
        product(n, cols - 1, odd)
        dup("DOFFE")
        op(sub)
        for j in range(cols - 1):
            product(n, j, odd)
            op(add)
        dup("DLN02")
        op(band)
    # [q, e, q, o] -> [q, e, q, o, d] -> [q, d, q, s].
    # The four overlapping stores retain their original order.
    dup(1)
    dup(4)
    dup("DBIAS")
    op(add, sub)
    swap(3)
    op(add)
    p1, p2, p3 = [
        (x >> (32 * (n % 4))) & const("DMP") for x in words[96 + 3 * (n // 4) : 99 + 3 * (n // 4)]
    ]
    # y1 and y3 reduce the high 128 bits. The two other products
    # reduce the full low 256 bits, exactly like the Solidity path.
    # Fill the four lanes in reverse address order. Each MSTORE writes
    # a full zero-extended word, overwriting only still unused bytes.
    # The first word needs 24 bytes of padding to its left.
    dup("q")
    dup(2)
    dup("K0")
    op(mul, mod)
    push(32 * n + 24)
    op(store)
    dup("q")
    dup(4)
    push(p1, width)
    op(mul)
    push(128)
    op(shr, mod)
    push(32 * n + 16)
    op(store)
    push(p2, width)
    op(mul)
    op(mod)
    push(32 * n + 8)
    op(store)
    push(p3, width)
    op(mul)
    push(128)
    op(shr)
    op(mod)
    push(32 * n)
    op(store)


assert const("DOFFO") == const("DOFFE") << 32
reg("DBIAS", const("DBIAS"))
reg("K0", K0)
reg("q", Q)
for k in ("DLN02", "DOFFE", "DME"):
    reg(k, const(k))
HEADER = len(code)
for n in reversed(range(64)):
    group(n)
    if level == "65" and n >= 8:
        assert HEADER == 109 and len(code) == HEADER + 254 * (64-n)
    assert h == len(fixed)
# The 64 packed results now live in bytes [24,2072). Transform each block of
# eight, then each column. Registers from the first stage can stay buried.
U = 2**256 - 1
lanes = sum(1 << (64 * i) for i in range(4))
reg("lift12", 12 * Q * lanes)
reg("lift6", 6 * Q * lanes)
reg("lo", lanes * 0xFFFFFFFF)
reg("Qshift", Q << 192)
reg("hi", U ^ (lanes * 0xFFFFFFFF))
reg("lift2", 2 * Q * lanes)
reg("max", U)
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


def twiddle(k):
    # Exact Q0.64 recovery from nttInvPhaseTailTb. The upper half
    # of each lane is scaled by q and rotated by one lane.
    push(k)
    op(mul)
    dup("hi")
    op(band)
    dup("Qshift")
    op(9)
    dup("lo")
    op(band)


def butterfly(a, b, s, d, k=0, lift=0, diff_first=False, next_lift=0, dst=None):
    # With the right operand on top, the first result replaces the
    # left operand. The second result consumes the originals.
    take(b)
    depth = len(stack) - stack.index(a) + 1
    diff_first = bool(k) or diff_first
    if diff_first:
        # In a twiddled butterfly, put the modulus below both operands
        # so MULMOD can consume it directly, saving a SWAP1 each time.
        if k:
            dup("max")
        dup(1 + bool(k))
        dup(depth + 1 + bool(k))
    else:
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
        twiddle(k)
        if next_lift:
            if next_lift > 80:
                push(next_lift * Q * lanes)
            else:
                dup("lift" + str(next_lift))
            op(add)
    if dst is not None:
        assert diff_first and depth == 2
        # The operands are adjacent. Store the difference immediately,
        # then consume the originals with ADD and store their sum.
        put(dst[1])
        op(add)
        put(dst[0])
        stack.pop()
    elif diff_first:
        swap(depth)
        op(add)
        stack[stack.index(a)] = d
        stack.append(s)
    else:
        stack.append(d)


# Keep the last zero, one or two blocks on the stack. Below the
# 16 reachable words, materialize constants with PUSH at the same gas.
for block in reversed(range(8)):
    offset = 24 + block * 256
    w, t = words[80 + 2 * block : 82 + 2 * block]
    tw = [(x >> (64 * i)) & (2**64 - 1) for x, n in ((w, 3), (t, 4)) for i in range(n)]
    # Share lifts between consecutive butterfly layers.
    # Lift the left inputs by [12, 2, 6, 2]q, then lift the first and
    # third canonical products by [6, 2]q. The induced differences in
    # layer 2 have lifts [10, 4]q on sums and [6, 2]q on products.
    # Layer 3 therefore receives [6, 4]q in its sum branches already.
    # Its other two branches use [2, 2]q on canonical products.
    # In block 0 fold the final 80q lift of columns 0..3 into
    # these offsets. Use 92q in place of 12q, 86q in place of 6q
    # on product 0 and 80q on both products of the first half in
    # layer 2, replacing both 2q offsets in layer 3.
    # Every twiddle input lies strictly between q and 93q. The table
    # uses ceil(2**64 * root / q) + 2048. Carry < 93q and rounding
    # leave phase error in (2**32, 2**64 / q), hence exact reduction.
    assert 2048 * Q > 2**32 and 2050 * 93 * Q < 2**64 // Q
    if block == 1:
        reg("lift80", 80 * Q * lanes)
        if level != "87":
            reg("unlift80", (-80 * Q * lanes) & U)
    for j in range(4):
        fetch("u", offset + 64 * j)
        if j == 0 and block == 0:
            push(92 * Q * lanes)
        else:
            dup(("lift12", "lift2", "lift6", "lift2")[j])
        op(add)
        fetch("v", offset + 64 * j + 32)
        butterfly("u", "v", "s" + str(j), "d" + str(j), tw[3 + j],
                  next_lift=(6 if block else 86, 0, 2, 0)[j])
        if j % 2:
            i = j // 2
            for z, name in enumerate(("s", "d")):
                r = z + 4 * i
                butterfly(name + str(j - 1), name + str(j), r, r + 2, tw[1 + i],
                          next_lift=80 if block == i == 0 else 0)
    if level == "65" and block >= kept:
        # Send each difference to memory while leaving all original
        # operands in place. Two swaps then suffice for the four sums.
        assert stack == [3, 2, 0, 1, 7, 6, 4, 5]
        for i in range(4):
            dup("max")
            dup(1 + len(stack) - stack.index(i + 4))
            dup(2 + len(stack) - stack.index(i))
            if i >= 2:
                dup("lift2")
                op(add)
            op(sub)
            twiddle(tw[0])
            put(offset + 32 * (i + 4))
        for i in (0, 3, 1, 2):
            if i in (0, 3):
                swap(5)
                stack[-1], stack[-6] = stack[-6], stack[-1]
            assert set(stack[-2:]) == {i, i + 4}
            del stack[-2:]
            op(add)
            put(offset + 32 * i)
        assert not stack and h == len(fixed)
        continue
    for i in (1, 2, 0, 3):
        lift = 0 if i < 2 or not block else 2
        if block >= kept and stack[-2:] == [i, i + 4]:
            butterfly(i, i + 4, "s", "d", tw[0], lift, dst=(offset + 32 * i, offset + 32 * (i + 4)))
            continue
        butterfly(i, i + 4, "s", "d", tw[0], lift)
        if block < kept:
            stack[stack.index("s")] = f"kept{block}{i}"
            stack[stack.index("d")] = f"kept{block}{i + 4}"
        else:
            take("s")
            put(offset + 32 * i)
            take("d")
            put(offset + 32 * (4 + i))
    if block < kept:
        assert set(stack) == {f"kept{b}{i}" for i in range(8) for b in range(block, kept)}
        assert h == len(fixed) + (kept - block) * 8
    else:
        assert not stack and h == len(fixed)

# Exact signed products in the same order as the last octet of the
# Solidity inverse. Each y goes to its own Q0.64 output slot.
# This order needs just eight swaps to assemble both blocks at level 65.
columns = (2, 0, 5, 6, 3, 1, 4, 7)
a, b = 0x525C176120194411, 0x1FFBFFBFF7FE7FB0
c, d = 0x7FA4B82EC240328, 0x3FFFFF7FDFF90
e, f = 0x63421CC0ABF17B07, 0x3FFBFF7FE7FAFEF0
assert b + d == f - b
saved = ()
if level == "87":
    # Replace repeated PUSH8 by DUPn in the final column pass. The
    # coefficients with the fewest live operands sit deepest.
    saved = (
        a + e, a - c, a, 0x200200400C02808, 0x16D1F44F6FF35E0, 0xFF00000200801C07,
        0x668CF871024FB1E8, 0x200200400C02809, b, b + d,
    )
    for value in saved:
        reg(value, value)
    reg("unlift80", (-80 * Q * lanes) & U)


def factor_word(value):
    if value in saved:
        dup(h - fixed[value])
    else:
        push(value)


for col in columns:

    def offset(i):
        return 24 + 32 * col + 256 * i

    for i in (0, 1, 2, 3):
        if kept == 2 and not i:
            y = f"kept1{col}"
            x = f"kept0{col}"
            if col >= 4 or stack[-2] != x:
                take(x)
                stack.append(x)
                if col >= 4:
                    dup("lift80")
                    op(add)
                swap(1)
                stack[-2], stack[-1] = stack[-1], stack[-2]
            assert stack[-2] == x
            stack[-2] = "x"
            take(y)
            stack.append("y")
        elif kept == 1 and not i:
            take(f"kept0{col}")
            stack.append("x")
            if col >= 4:
                dup("lift80")
                op(add)
            fetch("y", offset(1))
        else:
            fetch("x", offset(2 * i))
            if not i and col >= 4:
                dup("lift80")
                op(add)
            fetch("y", offset(2 * i + 1))
        butterfly("x", "y", "s" + str(i), "d" + str(i), diff_first=i % 2 == 1)
        if i % 2:
            butterfly("s" + str(i - 1), "s" + str(i), "ss" + str(i // 2), "r" + str(i // 2), diff_first=i == 3)
    butterfly("ss0", "ss1", "sum", "diff")
    take("diff")
    factor_word(0x16D1F44F6FF35E0)
    op(mul)
    put(offset(4))
    take("sum")
    # Each block contributes identical offsets to columns 0 and 1.
    # Only the all-positive sum needs correction.
    if col < 2:
        push((-(80 + 8 * (22, 8)[col]) * Q * lanes) & U)
    else:
        dup("unlift80")
    op(add)
    factor_word(0xFF00000200801C07)
    op(mul)
    put(offset(0))

    def shared(x, y, name, factor):
        pick(y)
        stack.append("tmp")
        pick(x)
        stack.pop()
        op(add)
        factor_word(factor)
        op(mul)
        stack.append(name)

    def weighted_term(which, k, other, name):
        take(which)
        factor_word(k)
        op(mul)
        stack.append("tmp")
        pick(other)
        op(add)
        stack[-1] = name

    shared("r0", "r1", "sy", 0x668CF871024FB1E8)
    # Choose the order of the two independent outputs to keep the
    # remaining operand adjacent to the shared product on the stack.
    weighted_term("r1", 0x200200400C02808, "sy", "res")
    take("res")
    put(offset(6))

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

    merge("r0", 0x200200400C02809, "sy", "res")
    take("res")
    put(offset(2))
    if level == "65":
        # Factor both pairs of odd outputs, with arithmetic modulo 2**256.
        # Save two MULs per column, keeping both common products on stack.
        assert stack[-4:] == ["d3", "d0", "d1", "d2"]
        butterfly("d1", "d2", "p1", "b1")
        # p0 = d0 + d3. Move p0 to the bottom, leaving d3 on top.
        dup(3)
        dup(5)
        op(add)
        swap(4)
        # U = a * (p0 + p1). Replace d0 with U and form b0 = d0 - d3.
        dup(5)
        dup(4)
        op(add)
        push(a)
        op(mul)
        swap(4)
        op(sub)
        # [p0, U, p1, b1, b0]. V = b * (b0 - b1).
        dup(2)
        dup(2)
        op(sub)
        push(b)
        op(mul)
        # y1 = d * b0 + V, z1 = f * b1 + V.
        swap(1)
        push(d)
        op(mul)
        dup(2)
        op(add)
        swap(2)
        push(f)
        op(mul, add)
        # [p0, U, p1, y1, z1]. Form y0 = U - c * p0.
        swap(4)
        push(c)
        op(mul)
        dup(4)
        op(sub)
        dup(1)
        dup(3)
        op(add)
        put(offset(1))
        op(sub)
        put(offset(7))
        # [z1, U, p1]. Form z0 = U + e * p1.
        push(e)
        op(mul, add)
        dup(1)
        dup(3)
        op(add)
        put(offset(3))
        op(sub)
        put(offset(5))
        del stack[-4:]
        assert h == len(fixed) + len(stack)
        continue
    butterfly("d1", "d2", "p1", "d1")
    butterfly("d0", "d3", "p0", "d0")
    # Expand the final shared products by distributivity modulo 2**256.
    # Two extra MULs eliminate temporaries and let both output pairs go
    # straight to their destinations.
    for left, right, neg in (("p0", "p1", False), ("d1", "d0", True)):
        pick(left)
        factor_word(b if neg else a - c)
        op(mul)
        stack.append("tmp")
        pick(right)
        factor_word(b + d if neg else a)
        op(mul, sub if neg else add)
        stack[-1] = "y1" if neg else "y0"
    butterfly("y0", "y1", "y+", "y-", diff_first=True, dst=(offset(1), offset(7)))
    for left, right, x, y, name in (("p0", "p1", a, a + e, "z0"), ("d1", "d0", f - b, b, "z1")):
        take(left)
        factor_word(x)
        op(mul)
        stack.append("tmp")
        merge(right, y, "tmp", name)
    butterfly("z0", "z1", "z+", "z-", diff_first=True, dst=(offset(3), offset(5)))
    assert h == len(fixed) + len(stack)
assert not stack and h == len(fixed)

# The first unused length word of a row holds 256 hint bits. The
# earliest key load is base + 12 and DME only uses its low 96 bits,
# starting at base + 32. The raw phase prefix ends before reading hints.
phase_end = len(code)
phase = (SRC / "ZKNOX_dilithium_phase_hint.sol").read_text()
phase += (SRC / "ZKNOX_dilithium65_core_packed.sol").read_text()
phase += (SRC / "ZKNOX_dilithium_core_packed.sol").read_text()


def literal(name):
    return int(re.search(r"constant _" + name + r"\s*=\s*(0x[0-9a-f]+)", phase)[1], 16)


# Read (f-1) mod cells by dropping the positive one-cell shift from the
# phase bias, with cells=88 or 32. The new lane bias introduces at most
# one carry, within the phase margin checked in model_ntt_dot.py §6.
phase_bias = ((1 << 64) - (1 << 33)) * lanes
if level == "44":
    # The 32-bit truncation and a possible carry still leave strict
    # separation from all nonzero boundaries. Residue 0 maps to cell 87.
    assert literal("PHASE_BIAS44") == ((1 << 64) // 88 - (1 << 33)) * lanes
    assert (2**33 + 2**32 + 2**30 + 2) * 88 * Q < 2**64
    lanes8 = (2**256 - 1) // (2**32 - 1)
    # Interleave two quartets in eight 32-bit lanes. Within each 64-bit
    # lane the lower cell comes from the first quartet. Expand one hint
    # byte directly into this order using eight disjoint 8-bit windows.
    offsets = [64 * (i % 4) + 32 * (i // 4) for i in range(8)]
    spread = sum(1 << (shift - i) for i, shift in enumerate(offsets))
    for bits in range(256):
        target = sum(((bits >> i) & 1) << shift for i, shift in enumerate(offsets))
        assert ((bits * spread) & lanes8) == target
    push(base)
    op(load)
    live("h")
    reg("S", spread)
    reg("flags", lanes8)
    reg("bias", phase_bias)
    reg("lo32", 0xFFFFFFFF * lanes)
    reg("hi7", 127 * lanes << 32)
    reg("40", 40 * lanes8)
    reg("128", 128 * lanes8)
    for j in range(2):
        for name in "AB":
            reg("m" + name + str(j), literal("W1M" + name) << (1 + 32 * j))
            reg("k" + name + str(j), literal("W1K" + name) >> (1 + 32 * j))
    for i in range(32):
        dup("h")
        push(31 - i)
        op(0x1A)
        dup("S")
        op(mul)
        dup("flags")
        op(band)
        for j in range(2):
            push(24 + 64 * i + 32 * j)
            op(0x51)
            dup("bias")
            op(add)
            push(32)
            op(shr)
            dup("lo32")
            op(band)
            push(88)
            op(mul)
            if not j:
                push(32)
                op(shr)
            dup("hi7" if j else "lo32")
            op(band)
        # v = (((f-1) mod 88) XOR hint) + 1 in [1,88]. Only v=88
        # sets bit 7 of v+40. Map that bit to 88 by multiplying by 11
        # and shifting by 4, then XOR to clear just those lanes.
        op(add, 0x18)
        dup("flags")
        op(add)
        dup(1)
        dup("40")
        op(add)
        dup("128")
        op(band)
        push(11)
        op(mul)
        push(4)
        op(shr, 0x18)
        # Fold the parity drop into the 6-bit packing masks. Only the
        # top 48 bits of each overlapping store survive in the output.
        dup(1)
        for j in (1, 0):
            dup(1)
            dup("mA" + str(j))
            op(band)
            dup("kA" + str(j))
            op(mul)
            swap(1)
            dup("mB" + str(j))
            op(band)
            dup("kB" + str(j))
            op(mul, 0x17)
            if j:
                push(24)
                op(shr)
                swap(1)
        op(0x17)
        put(6 * i)
        assert h == len(fixed)
    push(192)
    push(0)
elif level == "65":
    # Verity generates the complete terminal block from the phase words
    # already in [24,2072) and the mask in the first unused key header.
    tail = bytes.fromhex((SRC.parent / "verity/generated/phase.hex").read_text())
    assert base == 24576 and phase_end == len(code) and tail.endswith(bytes.fromhex("60805ff3"))
    code.extend(tail)
else:
    # For 16 high bits values, the two biased loads with 16-bit and
    # 32-bit skews preserve all selected bits.
    assert phase_bias == literal("PHASE_BIAS16") + 31 * (1 << 59) * lanes
    looped = level == "87"
    if looped:
        # Derive repeated masks on the stack to fit under EIP-170.
        reg("pack", literal("W1K65") >> 49)
        reg("bias0", phase_bias)
        reg_shift("bias1", "bias0", 16)
        reg_shift("bias2", "bias1", 16)
        reg("A", literal("PHASE16_A") << 11)
        for k, prev in zip("BCD", "ABC"):
            reg_shift(k, prev, 16, left=True)
            assert constants[k] == literal("PHASE16_" + k) << 11
    else:
        for i in range(3):
            reg("bias" + str(i), phase_bias >> (16 * i))
        for k in "DCBA":
            reg(k, literal("PHASE16_" + k) << 11)
        reg("pack", literal("W1K65") >> 49)
    reg("keep", literal("PHASE16_KEEP"))
    reg("spread", literal("PHASE16_S") >> 21)
    reg("flags", (literal("PHASE16_HI") | literal("PHASE16_LO")) << 11)
    # In each 64-bit lane, swap bytes 0 and 5, and bytes 2 and 7.
    # Least significant first, [0,1,2,3,4,5,6,7] becomes [5,1,7,3,4,0,6,2].
    # Each pair (2*i, 2*i+1) now has its low byte four bytes above
    # the high byte. Replicate the XOR deltas by a carry-free product.
    reg("pair", (255 << 32) | 255)
    push(base)
    op(load)
    dup(1)
    dup(1)
    push(40)
    op(shr, 0x18)
    push(0xFF00FF * lanes)
    op(band)
    push((1 << 40) | 1)
    op(mul, 0x18)
    put(2072)
    if looped:
        # Four 64-coefficient iterations, with fixed mask byte offsets.
        for ptr, start in (("dst", 0), ("maskptr", 2072), ("srcptr", 24)):
            push(start)
            live(ptr)
        loop = len(code)
        op(0x5B)  # JUMPDEST
    for i in range(4 if looped else 16):
        for j, k in enumerate("DCBA"):
            skew = j if j != 3 else 0
            delta = 128 * i + 32 * j - 2 * skew
            if looped:
                dup("srcptr")
                if delta:
                    push(delta)
                    op(add)
            else:
                push(24 + delta)
            op(0x51)
            dup("bias" + str(skew))
            op(add)
            if j == 3:
                push(48)
                op(shr)
            dup(k)
            op(band)
            if j:
                op(add)
        # One bit per phase, in little endian order across the mask.
        delta = 8 * (i // 4) + (1, 3, 0, 2)[i % 4]
        if looped:
            if delta:
                push(delta)
            dup("maskptr")
            if delta:
                op(sub)
        else:
            push(2072 - delta)
        op(0x51)
        dup("pair")
        op(band)
        dup("spread")
        op(mul)
        dup("flags")
        op(band)
        # Toggle the low bit of (f-1) mod 32 then add 1. This gives
        # f for h=0, f+1 for odd f and f-1 for even f when h=1.
        # Overflow reaches only a guard bit of the adjacent cell.
        op(0x18)
        dup("flags")
        op(add)
        push(11)
        op(shr)
        dup("keep")
        op(band)
        dup("pack")
        op(mul)
        # Only the high 8 bytes are live. The 24-byte overlap is
        # inside the group already consumed, even on the first store.
        if looped:
            dup("dst")
            if i:
                push(8 * i)
                op(add)
            op(store)
        else:
            put(8 * i)
        assert h == len(fixed)
    if looped:
        # Stack top [dst, maskptr, srcptr] returns in the same order.
        # Advance dst by 32, maskptr by -8 and srcptr by 512. The
        # termination condition depends only on srcptr and 24+4*512.
        swap(2)
        push(32)
        op(add)
        swap(1)
        push(8)
        swap(1)
        op(sub)
        swap(1)
        swap(2)
        push(512)
        op(add)
        push(2072)
        dup(2)
        op(0x18)
        push(loop)
        op(0x57)  # JUMPI
        assert h == len(fixed)
    push(128)
    push(0)
if level != "65":
    op(ret)
assert len(code) <= 24576, len(code)
print(
    "// SPDX-License-Identifier: MIT\n// Copyright (C) 2026 - ZKNOX\n// Generated by pythonref/ntt_mont/gen_matrix65.py.\npragma solidity ^0.8.25;"
)
name = "MATRIX" + level
print("bytes constant " + name + '_CODE = hex"' + code.hex() + '";')


# Choose the minimum match length separately for each kernel to
# balance constructor loop cost against the unoptimized initcode limit.
threshold = 5 if level == "87" else 7
print("bytes constant " + name + '_PACKED = hex"' + pack(code, threshold).hex() + '";')
print("bytes32 constant " + name + "_HASH = 0x" + keccak(bytes(code)).hex() + ";")
print("uint256 constant " + name + "_SIZE = " + str(len(code)) + ";")

print(f"uint256 constant {name}_PHASE_END = {phase_end};")


def matrix_seed(code):
    # Byte-for-byte reconstruction of the image from the same four
    # position lists used by the Verity constructor. Keep the final
    # eight irregular groups and the rest of the schedule verbatim.
    keys = [2,15,27,39,51,63,78,91,103,115,127,139]
    splits = [8,21,33,45,57,69,84,97,109,121,133,145]
    outputs = [165,196,222,251]
    roots = [171,187,200,216,226,242]
    template = bytearray(code[109:363])
    for off in roots:
        template[off:off+3] = bytes(3)
    factors = bytearray()
    for i in range(56):
        block = code[109+254*i:363+254*i]
        check = bytearray(template)
        for offsets, step in [(keys, 16*i-32*(i % 2)), (splits, 64*i), (outputs, 32*i)]:
            for off in offsets:
                assert check[off-1] == 0x61
                v = int.from_bytes(check[off:off+2], "big") - step
                check[off:off+2] = v.to_bytes(2, "big")
        for off in roots:
            factors.extend(block[off:off+3])
            check[off:off+3] = block[off:off+3]
        assert check == block, i
    return code[:109] + template + factors + code[109+254*56:]


if level == "65":
    seed = matrix_seed(code)
    print('bytes constant MATRIX65_SEED = hex"' + pack(seed, 32).hex() + '";')
    print("bytes32 constant MATRIX65_SEED_HASH = 0x" + keccak(bytes(seed)).hex() + ";")
    print(f"uint256 constant MATRIX65_SEED_SIZE = {len(seed)};")
