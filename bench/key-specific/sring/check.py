# SPDX-License-Identifier: MIT
"""Checks of the S layout, piece by piece.

python3 sring/check.py [MUTANTS]   (from bench/key-specific, after
python3 sring/slab.py && python3 sring/make.py)

Each piece is the code the tail or the key contract runs, wrapped so that it
takes its input as calldata and returns its output. A call runs in the
interpreter of sring/evm.py, where its result must equal the reference
computed on integers from the definitions of sring/smath.py and FIPS 204, and
then in revm (glam/ksbench, AMSTERDAM rules), which must return the same bytes.

math      forward, inverse, junction and the key points of sring/smath.py
          against the NTT of FIPS 204 and the product of polynomials.
forward   decode and forward kernel on response frames: random, every
          coefficient at a bound of FIPS 204 or one beyond, all fields at an
          end of their range. Output: the 64 elements of the response and the
          range flag.
challenge the draw record of sring/Draw44S.sol (real draws and records with
          repeated and extreme samples) and the SampleInBall refill, through
          the same forward kernel. Dense refill polynomials (every
          coefficient 1 or -1) reach every word, which 39 coefficients do not.
slab      the key contract of benchmark keys and of keys of extreme residues
          on forward outputs at random and at the ends of their range.
inverse   the inverse kernel on rows built from a chosen w' (random, around
          every boundary of Decompose) with random, sparse and full hints,
          against w1Encode(UseHint) of FIPS 204.
keys      sring/key-s.mjs against the model of sring/slab.py, byte for byte.

With MUTANTS, that many mutants of each piece (one bit of a pushed constant)
run on the same calls in the interpreter; a mutant is killed when a call
differs. Half of them are drawn among the bits that change an element of S
and must be killed: any bit of a rotation, and the bits 34 to 55 of a lane of
a Plantard multiplier (twist, twiddle, untwist, key constant), which change
the residue it stands for. The others are counted, not explained one by one:
a low bit of a multiplier lane only adds a multiple of q to a sum, and the
masks, biases, lifts, addresses and shifts have bits that change nothing on
any input (a bias that stays in its window, a mask bit under the cut of the
phase).
"""
import hashlib, json, os, random, subprocess as sp, sys, tempfile
from pathlib import Path as P

HERE = P(__file__).resolve().parent
ROOT = HERE.parent
sys.path.insert(0, str(HERE))
import make                     # noqa: E402  (changes to bench/key-specific)
import smath as m               # noqa: E402
import fwd, inv, slab as sl, kernel as sk     # noqa: E402
from gen import *               # noqa: E402
from evm import run             # noqa: E402

Q = m.Q
KS = os.environ.get('KSBENCH', str(ROOT / 'glam/ksbench/target/release/ksbench'))
LAY, TPL = make.s_layout()
ZS, CB, SIZE = LAY['ZS'], LAY['SLOT'] + 2048, LAY['A_TERM']
ZB = ZS + LAY['zcopy']
LO, HI = m.BETA + 1, (1 << 18) - m.BETA - 1
CALLDATACOPY, RETURN, STOP = 0x37, 0xF3, 0x00


def revm(code, calls, name):
    """Run calls [(calldata, expected return, label)] of one contract in revm."""
    addr = '0x' + f'{0x7700:040x}'
    sc = dict(sender='0x' + '11' * 20, spec='AMSTERDAM', deploy=[], accounts=[dict(addr=addr, code='0x' + code.hex())],
              calls=[dict(to=addr, data='0x' + d.hex(), expect='0x' + e.hex(), label=lab) for d, e, lab in calls])
    path = P(tempfile.gettempdir()) / name
    path.write_text(json.dumps(sc))
    r = sp.run([KS, 'bench', str(path)], capture_output=True, text=True)
    path.unlink()
    assert r.returncode == 0 and 'MISMATCH' not in r.stdout + r.stderr, (name, (r.stdout + r.stderr)[-2000:])


def tally(calls):
    count = {}
    for c in calls:
        count[c[2]] = count.get(c[2], 0) + 1
    return ', '.join(f'{k} {v}' for k, v in count.items())


def up(e):
    """Elements of S as the 2048 bytes of 64 words, residues one lane up."""
    return b''.join((m.word(x) << m.L).to_bytes(32, 'big') for x in e)


# --- the pieces as contracts ------------------------------------------------------

def copy(g, dst, src, n):
    g.push(n); g.push(src); g.push(dst); g.op(CALLDATACOPY, 3, push=False)


def ret(g, at, n):
    g.push(n); g.push(at); g.op(RETURN, 2, push=False)


def piece_forward(challenge):
    """Response: 576 bytes -> 64 words and the range flag. Challenge: the word
    of mload(SIZE), then 2048 bytes at CB -> 64 words."""
    resid, vals = sk.residents()
    sub_f, order_in, order_out, _ = sk.sub_forward(resid, ZB)
    g = Gen()
    if challenge:
        copy(g, SIZE, 0, 32); copy(g, CB, 32, 2048)
    else:
        copy(g, ZB, 0, 576)
    for r in resid:
        g.push(vals[r], r)
    if challenge:
        sk.challenge(g, resid, order_in, CB, SIZE)
        g.label('s_rc')
    else:
        g.ref('s_rc', 'ret'); g.ref('s_dec'); g.op(JUMP, 1, push=False)
        g.label('s_rc')
    g.st = resid + order_out
    prog = [('mstore', n, ZS + 32 * int(n[1:])) if n[0] == 'E' else ('pop', n) for n in reversed(order_out)]
    sched(g, prog, set(resid))
    for i in range(4):
        g.dup(f'ACC{i}'); g.push(fwd.GUARDS[i]); g.op(AND, 2)
        if i:
            g.op(OR, 2)
    g.op(0x15, 1); g.op(0x15, 1)                 # any guard bit: 1
    g.push(ZS + 2048); g.op(MSTORE, 2, push=False)
    ret(g, ZS, 2080)
    if challenge:
        sk.refill(g, resid, CB)
    g.flush()
    return sk.assemble(g.items + sub_f)[0]


def piece_inverse():
    """2048 bytes of junction words, then the hint mask -> 192 bytes of w1."""
    resid, vals = sk.residents()
    sub_i, _ = sk.sub_inverse(resid, ZS)
    g = Gen()
    copy(g, ZS, 0, 2080)
    for r in resid:
        g.push(vals[r], r)
    g.ref('s_done', 'ret'); g.push(ZS + 2048); g.op(MLOAD, 1, 'M')
    g.ref('s_inv'); g.op(JUMP, 1, push=False)
    g.label('s_done')
    ret(g, sk.OUT, 192)
    g.flush()
    return sk.assemble(g.items + sub_i)[0]


def call(code, data):
    out = run(code, data)[0]
    assert out is not None
    return out


def both(name, code, calls):
    """calls: [(calldata, reference, label)]. Interpreter against the reference, then revm."""
    for data, want, label in calls:
        assert call(code, data) == want, (name, label)
    revm(code, calls, f'sring-{name}.json')


# --- mutants ---------------------------------------------------------------------

def pushes(code):
    """[(offset of the immediate, length)] of the pushed constants."""
    out, pc = [], 0
    while pc < len(code):
        op = code[pc]
        if 0x60 <= op <= 0x7F:
            out.append((pc + 1, op - 0x5F)); pc += op - 0x5F
        elif op in (DUPN, SWAPN, EXCHANGE):
            pc += 1
        pc += 1
    return out


def mutants(name, code, calls, count, rnd, rule):
    """rule: {constant: None for a rotation, or the bit of lane 0 in the pushed
    multiplier}. A bit that must change the result is `strict`."""
    if not count:
        return ''
    sites = [(at, n, int.from_bytes(code[at:at + n], 'big')) for at, n in pushes(code) if n >= 2]
    hard = [x for x in sites if x[2] in rule]
    assert hard, name

    def strict(v, j):
        return v in rule and (rule[v] is None or (j - rule[v]) % m.L >= 34)

    tot = {True: [0, 0], False: [0, 0]}
    for i in range(count):
        while True:
            at, n, v = rnd.choice(hard if i % 2 else sites)
            j = rnd.randrange(8 * n)
            if not i % 2 or strict(v, j):
                break
        kind = strict(v, j)
        mut = bytearray(code)
        mut[at + n - 1 - j // 8] ^= 1 << (j % 8)
        killed = False
        for data, want, _ in calls:
            try:
                killed = run(bytes(mut), data, maxsteps=200000)[0] != want
            except Exception:
                killed = True
            if killed:
                break
        tot[kind][0] += 1; tot[kind][1] += killed
        assert killed or not kind, (name, 'a mutant that changes an element of S survives', at, j)
    return (f'; mutants: {tot[True][1]} of {tot[True][0]} that change an element of S killed, '
            f'{tot[False][1]} of {tot[False][0]} others killed')


def rules(*programs, extra=()):
    """The multipliers of the given instruction lists: {pushed constant: bit of
    lane 0}. A twist is pushed divided by 2^SHIFT of its word, the others by
    2^56 (their operand is one lane up); a rotation has no lane (None)."""
    r = {v: None for v in (m.B, m.B ** 2, m.B ** 3)}
    r.update({v: -m.L for v in extra})
    for prog in programs:
        for ins in prog:
            if ins[0] in ('smul', 'lmul', 'pmul', 'rotbin') and not isinstance(ins[-1], str):
                twist = ins[0] == 'smul' and ins[2][0] == 'X'
                r[ins[-1]] = -fwd.SHIFT[int(ins[2][1:]) % 8] if twist else -m.L
    return r


# --- math ------------------------------------------------------------------------

def check_math(rnd):
    for _ in range(4):
        p = [rnd.randrange(Q) for _ in range(256)]
        a = [rnd.randrange(Q) for _ in range(256)]
        e, f = m.forward(p), m.forward(a)
        assert m.inverse(e) == p and e == m.from_ntt(m.ntt(p))
        assert m.inverse([m.smul(x, y) for x, y in zip(e, f)]) == m.intt([x * y % Q for x, y in zip(m.ntt(p), m.ntt(a))])
        d = m.junction(e)
        inv64 = pow(64, -1, Q)
        back = m.unwords([m.sscale(m.ssum(m.smul(d[8 * (v % 8) + n0], m.rho(-(8 * n0 + 1) * v)) for n0 in range(8)),
                                   inv64) for v in range(64)])
        assert back == p
    assert m.spow(m.rho(8), 8) == [0, 1, 0, 0] and m.spow(m.RHO, 64) == [0, 1, 0, 0]
    print('math: forward, inverse and junction of sring/smath.py agree with the NTT of FIPS 204 and the product of polynomials')


# --- forward ---------------------------------------------------------------------

def zbytes(fields):
    return sum(x << (18 * i) for i, x in enumerate(fields)).to_bytes(576, 'little')


def forward_calls(rnd):
    calls = []

    def add(fields, label):
        z = [(m.GAMMA1 - f) % Q for f in fields]
        bad = any(not LO <= f <= HI for f in fields)
        calls.append((zbytes(fields), up(m.forward(z)) + int(bad).to_bytes(32, 'big'), label))

    for _ in range(6):
        add([rnd.randrange(LO, HI + 1) for _ in range(256)], 'random')
    for v in (LO, HI, 1 << 17):
        add([v] * 256, 'constant')
    for _ in range(4):
        add([rnd.choice((LO, HI)) for _ in range(256)], 'bounds')
    for i in range(0, 256, 5):
        f = [rnd.randrange(LO, HI + 1) for _ in range(256)]
        f[(i * 37 + 11) % 256] = rnd.choice((LO, HI))
        add(f, 'one at a bound')
        f[(i * 37 + 11) % 256] = rnd.choice((LO - 1, HI + 1, 0, (1 << 18) - 1))
        add(f, 'one beyond')
    for v in (0, (1 << 18) - 1):
        add([v] * 256, 'all beyond')
    return calls


def bias_ok(sums, word):
    """The lanes of a mutated bias still keep every phase of `sums` exact."""
    d = [(word >> (m.L * t)) & (m.B - 1) for t in range(4)]
    return all(s.lo[t] + (s.dlo[t] + d[t] - (1 << m.CUT)) * Q >= 0 and s.hi[t] + (s.dhi[t] + d[t]) * Q < m.B
               for s in sums for t in range(4))


def check_forward(rnd, count):
    code = piece_forward(False)
    calls = forward_calls(rnd)
    both('forward', code, calls)
    note = mutants('forward', code, calls[:12] + calls[-12:], count, rnd, rules(fwd.body()[0]))
    print(f'forward: {len(calls)} response frames ({tally(calls)}): the 64 elements and the range flag{note}')


# --- challenge -------------------------------------------------------------------

def draws(ctilde):
    s = hashlib.shake_256(ctilde).digest(136)
    signs = int.from_bytes(s[:8], 'little'); pos = 8
    samples = []
    for i in range(256 - m.TAU, 256):
        while s[pos] > i:
            pos += 1
        samples.append(s[pos]); pos += 1
    return samples, [(signs >> k) & 1 for k in range(m.TAU)]


def challenge(samples, signs):
    c = [0] * 256
    for k, (j, s) in enumerate(zip(samples, signs)):
        i = 256 - m.TAU + k
        c[i] = c[j]
        c[j] = Q - 1 if s else 1
    return c


def record(samples, signs, rnd):
    """Draw record of sring/Draw44S.sol: the slot of each sample, then 8 times its sign."""
    def word(lo, hi):
        b = bytearray(rnd.randrange(256) for _ in range(32))
        for k, x in enumerate(samples[lo:hi]):
            b[k] = sk.record_byte(x)
        return bytes(b)
    sg = lambda lo, hi: bytes(8 * signs[k] for k in range(lo, hi)).ljust(32, b'\0')
    return word(0, 24) + sg(0, 24) + word(24, 39) + sg(24, 39)


def refill_bytes(c):
    out = bytearray(2048)
    for n, v in enumerate(c):
        out[8 * (n ^ 3):8 * (n ^ 3) + 8] = v.to_bytes(8, 'big')
    return bytes(out)


def challenge_calls(rnd):
    calls = []

    def add(samples, signs, label, refill=False):
        c = challenge(samples, signs)
        if refill:
            data = (2048).to_bytes(32, 'big') + refill_bytes(c)
        else:
            data = (128).to_bytes(32, 'big') + record(samples, signs, rnd).ljust(2048, b'\0')
        calls.append((data, up(m.forward(c)) + bytes(32), label))

    for _ in range(12):
        add(*draws(rnd.randbytes(32)), 'drawn')
    idx = range(256 - m.TAU, 256)
    for label, samples in (('own index', list(idx)), ('zero', [0] * m.TAU), ('previous', [i - 1 for i in idx]),
                           ('low', [k for k in range(m.TAU)]), ('mixed', [rnd.randrange(i + 1) for i in idx])):
        for signs in ([0] * m.TAU, [1] * m.TAU, [rnd.randrange(2) for _ in range(m.TAU)]):
            add(samples, signs, label)
    for _ in range(4):
        add(*draws(rnd.randbytes(32)), 'refill', True)
    add([0] * m.TAU, [1] * m.TAU, 'refill', True)
    for c in ([1] * 256, [Q - 1] * 256, [rnd.choice((1, Q - 1)) for _ in range(256)], [rnd.choice((0, 1, Q - 1)) for _ in range(256)]):
        calls.append(((2048).to_bytes(32, 'big') + refill_bytes(c), up(m.forward(c)) + bytes(32), 'dense refill'))
    return calls


def check_challenge(rnd, count):
    code = piece_forward(True)
    calls = challenge_calls(rnd)
    both('challenge', code, calls)
    note = mutants('challenge', code, calls[:6] + calls[-6:], count, rnd, rules(fwd.body()[0]))
    print(f'challenge: {len(calls)} frames ({tally(calls)}): the 64 elements of the challenge{note}')


# --- slab ------------------------------------------------------------------------

NODE = """
import('./sring/key-s.mjs').then(async m => {
  const fs = await import('node:fs'), e = await import('ethers')
  const {blob44} = await import('./bench/mldsa/blob44.mjs')
  const wallet = JSON.parse(fs.readFileSync('out/inputs/44/wallet44.json', 'utf8'))
  const vectors = JSON.parse(fs.readFileSync('out/inputs/44/mldsa44_vectors.json', 'utf8')).vectors
  const c = m.compiler(44), out = []
  for (let i = 0; i < 8; i++) {
    const pk = vectors[wallet[i].count].pk
    out.push({blob: e.hexlify(blob44(e.getBytes(pk))), code: c.bind(c.compile(pk), [])})
  }
  console.log(JSON.stringify(out))
})
"""


def node_keys():
    return json.loads(sp.run(['node', '-e', NODE], capture_output=True, text=True, cwd=ROOT, check=True).stdout)


def key_elements(blob):
    polys, _ = m.blob_polys(blob)
    return [[m.from_ntt(polys[4 * i + j]) for j in range(4)] + [m.from_ntt([(Q - x) % Q for x in polys[16 + i]])] for i in range(4)]


def key_code(hat):
    """Slab of the key elements hat[i][j][n]."""
    consts = {(n, i, j): m.plant_word(m.sscale(hat[i][j][n], Q - 1) if n // 8 in fwd.NEG else hat[i][j][n])[1] * fwd.BINV % m.NP
              for n in range(64) for i in range(4) for j in range(5)}
    return sl.fill(TPL, consts)


def slab_reference(e, hat):
    out = b''
    for i in range(4):
        r = [m.ssum(m.smul(e[j][n], hat[i][j][n]) for j in range(5)) for n in range(64)]
        out += up(m.junction(r))
    return out


def check_slab(rnd, count, keys):
    rand_el = lambda: [rnd.randrange(Q) for _ in range(4)]
    ends = lambda: [rnd.choice((0, Q - 1)) for _ in range(4)]
    # A benchmark key runs as sring/key-s.mjs compiled it (without tr).
    hats = [('benchmark key', key_elements(k['blob']), bytes.fromhex(k['code'][2:])[:-64]) for k in keys[:2]]
    for label, hat in (('key of q - 1', [[[[Q - 1] * 4] * 64] * 5] * 4),
                       ('key of ends', [[[ends() for _ in range(64)] for _ in range(5)] for _ in range(4)])):
        hats.append((label, hat, key_code(hat)))
    report, mut_note = [], ''
    for label, hat, code in hats:
        data = [[[rand_el() for _ in range(64)] for _ in range(5)] for _ in range(3)]
        data += [[[[v] * 4] * 64] * 5 for v in (0, Q - 1)]
        data += [[[ends() for _ in range(64)] for _ in range(5)] for _ in range(4)]
        # One word at an end against the others at the other end: the widest sums of a class.
        for v in (0, Q - 1):
            e = [[[Q - 1 - v] * 4 for _ in range(64)] for _ in range(5)]
            for n in range(0, 64, 9):
                e[n % 5][n] = [v] * 4
            data.append(e)
        calls = [(b''.join(up(e[j]) for j in range(5)), slab_reference(e, hat), label) for e in data]
        both('slab', code, calls)
        report.append(f'{label} {len(calls)}')
        if label == 'benchmark key' and not mut_note:
            consts = sl.constants(keys[0]['blob'])[0]
            mut_note = mutants('slab', code, calls[:4], count, rnd, rules(extra=consts.values()))
    print(f'slab: {", ".join(report)} inputs: the junction words of the four rows{mut_note}')


# --- inverse ---------------------------------------------------------------------

def check_inverse(rnd, count):
    code = piece_inverse()
    g2 = m.GAMMA2
    edge = [0, 1, Q - 1, Q - 2] + [j * g2 + d for j in range(1, 89) for d in (-1, 0, 1) if j * g2 + d < Q]
    calls = []
    for trial in range(48):
        if trial < 16:
            w, label = [rnd.choice(edge) for _ in range(256)], 'boundaries'
        elif trial < 20:
            w, label = [edge[(i * 7 + trial) % len(edge)] for i in range(256)], 'every boundary'
        elif trial < 24:
            w, label = [(0, Q - 1, g2, 87 * g2 + 1)[trial - 20]] * 256, 'constant'
        else:
            w, label = [rnd.randrange(Q) for _ in range(256)], 'random'
        hints = [(rnd.randrange(2), int(rnd.random() < 0.06), 1, 0)[trial % 4] for _ in range(256)]
        mask = sum(h << i for i, h in enumerate(hints))
        calls.append((up(m.junction(m.forward(w))) + mask.to_bytes(32, 'big'), m.w1_bytes(w, hints), label))
    both('inverse', code, calls)
    note = mutants('inverse', code, calls[:10] + calls[-10:], count, rnd, rules(inv.body()[0], extra=inv.UT))
    print(f'inverse: {len(calls)} rows ({tally(calls)}): the 192 bytes of w1Encode(UseHint){note}')


# --- keys ------------------------------------------------------------------------

def check_keys(keys):
    for k in keys:
        consts, tr = sl.constants(k['blob'])
        assert sl.fill(TPL, consts) + tr == bytes.fromhex(k['code'][2:])
    print(f'keys: sring/key-s.mjs and the model of sring/slab.py give the same contract for {len(keys)} keys '
          f'({len(keys[0]["code"]) // 2 - 1} bytes)')


if __name__ == '__main__':
    count = int(sys.argv[1]) if len(sys.argv) > 1 else 0
    rnd = random.Random(20261224)
    check_math(rnd)
    keys = node_keys()
    check_keys(keys)
    check_forward(rnd, count)
    check_challenge(rnd, count)
    check_slab(rnd, count, keys)
    check_inverse(rnd, count)
