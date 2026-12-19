"""Check the unrestricted reference schedules and the bounded forward kernel.

Run from the repository root. This is a structural check of straight-line
code, not an EVM implementation. Treat input words and arithmetic as
uninterpreted expressions. Normalize commutative operands, MSTORE overlaps
and the disjoint bit regions of the old shift/OR stores. The two reference schedules accept arbitrary words. The deployed schedule
is checked separately with each input lane below 2q.
"""
from pathlib import Path
import re

Q = 8380417
nodes = {}
expr = {}


def node(op, *args):
    if op in (0x01, 0x02, 0x16, 0x17, 0x18):
        args = tuple(sorted(args))
    key = (op, args)
    if key not in nodes:
        i = len(nodes)
        nodes[key] = i
        expr[i] = key
    return nodes[key]


def immediate(i):
    op, (x,) = expr[i]
    assert op == "const"
    return x


def octets(i):
    op, args = expr[i]
    if op == 0x17:
        a, b = map(octets, args)
        assert not any(x and y for x, y in zip(a, b))
        return [x or y for x, y in zip(a, b)]
    if op == 0x1B:
        assert immediate(args[0]) == 64
        return octets(args[1])[8:] + [None] * 8
    # MOD with a fixed, nonzero 23-bit divisor yields at most 3 bytes.
    width = 32
    if op == 0x06:
        assert immediate(args[1]) == Q
        width = 3
    return [None] * (32 - width) + [(i, j) for j in reversed(range(width))]


def evaluate(code, *, lifted=False):
    stack = []
    memory = [None] * 4104
    words = {}
    pc = 0
    while pc < len(code):
        op = code[pc]
        pc += 1
        if 0x5F <= op <= 0x7F:
            size = op - 0x5F
            stack.append(node("const", int.from_bytes(code[pc:pc + size], "big")))
            pc += size
        elif 0x80 <= op <= 0x8F:
            stack.append(stack[0x7F - op])
        elif 0x90 <= op <= 0x9F:
            k = 0x8E - op
            stack[k], stack[-1] = stack[-1], stack[k]
        elif op == 0x35:
            off = immediate(stack.pop()) - (16 if lifted else 0)
            x = node("calldata", off)
            if lifted and off < 768:
                bias = (7 if off < 256 else 2048)*Q*sum(1 << (64*i) for i in range(4))
                x = node(1, x, node("const", bias))
            if lifted and 1024 <= off < 1280:
                x = node("row4", x)
            stack.append(x)
        elif op == 0x51:
            ptr = immediate(stack.pop())
            stack.append(words[tuple(memory[ptr:ptr + 32])])
        elif op == 0x52:
            ptr, value = immediate(stack.pop()), stack.pop()
            assert 0 <= ptr <= len(memory) - 32
            data = octets(value)
            memory[ptr:ptr + 32] = data
            # Only opaque, full-width first-pass words are reloaded.
            if None not in data:
                assert data == [(value, j) for j in reversed(range(32))]
                words[tuple(data)] = value
        elif op == 0xF3:
            ptr, size = immediate(stack.pop()), immediate(stack.pop())
            assert pc == len(code) and size == (3080 if lifted else 4096) and 0 <= ptr <= len(memory) - size
            return memory[ptr:ptr + size]
        else:
            assert op in (1, 2, 3, 6, 9, 0x16, 0x17, 0x18, 0x1B), (pc, op)
            operands = [stack.pop() for _ in range(3 if op == 9 else 2)]
            if op == 2 and expr[operands[1]][0] == "row4":
                # Distribute the folded decoder offset through the
                # actual twiddle under the EVM's 256-bit truncation.
                k = immediate(operands[0])
                bias = (k * 0xc70639716326060cf3b00b13df378eca4cda4e10220992abf1094a6e00000000) % (1 << 256)
                prod = node(2, operands[0], expr[operands[1]][1][0])
                stack.append(node(1, prod, node("const", bias)))
            else:
                stack.append(node(op, *operands))
        assert len(stack) <= 1024
    raise AssertionError("no RETURN")


text = Path("src/ZKNOX_forward65.sol").read_text()


def kernel(label):
    return bytes.fromhex(re.search(rf'{label}\s*=\s*hex"([0-9a-f]+)"', text)[1])


legacy = evaluate(kernel("FORWARD65_CODE"))
optimized = evaluate(kernel("FORWARD65_FAST_CODE"))
assert legacy == optimized
assert sum(x is not None for x in optimized) == 256 * 3
print("OK: 4096 equivalent symbolic output bytes for both forward schedules")

# Specialization used in ML-DSA-65. Derive bounds on the actual EVM
# expressions reaching the dot products. The signature decoder supplies
# z in [0, 2q), and the sparse challenge uses only 0, 1 and q-1.
from functools import lru_cache

ALL = 2**256 - 1
rep = sum(1 << (64*i) for i in range(4))
mask = rep * (2**32 - 1)
flip = (1 + 2**128) * (2**27 - 1)
delta = flip + (1 + 2**128) * (16 * Q << 64)


def separate(i, operation):
    op, pair = expr[i]
    assert op == operation and len(pair) == 2, (op, operation)
    x, y = pair
    if expr[x][0] == "const":
        x, y = y, x
    return x, immediate(y)


@lru_cache(None)
def bounds(i):
    op, args = expr[i]
    if op == "calldata":
        assert args[0] % 32 == 0 and args[0] < 2048
        return 0, 2*Q - 1
    if op == "const":
        assert immediate(i) == 7*Q*rep
        return 7*Q, 7*Q
    if op in (1, 3):
        (lo, hi), (a, b) = map(bounds, args)
        out = (lo + a, hi + b) if op == 1 else (lo - b, hi - a)
        assert 0 <= out[0] <= out[1] < 2**64
        return out
    # AND(M, MULMOD(q << 192, AND(~M, value), 2^256-1)).
    # Rotation decomposes q*h into adjacent low and high halves,
    # leaving floor(q*h/2^32) in each lane. All are strictly below
    # q, for any 32-bit h, so the recombined product cannot be ALL.
    term, keep = separate(i, 0x16)
    assert keep == mask
    op, (scale, upper, modulus) = expr[term]
    assert op == 9 and immediate(scale) == Q << 192 and immediate(modulus) == ALL
    assert separate(upper, 0x16)[1] == (ALL ^ mask)
    return 0, Q - 1


def dot(i):
    op, (prod, modulus) = expr[i]
    assert op == 6 and immediate(modulus) == Q
    w, k = separate(prod, 2)
    assert max((k >> (64*j)) & (2**64-1) for j in range(4)) < Q
    return w, k


def check(old, new):
    # For equal unnegated terms the shared expression is sufficient.
    w, k = dot(new)
    lo, hi = bounds(w)
    assert 0 <= lo <= hi < 16*Q
    if old == new:
        return 0
    neg, original = dot(old)
    op, (d, x) = expr[neg]
    assert op == 3 and immediate(d) == delta and separate(x, 0x18) == (w, flip)
    # No borrow between 64-bit lanes in delta - (w XOR flip). It
    # preserves even lanes and gives 16q - w_j for the two odd ones.
    assert 16*Q < 2**27 and 4*16*Q*(Q - 1) < 2**64
    # Both low 256-bit products are linear over the four lanes since
    # each partial convolution fits. Check all four basis coefficients.
    for j in range(4):
        a = (original << (64*j)) & ALL
        b = (k << (64*j)) & ALL
        assert (b - (-1)**j * a) % Q == 0
    return 1


bounded = evaluate(kernel("FORWARD65_BOUNDED_CODE"))
assert len(bounded) == len(legacy) == 4096
switched = 0
for off in range(0, 4096, 8):
    old, new = legacy[off:off+8], bounded[off:off+8]
    if old == [None]*8:
        assert new == old
        continue
    for lane in (old, new):
        assert lane == [None]*5 + [(lane[-1][0], j) for j in (2,1,0)]
    switched += check(old[-1][0], new[-1][0])
assert switched == 128
print("OK: 4096 deployed output bytes for input lanes below 2q, including 128 negative-root identities")

# The linked version changes only the source of the 64 input words
# after this check. The linker validates that no unread word is clobbered.
import sys
sys.path.insert(0, str(Path(__file__).resolve().parents[2] / "pythonref/ntt_mont"))
from gen_forward65 import build
# Normalize only a phase whose input consists of one or two positive
# products with exact table multipliers. Keep earlier stages opaque.
# If B=2**64 and c=ceil(B*r/q)+2048, the error from n input lanes
# of total weight X is >= 2048*X. The carry from the previous lane
# is bounded by the maximum total weight (induction, since c < B).
# Thus error > 2**32 survives truncation and error < B/q cannot
# reach the next cell. The recovered coefficient equals sum(x*r) mod q.
def phase_input(i):
    term, keep = separate(i, 0x16)
    assert keep == mask
    op, (scale, upper, modulus) = expr[term]
    assert op == 9 and immediate(scale) == Q << 192 and immediate(modulus) == ALL
    raw, keep = separate(upper, 0x16)
    assert keep == (ALL ^ mask)
    return raw


def exact_terms(i):
    raw = phase_input(i)
    op, args = expr[raw]
    products = args if op == 1 else [raw]
    if any(expr[x][0] != 2 for x in products):
        return None
    terms = []
    for x in products:
        word, c = separate(x, 2)
        r = (c * Q) >> 64
        if not (c < 2**64 and c == (2**64*r + Q-1)//Q + 2048):
            return None
        terms.append((word, r))
    lo, hi = map(sum, zip(*(bounds(x) for x, _ in terms)))
    assert 2048 * lo > 2**32 and 2050 * hi < 2**64//Q
    return terms


@lru_cache(None)
def affine(i):
    # Shared odd-row products are signed linear forms. Normalize them
    # only up to the phase barrier, using the full EVM word ring.
    op, args = expr[i]
    if op in (1, 3):
        terms = [(args[0], 1), (args[1], 1 if op == 1 else -1)]
    elif op == 2:
        terms = [separate(i, 2)]
    else:
        return ((i, 1),)
    out = {}
    for value, factor in terms:
        for atom, c in affine(value):
            out[atom] = (out.get(atom, 0) + factor*c) & ALL
    return tuple(sorted((k, v) for k, v in out.items() if v))


@lru_cache(None)
def linear(i):
    # bounds checks each lane sum or difference for wrap or borrow.
    bounds(i)
    op, args = expr[i]
    if op in (1, 3):
        terms = [(args[0], 1), (args[1], 1 if op == 1 else -1)]
    elif op == 0x16:
        terms = exact_terms(i)
    else:
        terms = None
    if terms is None:
        if op == "const":
            assert immediate(i) % (Q*rep) == 0
            return {}
        if op == 0x16:
            return {affine(phase_input(i)): 1}
        return {i: 1}
    out = {}
    for value, factor in terms:
        for atom, c in linear(value).items():
            out[atom] = (out.get(atom, 0) + factor*c) % Q
    return {k: v for k, v in out.items() if v}


@lru_cache(None)
def scaled(i):
    # A packed signed sum is evaluated in the 256-bit word ring.
    # Recover its mathematical lane sums before imposing any bounds.
    # No lane-dependent operations occur until the dot product.
    op, args = expr[i]
    if op == "const":
        value = immediate(i)
        if value % (rep*Q):
            value -= 1 << 256
        assert value % (rep*Q) == 0
        return (value//rep, value//rep), {}
    if op in (1, 3):
        terms = [(args[0], 1), (args[1], 1 if op == 1 else -1)]
    elif op == 2:
        terms = [separate(i, 2)]
    else:
        return bounds(i), linear(i)
    lo, hi, out = 0, 0, {}
    for value, factor in terms:
        (a, b), coefficients = scaled(value)
        lo += min(a*factor, b*factor)
        hi += max(a*factor, b*factor)
        for atom, c in coefficients.items():
            out[atom] = (out.get(atom, 0) + factor*c) % Q
    return (lo, hi), {k: v for k, v in out.items() if v}


def reduced_byte(x):
    if x is None:
        return None
    residue, pos = x
    w, k = dot(residue)
    (lo, hi), terms = scaled(w)
    # The final sum is a canonical word with four nonnegative lanes.
    # All four convolution prefixes fit, so truncation discards only
    # whole lanes. Compare coefficients of every atom in every lane.
    assert 0 <= lo <= hi < 2**64
    assert hi * sum((k >> (64*j)) % 2**64 for j in range(4)) < 2**64
    coefficients = [((k << (64*j)) & ALL) % Q for j in range(4)]
    return [{atom: v*c % Q for atom, v in terms.items()} for c in coefficients], pos


compact = evaluate(bytes.fromhex(build(3, lifted=True)), lifted=True)
assert len(compact) == 3080
for i in range(128):
    assert bounded[32*i:32*i+8] == [None]*8
    for j in range(8, 32):
        assert reduced_byte(compact[24*i+j]) == reduced_byte(bounded[32*i+j]), (i, j)
print("OK: 128 equivalent low 192-bit words after phase recovery and scaled butterflies")
