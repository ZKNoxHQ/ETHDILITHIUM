#!/usr/bin/env python3
# SPDX-License-Identifier: MIT
# Copyright (C) 2026 - ZKNOX
"""UseHint and w1 packing of ML-DSA-44 on 32 coefficients at a time.

The committed inverse of ML-DSA-44 (levels/generated/engine44.hex) ends with
a stage that turns the 64 words of a row into the 192 bytes of w1. It works
on two words, 8 coefficients, at a time: the hint bits are spread by a
multiplication, the value 44 is folded to 0 and the 6-bit fields are packed,
32 times per row. This generator emits the same stage on eight words at a
time. A word V holds the 32 quotients of an octet of words, one per byte:

    gather   for each word: the fraction of the four lanes (the top 32 bits
             of each lane, brought to its low half by an MLOAD four bytes
             early), times 88, integer part kept, as the committed stage
             does. The multiplier 88 * 2^e puts the quotient v (0..87) at
             any byte of the high half of the lane; four of the eight words
             go through a second accumulator that is shifted right by 32
             bits.
    hints    the 256 hint bits are permuted once per row so that the 32
             bits of an octet sit at the low bit of its 32 bytes, one octet
             per bit of the byte: x = (v xor h) + 1 for 32 coefficients.
    fold     w1 = (x >> 1) mod 44, and x = 88 is the only value to fold:
             the carry of x + 40 into bit 7 marks it and 88 times the mark
             is XORed in.
    pack     two consecutive words give six bytes. With the first word 24
             bits above the second in every lane, two masked products put
             the eight fields at their bits (bit packing of FIPS 204). Three
             pairs of an octet are 8 bits apart and come out by shifting V.
             The words of the fourth one are 8 bits apart, the second one
             lower: a shift, a mask and a product by 2^16 + 1 put the second
             word at bit 0 and the first one at bit 24.

Words, lanes and results are those of the committed stage: lane l of word w
is coefficient 4 w + RHO[l], the quotient is floor(88 f / 2^32) for the top
32 bits f of the lane, bit c of the mask word is the hint of coefficient c,
and w1 = (((v xor h) + 1) >> 1) mod 44.

kernel() is the committed inverse with this stage in place of its own. Run
from bench/key-specific: python3 slab/pack44.py prints the constants and
checks the integer model of the stage against FIPS 204 on random rows;
slab/check_pack44.py runs the bytecode against the committed stage.
"""
import itertools
import sys
from collections import deque
from pathlib import Path

HERE = Path(__file__).resolve().parent
ROOT = HERE.parent

W = (1 << 256) - 1
RHO = (0, 2, 1, 3)                       # coefficient of a word held by lane 0..3
LANE = [RHO.index(j) for j in range(4)]  # lane of coefficient 0..3
IN, MASK_AT, OUT = 20, 2072, 192         # word w is read at IN + 32 w, four bytes before it
# A pair: the first word PAIR bits above the second in every lane. The three
# pairs that come out by shifting V are STEP bits apart.
PAIR, STEP = 24, 8

ADD, MUL, AND, XOR, SHR = 0x01, 0x02, 0x16, 0x18, 0x1C
CALLDATALOAD, MLOAD, MSTORE, RETURN = 0x35, 0x51, 0x52, 0xF3


def lanes(x):
    return sum(x << (64 * l) for l in range(4))


# ---------------------------------------------------------------- pack rounds
# Six bits u per coefficient. The three bytes of four coefficients, in memory
# order: B0 = u0 | u1 << 6, B1 = u1 >> 2 | u2 << 4, B2 = u2 >> 4 | u3 << 2.
# (name, coefficient, first bit of u, width, bit inside the 24-bit group B0 B1 B2)
PIECES = [("u0", 0, 0, 6, 16), ("u1lo", 1, 0, 2, 22), ("u1hi", 1, 2, 4, 8),
          ("u2lo", 2, 0, 4, 12), ("u2hi", 2, 4, 2, 0), ("u3", 3, 0, 6, 2)]


def pair_layout(first, second):
    """Source bit, width and target bit of the twelve pieces of a pair word
    whose two words have bit 0 of u at `first` and `second` in every lane.
    The six bytes are the top 48 bits of the result."""
    out = []
    for g, s in ((0, first), (1, second)):
        for name, j, b, w, t in PIECES:
            out.append((name, 64 * LANE[j] + s + b, w, 232 - 24 * g + t))
    return out


def clean(mask, multiplier, wanted):
    """One round, (X & mask) * multiplier: the product is the sum of the
    copies of the masked bits, one copy per set bit of the multiplier.
    `wanted` maps the bits of the pieces of the round to their targets.
    True when every piece has a copy at its target, no other copy of any
    masked bit lies in the top 48 bits, and the copies below, all set, add up
    to less than 2^208, so that nothing carries into the six bytes. Bit 7 of
    every byte of a pair word is zero and is left out."""
    shifts = [s for s in range(256) if multiplier >> s & 1]
    bits = [p for p in range(256) if mask >> p & 1 and p % 8 != 7]
    if any(p not in bits or t - p not in shifts for p, t in wanted.items()):
        return False
    below = 0
    for p in bits:
        for s in shifts:
            if p + s >= 256:
                continue
            if p + s >= 208:
                if wanted.get(p) != p + s:
                    return False
            else:
                below += 1 << (p + s)
    return below < 1 << 208


def pair_rounds(first, second):
    """Two (mask, multiplier, wanted): the XOR of the two masked products has
    the six bytes in its top 48 bits (clean). Among the splits of the six
    pieces in two rounds that pass, the one with the shortest multipliers
    is kept."""
    layout = pair_layout(first, second)
    names = [p[0] for p in PIECES]
    best = None
    for assign in itertools.product((0, 1), repeat=len(names)):
        if assign[0] or sum(assign) in (0, len(names)):
            continue
        rounds = []
        for r in (0, 1):
            sel = [p for p in layout if assign[names.index(p[0])] == r]
            shifts = {t - s for _, s, w, t in sel}
            if min(shifts) < 0:
                break
            mask = sum(((1 << w) - 1) << s for _, s, w, t in sel)
            wanted = {s + b: t + b for _, s, w, t in sel for b in range(w)}
            multiplier = sum(1 << sh for sh in shifts)
            if not clean(mask, multiplier, wanted):
                break
            rounds.append((mask, multiplier, wanted))
        else:
            cost = sum(k.bit_length() for _, k, _ in rounds)
            if best is None or cost < best[0]:
                best = (cost, rounds)
    assert best, "no two-round pack for this pair"
    targets = sorted(t for _, _, wanted in best[1] for t in wanted.values())
    assert targets == list(range(208, 256)), "the two rounds write the 48 bits once each"
    return best[1]


# ---------------------------------------------------------------- hint mask
def delta(h, d, mask):
    """Exchange bit p and bit p + d of h for every p of mask."""
    t = (h ^ (h >> d)) & mask
    return h ^ t ^ (t << d)


def index_swap(a, b):
    """Exchange bits a > b of the position: p with (0, 1) there and p + 2^a - 2^b."""
    return (1 << a) - (1 << b), sum(1 << p for p in range(256) if not p >> a & 1 and p >> b & 1)


def byte_swap(d, slots):
    """Exchange the bytes s and s + d of every lane, for s in slots."""
    return 8 * d, lanes(sum(0xFF << (8 * s) for s in slots))


def hint_network():
    """Delta swaps that move the hint of coefficient 32 t + 4 k + j to lane
    LANE[j], bit SLOT[k] + PHASE[t], and the two maps.

    Three exchanges of position bits bring j to the lane and t to the bit of
    the byte, with word k at byte 4 k0 + 2 k2 + k1. Exchanges of bytes inside
    the lanes then give the pairs their distance: the first words of pairs 0
    to 2 at bytes 3 to 5, their second words at bytes 0 to 2, the last pair
    in bytes 7 (first word) and 6. The shortest sequence of byte exchanges is
    found by breadth-first search, and the whole network is checked bit by
    bit."""
    net = [index_swap(7, 0), index_swap(6, 1), index_swap(5, 2)]
    lin = [4 * (k & 1) + 2 * (k >> 2) + (k >> 1 & 1) for k in range(8)]
    moves = []
    for d in range(1, 8):
        for r in range(1, 9 - d):
            for m in itertools.combinations(range(8 - d), r):
                if not any(p + d in m for p in m):
                    perm = list(range(8))
                    for p in m:
                        perm[p], perm[p + d] = perm[p + d], perm[p]
                    moves.append((d, m, tuple(perm)))
    sigma = [3, 0, 4, 1, 5, 2, 7, 6]
    pos = [None] * 8
    for k in range(8):
        pos[lin[k]] = sigma[k]
    wanted = {tuple(pos): sigma}
    start = tuple(range(8))
    seen, queue = {start: []}, deque([start])
    slot = None
    while queue:
        cur = queue.popleft()
        if cur in wanted:
            net += [byte_swap(d, m) for d, m in seen[cur]]
            slot = [8 * s for s in wanted[cur]]
            break
        for d, m, perm in moves:
            nxt = tuple(perm[x] for x in cur)
            if nxt not in seen:
                seen[nxt] = seen[cur] + [(d, m)]
                queue.append(nxt)
    phase = [4 * (t & 1) + 2 * (t >> 1 & 1) + (t >> 2) for t in range(8)]
    for c in range(256):
        h = 1 << c
        for d, mask in net:
            h = delta(h, d, mask)
        t, k, j = c >> 5, c >> 2 & 7, c & 3
        assert h == 1 << (64 * LANE[j] + slot[k] + phase[t]), c
    return net, slot, phase


NET, SLOT, PHASE = hint_network()
assert [SLOT[2 * i] - SLOT[2 * i + 1] for i in range(3)] == [PAIR] * 3
assert [SLOT[2 * i + 1] for i in range(3)] == [0, STEP, 2 * STEP] and sorted(SLOT) == list(range(0, 64, 8))
# The last pair: its second word, then its first one, in the two top bytes of
# the lane. Shifted down to bytes 0 and 1 and kept by the mask m16, they are
# copied SPREAD bits higher by one product: second word at bit 0, first one
# at PAIR. The other two copies lie in bytes 1 and 2, which no pack round
# reads (spread_clean).
LAST, SPREAD = SLOT[7], PAIR - STEP
assert SLOT[6] == LAST + STEP == 56
ROUNDS = pair_rounds(PAIR + 1, 1)
M32 = lanes(0xFFFFFFFF)
ONES = lanes(sum(1 << s for s in SLOT))
CONST = dict(m32=M32, ones=ONES, c40=40 * ONES, m16=lanes(0x7E7E),
             ma=ROUNDS[0][0], Ka=ROUNDS[0][1], mb=ROUNDS[1][0], Kb=ROUNDS[1][1],
             **{f"p{e}": lanes(0x7F << (32 + e)) for e in (0, 8, 16, 24)})
READ = CONST["ma"] | CONST["mb"]
assert READ == lanes(0x7E00007E), "the rounds read the six bits of u in bytes 0 and 3"


def spread_clean(mask, multiplier):
    """(Y & mask) * multiplier for the last pair, every byte of Y at most 87.
    True when every bit that a pack round reads receives the copy of its own
    bit of Y and no other one (byte 0 from byte 0, byte 3 from byte 1), and
    the copies under each field that is read, every byte at its largest
    masked value, add up to less than the first bit of that field: nothing
    carries into it."""
    shifts = [s for s in range(256) if multiplier >> s & 1]
    copies = [(p, p + s) for p in range(256) if mask >> p & 1 for s in shifts if p + s < 256]
    source = {at: at if at % 64 < 8 else at - SPREAD for at in range(256) if READ >> at & 1}
    for at, p in source.items():
        if [q for q, t in copies if t == at] != [p]:
            return False
    largest = [max(x & (mask >> (8 * b) & 0xFF) for x in range(88)) << (8 * b) for b in range(32)]
    return all(sum(v << s for v in largest for s in shifts if v and (v << s).bit_length() <= lo) < 1 << lo
               for lo in range(256) if READ >> lo & 1 and not READ >> (lo - 1) & 1)


assert spread_clean(CONST["m16"], 1 << SPREAD | 1)
# Registers, bottom first, above the permuted hint word. The pack constants
# are the deepest ones: they are read with three working words above the
# twelve registers, the hint word with one (DUP15 and DUP14).
ORDER = ("Kb", "mb", "Ka", "ma", "m16", "c40", "ones", "p24", "p16", "p8", "p0", "m32")
# Words the inverse leaves on the stack with this stage: the three that the
# transform leaves, the hint word and the registers.
LEFT = 3 + 1 + len(ORDER)


# ---------------------------------------------------------------- model
def model(words, mask):
    """The stage on integers, operation for operation."""
    h = mask
    for d, m in NET:
        h = delta(h, d, m)
    out = bytearray(OUT + 26)
    for t in range(8):
        acc = [0, 0]
        for k in range(8):
            x = (words[8 * t + k] >> 32) & M32
            e = SLOT[k] % 32
            acc[SLOT[k] >= 32] += (x * (88 << e) & W) & CONST[f"p{e}"]
        v = (acc[0] >> 32) + acc[1]
        x = (v ^ ((h >> PHASE[t]) & ONES)) + ONES
        x ^= 88 * (((x + CONST["c40"]) >> 7) & ONES)
        cur = x
        for i in range(4):
            if i == 3:
                cur = ((cur >> (LAST - 2 * STEP)) & CONST["m16"]) * (1 << SPREAD | 1) & W
            r = ((cur & CONST["ma"]) * CONST["Ka"] ^ (cur & CONST["mb"]) * CONST["Kb"]) & W
            at = 24 * t + 6 * i
            out[at:at + 32] = r.to_bytes(32, "big")
            if i < 2:
                cur >>= STEP
    return bytes(out[:OUT])


def reference(words, mask):
    """FIPS 204 on the quotients: UseHint with gamma2 = (q - 1) / 88, then
    the bit packing of w1 (6 bits per coefficient, least significant first)."""
    stream = 0
    for c in range(256):
        w, j = divmod(c, 4)
        f = words[w] >> (64 * LANE[j] + 32) & 0xFFFFFFFF
        v = 88 * f >> 32
        stream |= ((((v ^ (mask >> c & 1)) + 1) >> 1) % 44) << (6 * c)
    return stream.to_bytes(OUT, "little")


# ---------------------------------------------------------------- code
class Asm:
    def __init__(self):
        self.code = bytearray()
        self.h = 0
        self.regs = {}

    def op(self, code, pops, pushes=1):
        self.code.append(code)
        self.h += pushes - pops

    def push(self, v):
        n = (v.bit_length() + 7) // 8
        self.code += bytes([0x5F + n]) + v.to_bytes(n, "big")
        self.h += 1

    def dup(self, x):
        d = x if isinstance(x, int) else self.h - self.regs[x]
        assert 1 <= d <= 16, (x, d)
        self.code.append(0x7F + d)
        self.h += 1

    def swap(self, d):
        self.code.append(0x8F + d)


def stage():
    """The stage as straight-line code. It enters with the words of the row
    at 24 + 32 w and the hint mask at calldata MASK_AT, leaves the permuted
    mask and the twelve registers on the stack and returns the 192 bytes of
    w1 from memory 0. Like the committed stage it writes 26 bytes more."""
    e = Asm()
    e.push(MASK_AT); e.op(CALLDATALOAD, 1)
    for d, mask in NET:
        e.dup(1); e.push(d); e.op(SHR, 2); e.dup(2); e.op(XOR, 2)
        e.push(mask); e.op(AND, 2); e.push(1 << d | 1); e.op(MUL, 2); e.op(XOR, 2)
    e.regs["hints"] = e.h - 1
    for name in ORDER:
        e.push(CONST[name])
        e.regs[name] = e.h - 1
    base = e.h

    def rounds(keep):
        e.dup(1); e.dup("ma"); e.op(AND, 2); e.dup("Ka"); e.op(MUL, 2)
        e.dup(2) if keep else e.swap(1)
        e.dup("mb"); e.op(AND, 2); e.dup("Kb"); e.op(MUL, 2); e.op(XOR, 2)

    for t in range(8):
        for high in (0, 1):
            for n, k in enumerate(k for k in range(8) if (SLOT[k] >= 32) == high):
                s = SLOT[k] % 32
                e.push(IN + 32 * (8 * t + k)); e.op(MLOAD, 1)
                e.dup("m32"); e.op(AND, 2); e.push(88 << s); e.op(MUL, 2)
                e.dup(f"p{s}"); e.op(AND, 2)
                if n or high:
                    e.op(ADD, 2)
            if not high:
                e.push(32); e.op(SHR, 2)
        e.dup("hints")
        if PHASE[t]:
            e.push(PHASE[t]); e.op(SHR, 2)
        e.dup("ones"); e.op(AND, 2); e.op(XOR, 2); e.dup("ones"); e.op(ADD, 2)
        e.dup(1); e.dup("c40"); e.op(ADD, 2); e.push(7); e.op(SHR, 2); e.dup("ones"); e.op(AND, 2)
        e.push(88); e.op(MUL, 2); e.op(XOR, 2)
        for i in range(3):
            rounds(True)
            e.push(24 * t + 6 * i); e.op(MSTORE, 2, 0)
            if i < 2:
                e.push(STEP); e.op(SHR, 2)
        e.push(LAST - 2 * STEP); e.op(SHR, 2); e.dup("m16"); e.op(AND, 2)
        e.push(1 << SPREAD | 1); e.op(MUL, 2)
        rounds(False)
        e.push(24 * t + 18); e.op(MSTORE, 2, 0)
        assert e.h == base == LEFT - 3
    e.push(OUT); e.push(0); e.op(RETURN, 2, 0)
    return bytes(e.code)


def split(code):
    """Offset where the stage of the committed ML-DSA-44 inverse begins: its
    twelve constants, pushed right after the last store of the transform and
    right before the load of the hint mask."""
    sys.path.insert(0, str(ROOT / "tail"))
    from asm import ops, trace
    listing = list(ops(code))
    at = [n for n, (pc, op, v, size) in enumerate(listing) if op == CALLDATALOAD and listing[n - 1][2] == MASK_AT]
    assert len(at) == 1
    first = at[0] - 1 - 12
    assert all(0x60 <= op <= 0x7F for pc, op, v, size in listing[first:at[0]]) and listing[first - 1][1] == MSTORE
    cut = listing[first][0]
    events, height, low, high = trace(code[:cut])
    assert (height, low) == (3, 0), "the transform leaves three words"
    stored = sorted(a[0] for pc, op, a in events if op == MSTORE)
    assert sorted(set(stored))[-64:] == list(range(24, 2072, 32)), "64 row words from 24"
    assert code[-4:] == bytes([0x60, OUT, 0x5F, 0xF3])
    return cut


def kernel():
    """The committed ML-DSA-44 inverse (calldata form) with this stage."""
    sys.path.insert(0, str(ROOT / "tail"))
    from kernels import committed_inverse
    code = committed_inverse(44)
    return code[:split(code)] + stage()


if __name__ == "__main__":
    from random import Random
    rng = Random(44)
    for case in range(2000):
        words = [rng.getrandbits(256) for _ in range(64)]
        mask = rng.getrandbits(256) if case % 3 else 0
        assert model(words, mask) == reference(words, mask), case
    code = stage()
    committed = len(kernel()) - len(code)
    print(f"stage: {len(code)} bytes, {LEFT} words left on the stack; the committed inverse keeps its first {committed} bytes")
    print("quotient bit of the eight words of an octet:", SLOT, " hint bit of the eight octets:", PHASE)
    for d, m in NET:
        print(f"  delta swap {d:3d}  {m:#066x}")
    for (m, k, _), name in zip(ROUNDS, "ab"):
        print(f"  pack round {name}: mask {m:#x} multiplier {k:#x}")
    print("model: 2000 random rows and masks, same bytes as UseHint and the w1 packing of FIPS 204")
