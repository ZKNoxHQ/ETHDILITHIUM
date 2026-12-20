"""Generate a one-row ML-DSA product with fixed positions for the operands
of the 64 small inverse transforms. The code reads calldata, forms a 2 KiB
phase row at offset 24 and applies hints in place. The left padding permits
a full store for every 64-bit lane. Each kernel returns packed bytes at 0,
192 for ML-DSA-44 and 128 for the other levels. No external calls or jumps.
All levels read 3080-byte split slots and use biased terminal words.
"""

from pathlib import Path
import sys
import re
from eth_utils import keccak
from pack_kernel import pack, pack_creation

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
base = cols * 3080
# EIP-170 limits the number of constants we can materialize with PUSH.
# Keeping block 1 forces spills during block 0. At level 87 we reserve
# stack slots for shared multiplication constants instead of live blocks.
kept = 0 if level == "87" else 2
code = bytearray()
h = 0
fixed = {}
constants = {}


def op(*items):
    global h
    for x in items:
        assert x in [
            0x50, 0x51, 4, 9, 0x17, 0x18, 0x19, 0x1A, 0x1B, add, mul, sub, mod, band, shr, load, store, ret
        ]
        code.append(x)
        h -= 0 if x in (0x51, 0x19, load) else 2 if x in (9, store, ret) else 1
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
    # The upper 64 bits may overlap the preceding pair. Multiplication,
    # addition and subtraction preserve congruence modulo 2**192.
    # DLN02 discards the entire overlap after accumulation.
    push(j * 3080 + n * 48 + 24 * odd, 2 if n >= 2 else 0)
    op(load, mul)


def group(n):
    # The first 62 groups share one template. Padding nonzero PUSH1
    # immediates to PUSH2 costs no execution gas. Keep the final two
    # groups literal so their two zero addresses still use PUSH0.
    width = 19 if n >= 2 else 0
    if level == "87":
        # The two lane-index bits are transposed through the inverse.
        # Pair y0 with y2 and y1 with y3 so ADD and SUB consume E,O
        # without an intervening SWAP, including on unrestricted rows.
        dup("q")
        for odd in (1, 0):
            product(n, cols-1, odd)
            dup("DOFFE")
            op(sub)
            for j in range(cols-1):
                product(n, j, odd)
                op(add)
            dup("DLN02")
            op(band)
        p1, p2, p3 = [
            (x >> (32 * (n % 4))) & const("DMP") for x in words[96 + 3 * (n // 4) : 99 + 3 * (n // 4)]
        ]
        dup("q")
        dup(3)
        dup(3)
        op(add)
        # [q, o, e, q, s]. Complete the even pair.
        dup("q")
        dup(2)
        dup("K0")
        op(mul,mod)
        push(32 * n + 24, 2 if n >= 2 else 0)
        op(store)
        push(p2,width)
        op(mul,mod)
        push(32 * n + 16, 2 if n >= 2 else 0)
        op(store)
        # [q, o, e]. Consume both accumulators directly.
        dup("DBIAS")
        op(add,sub)
        dup("q")
        dup(2)
        push(p1,width)
        op(mul)
        dup("shift128")
        op(shr,mod)
        push(32 * n + 8, 2 if n >= 2 else 0)
        op(store)
        push(p3,width)
        op(mul)
        dup("shift128")
        op(shr,mod)
        push(32 * n, 2 if n >= 2 else 0)
        op(store)
        return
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
    push(32 * n + 24, 2 if n >= 2 else 0)
    op(store)
    dup("q")
    dup(4)
    push(p1, width)
    op(mul)
    dup("shift128")
    op(shr, mod)
    push(32 * n + 16, 2 if n >= 2 else 0)
    op(store)
    push(p2, width)
    op(mul)
    op(mod)
    push(32 * n + 8, 2 if n >= 2 else 0)
    op(store)
    push(p3, width)
    op(mul)
    dup("shift128")
    op(shr)
    op(mod)
    push(32 * n, 2 if n >= 2 else 0)
    op(store)


assert const("DOFFO") == const("DOFFE") << 32
# Keep the two shifts per group in one register at every level.
reg("shift128", 128)
reg("DBIAS", const("DBIAS"))
reg("K0", K0)
reg("q", Q)
for k in ("DLN02", "DOFFE", "DME"):
    reg(k, const(k))
HEADER = len(code)
for n in reversed(range(64)):
    group(n)
    if level == "65" and n >= 2:
        assert HEADER == 111 and len(code) == HEADER + 252 * (64-n)
    assert h == len(fixed)
# The 64 packed results now live in bytes [24, 2072). Transform each block of
# eight, then each column. Registers from the first stage can stay buried.
U = 2**256 - 1
lanes = sum(1 << (64 * i) for i in range(4))
phase_bias = ((1 << 64) - (1 << 33)) * lanes
# Move the bias for output 0 through its odd multiplier. This equality
# in the EVM word ring covers arbitrary inputs, including lane carries.
phase_zero = (phase_bias * pow(0xFF00000200801C07, -1, 1 << 256)) & U
assert (phase_zero * 0xFF00000200801C07) & U == phase_bias
if kept:
    # Use immediate constants in the inverse, including the 8q
    # lift that matches the separate 6q and 2q offsets in live blocks.
    reg("lift8", 8 * Q * lanes)
    reg("lift6", 6 * Q * lanes)
    reg("lift12", 12 * Q * lanes)
    reg("max", U)
    reg("lift2", 2 * Q * lanes)
    reg("lo", 0xFFFFFFFF * lanes)
    reg("Qshift", Q << 192)
    reg("hi", U ^ (0xFFFFFFFF * lanes))
else:
    # The odd terminal difference can reuse the 6q lift. Keep this
    # constant close enough for both the initial sums and final pairs.
    reg("lift16", 16 * Q * lanes)
    push(0)
    op(0x19)
    live("max")
    reg("lift6", 6 * Q * lanes)
    reg("lo", 0xFFFFFFFF * lanes)
    dup("lo")
    op(0x19)
    live("hi")
    reg("Qshift", Q << 192)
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
    if block >= kept and k == tw[0]:
        dup("root")
    else:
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
            if next_lift >= 80:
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
inverse_start = len(code)
for block in reversed(range(8)):
    offset = 24 + block * 256
    w, t = words[80 + 2 * block : 82 + 2 * block]
    tw = [(x >> (64 * i)) & (2**64 - 1) for x, n in ((w, 3), (t, 4)) for i in range(n)]
    # First-stage lifts for 87 are (16,0,6,0)q in every block.
    # Their 22q total cancels in each difference of block sums.
    # Signed second differences are consumed in pairs.
    # The other levels use four unsigned lifts and keep two blocks.
    assert 2048 * Q > 2**32 and 2050 * 106 * Q < 2**64 // Q
    if block >= kept:
        # Put the shared root below the modulus in block zero so the
        # retained sum can replace the root with a single SWAP3.
        if not block:
            reg("root", tw[0])
        dup("max")
        fixed["outer_max"] = fixed["max"]
        live("max")
        if block:
            reg("root", tw[0])

    def left(i):
        fetch(f"x{i}", offset + 64 * i)
        if not kept:
            if i & 1:
                return
            dup("lift16" if i == 0 else "lift6")
        elif i == 0 and block == 0:
            push(92 * Q * lanes)
        else:
            dup(("lift12", "lift2", "lift6", "lift2")[i])
        op(add)
    def right(i):
        fetch(f"y{i}", offset + 64 * i + 32)
    def difference(x, y, result, k, *, lift=False, next_lift=False):
        # Leave both operands on the stack for a later ADD.
        dup("max")
        dup(1 + len(stack) - stack.index(y))
        if lift:
            dup("lift2")
        dup(2 + int(lift) + len(stack) - stack.index(x))
        if lift:
            op(add)
        op(sub)
        twiddle(k)
        if next_lift:
            dup("lift2")
            op(add)
        stack.append(result)
    def sum_pair(x, y, result):
        take(x)
        assert stack[-1] == y
        op(add)
        stack[-1] = result
    def write(i):
        assert stack[-1] == i
        stack.pop()
        put(offset + 32 * i)
    if block >= kept:
        # Fuse two weighted differences x,y with the next butterfly:
        # recover a*x + b*y and (a*c)*x + (-b*c)*y independently.
        # The dot prefix has already reduced every lane modulo Q, even
        # on noncanonical key words. For levels 44 and 65 the second
        # difference is positive. For 87, treat packed subtractions
        # as signed lane sums modulo 2**256. In each fused product,
        # 5Q < x < 98Q and -Q < y < 8Q. The carry can be negative.
        # Inverse87.signedPair proves recovery for all three pairs
        # with carry in [-Q,106Q]. For either schedule the rounding
        # margin exceeds 2**32 and stays below 2**64/Q.
        # All three reductions agree modulo Q with the scalar inverse.
        # The unreduced terminal phases can differ by a rounding error.

        def root(k):
            return (k * Q) >> 64
        def coeff(k):
            return (((k % Q) << 64) + Q - 1) // Q + 2048
        assert all(coeff(root(k)) == k for k in tw)
        assert 2050 * 106 * Q < 2**64 // Q
        def recover():
            dup("hi")
            op(band)
            dup("Qshift")
            op(9)
            dup("lo")
            op(band)
        def pair(i):
            # At 87 keep the three sums and the last two originals
            # below both pairs of products.
            if kept:
                left(i)
                left(i + 1)
            elif not i:
                for j in range(4):
                    left(j)
                # Keep the fourth pair intact below the products.
                # Its sum will consume both originals with one ADD.
                right(3)
            for k in (0, 1):
                if k:
                    dup("max")
                if not kept and i + k == 3:
                    # [s0,s1,s2,x3,y3,3,1,d2,max]
                    dup(5)
                    dup(7)
                    op(sub)
                    continue
                right(i + k)
                depth = (3 if kept else 6) + k
                dup(depth)
                dup(2)
                op(add)
                swap(depth)
                op(sub)
            if kept:
                del stack[-4:]
            elif i:
                del stack[-1]
                stack[2] = "s2"
            else:
                del stack[-2:]
                stack[i:i+2] = [f"s{i}", f"s{i+1}"]
            a, b, c = root(tw[3 + i]), root(tw[4 + i]), root(tw[1 + i // 2])
            dup("max")
            dup(4)
            push(coeff(a * c))
            op(mul)
            dup(3)
            push(coeff(-b * c))
            op(mul, add)
            recover()
            swap(3)
            push(coeff(a))
            op(mul)
            swap(1)
            push(coeff(b))
            op(mul, add)
            recover()
            # Combine the two canonical products under one lift.
            # The other levels need 8q here so block 1 retains 6q
            # and 2q, keeping the difference of sums above q.
            if not i:
                dup("lift8" if kept else "lift6")
                op(add)
            if kept:
                stack.extend((f"s{i}", f"s{i+1}"))
            stack.extend((3 + 2 * i, 1 + 2 * i))
        pair(0)
        pair(2)
        # Pair the two products of columns 3 and 7 before columns
        # 1 and 5. Each difference goes straight to memory, then
        # ADD consumes the adjacent operands. At 87 SWAP3 alone
        # makes both pairs adjacent above the untouched summands.
        if kept:
            assert stack == ["s0", "s1", 3, 1, "s2", "s3", 7, 5]
            schedule = ((3, (3, 5)), (1, (2,)))
        else:
            assert stack == ["s0", "s1", "s2", "x3", "y3", 3, 1, 7, 5]
            schedule = ((3, (3,)), (1, ()))
        for n, moves in schedule:
            for depth in moves:
                swap(depth)
                stack[-1], stack[-depth - 1] = stack[-depth - 1], stack[-1]
            assert stack[-2:] == [n + 4, n]
            dup("max")
            if n == 3 and not kept:
                # The extra live word puts 6q at DUP16. Subtract it
                # from the right term first. The EVM word ring gives
                # left - (right - 6q) = (left + 6q) - right.
                dup("lift6")
                dup(4)
                op(sub)
                dup(3)
            else:
                dup(3)
                if n == 3:
                    dup("lift2")
                    dup(4)
                    op(add)
                else:
                    dup(3)
            op(sub)
            twiddle(tw[0])
            put(offset + 32 * (n + 4))
            op(add)
            put(offset + 32 * n)
            del stack[-2:]
        if not kept:
            assert stack[-2:] == ["x3", "y3"]
            op(add)
            stack[-2:] = ["s3"]
        assert stack == ["s0", "s1", "s2", "s3"], stack
        # Leave all four sums in place. The last two differences
        # feed columns 2 and 6, then the original sums feed 0 and 4.
        dup("max")
        dup(4)
        dup(6)
        op(sub)
        dup(3)
        dup(5)
        op(sub)
        a, b, c = root(tw[1]), root(tw[2]), root(tw[0])
        dup("max")
        dup(3)
        push(coeff(a * c))
        op(mul)
        dup(3)
        push(coeff(-b * c))
        op(mul, add)
        recover()
        put(offset + 32 * 6)
        push(coeff(b))
        op(mul)
        swap(1)
        push(coeff(a))
        op(mul, add)
        recover()
        put(offset + 32 * 2)
        op(add)
        swap(2)
        op(add)
        if block:
            dup(1)
            dup(3)
            op(add)
            put(offset)
            op(sub, mul)
            recover()
            put(offset + 32 * 4)
        else:
            # [root, max, ss1, ss0] -> [root, max, difference, sum].
            # SWAP3 leaves [sum, max, difference, root] so MUL and
            # recovery consume their operands directly.
            dup(2)
            dup(2)
            op(sub)
            swap(2)
            op(add)
            swap(3)
            op(mul)
            recover()
            fixed["kept00"] = h - 2
            fixed["kept04"] = h - 1
        stack.clear()
        del fixed["root"]
        fixed["max"] = fixed.pop("outer_max")
        assert h == len(fixed), (h, len(fixed))
        continue
    if block < kept:
        # Fold the last twiddles into the second layer. The kept
        # blocks use one swap per sum. Block 0 exchanges columns 0 and 1 with 4 and 5.
        def keep(i):
            if not block and i in (0, 1):
                # Form the sum first. The difference consumes the
                # two originals and the modulus reserved below them.
                depth = len(stack) - stack.index(i)
                assert stack[-1] == i + 4
                dup(1)
                dup(depth + 1)
                op(add)
                swap(depth)
                op(sub)
                push(tw[0])
                op(mul)
                if i:
                    dup("hi")
                    op(band)
                    dup("Qshift")
                    op(9)
                    dup("lo")
                    op(band)
                    assert stack[-2] == "mod1"
                    stack[-2:] = ["kept05"]
                else:
                    # The operands are already on the stack, including
                    # four constants. Consume them on last use.
                    op(band, 9, band)
                    assert stack[-5:-1] == ["lo", "max", "Qshift", "hi"]
                    stack[-5:] = ["kept04"]
                stack[stack.index(i)] = f"kept0{i}"
                return
            if not block and i == 3:
                # Duplicate the deeper operand first to stay within
                # DUP16. Reversing the subtraction is exact when we
                # also negate the following multiplier modulo 2**256.
                depth = len(stack) - stack.index(i)
                assert depth == 15 and stack[-1] == 7
                dup("max")
                dup(depth + 1)
                dup(3)
                op(sub)
                twiddle((-tw[0]) & U)
                swap(depth)
                op(add)
                stack[-depth] = "kept07"
                stack[-1] = "kept03"
                return
            butterfly(i, i + 4, f"kept{block}{i}", f"kept{block}{i + 4}",
                      tw[0], 2 if block and i >= 2 else 0)
        left(0)
        right(0)
        butterfly("x0", "y0", "s0", "d0", tw[3], next_lift=6 if block else 86)
        left(1)
        right(1)
        difference("x1", "y1", "d1", tw[4])
        butterfly("d0", "d1", 1, 3, tw[1], next_lift=0 if block else 80)
        sum_pair("x1", "y1", "s1")
        butterfly("s0", "s1", 0, 2, tw[1], next_lift=0 if block else 80)
        left(2)
        right(2)
        butterfly("x2", "y2", "s2", "d2", tw[5], next_lift=2)
        left(3)
        if not block:
            # Cache the repeated 32-byte literals through the final twiddles.
            for label in ("lo", "max", "Qshift", "hi"):
                dup(label)
                stack.append(label)
                fixed[label] = h - 1
        right(3)
        if not block:
            dup("max")
            stack.append("mod1")
        difference("x3", "y3", "d3", tw[6])
        difference("d2", "d3", 7, tw[2])
        keep(3)
        sum_pair("d2", "d3", 5)
        keep(1)
        sum_pair("x3", "y3", "s3")
        difference("s2", "s3", 6, tw[2])
        keep(2)
        sum_pair("s2", "s3", 4)
        keep(0)
        order = reversed(range(8)) if block else (7, 6, 1, 0, 3, 2, 5, 4)
        assert stack[-8:] == [f"kept{block}{i}" for i in order]
        assert h == len(fixed) + len(stack)
        continue
    raise AssertionError("unhandled inverse block")

# Exact signed products in the same order as the last octet of the
# Solidity inverse. Each y goes to its own Q0.64 output slot.
# This order needs just five swaps to assemble both blocks at level 65.
columns = (4, 3, 1, 6, 0, 2, 5, 7)
a, b = 0x525C176120194411, 0x1FFBFFBFF7FE7FB0
c, d = 0x7FA4B82EC240328, 0x3FFFFF7FDFF90
e, f = 0x63421CC0ABF17B07, 0x3FFBFF7FE7FAFEF0
assert b + d == f - b
saved = ()
if level == "87":
    # Verify the rounded coefficients after expanding the shared
    # products. The even two-term pairs share their off-diagonal.
    # The odd rows select one of six distinct factors for each input.
    unit = 1 << 64
    shared = 0x668CF871024FB1E8
    for t in (0xFF00000200801C07, 0x16D1F44F6FF35E0, shared,
              shared + 0x200200400C02809, shared + 0x200200400C02808,
              a - c + b + d, a - c - b - d, a + b, a - b,
              a + e + f - b, a + e - f + b):
        r = (t * Q + unit//2) // unit
        assert 0 <= t < unit and abs(t * Q - r * unit) <= Q
    # Replace repeated PUSH8 by DUPn in the final column pass. The
    # coefficients with the fewest live operands sit deepest.
    # The first block no longer needs its extra 80q. After cancelling
    # the common lifts, the all-positive sum is in [0,64q). Each
    # signed dot uses one input of width 32q, two of width 16q, or
    # four of width 8q. Thus sum(abs(x_i)) <= 64q in every phase.
    # With B=2^64 and 0 <= t_i < B, each signed carry is in
    # [-64q,64q]. Each rounded t_i has error at most one unit.
    # Inverse87.terminalTerm and terminalCarry bound the combined
    # phase error by 128q+1, within the existing cell tolerance.
    saved = (
        e, b, c, d, f, a, phase_bias,
        0x16D1F44F6FF35E0, phase_zero, 0xFF00000200801C07,
        0x200200400C02808,
    )
    for value in saved:
        reg(value, value)


def factor_word(value):
    if value in saved:
        dup(h - fixed[value])
    else:
        push(value)


for col in ((0, 3, 2, 4, 1, 5, 6, 7) if saved else columns):
    if saved and col in (3, 2):
        # Delay the last two constant registers until the two deepest
        # outputs are consumed. Each remaining output stays within DUP16.
        value = 0x200200400C02809 if col == 3 else 0x668CF871024FB1E8
        reg(value, value)
        saved += (value,)

    def offset(i):
        return 24 + 32 * col + 256 * i

    def left_on_top(i, right):
        # The right input is already on the stack. The difference
        # replaces it, and ADD consumes the two original inputs.
        j = stack.index(right)
        depth = len(stack) - j
        dup(depth)
        dup(2)
        op(sub)
        swap(depth)
        op(add)
        stack[j] = f"d{i}"
        stack[-1] = f"s{i}"
    def copy_pair(left, right, operation, name):
        pick(right)
        dup(len(stack) - stack.index(left) + 1)
        op(operation)
        stack.append(name)
    # In columns 5 and 7 the kept operands are adjacent with x on
    # top. Consume them directly without another SWAP1.
    y = f"kept1{col}"
    x = f"kept0{col}"
    if not kept:
        if x in fixed:
            dup(x)
            stack.append(x)
            fetch(y, offset(1))
        else:
            fetch(y, offset(1))
            fetch(x, offset(0))
    # In column 6, d0 and then p0 can use the deep y slot. Leave
    # kept07 in place until the very last use of p0. This needs one
    # SWAP instead of moving both words before the first butterfly.
    delayed = bool(kept) and col == 6
    if kept and col >= 4:
        assert stack[-1] == x
        factor_word(80 * Q * lanes)
        op(add)
        if stack[-2] != y and not delayed:
            swap(1)
            stack[-2], stack[-1] = stack[-1], stack[-2]
    if stack[-1] == x:
        assert stack[-2] == y or delayed
        left_on_top(0, y)
    else:
        assert stack[-2] == x
        butterfly(x, y, "s0", "d0", diff_first=True)
    # Feed the column in the order 0, 1, 3, 5, 4, 6, 2, 7. Preserve both
    # operands of the fourth butterfly until the two r terms have
    # been consumed. This schedule saves six swaps per column.
    fetch("y1", offset(3))
    fetch("y2", offset(5))
    fetch("x2", offset(4))
    # Reserve the phase bias for output 4 below x3. It remains
    # accessible throughout the shared term in outputs 2 and 6.
    factor_word(phase_bias)
    stack.append("bias")
    fetch("x3", offset(6))
    fetch("x1", offset(2))
    left_on_top(1, "y1")
    fetch("y3", offset(7))
    # Keep x2 and y2 adjacent below the sums. After outputs 0
    # and 4, their difference can consume both without a SWAP.
    copy_pair("x2", "y2", add, "s2")
    copy_pair("x3", "y3", add, "s3")
    copy_pair("s0", "s1", sub, "r0")
    copy_pair("s2", "s3", sub, "r1")
    # R = (r0 + r1) * k. Consume r0 first so R and r1 are adjacent.
    copy_pair("r0", "r1", add, "R")
    # Outputs 2 and 6 have R in common. Add the entire 256-bit
    # terminal bias here, preserving carries between packed lanes.
    factor_word(0x668CF871024FB1E8)
    op(mul)
    pick("bias")
    op(add)
    take("r0")
    factor_word(0x200200400C02809)
    op(mul)
    dup(3)
    op(add)
    put(offset(2))
    assert stack[-2:] == ["R", "r1"]
    factor_word(0x200200400C02808)
    op(mul, add)
    put(offset(6))
    del stack[-2:]
    # ss1 = s2 + s3. Use the still live x3 and y3 for d3.
    assert stack[-2:] == ["s2", "s3"]
    op(add)
    stack[-2:] = ["ss1"]
    take("x3")
    assert stack[-1] == "y3"
    op(sub)
    stack[-1] = "d3"
    butterfly("d0", "d3", "p0", "b0")
    take("s0")
    assert stack[-1] == "s1"
    op(add)
    stack[-1] = "ss0"
    if delayed:
        assert stack[-8] == "kept07"
    else:
        assert stack[-8] == "p0"
    assert stack[-7:] == ["b0", "d1", "y2", "x2", "bias", "ss1", "ss0"]
    # The all-positive sum alone needs removal of the shared lifts.
    copy_pair("ss0", "ss1", add, "sum")
    take("sum")
    common = (22, 8 if kept else 6)[col] if col < 2 else 0
    lift = (80 if kept else 0) + 8 * common
    factor_word((phase_zero - lift * Q * lanes) & U)
    op(add)
    factor_word(0xFF00000200801C07)
    op(mul)
    put(offset(0))
    op(sub)
    factor_word(0x16D1F44F6FF35E0)
    op(mul)
    op(add)
    put(offset(4))
    del stack[-3:]
    # Factor both pairs of odd outputs, with arithmetic modulo 2**256.
    op(sub)
    stack[-2:] = ["d2"]
    butterfly("d1", "d2", "p1", "b1")
    # Load b before the difference so DUP16 reaches the register.
    # This leaves room to share c across all eight columns as well.
    if saved:
        factor_word(b)
        stack.append("scale")
        copy_pair("b0", "b1", sub, "V")
        stack.remove("scale")
    else:
        copy_pair("b0", "b1", sub, "V")
        factor_word(b)
    op(mul)
    copy_pair("p0", "p1", add, "U")
    # U enters all four odd outputs with coefficient +1.
    factor_word(a)
    op(mul)
    factor_word(phase_bias)
    op(add)
    assert stack[-6:] == ["kept07" if delayed else "p0", "b0", "p1", "b1", "V", "U"]
    # y1 = d * b0 + V, z1 = f * b1 + V.
    swap(4)
    factor_word(d)
    op(mul)
    dup(2)
    op(add)
    swap(2)
    factor_word(f)
    op(mul, add)
    # [p0, U, p1, y1, z1]. Form y0 = U - c * p0.
    swap(4)
    if delayed:
        idx = stack.index("p0")
        # These six symbolic names now stand for five live words.
        swap(len(stack) - idx - 2)
        stack[idx] = "kept07"
    factor_word(c)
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
    factor_word(e)
    op(mul, add)
    dup(1)
    dup(3)
    op(add)
    put(offset(3))
    op(sub)
    put(offset(5))
    del stack[-6:]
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
if level == "44":
    # The 32-bit truncation and a possible carry still leave strict
    # separation from all nonzero boundaries. Residue 0 maps to cell 87.
    assert literal("PHASE_BIAS44") == ((1 << 64) // 88 - (1 << 33)) * lanes
    assert (2**33 + 2**32 + 2**30 + 2) * 88 * Q < 2**64
    # Four 64-bit lanes, each with a pair of seven-bit cells. Place
    # their low bits at 32 and 8. This 24-bit distance matches the
    # three output bytes per quartet, so the two quartets can share
    # each packing product without overlapping in the high 48 bits.
    offsets = [32 + 64 * (i % 4) - 24 * (i // 4) for i in range(8)]
    flags = sum(1 << shift for shift in offsets)
    spread = sum(1 << (shift - i) for i, shift in enumerate(offsets))
    for bits in range(256):
        target = sum(((bits >> i) & 1) << shift for i, shift in enumerate(offsets))
        assert ((bits * spread) & (flags)) == target
    reg("lo32", 0xFFFFFFFF * lanes)
    reg("hi7", 127 * lanes << 32)
    reg("lo7", 127 * lanes << 8)
    # Split the six significant bits of every coefficient at byte
    # boundaries. Group 1 supplies the middle byte of each quartet,
    # group 0 supplies the two outer bytes.
    masks = [0, 0]
    shifts = [set(), set()]
    targets = [0, 0]
    for i, lane in enumerate(offsets):
        for j in range(6):
            pos = lane + 1 + j
            byte, bit = divmod(6 * i + j, 8)
            dest = 248 - 8 * byte + bit
            group = int(byte % 3 == 1)
            masks[group] |= 1 << pos
            shifts[group].add(dest - pos)
            targets[group] |= 1 << dest
    assert sum(targets) == ((1 << 48) - 1) << 208
    for i, mask in enumerate(masks):
        k = sum(1 << shift for shift in shifts[i])
        # Every basis bit reaches its designated position. With all
        # inputs high the discarded low parts cannot carry into bit 208.
        assert (mask * k & U) >> 208 == targets[i] >> 208
        assert sum((mask << shift) % (1 << 208) for shift in shifts[i]) < 1 << 208
        for bit in range(256):
            if mask >> bit & 1:
                assert ((k << bit & U) >> 208).bit_count() == 1
        reg("mask" + str(i), mask)
        reg("mult" + str(i), k)
    # A wrapped value contributes 44 in the six-bit output. Scatter
    # every wrap flag directly to those packed bits with a third
    # multiplication. Check each single flag and the discarded carry
    # bound so the upper 48 output bits combine without interference.
    wraps = set()
    for i, lane in enumerate(offsets):
        v = int.from_bytes((44 << (6*i)).to_bytes(6, "little"), "big")
        wraps.update(208 + bit - lane - 7 for bit in range(48) if v >> bit & 1)
    wrap = sum(1 << shift for shift in wraps)
    for i, lane in enumerate(offsets):
        assert (wrap << (lane+7) & U) >> 208 == int.from_bytes((44 << (6*i)).to_bytes(6, "little"), "big")
    assert sum((wrap << (lane+7)) % (1 << 208) for lane in offsets) < 1 << 208
    reg("wrap", wrap)
    reg("128", 128 * flags)
    reg("40", 40 * flags)
    # Keep the byte source and both hint constants above the pack
    # masks. Consume each on its final use, in the last octet.
    reg("flags", flags)
    reg("S", spread)
    push(base)
    op(load)
    live("h")
    for i in range(32):
        if i != 31:
            dup("h")
        push(31 - i)
        op(0x1A)
        if i != 31:
            dup("S")
        op(mul)
        dup("flags")
        op(band)
        for j in range(2):
            # Load four bytes early to place high halves in the low mask.
            push(20 + 64 * i + 32 * j)
            op(0x51)
            dup("lo32")
            op(band)
            push(88)
            op(mul)
            if j:
                push(24)
                op(shr)
            dup("lo7" if j else "hi7")
            op(band)
        # v = (((f-1) mod 88) XOR hint) + 1 in [1, 88]. Only v=88
        # sets bit 7 of v+40. XOR its packed correction after encoding.
        op(add, 0x18)
        if i != 31:
            dup("flags")
        else:
            for name in ("h", "S", "flags"):
                del fixed[name]
        op(add)
        if i == 31:
            # Combine the packed bytes first. Place them below the
            # three final correction constants, replacing mult1.
            for j in range(2):
                dup(1 + j)
                dup("mask" + str(j))
                op(band)
                dup("mult" + str(j))
                op(mul)
            op(0x18)
            swap(5)
            op(0x50, add, band, mul, 0x18)
            put(6 * i)
            for name in ("40", "128", "wrap", "mult1"):
                del fixed[name]
            assert h == len(fixed)
            continue
        dup(1)
        dup("40")
        op(add)
        dup("128")
        op(band)
        dup("wrap")
        op(mul)
        # [v, correction]. Keep v under the correction. SWAP2
        # brings it back for the second multiplication.
        for j in range(2):
            if j == 0:
                dup(2)
            else:
                swap(2)
            dup("mask" + str(j))
            op(band)
            dup("mult" + str(j))
            op(mul)
        # Products cover disjoint bits in the high 48-bit window.
        op(0x18, 0x18)
        put(6 * i)
        assert h == len(fixed)
    push(192)
    push(0)
    op(ret)
else:
    # Verity generates the terminal block over the 64 pre-biased words.
    # The hint is in the first unused key header at the end of the splits.
    filename = "phase87.hex" if level == "87" else "phase.hex"
    tail = bytes.fromhex((SRC.parent / "verity/generated" / filename).read_text())
    assert phase_end == len(code) and tail.endswith(bytes.fromhex("60805ff3"))
    code.extend(tail)
if level == "87":
    # The emitter above is an independent byte-for-byte regression oracle.
    # Only the Lean image and link map feed the deployed level-87 contract.
    direct = SRC.parent / "verity/generated"
    runtime = bytearray.fromhex((direct / "matrix87.hex").read_text())
    layout = tuple(map(int, (direct / "matrix87.map").read_text().split()))
    if runtime != code or layout != (inverse_start, phase_end):
        raise ValueError("Direct87 disagrees with the Python reference or its offsets")
    code = runtime
    inverse_start, phase_end = layout
assert len(code) <= 24576, len(code)
print(
    "// SPDX-License-Identifier: MIT\n// Copyright (C) 2026 - ZKNOX\n// Generated by pythonref/ntt_mont/gen_matrix65.py.\npragma solidity ^0.8.25;"
)
if level == "87":
    print("// Runtime assembled by verity/Direct87.lean")
name = "MATRIX" + level
print("bytes constant " + name + '_CODE = hex"' + code.hex() + '";')


# Retain the legacy full-image encoding. Only SEED is used at creation.
packed = pack(code, 7)
print("bytes constant " + name + '_PACKED = hex"' + packed.hex() + '";')
print("bytes32 constant " + name + "_HASH = 0x" + keccak(bytes(code)).hex() + ";")
print("uint256 constant " + name + "_SIZE = " + str(len(code)) + ";")

print(f"uint256 constant {name}_PHASE_END = {phase_end};")


def matrix_seed(code):
    # Byte-for-byte reconstruction of the image from the same four
    # position lists used by the Verity constructor. Keep the final
    # two irregular groups verbatim, then fold the regular inverse blocks.
    # Identify the address and twiddle positions from the actual
    # instructions, independently of the offsets in the Lean emitter.
    stride = {"44": 228, "65": 252, "87": 299}[level]
    template = bytearray(code[HEADER:HEADER+stride])
    loads, outputs, roots = [], [], []
    pc = 0
    while pc < stride:
        op = template[pc]
        pc += 1
        if 0x60 <= op <= 0x7f:
            size = op - 0x5f
            if size == 19:
                roots.extend((pc, pc+16))
            if size == 2:
                assert template[pc+2] in (load, store)
                (loads if template[pc+2] == load else outputs).append(pc)
            pc += size
    assert pc == stride and len(roots) == 6 and len(outputs) == 4 and len(loads) == 4*cols
    keys, splits = loads[::2], loads[1::2]
    for off in roots:
        template[off:off+3] = bytes(3)
    factors = bytearray()
    for i in range(62):
        block = code[HEADER+stride*i:HEADER+stride*(i+1)]
        check = bytearray(template)
        for offsets, step in [(keys, 16*i-32*(i % 2)), (splits, 48*i), (outputs, 32*i)]:
            for off in offsets:
                assert check[off-1] == 0x61
                v = int.from_bytes(check[off:off+2], "big") - step
                check[off:off+2] = v.to_bytes(2, "big")
        for off in roots:
            factors.extend(block[off:off+3])
            check[off:off+3] = block[off:off+3]
        assert check == block, i
    # Interleave five 24-bit root pairs at a separation of 16 bytes,
    # matching the PUSH19 payloads. The final pair fits after the gap.
    packed = bytearray()
    for i in range(0, len(factors), 36):
        f = factors[i:i+36]
        packed.extend(b"".join(f[j:j+3] for j in range(0, 30, 6)))
        packed.append(0)
        packed.extend(b"".join(f[j:j+3] for j in range(3, 30, 6)))
        packed.extend(f[30:])
    # The first stored inverse block is a template for the following
    # five or six. Replace high address bytes and PUSH8 constants.
    start = HEADER + 62 * stride
    if level == "87":
        width, record = 327, 104
        addresses = (11, 17, 21, 27, 31, 35, 45, 115, 202, 207, 223, 228, 270, 302, 312, 324)
        roots = (2, 56, 67, 85, 96, 130, 141, 159, 170, 242, 253, 274, 285)
    else:
        width, record = 334, 104
        addresses = (11, 17, 23, 33, 103, 109, 115, 125, 209, 214, 231, 236, 277, 309, 319, 331)
        roots = (2, 44, 55, 73, 84, 136, 147, 165, 176, 249, 260, 281, 292)
    inverse_reserve = width - record
    src = inverse_start + width
    packed.extend((src - start).to_bytes(2, "big"))
    packed.extend(code[start:src])
    lanes = 6 if level == "87" else 5
    for lane in range(6, 6-lanes, -1):
        block = code[src:src+width]
        check = code[inverse_start:inverse_start+width]
        for j in addresses:
            assert check[j-1:j+1] == b"\x61\x07" and check[j+2] in (0x51, 0x52)
            check[j] = lane
        for j in roots:
            assert check[j-1] == 0x67
            check[j:j+8] = block[j:j+8]
            packed.extend(block[j:j+8])
        assert check == block, lane
        src += width
    # Leave space for the expansion of all inverse blocks in front of
    # the seed. No write can overrun a future 104-byte record.
    # The final packing loop advances its memory operands by a fixed
    # displacement. Keep the first regular entry and the irregular last
    # one. The constructor reconstructs the middle entries in place.
    if level == "44":
        width, count, rest = 59, 26, 60
        delta = (6 << 240) - (1 << 208) + (64 << 144) + (64 << 56)
    elif level == "87":
        # Paired corrections have different output lifetimes. Keep the
        # complete suffix in the seed, including its four-byte return.
        width, count, rest = 0, 0, 4
    else:
        width, count, rest = 43, 12, 43
        delta = (8 << 240) + sum(128 << (8 * (31-p)) for p in (5, 11, 18, 24))
        shifts = bytes.fromhex("031b0a1c061c021c021b0b1c071c031c011b0c1c081c041c")
    cut = len(code) - rest - width * count
    assert cut - width >= src
    check = code[cut-width:cut]
    for i in range(count):
        check[:32] = (int.from_bytes(check[:32], "big") + delta).to_bytes(32, "big")
        if level != "44":
            check[32:34] = shifts[2*i:2*i+2]
        assert check == code[cut+i*width:cut+(i+1)*width]
    reserve = 62 * stride + lanes * inverse_reserve + width * count
    seed = code[:HEADER] + template + packed + code[src:cut] + code[-rest:]
    # The eight columns use the same low byte for every memory operand.
    # Three offsets per column account for variable-length instructions
    # and phase constants. The final addresses are relative to the end.
    directory = bytearray()
    for col in range(8):
        x = 24 + 32*col
        lo = seed.index(bytes((0x61, 3, x, 0x51, 0x61, 5, x, 0x51, 0x61, 4, x, 0x51)))
        hi = seed.index(bytes((0x61, 5, x, 0x52)), lo) + 4
        if level == "87":
            mid = seed.index(bytes((0x61, 2, x, 0x52)), lo) + 2
            fields = ((2, 6, 10, 15, 19, 28), (0, 7), (69, 61, 22, 17, 7, 2))
        else:
            mid = seed.index(bytes((0x61, 6, x, 0x51)), lo) + 2
            fields = ((2, 6, 10), (0, 4, 13, 57, 72, 132, 148), (30, 25, 7, 2))
        for base, sign, offsets in zip((lo, mid, hi), (1, 1, -1), fields):
            directory.extend(base.to_bytes(2, "big"))
            for k in offsets:
                pos = base + sign*k
                assert lo <= pos < hi and seed[pos] == x and seed[pos+1] in (0x51, 0x52)
                assert seed[pos-1] == 0x60 or seed[pos-2] == 0x61
                seed[pos] = 0
    return seed + directory, reserve


seed, block_bytes = matrix_seed(code)
print(f"uint256 constant {name}_BLOCK_BYTES = {block_bytes};")
print(f'bytes constant {name}_SEED = hex"' + pack_creation(seed, overhead=180).hex() + '";')
print(f"bytes32 constant {name}_SEED_HASH = 0x" + keccak(bytes(seed)).hex() + ";")
print(f"uint256 constant {name}_SEED_SIZE = {len(seed)};")
