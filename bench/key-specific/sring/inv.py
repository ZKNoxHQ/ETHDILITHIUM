# SPDX-License-Identifier: MIT
"""Inverse kernel of the S layout: 64 junction words and a hint mask -> 192 bytes of w1.

The key contract returns, for a row, the words D_(n0,u) of the junction of the
inverse (sring/slab.py), residues one lane up, word 8 u + n0 at memory BASE.
With R_n the element of the row at point n, D_(n0,u) = sum over n1 of
R_(n0 + 8 n1) Z^(-n1 u), and the coefficients of the row are

    w_(u + 8 k) = rho^-u Y^-k / 64 * sum over n0 of D_(n0,u) Y^(-n0 u) Z^(-n0 k)

The kernel packs w1Encode(UseHint(h, w)) of FIPS 204:

  twiddle  one MULMOD of D_(n0,u), where it is loaded, by rho^-u Y^(-n0 u) / 64;
  transform  for every u the transform in Z of the eight products (fwd.zdft8)
           and one phase per word: y_(u + 8 k), residues one lane up;
  untwist  N_v = MULMOD(y_v, Y^-k) is not reduced: with r the coefficient,
           lane * q = r 2^56 + G and G lies in a window of 2^56 / 88 once DELTA
           is added, so floor(88 (lane + DELTA) / 2^56) is the index f of the
           half-step (f gamma2, (f + 1) gamma2] of r, 87 for r = 0, exactly;
  hints    w1 = (((f xor h) + 1) >> 1) mod 44 on the four words of a group
           4g .. 4g + 3, then the six bits of the four words of each lane are
           gathered into the three bytes of FIPS 204 by three masked products.
"""
import itertools
from gen import *
import smath as m
from fwd import zdft8, lifted, BINV, ROT, NEG, LIFT1

Q = m.Q
RES = dict(HI=m.HIGH, LOU=m.LOW << m.L, NP=m.NP)
UP = sum(1 << (m.L * (k + 1)) for k in range(4))      # lane k of an extracted word starts at bit 56 (k + 1)


def transforms(base, sums):
    """Instructions from the 64 words at memory `base` to E0..E63 (the half-step
    indices, on the stack)."""
    P, inv64 = [], pow(64, -1, Q)
    for u in range(8):
        x, t, make = [], [], []
        for n0 in range(8):
            w = m.sscale(m.rho(-(8 * n0 + 1) * u), inv64 if n0 not in NEG else Q - inv64)
            bl, cw = m.plant_word(w)
            mk = [('lmul', f'x{u}_{n0}', base + 32 * (8 * u + n0), cw * BINV % m.NP)]
            x.append(lifted(mk, f'x{u}_{n0}', n0, 'K3', 'NPL')); make.append(mk)
            s = m.Sum.element(Q - 1, bl)
            t.append(s.lift(LIFT1) if n0 == 1 else s)

        def out(k, op, a, b, first, u=u):
            v = u + 8 * k
            if first:
                P.append(('pmul', op, f'N{v}', a, b, UT[k]))
            else:
                P.extend([('phaseu', op, f'Y{v}', a, b), ('smul', f'N{v}', f'Y{v}', UT[k])])
            P.extend(extract(v))
        zdft8(P, sums, f'j{u}', x, t, make, out, inverse=True)
    return P


# --- last stage -----------------------------------------------------------------

def pack_plan():
    """Slot of each word of a group and the three masked products that gather
    the fields. After the shift of 24, X of word s (seven bits, w = bits 1 to 6)
    sits at bit 8 SLOT[s] + 32 of its lane; the three bytes go to bits 64 to 87.
    Returns (SLOT, [(mask, multiplier)], out mask); found by search, checked on
    every value of one lane and on random words."""
    import random
    rnd = random.Random(1)
    tgt = dict(w0=24, w1lo=30, w1hi=16, w2lo=20, w2hi=8, w3=10)       # bit of the piece in the lane (three bytes at 8..31) + 56 - 56

    def pieces(sigma):
        base = lambda s: 8 * sigma[s] - 24 + 1
        return {('w0', 0, 0, 6): base(0), ('w1lo', 1, 0, 2): base(1), ('w1hi', 1, 2, 4): base(1) + 2,
                ('w2lo', 2, 0, 4): base(2), ('w2hi', 2, 4, 2): base(2) + 4, ('w3', 3, 0, 6): base(3)}

    def build(sets, src):
        out = []
        for st in sets:
            mask = sum(((1 << p[3]) - 1) << (m.L * (k + 1) + src[p]) for p in st for k in range(4))
            out.append((mask, sum(1 << d for d in {tgt[p[0]] - src[p] for p in st})))
        return out

    def expect(w):
        c = w[0] | w[1] << 6 | w[2] << 12 | w[3] << 18
        return ((c & 0xFF) << 16) | (c & 0xFF00) | (c >> 16)

    def run(plan, sigma, vals):
        word = sum((2 * vals[k][s] + (k + s) % 2) << (m.L * (k + 1) + 8 * sigma[s] - 24) for k in range(4) for s in range(4))
        acc = sum((word & mask) * mult for mask, mult in plan) & ((1 << 256) - 1)
        return all((acc >> (m.L * (k + 1) + 8)) & 0xFFFFFF == expect(vals[k]) for k in range(4))

    for sigma in itertools.permutations(range(4)):
        src = pieces(sigma)
        if min(tgt[p[0]] - src[p] for p in src) < 0:
            continue
        names = list(src)
        for assign in itertools.product(range(3), repeat=6):
            if assign[0] != 0 or len(set(assign)) != 3:
                continue
            plan = build([[p for p, a in zip(names, assign) if a == i] for i in range(3)], src)
            tests = [[[63] * 4] * 4, [[0] * 4] * 4] + [[[rnd.randrange(64) for _ in range(4)] for _ in range(4)] for _ in range(40)]
            if all(run(plan, sigma, t) for t in tests):
                for _ in range(3000):
                    assert run(plan, sigma, [[rnd.randrange(64) for _ in range(4)] for _ in range(4)])
                return sigma, plan, 0xFFFFFF * (UP << 8)
    raise RuntimeError('no plan')


SLOT, PACK, VMASK = pack_plan()
LSB = sum(1 << (m.L * (k + 1) + 8 * s - 24) for k in range(4) for s in range(4))     # bit 0 of the four fields of each lane
NIB = 0xF * sum(1 << (64 * k) for k in range(4))
NIB_AT = -27                                                                         # lane bit of the nibble after the first product
R1 = sum(1 << (m.L + NIB_AT - 8 * k) for k in range(4))
NIBU = 0xF * (UP << (m.L + NIB_AT) >> m.L)
SPREAD = sum(1 << (8 * SLOT[s] - 24 - s - NIB_AT) for s in range(4))
assert min(8 * SLOT[s] - 24 - s - NIB_AT for s in range(4)) >= 0
HI7 = ((1 << m.L) - (1 << 7)) * m.ONES


def untwist_consts():
    """(multiplier words of Y^-k, DELTA): DELTA brings G = F + d q of every lane of every word into [-2^56/88, 0)."""
    words, lo, hi = [], [0] * 4, [0] * 4
    for k in range(8):
        bl, cw = m.plant_word(m.rho(-8 * k))
        words.append(cw * BINV % m.NP)
        s = m.Sum.element(Q - 1, bl)
        for t, (a, b) in enumerate(s.window()):
            lo[t], hi[t] = min(lo[t], a), max(hi[t], b + Q)        # + q: the carry of DELTA from the lane below
    delta = [-(h // Q) - 2 for h in hi]
    for t in range(4):
        assert hi[t] + delta[t] * Q < 0 and 88 * (lo[t] + (delta[t] - 127) * Q) >= -(1 << m.L), (t, lo[t], hi[t])
    return words, m.word([d % m.B for d in delta])


UT, DELTA = untwist_consts()
CONST = dict(DELTA=DELTA, HI7=HI7, NIB=NIB, NIBU=NIBU, LSB=LSB, C40=40 * LSB, VMASK=VMASK,
             **{f'FM{s}': 0x7F * (UP << (8 * s)) for s in range(4)}, **{f'PM{i}': mask for i, (mask, _) in enumerate(PACK)})


def extract(v):
    """N_v -> E_v: the half-step index of the four coefficients of word v, seven bits at bit 8 SLOT of each lane."""
    s = SLOT[v % 4]
    return [('imm', ADD, f'N{v}d', f'N{v}', 'DELTA'), ('imm', AND, f'N{v}h', f'N{v}d', 'HI7'),
            ('imm', MUL, f'N{v}m', f'N{v}h', 88 << (8 * s)), ('imm', AND, f'E{v}', f'N{v}m', f'FM{s}')]


def last(OUT):
    """Instructions from E0..E63 and M (hint mask: bit i for coefficient i) to the 192 bytes at OUT."""
    P = []
    for g in range(16):
        n = lambda s: f'g{g}{s}'
        P += [('bin', ADD, n('a'), f'E{4 * g}', f'E{4 * g + 1}'), ('bin', ADD, n('b'), n('a'), f'E{4 * g + 2}'), ('bin', ADD, n('c'), n('b'), f'E{4 * g + 3}'),
              ('imm', SHR, n('G'), n('c'), 24)]
        src = 'M'
        if g:
            P.append(('imm', SHR, n('m'), 'M', 4 * g)); src = n('m')
        P += [('imm', AND, n('h0'), src, 'NIB'), ('imm', MUL, n('h1'), n('h0'), R1), ('imm', AND, n('h2'), n('h1'), 'NIBU'),
              ('imm', MUL, n('h3'), n('h2'), SPREAD), ('imm', AND, n('H'), n('h3'), 'LSB'),
              ('bin', XOR, n('x0'), n('G'), n('H')), ('imm', ADD, n('X'), n('x0'), 'LSB'),
              ('imm', ADD, n('t0'), n('X'), 'C40'), ('imm', SHR, n('t1'), n('t0'), 7), ('imm', AND, n('t2'), n('t1'), 'LSB'),
              ('imm', MUL, n('t3'), n('t2'), 88), ('bin', SUB, n('Xc'), n('X'), n('t3'))]
        for i, (mask, mult) in enumerate(PACK):
            P += [('imm', AND, n(f'q{i}'), n('Xc'), f'PM{i}'), ('imm', MUL, n(f'r{i}'), n(f'q{i}'), mult)]
        P += [('bin', ADD, n('v0'), n('r0'), n('r1')), ('bin', ADD, n('v1'), n('v0'), n('r2')), ('imm', AND, n('V'), n('v1'), 'VMASK')]
        if g % 2:
            P += [('imm', SHR, n('lo'), n('V'), 24), ('bin', ADD, f'VP{g // 2}', f'g{g - 1}V', n('lo'))]
    for k in range(4):
        for p in range(8):
            src = f'VP{p}'
            if k < 3:
                P.append(('imm', SHL, f'st{k}_{p}', src, 168 - m.L * k)); src = f'st{k}_{p}'
            P.append(('mstore', src, OUT + 48 * k + 6 * p))
    return P


def body(OUT=0, BASE=4096):
    """(instructions, constants, fraction of 2^56 used)."""
    sums = []
    P = transforms(BASE, sums)
    k3, u3 = m.bias(sums)
    return P + last(OUT), dict(K3=k3 * m.ONES, NPL=LIFT1 * m.NP, **ROT, **CONST), u3


def model(words, mask, OUT=0, BASE=4096):
    """The 192 bytes the kernel writes for the 64 junction words of a row and a hint mask."""
    P, K, _ = body(OUT, BASE)
    mem = bytearray(BASE) + b''.join(w.to_bytes(32, 'big') for w in words)
    env = dict(K, M=mask)
    run(P, env, mem, R=RES)
    return bytes(mem[OUT:OUT + 192])


if __name__ == '__main__':
    import random
    rnd = random.Random(9)
    P, K, use = body()
    G2 = m.GAMMA2
    edge = [0, 1, Q - 1, Q - 2] + [j * G2 + d for j in range(1, 88) for d in (-1, 0, 1)]
    for trial in range(60):
        if trial < 20:
            w = [rnd.choice(edge) for _ in range(256)]
        elif trial < 24:
            w = [edge[(i * 7 + trial) % len(edge)] for i in range(256)]
        else:
            w = [rnd.randrange(Q) for _ in range(256)]
        hints = [rnd.randrange(2) if trial % 3 else int(rnd.random() < 0.06) for _ in range(256)]
        words = [m.word(x) << m.L for x in m.junction(m.forward(w))]
        mask = sum(h << i for i, h in enumerate(hints))
        assert model(words, mask) == m.w1_bytes(w, hints), trial
    resid = list(RES) + list(K)
    g = Gen()
    g.st = resid + ['ret', 'M']
    sched(g, P + [('jump', 'ret')], set(resid))
    g.flush()
    size = sum(len(i) if not isinstance(i, tuple) else 3 for i in g.items)
    print('model ok; gas', g.gas, 'bytes', size, 'peak', g.peak, 'lane use', round(use, 4), 'slots', SLOT)
