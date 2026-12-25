# SPDX-License-Identifier: MIT
"""Key code of the S layout of ML-DSA-44: one contract, one MULMOD per entry.

python3 sring/slab.py             (from bench/key-specific)
SRING_SLAB=compact python3 sring/slab.py   the transform as one subroutine

The slab takes the five forward outputs (four responses, then the challenge,
2048 bytes each, residues one lane up as sring/fwd.py leaves them, word
n = n0 + 8 n1) as calldata and returns the four rows of w' = A z - c t1 2^d,
64 words per row, at the junction of the two transforms of the inverse:

    R_n      = sum over the five columns of MULMOD(E, K, 2^224 + 1)
    D_(n0,u) = phase(sum over n1 of R_(n0 + 8 n1) Z^(-n1 u))     at word 8 u + n0

K holds the element of S of the key entry at point n (sring/smath.py) as
Plantard multipliers, times 2^-56 for the lane of the input, negated for
n1 = 5, 6, 7. The sum over n1 is the first transform of the inverse
(fwd.zdft8): its roots are powers of Z, so it runs on the sums R as they are,
with twelve butterflies and five lane rotations, and one phase per word
returns residues one lane up. Its bias and its lift are two resident
constants; the bounds hold for any key.

For a class n0 the forty input words stay on the stack for the four rows.
The 1280 constants are the only key-dependent bytes: sring/key-s.mjs fills
them. Writes sring/generated/slab44.json (slab44c.json for the compact form).

Two forms of the same computation. `inline` (the default) repeats the
transform for each of the 32 pairs (class, row): the fewest gas. `compact`
calls one copy of it: a smaller contract, cheaper to create, for a jump and a
few stack moves more per pair. Each form has its template and its
implementation, built for the size of its key contract (sring/make.py:
DFS44G3 and DFS44G3C); SRING_SLAB selects the form in every script.
"""
from pathlib import Path as P
import json, os, sys

HERE = P(__file__).resolve().parent
sys.path.insert(0, str(HERE))
from gen import *            # noqa: E402
import smath as m            # noqa: E402
import fwd                   # noqa: E402

ROWS, COLS = 4, 5
INPUT_BYTES, OUT = 2048 * COLS, 2048 * ROWS
BINV = fwd.BINV                                 # the input residues are one lane up
Q = m.Q
LIFT = 2 * COLS                                 # a sum of five products is below 5 (2^224 + 1)
ANY = [Q - 1] * 4                               # multiplier lanes of an unknown key
MODE = os.environ.get('SRING_SLAB', 'inline')
assert MODE in ('inline', 'compact'), MODE
ENTRY = (7, 3, 1, 5, 6, 2, 0, 4)                # compact: the inputs of the subroutine, top last
FILE = 'generated/slab44c.json' if MODE == 'compact' else 'generated/slab44.json'


def marker(i):
    return (0xA5 << 216) | (i << 8) | 0x5A


INS = {(j, k): f'e{j}_{k}' for k in range(8) for j in range(COLS)}      # the forty inputs of a class


def sums_of_row(n0, i, marks):
    """(names, Sums, instructions) of the eight sums R of row i in class n0."""
    x, t, make = [], [], []
    for k in range(8):
        n, r, mk = n0 + 8 * k, f'r{i}_{k}', []
        s = None
        for j in range(COLS):
            marks[n, i, j] = marker(len(marks))
            mk.append(('smul', f'{r}m{j}', INS[j, k], marks[n, i, j]))
            if j:
                mk.append(('bin', ADD, f'{r}s{j}', f'{r}s{j - 1}' if j > 1 else f'{r}m0', f'{r}m{j}'))
            e = m.Sum.element(Q - 1, ANY)
            s = e if s is None else s + e
        x.append(fwd.lifted(mk, f'{r}s{COLS - 1}', k, 'K', 'NPL')); make.append(mk)
        t.append(s.lift(LIFT) if k == 1 else s)
    return x, t, make


def program(n0, marks, sums):
    """Instructions of class n0 in the inline form (the forty inputs are residents)."""
    P_ = []
    for i in range(ROWS):
        x, t, make = sums_of_row(n0, i, marks)

        def out(u, op, a, b, first, i=i):
            d = f'd{i}_{u}'
            P_.extend([('phaseu', op, d, a, b), ('mstore', d, 2048 * i + 32 * (8 * u + n0))])
        fwd.zdft8(P_, sums, f'z{i}', x, t, make, out, inverse=True)
    return P_


def transform(sums, t):
    """Compact form: the transform of eight sums that lie on the stack (ENTRY,
    top last); the eight phased words are left on the stack."""
    P_ = []
    fwd.zdft8(P_, sums, 'z', [f'i{k}' for k in range(8)], t, [None] * 8,
              lambda u, op, a, b, first: P_.append(('phaseu', op, f'o{u}', a, b)), inverse=True)
    return P_


def build(mode=None):
    """(items, marks, residents, fraction of 2^56 used, gas of one call, peak of the stack, inline programs)."""
    mode = mode or MODE
    marks, sums, progs = {}, [], []
    for n0 in range(8):
        progs.append(program(n0, marks, sums))
    k, use = m.bias(sums)
    res = dict(HI=m.HIGH, LOU=m.LOW << m.L, NP=m.NP, K=k * m.ONES, NPL=LIFT * m.NP, **fwd.ROT)
    cs = set(res) | set(INS.values())
    g = Gen()
    for r, v in res.items():
        g.push(v, r)
    extra, tail = 0, []
    if mode == 'compact':
        sub = Gen()
        sub.label('zd')
        sub.st = list(res) + list(INS.values()) + ['ret'] + [f'i{k}' for k in ENTRY]
        _, t0, _ = sums_of_row(0, 0, {})
        sched(sub, transform([], t0) + [('jump', 'ret')], cs)
        left = sub.st[len(res) + len(INS):]              # the outputs as the subroutine leaves them
        sub.flush()
        tail, extra = sub.items, sub.gas
    for n0 in range(8):
        for kk in range(8):
            for j in range(COLS):
                g.push(2048 * j + 32 * (n0 + 8 * kk)); g.op(0x35, 1, INS[j, kk])
        if mode == 'inline':
            sched(g, progs[n0], cs)
        else:
            for i in range(ROWS):
                x, _, make = sums_of_row(n0, i, {})
                g.ref(f'b{n0}_{i}', 'ret')
                P_ = []
                for kk in ENTRY:
                    P_ += [(ins[0], ins[1], ins[2], marks[n0 + 8 * kk, i, int(ins[1][-1])]) if ins[0] == 'smul' else ins for ins in make[kk]]
                sched(g, P_, cs)
                assert g.st[-8:] == [x[kk] for kk in ENTRY], g.st[-9:]
                g.ref('zd'); g.op(JUMP, 1, push=False)
                g.gas += extra
                g.label(f'b{n0}_{i}')
                g.st = g.st[:-9] + list(left)
                sched(g, [('mstore', o, 2048 * i + 32 * (8 * int(o[1:]) + n0)) for o in reversed(left)], cs)
        for _ in INS:
            g.op(POP, 1, push=False)
        assert g.st == list(res)
    g.push(OUT); g.push(0); g.buf.append(0xF3)
    g.flush()
    return g.items + tail, marks, res, use, g.gas, g.peak, progs


def slab():
    """(code with zero constants, [(offset, n, row, column)], facts)."""
    from kernel import assemble
    items, marks, res, use, gas, peak, _ = build()
    code = bytearray(assemble(items)[0])
    where, pc = {}, 0
    while pc < len(code):
        op = code[pc]
        if 0x60 <= op <= 0x7F:
            n = op - 0x5F
            if n == 28:
                where[int.from_bytes(code[pc + 1:pc + 29], 'big')] = pc + 1
            pc += n
        elif op in (DUPN, SWAPN, EXCHANGE):
            pc += 1
        pc += 1
    patches = []
    for (n, i, j), v in marks.items():
        at = where[v]
        code[at:at + 28] = bytes(28)
        patches.append((at, n, i, j))
    return bytes(code), sorted(patches), dict(mode=MODE, gas=gas, peak=peak, use=round(use, 4))


# --- model of sring/key-s.mjs -------------------------------------------------

def constants(blob):
    """{(n, row, column): constant} for an expanded key (bench/mldsa/blob44.mjs), and tr."""
    polys, tr = m.blob_polys(blob)
    out = {}
    hat = [[m.from_ntt(polys[4 * i + j]) for j in range(4)] + [m.from_ntt([(Q - x) % Q for x in polys[16 + i]])] for i in range(ROWS)]
    for n in range(64):
        for i in range(ROWS):
            for j in range(COLS):
                el = hat[i][j][n]
                out[n, i, j] = m.plant_word(m.sscale(el, Q - 1) if n // 8 in fwd.NEG else el)[1] * BINV % m.NP
    return out, tr


def fill(template, consts):
    code = bytearray.fromhex(template['code'])
    for at, n, i, j in template['patches']:
        assert code[at - 1] == 0x7B and not any(code[at:at + 28])
        code[at:at + 28] = consts[n, i, j].to_bytes(28, 'big')
    return bytes(code)


def template():
    return json.loads((HERE / FILE).read_text())


def rows(data, consts):
    """Integer model of the slab (the instructions of the inline form on
    integers): data[j][n] words -> the 64 words of each row, word 8 u + n0."""
    _, marks, res, _, _, _, progs = build('inline')
    val = {v: consts[key] for key, v in marks.items()}
    mem = bytearray(OUT + 32)
    for n0, P_ in enumerate(progs):
        env = dict(res)
        env.update({name: data[j][n0 + 8 * k] for (j, k), name in INS.items()})
        run([(i[0], i[1], i[2], val[i[3]]) if i[0] == 'smul' and i[3] in val else i for i in P_], env, mem, R=res)
    return [[int.from_bytes(mem[2048 * i + 32 * w:2048 * i + 32 * w + 32], 'big') for w in range(64)] for i in range(ROWS)]


def reference(polys, hat):
    """The same words from the definition: polys[j] the five input polynomials
    (their elements E are computed here), hat[i][j] the key elements."""
    e = [m.forward(p) for p in polys]
    out = []
    for i in range(ROWS):
        r = [m.ssum(m.smul(e[j][n], hat[i][j][n]) for j in range(COLS)) for n in range(64)]
        out.append([m.word(x) << m.L for x in m.junction(r)])
    return out


def main():
    code, patches, facts = slab()
    out = dict(q=Q, lane=m.L, qinv=hex(m.QINV), binv=hex(BINV), size=len(code), input=INPUT_BYTES, out=OUT,
               vinv=m.VINV, point=m.POINT, neg=list(fwd.NEG), code=code.hex(), patches=patches, **facts)
    (HERE / FILE).write_text(json.dumps(out) + '\n')
    print(f"slab ({MODE}): {len(code)} bytes, {len(patches)} constants, {facts['gas']} gas before memory, "
          f"stack {facts['peak']}, {facts['use']} of 2^56 used")


if __name__ == '__main__':
    main()
