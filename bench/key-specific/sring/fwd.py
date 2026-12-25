# SPDX-License-Identifier: MIT
"""Forward kernel of the S layout: 64 words of four fields -> 64 elements of S.

Input word v holds, at bit SHIFT[v mod 8] of each lane, the fields x of
coefficients v, v + 64, v + 128 and v + 192 (24 bits at most). The kernel
returns the elements E_n = P(rho^(8 n + 1)) of the polynomial -x, with
v = v0 + 8 v1 and n = n0 + 8 n1 (sring/smath.py):

  pass 1   twist: one MULMOD of word v by -rho^v, which also holds the shift of
           the field; then, for every v0, the transform in Z of the eight
           products, g_(n0,v0) = sum over v1 of P_v rho^v Z^(n0 v1), and one
           phase per word.
  pass 2   twiddle: one MULMOD of g_(n0,v0) by Y^(n0 v0); then, for every n0,
           the transform in Z, E_(n0+8 n1) = sum over v0 of g Y^(n0 v0) Z^(n1 v0),
           and one phase per word (residues one lane up).

A transform in Z (zdft8) works on the products as they are, not reduced:
twelve butterflies and five lane rotations (MULMOD by a power of 2^56).
"""
from gen import *
import smath as m

Q = m.Q
SHIFT = (32, 18, 4, 38, 8, 34, 20, 6)  # lane bit of the field in the words of class v0
A_IN = Q + m.GAMMA1                    # lanes of the input: q + gamma1 - field, or minus a challenge coefficient
BINV = pow(m.B, -1, m.NP)              # a multiplier of residues one lane up
ROT = {f'Z{j}': m.B ** j for j in (1, 2, 3)}   # residents: the multipliers of Z, Z^2, Z^3
NEG = (5, 6, 7)                        # inputs of a transform whose products are negated
LIFT1 = 2                              # 2 (2^224 + 1): the lift of a transform of single products


def zdft8(P, S, p, x, t, make, out, inverse=False):
    """Transform in Z of eight deferred sums of products.

    x: the names of the sums of inputs 0 to 7, those of the inputs NEG being
    negated (their multipliers are); t: their `Sum`s; make[j]: the instructions
    that leave input j on top of the stack, or None if it lies somewhere
    below. Input 0 holds the lane bias, which enters every output as it is,
    and input 1 a multiple of 2^224 + 1 that keeps nonnegative the sums that a
    MULMOD rotates; the other sums may wrap modulo 2^256, which their lanes
    below bit 224 do not see. out(k, op, a, b, first) appends the instructions
    of output k = phase(op(a, b)) = sum over j of x_j Z^(j k) (Z^(-j k) if
    `inverse`) and of what consumes it; `first` tells that a and b are used
    again. The sums that are phased are appended to S.

    With p = x + x', m = x - x' on the pairs (0,4), (2,6), (1,5), (3,7):
      a0, a1 = p0 +- p2          a2, a3 = m0 +- Z^2 m2
      b0, b1 = p1 +- p3          b2, b3 = m1 +- Z^2 m3
      X0, X4 = a0 +- b0          X2, X6 = a1 +- Z^2 b1
      X1, X5 = a2 +- Z b2        X3, X7 = a3 +- Z^3 b3
    The instructions follow the stack: the second operation of a butterfly
    consumes its operands, and the one it subtracts is then on top, so one
    move places them; an output pair is emitted when its second operand is
    made.
    """
    n = lambda s: p + s
    T = dict(zip(x, t))

    def give(j):
        P.extend(make[j] if make[j] is not None else [('top', x[j])])

    def add(o, a, b):
        P.append(('bin', ADD, o, a, b)); T[o] = T[a] + T[b]

    def sub(o, a, b):
        P.append(('bin', SUB, o, a, b)); T[o] = T[a] - T[b]

    def rot(o, op, a, b, j):
        P.append(('rotbin', op, o, a, b, f'Z{j}')); T[o] = (T[a] + T[b] if op == ADD else T[a] - T[b]).rot(j)

    def turn(o, a, j):
        P.append(('smul', o, a, f'Z{j}')); T[o] = T[a].rot(j)

    def pair(k, a, b):
        ka, kb = ((8 - k) % 8, (4 - k) % 8) if inverse else (k, k + 4)
        S.append(T[a] + T[b]); out(ka, ADD, a, b, True)
        S.append(T[a] - T[b]); out(kb, SUB, a, b, False)

    # The products of inputs 5, 6, 7 are minus x5, x6, x7: a sum is a difference.
    if make[0] is not None:
        give(4); give(0)
    else:
        give(4)
    sub(n('m0'), x[0], x[4]); add(n('p0'), x[0], x[4])
    if make[2] is not None:
        give(2)
    give(6)
    rot(n('r2'), ADD, x[2], x[6], 2)
    add(n('a2'), n('m0'), n('r2')); sub(n('a3'), n('m0'), n('r2'))
    sub(n('p2'), x[2], x[6])
    add(n('a0'), n('p0'), n('p2')); sub(n('a1'), n('p0'), n('p2'))
    give(5)
    if make[1] is not None:
        give(1)
    sub(n('p1'), x[1], x[5]); add(n('m1'), x[1], x[5])
    if make[3] is not None:
        give(3)
    give(7)
    rot(n('r3'), ADD, x[3], x[7], 2)
    rot(n('s2'), ADD, n('m1'), n('r3'), 1)
    pair(1, n('a2'), n('s2'))
    sub(n('b3'), n('m1'), n('r3')); turn(n('s3'), n('b3'), 3)
    pair(3, n('a3'), n('s3'))
    sub(n('p3'), x[3], x[7])
    add(n('b0'), n('p1'), n('p3'))
    pair(0, n('a0'), n('b0'))
    sub(n('b1'), n('p1'), n('p3')); turn(n('s1'), n('b1'), 2)
    pair(2, n('a1'), n('s1'))


def lifted(P, name, j, K, L):
    """Instructions adding the lane bias K to input 0 and the lift L to input 1 of a transform."""
    if j > 1:
        return name
    P.append(('imm', ADD, name + '^', name, (K, L)[j]))
    return name + '^'


def body():
    """(instructions X0..X63 -> E0..E63, constants, fractions of 2^56 used).
    E_n is left on the stack, residues one lane up."""
    P, s1, s2 = [], [], []
    T2 = {}                                                 # products of pass 2: (n0, v0) -> (name, Sum)

    for b in range(8):                                      # pass 1, class v0 = b
        x, t, make = [], [], []
        for a in range(8):
            v = 8 * a + b
            w = m.rho(v) if a in NEG else m.sscale(m.rho(v), Q - 1)        # minus the twist: the kernel returns E of -x
            bl, cw = m.plant_word(w)
            mk = [('smul', f'x{v}', f'X{v}', cw * pow(2, -SHIFT[b], m.NP) % m.NP)]
            x.append(lifted(mk, f'x{v}', a, 'K1', 'NPL')); make.append(mk)
            s = m.Sum.element(A_IN, bl)
            t.append(s.lift(LIFT1) if a == 1 else s)

        def out(k, op, u, v, first, b=b):
            # g_(k,b) is multiplied where it is made by Y^(k b), its multiplier in pass 2.
            w = m.rho(8 * k * b)
            bl, cw = m.plant_word(m.sscale(w, Q - 1) if b in NEG else w)
            c, name, mk = cw * BINV % m.NP, f't{k}_{b}', []
            if first:
                mk.append(('pmul', op, name, u, v, c))
            else:
                mk += [('phaseu', op, f'g{k}_{b}', u, v), ('smul', name, f'g{k}_{b}', c)]
            name = lifted(mk, name, b, 'K2', 'NPL')
            P.extend(mk)
            s = m.Sum.element(Q - 1, bl)
            T2[k, b] = (name, s.lift(LIFT1) if b == 1 else s)
        zdft8(P, s1, f'p{b}', x, t, make, out)

    for k in range(8):                                      # pass 2, index n0 = k
        def out(j, op, u, v, first, k=k):
            P.append(('phaseu', op, f'E{k + 8 * j}', u, v))
        zdft8(P, s2, f'q{k}', [T2[k, b][0] for b in range(8)], [T2[k, b][1] for b in range(8)], [None] * 8, out)

    k1, u1 = m.bias(s1)
    k2, u2 = m.bias(s2)
    return P, dict(K1=k1 * m.ONES, K2=k2 * m.ONES, NPL=LIFT1 * m.NP, **ROT), (u1, u2)


# ---------------------------------------------------------------------------
# Decode: the 576 bytes of one response -> X0..X63 and the range check.
#
# A region is the 144 bytes of 64 consecutive coefficients; lane u of word v
# comes from region u. Eighteen bytes hold eight fields. Three windows of
# seven bytes cover them: bytes 0-6 (fields 0, 1, 2), 6-12 (3, 4) and 11-17
# (5, 6, 7). A window of the four regions is assembled in one word by four
# overlapping stores, then the three bytes of a field, which the load reverses,
# are brought together by the shifts -16, 0 and +16: three loads two bytes
# apart and three masks.

WINDOWS = (            # (first byte, [gathered words: [(class, first byte in the window, first bit)]])
    (0, [[(0, 0, 0), (2, 4, 4)], [(1, 2, 2)]]),
    (6, [[(3, 0, 6), (4, 3, 0)]]),
    (11, [[(5, 0, 2), (7, 4, 6)], [(6, 2, 4)]]),
)
F24 = (1 << 24) - 1
LIFT = Q - m.GAMMA1                     # field + LIFT = -z modulo q, below 2^24
assert all(SHIFT[c] == 32 - 8 * p0 + o for _, ys in WINDOWS for y in ys for c, p0, o in y)


def piece_masks(fields):
    """Lane masks of the three bytes of the fields (p0, o) in a loaded window."""
    a = b = c = 0
    for _, p0, o in fields:
        a |= ((0xFF >> o) << o) << (48 - 8 * p0)
        b |= 0xFF << (40 - 8 * p0)
        c |= ((1 << (o + 2)) - 1) << (32 - 8 * p0)
    assert not (a & b or a & c or b & c)
    return a * m.ONES, b * m.ONES, c * m.ONES


def range_consts(positions):
    """(C1, C2, guard): t = v + C1 has the guard bit of a field above 2^18 - 79,
    C2 - t the one of a field below 79."""
    one = sum(1 << s for s in positions)
    assert all(abs(a - b) >= 19 for a in positions for b in positions if a != b)
    return BETA * one * m.ONES, ((1 << 18) + 2 * BETA) * one * m.ONES, (one << 18) * m.ONES


BETA = m.BETA
CHECKS = ((SHIFT[0], SHIFT[2]), (SHIFT[3], SHIFT[4]), (SHIFT[5], SHIFT[7]), (0, SHIFT[6]))   # ACC0..ACC3
GUARDS = [range_consts(c)[2] for c in CHECKS]


def decode(ZB, S):
    """Instructions: response at memory ZB (576 bytes, 32 readable bytes after),
    scratch S (bytes S - 6 to S - 1 are zero, S to S + 52 are written).
    Returns (instructions, names of X0..X63 in stack order)."""
    P, order = [], []

    def check(v, acc):
        c1, c2, _ = range_consts(CHECKS[acc])
        t = v + '+'
        P.extend([('imm', ADD, t, v, c1), ('imm', SUB, t + '-', t, c2), ('bin', OR, t + 'v', t, t + '-'), ('accum', f'ACC{acc}', t + 'v')])

    for a in range(8):
        single = {}
        for wi, (first, ys) in enumerate(WINDOWS):
            raw = f'w{a}_{wi}'
            for k in (3, 2, 1, 0):
                P.append(('mload', f'{raw}l{k}', ZB + 144 * k + 18 * a + first))
                P.append(('mstore', f'{raw}l{k}', S + 7 * (3 - k)))
            # The window, and the window two bytes down and two bytes up: the shifts of the gather.
            P += [('mload', raw + 'h', S - 6), ('mload', raw, S - 4), ('mload', raw + 'l', S - 2)]
            for yi, fields in enumerate(ys):
                y = f'{raw}y{yi}'
                ma, mb, mc = piece_masks(fields)
                P += [('imm', AND, y + 'A', raw + 'h', ma >> 16), ('imm', AND, y + 'b', raw, mb),
                      ('bin', ADD, y + 'ab', y + 'A', y + 'b'),
                      ('imm', AND, y + 'C', raw + 'l', mc << 16)]
                lift = sum(LIFT << SHIFT[c] for c, _, _ in fields) * m.ONES
                P.append(('bin', ADD, y, y + 'ab', y + 'C'))
                if len(fields) == 2:
                    check(y, wi)
                    P.append(('imm', ADD, y + 'L', y, lift))
                    for c, p0, o in fields:
                        P.append(('imm', AND, f'X{8 * a + c}', y + 'L', (F24 << SHIFT[c]) * m.ONES))
                        order.append(f'X{8 * a + c}')
                else:
                    c = fields[0][0]
                    single[c] = (y, lift)
        v = f'm{a}'
        P += [('imm', SHR, v + 's', single[1][0], SHIFT[1]), ('bin', ADD, v, v + 's', single[6][0])]
        check(v, 3)
        for c in (1, 6):
            P.append(('imm', ADD, f'X{8 * a + c}', *single[c]))
            order.append(f'X{8 * a + c}')
    return P, order


RES = dict(HI=m.HIGH, LOU=m.LOW << m.L, NP=m.NP)


def xword(fields, v):
    """Input word v: the four fields of its coefficients at bit SHIFT of their lanes."""
    return sum(fields[v + 64 * u] << (m.L * u + SHIFT[v % 8]) for u in range(4))


def model(fields):
    """E words of the kernel for 256 fields (integer model of the instructions)."""
    P, K, _ = body()
    env = {f'X{v}': xword(fields, v) for v in range(64)}
    env.update(K)
    run(P, env, R=RES)
    return [env[f'E{n}'] for n in range(64)]


if __name__ == '__main__':
    import random
    rnd = random.Random(3)
    P, K, use = body()
    for trial in range(40):
        if trial < 4:
            f = [(0, A_IN, Q, A_IN - 1)[trial]] * 256
        elif trial < 8:
            f = [rnd.choice((0, 1, Q - 1)) for _ in range(256)]
        elif trial < 16:
            f = [rnd.choice((0, A_IN, 1, A_IN - 1)) for _ in range(256)]
        else:
            f = [rnd.randrange(A_IN + 1) for _ in range(256)]
        want = m.forward([(-x) % Q for x in f])
        got = [m.unword(w >> m.L) for w in model(f)]
        assert got == want, trial
    g = Gen()
    resid = list(RES) + list(K)
    order = [f'X{v}' for v in range(64)]
    g.st = resid + ['ret'] + order
    sched(g, P + [('jump', 'ret')], set(resid) | set(order))
    g.flush()
    size = sum(len(i) if not isinstance(i, tuple) else 3 for i in g.items)
    print('model ok; gas', g.gas, 'bytes', size, 'peak', g.peak, 'lane use', [round(u, 4) for u in use])
