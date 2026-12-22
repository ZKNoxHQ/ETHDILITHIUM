"""Generate four schedules of the same unrolled forward NTT.
All three ML-DSA levels use an in-place
stack schedule and descending, overlapping stores for the split output.
Mode 0 is the legacy kernel. Mode 1 is an unrestricted test oracle. Mode 2
evaluates the negative roots directly on bounded ML-DSA inputs. Mode 3
uses the same bounds with a specialized stack schedule for the fused ML-DSA-65
kernel. The three standalone kernels are unchanged.
Calldata contains 64 packed words. Return 128 words, in even/odd split order.
The generator mirrors nttFwMontPackedDotTb. The local EVM stack model
tracks the operands consumed by DUP/SWAP and checks the boundary between
octets. Calldata and memory accesses have constant offsets. The generated
runtime contains no jump, storage access, external call or dynamic offset.
"""

from pathlib import Path
import re
from eth_utils import keccak
from pack_kernel import pack

SRC = Path(__file__).resolve().parents[2] / "src"
table = (SRC / "ZKNOX_NTT_dilithium_dot.sol").read_text()
hexdata = re.search(r'bytes constant _TW_DOT =\s*hex"([0-9a-f]+)"', table).group(1)
words = [int(hexdata[i : i + 64], 16) for i in range(0, len(hexdata), 64)]
assert len(words) == 144


def const(k):
    return int(re.search(r"constant _" + k + r"\s*=\s*(0x[0-9a-f]+)", table).group(1), 16)


# Mode 3 keeps sums from scratch row zero until middle(0).
# Exchange selected sums with the three most frequently used phase
# constants. Keep all sums in DUP16 range until their last use.
# Retain four differences. A bottom register holds ALL for the
# first pass. Deeper middle passes fall back to immediate divisors.
KEPT = (0, 1, 5, 4, 7, 2, 6, 3)
DIFFERENCES = (0, 1, 5, 7)
ROTATE = {0: "low", 4: "high", 2: "scale", 6: "low", 3: "high"}
Q = 8380417
M = const("DOT_M32")
ALL = (1 << 256) - 1
add, mul, sub, mod, mulm, band, bor, bxor, shl = 1, 2, 3, 6, 9, 0x16, 0x17, 0x18, 0x1B
bnot = 0x19
load, pop, read, store, ret = 0x35, 0x50, 0x51, 0x52, 0xF3
code = bytearray()
stack = []
regs = {}


def op(*items):
    for x in items:
        assert x in (add, mul, sub, mod, mulm, band, bor, bxor, bnot, shl, load, pop, read, store, ret)
        code.append(x)
        n = 1 if x in (load, read, pop, bnot) else 3 if x == mulm else 2
        assert len(stack) >= n
        del stack[-n:]
        if x not in (store, ret, pop):
            stack.append(None)


def push(x, min_bytes=0):
    n = max(min_bytes, (x.bit_length() + 7) // 8)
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
        # Tagged modulus copies can be much closer than the original
        # register. DUP from the nearest live copy when available.
        if n not in stack and n in ("q", "all"):
            push(Q if n == "q" else ALL)
            return
        i = stack[::-1].index(n) + 1
        if i > 16 and n in regs:
            push(regs[n])
            return
        n = i
    assert 1 <= n <= min(16, len(stack)), (n, stack)
    code.append(0x7F + n)
    stack.append(None)


def reserve(label):
    dup(label)
    name(label)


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


def split(a, plus, minus, fast, scale=1, *, reverse=False, min_bytes=0):
    if not fast:
        name("rhs")
        align(a, "rhs")
        pair()
        name(plus, minus)
        return
    # Leave the first output at a's position and the second on top,
    # preserving all intervening live registers.
    if reverse:
        # The phase was evaluated at the negated root. Subtract it
        # on copies, then consume both unmodified inputs in ADD.
        dup(1)
        dup(index(a))
        op(sub)
    else:
        dup(index(a))
        dup(2)
        op(add)
    # Apply the scale before the SWAP to avoid fetching this operand
    # again in the last butterfly.
    if scale != 1:
        push(scale, min_bytes)
        op(mul)
    name(plus)
    swap(a)
    op(add if reverse else sub)
    name(minus)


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


# First columns 2..7 feed only phase multipliers in the middle pass.
# Evaluate 4808194 = -3397/2285 mod q as an integer ratio. Scale the
# other six residues by 2285 before phase extraction and compensate
# with the inverse scale in the immediately following multipliers.
S1 = 2285
F1 = 3397
assert (4808194*S1+F1) % Q == 0


def first_scaled():
    def c(w):
        return ((w * S1 % Q) * (1<<64) + Q - 1) // Q + 2
    # Positive half sums/differences, rounded at most three units up.
    a,b = c(3765607), c(3761513)
    if a < b:
        a += 1 << 64
    a += (b-a) % 2
    u0,u1 = c(5178923), c(5178987)
    v0,v1 = c(5234739), c(5496691)
    w0 = c(3201430)
    if u1 < u0:
        u1 += 1 << 64
    if v1 < v0:
        v1 += 1 << 64
    u1 += (u0-u1) % 2
    v1 += (v0-v1) % 2
    h, k = (u1-u0)//2, (v1-v0)//2
    if k < h:
        k += 1 << 64
    return (a+b)//2, (a-b)//2, h, k, u0+h, v0+k, w0+h


def slot(j, row):
    # Row zero lives on the stack. Each column has already read its
    # input at 32*(j+1) by the time it writes row one, so reuse that
    # word. The last column uses the now-dead sign table at offset 0.
    # Row one is read before middle(0) can overwrite the low words.
    # The four columns keeping row one can reuse its slot for row two.
    if row == 1 or (j in DIFFERENCES and row == 2):
        return (32 * (j + 1)) % 256
    return 32 + 32*j + 256*row


def first(j, fast, lifted):
    # First pass across the eight packed words at j, j+8, ..., j+56.
    scratch = 32 if fast == 3 else 0 if fast else 2048
    def x(i):
        push((32 if fast == 3 else 0) + 32 * j + 256 * i)
        op(load)
        if lifted:
            return
        if i == 0:
            dup("lift")
            op(add)
        if i in (1, 2):
            dup("pre")
            op(add)

    def write(v, i):
        if fast == 3 and index(v) == 2:
            if i == 0 and j in DIFFERENCES:
                pair()
                name(("kept", j), ("difference", j))
                return
            # When the left operand is directly underneath the right,
            # store the difference of copies and add the originals.
            # Neither result needs a SWAP.
            dup(1)
            dup(3)
            op(sub)
            save(slot(j, 2 * i + 1))
            op(add)
            if i == 0 and j in KEPT:
                name(("kept", j))
            else:
                save(slot(j, 2 * i))
            return
        split(v, "sum", "diff", fast)
        save(scratch + 32 * j + 256 * (2 * i + 1))
        swap("sum")
        save(scratch + 32 * j + 256 * 2 * i)

    large = fast == 3 and lifted and j >= 2
    if large:
        aa, bb, H, K, U, V, W = first_scaled()
    x(0)
    if large:
        push(S1)
        op(mul)
    if fast:
        # Keep a divisor under each of the two final odd sums.
        (reserve if fast == 3 else dup)("all")
    if large:
        x(4)
        push(F1)
        op(mul)
    else:
        dup("all")
        x(4)
        push(0x92E0BB0900CA2087)
        op(mul)
        if fast != 3 or not lifted:
            dup("bias")
            op(add)
        phase(True)
    if fast:
        if large:
            dup(1)
            dup(4)
            op(sub)
            swap(3)
            op(add)
        else:
            dup(3)
            dup(2)
            op(add)
            swap(3)
            op(sub)
        # Tag the surviving modulus so mode 3 can reuse it via DUP.
        name("s0", "all" if fast == 3 else "base", "s1")
    else:
        pair()
        name("s0", "s1")
    x(2)
    if fast:
        # x2, modulus, x6. Make the weighted difference on copies,
        # then replace x2 with it, leaving the modulus below x6+x2.
        dup("all")
        x(6)
        dup(1)
        dup(4)
        op(sub)
        push(bb if large else 0x10020060140441)
        op(mul)
        swap(3)
        op(add)
    else:
        x(6)
        pair()
        push(0x10020060140441)
        op(mul)
        swap(1)
    push(aa if large else 0x72F78CFD503A13E5)
    op(mul)
    if fast:
        # [s0, s1, B, modulus, A]. Prepare the modulus and evaluate A-B on
        # copies, keeping both originals live until the second phase.
        dup("all")
        dup(4)
        dup(3)
        op(sub)
        phase(True)
        split("s1", "v2", "v3", fast)
        swap(3)
        op(add)
    else:
        swap(1)
        pair()
        name("sum", "difference")
        phase()
        split("s1", "v2", "v3", fast)
        swap("sum")
    phase(fast)
    split("s0", "v0", "v1", fast)
    if fast:
        dup("all")
    # The reflected odd rows have two common weighted sums.
    if not large:
        H, K = 0x40100380C029, 0x400400801805011
        U, V, W = 0x9E3421CC0ABF17B1, 0xA3E89EDFE6BBEF2F, 0x61CBDE33F540E850
    if fast == 3:
        # Share the V and H products across the reflected rows. The
        # reconstruction is exact modulo 2**256, even if a product wraps.
        for i in (1, 3):
            x(i)
            x(8-i)
            dup(1)
            dup(3)
            op(sub)
            swap(2)
            op(add)
        name("x1", "p0", "x3", "p1")
        dup("p1")
        dup("p0")
        op(sub)
        push(V)
        op(mul)
        name("S")
        dup("x3")
        dup("x1")
        op(sub)
        push(H)
        op(mul)
        name("T")
        dup("S")
        dup("T")
        swap("p1")
        push(V + W)
        op(mul, add)
        swap("x1")
        push(K - H)
        op(mul, add)
        swap("p0")
        push(U + V)
        op(mul, sub)
        swap("x3")
        push(K + H)
        op(mul, add)
        name("z0", "z1", "y0", "y1")
    else:
        x(3)
        x(5)
        pair()
        x(1)
        x(7)
        pair()
        name("p1", "x3", "p0", "x1")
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
        if fast:
            # Either order computes p0*V + p1*W. Consume p0 first to
            # save a stack permutation in the in-place schedule.
            swap("p0")
            push(V)
            op(mul)
            swap(1)
            swap("p1")
            push(W)
        else:
            align("p0", "p1")
            push(W)
            op(mul)
            swap(1)
            push(V)
        op(mul, add)
        name("z0")
        if fast:
            swap(2)
    if fast:
        # [v0, m, v2, v3, v1, m, z0, z1, y0, y1] in mode 3.
        # The adjacent z pair is reversed in modes 1 and 2. The first
        # two writes leave the final pairs adjacent for their sum
        # or difference and the corresponding phase.
        for u, v, operation, i in (("z0", "z1", sub, 2), ("y0", "y1", add, 3)):
            dup("all")
            dup(v)
            dup(u)
            op(operation)
            phase(True)
            write("v" + str(i), i)
        z = ("z0", "z1") if fast == 3 else ("z1", "z0")
        for operands, operation, i in ((z, add, 1), (("y1", "y0"), sub, 0)):
            assert stack[-4] == "v" + str(i) and tuple(stack[-2:]) == operands
            op(operation)
            phase(True)
            write("v" + str(i), i)
        return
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


def dot_descending(n, prepared=False):
    k = words[16 + n]
    # With prepared=True a spare q below W serves the last MOD.
    # [W, U, q, K, q] lets us consume the original U and K after
    # evaluating the odd split on copies. The four residues are each
    # below q. Write their low 8 bytes at descending offsets into
    # 32-byte split words, clobbering only unwritten bytes.
    base = 8 + n * 64
    push((k >> 32) & M)
    reserve("q")
    push(k & M)
    reserve("q")
    dup(5)
    dup("flip")
    op(bxor)
    dup("delta")
    op(sub)
    # [W, U, q, K, q, Wneg]
    reserve("q")
    dup(4)
    dup(3)
    op(mul, mod)
    save(base + 32)
    dup(5)
    op(mul, mod)
    save(base + 24)
    # [W, U, q, K]
    dup(4)
    op(mul, mod)
    save(base)
    op(mul)
    if not prepared:
        reserve("q")
        swap(1)
    op(mod)
    save(base - 8)


def opposite(k):
    # The digit at position j contributes to monomials 0..3-j.
    # Solve the triangular system from the cubic monomial down.
    B = 1 << 64
    inv = pow(B**3, -1, Q)
    r = ((k << 64) & ALL) % Q
    out = 0
    for i in reversed(range(4)):
        assert ((k << (64 * i)) & ALL) % Q == pow(r, i, Q)
        coeff = ((pow(-r, i, Q) - ((out << (64 * i)) & ALL)) * inv) % Q
        out |= coeff << (64 * (3 - i))
    for i in range(4):
        assert ((out << (64 * i)) & ALL) % Q == pow(-r, i, Q)
    return out


# For each butterfly u/v is the twiddle modulo q. Both scaled
# operands now stay nonnegative. Subtract the smaller one from
# the larger one and absorb the sign in the corresponding dot key.
# This avoids centering the whole odd column and adding a second
# offset to the last pair. To select a pair, enumerate v > 0 and
# u = centered(root*v, q). Keep disjoint scaled intervals, a safe
# convolution bound for both signed keys and a free SUB order when
# u < 0. The assertions below check the chosen pairs at generation.
SCALES = (
    ((677, 239), (4089, 541), (211, 5800), (4407, -1060)),
    ((5396, 1323), (6313, 1219), (3902, 21), (1315, -269)),
    ((1297, 4519), (5026, 205), (4766, 697), (1489, -29)),
    ((6391, 279), (465, 3106), (2099, 624), (2647, 373)),
    ((3011, 1100), (3563, 1445), (3106, -465), (1327, -360)),
    ((5646, 913), (1736, 153), (3319, 388), (3350, 893)),
    ((6537, 802), (21, -3902), (6381, 1328), (4506, 625)),
    ((4082, 1159), (5800, -211), (8105, 703), (239, -677)),
)


def scale_bounds(n):
    j, k = divmod(n // 2, 4)
    v, u = SCALES[j][k]
    # The initial [7q,9q) lane undergoes five butterflies, each
    # changing the lower or upper bound by one q. For j=7 the odd
    # column flips both signs on the path to its fourth output.
    a = 7 - j.bit_count() - k.bit_count()
    b = (3, 2, 3, 4)[k] if j == 7 else a
    x, y = (a*v, (a+7)*v), (b*abs(u), (b+7)*abs(u))
    # Odd n represents v*A-u*B and even n represents v*A+u*B.
    # The difference changes sign when |u|*B dominates v*A.
    if (n % 2 == 1) == (u > 0):
        if abs(u) > v:
            x, y = y, x
            v = -v
        assert x[0] >= y[1], (n, x, y)
        return v, (x[1]-y[0])*Q
    return v, (x[1]+y[1])*Q


def scaled_key(key, n):
    v, bound = scale_bounds(n)
    out = 0
    base_inv = pow(2**192, -1, Q)
    inverse = pow(v, -1, Q)
    for i in reversed(range(4)):
        coeff = (((key << (64*i)) & ALL)*inverse - ((out << (64*i)) & ALL))*base_inv % Q
        out |= coeff << (64*(3-i))
    # Every partial convolution fits a 64-bit lane. After low-word
    # truncation each input has exactly the old coefficient divided by v.
    assert sum((out >> (64*i)) % 2**64 for i in range(4))*bound < 2**64
    for i in range(4):
        assert (((out << (64*i)) & ALL)*v - ((key << (64*i)) & ALL)) % Q == 0
    return out


def dot_roots(n, prepared=False, compact=False):
    # Evaluate both signs directly on W, using copies for the first
    # three products. Mode 2 has lanes below 16q, mode 3 uses the
    # wider bounds in scaled_key for its scaled inputs.
    k = words[16 + n]
    b, c = k & M, (k >> 32) & M
    # At level 65 only the low 192 bits of each split word are
    # consumed by the dot stage. Store pairs 24 bytes apart, keeping
    # the 8-byte overlap in the discarded high part of each load.
    stride = 24 if compact else 32
    base = 8 + n * (2 * stride)
    for key, offset in ((opposite(b), stride), (opposite(c), stride - 8), (b, 0)):
        dup("q")
        dup(2)
        push(scaled_key(key, n) if compact else key)
        op(mul, mod)
        save(base + offset)
    push(scaled_key(c, n) if compact else c)
    op(mul)
    if not prepared:
        dup("q")
        swap(1)
    op(mod)
    save(base - 8)


def middle(j, fast, lifted=False, *, defer_roots=False):
    # Finish all eight reads before writing the first output. In the
    # descending schedule reads cover [256j,256(j+1)) (+32 for mode 3) and writes start
    # at 512j (384j in mode 3). The compact row one uses slot(). Ascending reads
    # start at 2048+256j and writes end at 512(j+1) <= 2304+256j.
    scratch = 32 if fast == 3 else 0 if fast else 2048
    roots = [
        (v >> (64 * i)) & ((1 << 64) - 1) for v, c in zip(words[2 * j :], (3, 4)) for i in range(c)
    ]

    # In the last octet the odd column provides the larger term
    # of pair 3. Evaluate it first so SUB sees it on top.
    odd_first = fast == 3 and j == 7

    def x(k):
        if odd_first:
            k ^= 1
        if fast == 3 and j == 1 and k in DIFFERENCES:
            dup(index(("difference", k)))
            return
        if fast == 3 and j == 0 and k in KEPT:
            dup(index(("kept", k)))
            return
        push(slot(k, j) if fast == 3 else scratch + j * 256 + k * 32)
        op(read)

    def factor(a):
        return ((a % Q) * (1 << 64) + Q - 1) // Q + 2048

    def compensate(x):
        if not (fast == 3 and lifted):
            return x
        r = (x*Q >> 64)*pow(S1, -1, Q) % Q
        return ((r<<64)+Q-1)//Q + 1

    # Before descending stores, mode 3 leaves A0 A2 q A1 A3 q B2
    # B0 q B3 B1, with all eight operands already scaled. A single
    # exchange moves A3 onto B3 and B1 beside A1. The next exchange
    # does the same for A2 and B2. In rows 1..7, reserve a fourth q
    # below A0 before loading any values. The last row needs the
    # extra DUP slot for row inputs, so it still reserves q late.
    if fast and fast != 3:
        reserve("q")
    for k in (0, 1):
        if fast == 3 and (k or j >= 1) and not defer_roots:
            reserve("q")
        x(k)
        if fast and fast != 3:
            reserve("all")
        reserve("all")
        x(k + 4)
        reverse = odd_first and k == 0
        if reverse:
            # Flip x4 in both branches and the x2,x6 phase of pair
            # 2/3. The lower bound of output 3 rises from 2q to 4q.
            r = (roots[0]*Q) >> 64
            push(compensate(factor(-r)))
        else:
            push(compensate(roots[0]))
        op(mul)
        phase(True)
        if fast:
            if fast == 3:
                if k == 0 and not reverse:
                    pair()
                else:
                    dup(1)
                    dup(3)
                    op(sub)
                    swap(2)
                    op(add)
                if k == 0:
                    name("a0", "b0")
                else:
                    name("b0", "a0")
            else:
                dup(3)
                dup(2)
                op(add)
                swap(3)
                op(sub)
                name("a0", "all", "b0")
            if (k == 0 or fast == 3) and not defer_roots:
                reserve("q")
        else:
            pair()
        x(k + 2)
        if fast:
            reserve("all")
            if fast != 3:
                reserve("all")
        if fast == 3:
            # Fuse the inner phase of x6 into both outer twiddles. Each
            # term is positive. The original or compensated rounding margin
            # still recovers the exact residue of the two-term sum.
            r, u, v = [(c * Q) >> 64 for c in roots[:3]]
            assert roots[:3] == [factor(x) for x in (r, u, v)]
            assert 2048 * 4 * Q > 2**32 and 2050 * 24 * Q < 2**64 // Q
            # Reverse the two phase pairs in the odd half so the
            # last two exchanges align both pairs for accumulation.
            if reverse:
                v = -v
            evens = ((u, u*r, "a0", 0), (v, -v*r, "b0", 2))
            left, right = evens if k == 0 else evens[::-1]

            def weight(i):
                return abs(SCALES[j][i][k ^ int(odd_first)])

            # Keep the first six multiplier immediates uniform in
            # the four contiguous constructor template groups.
            width = 2 if 3 <= j <= 6 else 0
            x(k + 6)
            reserve("all")
            dup(2)
            push(compensate(factor(left[1])))
            op(mul)
            dup(5)
            push(compensate(factor(left[0])))
            op(mul, add)
            phase(True)
            split(left[2], (k, left[3]), (k, left[3]+1), fast, weight(left[3]), min_bytes=width)
            push(weight(left[3]+1), width)
            op(mul)
            name((k, left[3]+1))
            swap(3)
            push(compensate(factor(right[0])))
            op(mul)
            swap(1)
            push(compensate(factor(right[1])))
            op(mul, add)
            phase(True)
            split(right[2], (k, right[3]), (k, right[3]+1), fast, weight(right[3]),
                  reverse=reverse, min_bytes=width if k == 0 else 0)
            push(weight(right[3]+1), width if k == 0 else 0)
            op(mul)
            name((k, right[3]+1))
        else:
            reserve("all")
            x(k + 6)
            push(roots[0])
            op(mul)
            phase(True)
        if fast in (1, 2):
            reserve("all")
            dup(2)
            dup(6)
            op(sub)
            push(roots[2])
            op(mul)
            phase(True)
            split("b0", (k, 2), (k, 3), fast)
            swap(4)
            op(add)
            push(roots[1])
            op(mul)
            phase(True)
            split("a0", (k, 0), (k, 1), fast)
        elif not fast:
            pair()
            # [a0,b0,a2,b2]
            push(roots[2])
            op(mul)
            phase()
            name("a0", "b0", "a2", "b2")
            swap("a2")
            push(roots[1])
            op(mul)
            phase()
            split("a0", (k, 0), (k, 1), fast)
            align("b0", "b2")
            pair()
            name((k, 2), (k, 3))
    # Descending stores reserve 8 scratch bytes on the left of the
    # output buffer, avoiding a special case for the lowest word.
    emit = dot_roots if fast >= 2 else dot_descending if fast else dot
    if fast == 3:
        def emit(n, prepared):
            if defer_roots:
                # The Kronecker terminal consumes one unreduced W per
                # quartet. All reads of this octet precede these stores.
                save(32 + 32*n)
            else:
                dot_roots(n, prepared, compact=True)
    order = (3, 2, 1, 0) if fast else (3, 1, 2, 0)
    for k in order:
        if fast == 3:
            if k >= 2:
                swap((0, k))
            if k == 0 and j == 0:
                if defer_roots:
                    swap(1)
                else:
                    reserve("q")
                    swap(2)
            assert defer_roots or stack[-3] == "q"
            assert set(stack[-2:]) == {(0, k), (1, k)}
        elif fast:
            swap((1, k))
        else:
            align((0, k), (1, k))
        if fast == 3:
            n = j*8 + 2*k
            v, u = SCALES[j][k]
            root = (roots[3+k] * Q) >> 64
            assert roots[3+k] == factor(root) and (root*v - u) % Q == 0
            # Larger operand must be on top for the unsigned difference.
            larger = int(abs(u) > v) ^ int(odd_first)
            assert u > 0 or stack[-1] == (larger, k)
            if not defer_roots:
                dup("q")
            dup(index((1-larger, k)))
            dup(index((larger, k)))
            op(sub if u > 0 else add)
            emit(n + 1, True)
            op(add if u > 0 else sub)
            emit(n, True)
            continue
        push(roots[3 + k])
        op(mul)
        phase(fast)
        if fast:
            # The last MOD in the first dot consumes the copy of q
            # placed below the difference. Once it is stored, the
            # original operands can be added directly.
            dup("q")
            dup(2)
            dup(index((0, k)))
            op(sub)
            emit(j * 8 + 2 * k + 1, True)
            adjacent = index((0, k)) == 2
            if not adjacent:
                # Swap a live word into the old left operand's slot.
                # This leaves q just under the two summands.
                dup("q")
                swap(2)
                swap((0, k))
            op(add)
            assert adjacent == (k < 2)
            emit(j * 8 + 2 * k, True)
        else:
            pair()
            name("sum", "diff")
            emit(j * 8 + 2 * k + 1)
            swap("sum")
            emit(j * 8 + 2 * k)


def build(fast, *, lifted=False, defer_roots=False):
    assert not defer_roots or (fast == 3 and lifted)
    assert fast in (0, 1, 2, 3)
    code.clear()
    stack.clear()
    regs.clear()
    if not lifted:
        reg("lift", const("Q4_7"))
        reg("pre", const("FW_PRE"))
    if fast != 3 or not lifted:
        reg("bias", const("FW_BIAS"))
    if fast:
        # Keep the masks near the top. Deeply nested phases fall
        # back to immediate constants when DUP16 cannot reach them.
        if fast == 3:
            reg("all", ALL)
            reg("low", M)
            reg("high", ALL ^ M)
            reg("scale", Q << 192)
        else:
            reg("q", Q)
            reg("all", ALL)
            reg("low", M)
            reg("scale", Q << 192)
            reg("high", ALL ^ M)
    else:
        reg("high", ALL ^ M)
        reg("scale", Q << 192)
        reg("all", ALL)
        reg("low", M)
    order = range(8)
    if fast == 3:
        order = [j for j in order if j not in KEPT] + list(KEPT)
    live = list(regs)
    for j in order:
        first(j, fast, lifted)
        if fast == 3 and j in KEPT:
            slot = ("kept", j)
            if j in DIFFERENCES:
                live.append(slot)
                slot = ("difference", j)
            if j in ROTATE:
                # Swap each constant up as soon as its slot can hold a
                # sum. This avoids spilling it as a large PUSH literal.
                label = ROTATE[j]
                swap(label)
                live[live.index(label)] = slot
                slot = label
            live.append(slot)
        assert live == stack
    if not fast:
        reg("q", Q)
    if fast < 2:
        reg("flip", const("DOT_X13"))
        reg("delta", const("DOT_D13"))
    if fast != 3:
        live = list(regs)
    for j in (reversed(range(8)) if fast else range(8)):
        middle(j, fast, lifted, defer_roots=defer_roots)
        assert live == stack
    push(2048 if defer_roots else 3080 if fast == 3 else 4096)
    push(32 if defer_roots else 8 if fast else 0)
    op(ret)
    assert len(code) <= (18000 if fast else 12000), len(code)
    return code.hex()


if __name__ == "__main__":
    print(
        "// SPDX-License-Identifier: MIT\n// Copyright (C) 2026 - ZKNOX\n// Generated by pythonref/ntt_mont/gen_forward65.py.\npragma solidity ^0.8.25;"
    )
    print('bytes constant FORWARD65_CODE = hex"' + build(False) + '";')
    fast = bytes.fromhex(build(True))
    print('bytes constant FORWARD65_FAST_CODE = hex"' + fast.hex() + '";')
    fast = bytes.fromhex(build(2))
    print('bytes constant FORWARD65_BOUNDED_CODE = hex"' + fast.hex() + '";')
    print('bytes constant FORWARD65_PACKED = hex"' + pack(fast, 6).hex() + '";')
    print('bytes32 constant FORWARD65_HASH = 0x' + keccak(fast).hex() + ';')
    print(f'uint256 constant FORWARD65_SIZE = {len(fast)};')
