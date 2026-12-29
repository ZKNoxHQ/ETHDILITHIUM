#!/usr/bin/env python3
# SPDX-License-Identifier: MIT
"""L19c: the symbolic runs of the constructors of the generic verifiers ZKNOX_dilithium{,65,87}.

Reads the pinned init codes tests/generic/ZKNOX_dilithium{,65,87}.bin (solc 0.8.30 --via-ir --optimize
--optimize-runs 1000000 --evm-version osaka, tools/l12_pin.sh), the kernels tests/generic/{matrix,forward}*.hex and
the helper tests/generic/f1600_170.hex. Runs an exact mirror of the symbolic machine of L19c/Sym.lean (`sstep`) on
each init code and writes
  L19c/D{44,65,87}.lean   the data of the run (`P`: init code, jump targets, keccak table, CREATE table, asm),
                          the keccak inputs that the constructor hashes (the two seeds and the two kernel images)
  L19c/R{44,65,87}{a..}.lean  the run in chunks of CHUNK steps, each `decide +kernel`, the last one ending with
                          RETURN of the runtime with its immutables (`outE`) after two creations.
--check regenerates and compares byte for byte. Usage: l19c_gen.py [--check]"""
import sys, os
HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(HERE)
G = os.path.join(ROOT, 'tests', 'generic')
CHUNK = 5000
T = 0x10000
M = 2 ** 256
MASK160 = 2 ** 160 - 1

# ---------------------------------------------------------------- keccak256 (pure Python)
RC = [0x0000000000000001, 0x0000000000008082, 0x800000000000808A, 0x8000000080008000, 0x000000000000808B,
      0x0000000080000001, 0x8000000080008081, 0x8000000000008009, 0x000000000000008A, 0x0000000000000088,
      0x0000000080008009, 0x000000008000000A, 0x000000008000808B, 0x800000000000008B, 0x8000000000008089,
      0x8000000000008003, 0x8000000000008002, 0x8000000000000080, 0x000000000000800A, 0x800000008000000A,
      0x8000000080008081, 0x8000000000008080, 0x0000000080000001, 0x8000000080008008]
ROT = [[0, 36, 3, 41, 18], [1, 44, 10, 45, 2], [62, 6, 43, 15, 61], [28, 55, 25, 21, 56], [27, 20, 39, 8, 14]]
def rol(x, n): return ((x << n) | (x >> (64 - n))) & 0xFFFFFFFFFFFFFFFF if n else x
def kf(A):
    for rc in RC:
        C = [A[x][0] ^ A[x][1] ^ A[x][2] ^ A[x][3] ^ A[x][4] for x in range(5)]
        D = [C[(x - 1) % 5] ^ rol(C[(x + 1) % 5], 1) for x in range(5)]
        A = [[A[x][y] ^ D[x] for y in range(5)] for x in range(5)]
        B = [[0] * 5 for _ in range(5)]
        for x in range(5):
            for y in range(5):
                B[y][(2 * x + 3 * y) % 5] = rol(A[x][y], ROT[x][y])
        A = [[B[x][y] ^ ((~B[(x + 1) % 5][y]) & B[(x + 2) % 5][y]) for y in range(5)] for x in range(5)]
        A[0][0] ^= rc
    return A
def keccak256(data):
    rate = 136
    msg = bytearray(data) + b'\x01'
    while len(msg) % rate: msg += b'\x00'
    msg[-1] |= 0x80
    A = [[0] * 5 for _ in range(5)]
    for off in range(0, len(msg), rate):
        blk = msg[off:off + rate]
        for i in range(rate // 8):
            x, y = i % 5, i // 5
            A[x][y] ^= int.from_bytes(blk[8 * i:8 * i + 8], 'little')
        A = kf(A)
    out = b''
    for i in range(4):
        out += A[i % 5][i // 5].to_bytes(8, 'little')
    return out
assert keccak256(b'').hex() == 'c5d2460186f7233c927e7db2dcc703c0e500b653ca82273b7bfad8045d85a470'

# ---------------------------------------------------------------- the symbolic machine (mirror of L19c/Sym.lean)
def isLit(e): return e[0] == 'lit'
def Lt(n): return ('lit', n)
def isAddr(e): return e[0] in ('arg', 'var')
def isAtom(e): return e[0] in ('arg', 'self', 'value', 'var', 'xh', 'kl')
def binop(o, a, b):
    if o == 1: return (a + b) % M
    if o == 2: return (a * b) % M
    if o == 3: return (a + (M - b % M)) % M
    if o == 4: return 0 if b == 0 else a // b
    if o == 0x10: return int(a < b)
    if o == 0x11: return int(b < a)
    if o == 0x12:
        sa = a - M if a >= 2 ** 255 else a; sb = b - M if b >= 2 ** 255 else b; return int(sa < sb)
    if o == 0x14: return int(a == b)
    if o == 0x16: return a & b
    if o == 0x17: return a | b
    if o == 0x18: return a ^ b
    if o == 0x1b: return (b << a) % M if a < 256 else 0
    if o == 0x1c: return b >> a if a < 256 else 0
    raise Exception(o)
BINS = (1, 2, 3, 4, 0x10, 0x11, 0x12, 0x14, 0x16, 0x17, 0x18, 0x1b, 0x1c)
def xbin(o, a, b):
    if isLit(a) and isLit(b): return Lt(binop(o, a[1], b[1]))
    if o == 0x16 and b == Lt(MASK160) and isAddr(a): return a
    if o == 0x16 and a == Lt(MASK160) and isAddr(b): return b
    if o in (3, 0x18) and a == b: return Lt(0)
    if o == 0x14 and a == b: return Lt(1)
    return ('bin', o, a, b)
def sun(o, a):
    if isLit(a): return Lt((1 if a[1] == 0 else 0) if o == 0x15 else M - 1 - a[1])
    return ('un', o, a)
def sbytes32(v):
    if isLit(v): return [Lt((v[1] >> (8 * (31 - k))) & 255) for k in range(32)]
    return [('byte', k, v) for k in range(32)]
def ofBE(l):
    a = 0
    for b in l: a = a * 256 + b
    return a

class GS:
    def __init__(s, pc, st, mem, ov, md): s.pc, s.st, s.mem, s.ov, s.md = pc, st, mem, ov, md
def clear(ov, a, n): return all(s[0] + len(s[1]) <= a or a + n <= s[0] for s in ov)
def sread1(mem, ov, x):
    for s in ov:
        if s[0] <= x < s[0] + len(s[1]): return s[1][x - s[0]]
    return Lt(mem[x]) if x < T else Lt(0)
def sreadL(mem, ov, a, n):
    if clear(ov, a, n) and a + n <= T: return [Lt(b) for b in mem[a:a + n]]
    return [sread1(mem, ov, a + i) for i in range(n)]
def combine(bs):
    if all(isLit(b) for b in bs): return Lt(ofBE([b[1] for b in bs]))
    if bs and bs[0][0] == 'byte' and bs[0][1] == 0:
        e = bs[0][2]
        if isAtom(e) and bs == sbytes32(e): return e
    return None
def swrite(mem, ov, a, bs):
    if all(isLit(b) and b[1] < 256 for b in bs) and clear(ov, a, len(bs)) and a + len(bs) <= T:
        mem[a:a + len(bs)] = bytes(b[1] for b in bs); return ov
    return [(a, bs)] + ov
class Run:
    def __init__(R, P): R.P = P; R.used = set(); R.kec = []; R.cre = []
    def code(R, p): return R.P['code'][p]
    def scode(R, p):
        Lc = R.P['L']
        if p < Lc: return Lt(R.P['code'][p])
        if p < Lc + 32: return ('byte', p - Lc, ('arg',))
        return Lt(0)
    def ktLookup(R, b):
        for q in R.P['kt']:
            if q[0] == b: return q[1]
        h = int.from_bytes(keccak256(b), 'big')
        R.P['kt'].append((bytes(b), h)); return h
    def step(R, S):
        P = R.P; Lc = P['L']
        if S.pc >= Lc: return ('fail', 'pc')
        o = P['code'][S.pc]; st = S.st
        if o == 0x1a:
            if len(st) < 2: return ('fail',)
            i, x = st[0], st[1]
            if isLit(i) and isLit(x): r = Lt((x[1] // 256 ** (31 - i[1])) % 256 if i[1] < 32 else 0)
            elif isLit(i): r = ('byte', i[1], x) if i[1] < 32 else Lt(0)
            else: return ('fail', 'byte')
            S.st = [r] + st[2:]; S.pc += 1; return ('run', S)
        if o == 0x53:
            if len(st) < 2 or not isLit(st[0]): return ('fail',)
            v = st[1]
            S.ov = swrite(S.mem, S.ov, st[0][1], [Lt(v[1] % 256) if isLit(v) else ('byte', 31, v)])
            S.st = st[2:]; S.pc += 1; return ('run', S)
        if 0x5f <= o <= 0x7f:
            n = o - 0x5f
            if S.pc + 1 + n > Lc: return ('fail',)
            S.st = [Lt(int.from_bytes(P['code'][S.pc + 1:S.pc + 1 + n], 'big'))] + st; S.pc += 1 + n; return ('run', S)
        if 0x80 <= o <= 0x8f:
            if o - 0x80 >= len(st): return ('fail',)
            S.st = [st[o - 0x80]] + st; S.pc += 1; return ('run', S)
        if 0x90 <= o <= 0x9f:
            n = o - 0x90
            if n + 1 >= len(st): return ('fail',)
            st = list(st); st[0], st[n + 1] = st[n + 1], st[0]; S.st = st; S.pc += 1; return ('run', S)
        if o == 0x50:
            if not st: return ('fail',)
            S.st = st[1:]; S.pc += 1; return ('run', S)
        if o == 0x5b: S.pc += 1; return ('run', S)
        if o in (0x15, 0x19):
            if not st: return ('fail',)
            S.st = [sun(o, st[0])] + st[1:]; S.pc += 1; return ('run', S)
        if o in BINS:
            if len(st) < 2: return ('fail',)
            S.st = [xbin(o, st[0], st[1])] + st[2:]; S.pc += 1; return ('run', S)
        return R.ctl(S, o)
    def ctl(R, S, o):
        P = R.P; st = S.st
        def lits(k): return len(st) >= k and all(isLit(x) for x in st[:k])
        if o == 0x51 and lits(1):
            a = st[0][1]
            if clear(S.ov, a, 32) and a + 32 <= T: v = Lt(int.from_bytes(S.mem[a:a + 32], 'big'))
            else: v = combine(sreadL(S.mem, S.ov, a, 32))
            if v is None: return ('fail', 'mload')
            S.st = [v] + st[1:]; S.pc += 1; return ('run', S)
        if o == 0x52 and lits(1) and len(st) >= 2:
            a, v = st[0][1], st[1]
            if isLit(v) and clear(S.ov, a, 32) and a + 32 <= T: S.mem[a:a + 32] = (v[1] % M).to_bytes(32, 'big')
            else: S.ov = swrite(S.mem, S.ov, a, sbytes32(v))
            S.st = st[2:]; S.pc += 1; return ('run', S)
        if o == 0x5e and lits(3):
            d, a, n = st[0][1], st[1][1], st[2][1]
            if clear(S.ov, a, n) and clear(S.ov, d, n) and a + n <= T and d + n <= T: S.mem[d:d + n] = bytes(S.mem[a:a + n])
            else: S.ov = swrite(S.mem, S.ov, d, sreadL(S.mem, S.ov, a, n))
            S.st = st[3:]; S.pc += 1; return ('run', S)
        if o == 0x39 and lits(3):
            d, a, n = st[0][1], st[1][1], st[2][1]
            if a + n <= P['L'] and clear(S.ov, d, n) and d + n <= T: S.mem[d:d + n] = P['code'][a:a + n]
            else: S.ov = swrite(S.mem, S.ov, d, [R.scode(a + i) for i in range(n)])
            S.st = st[3:]; S.pc += 1; return ('run', S)
        if o == 0x56 and lits(1):
            d = st[0][1]
            if P['code'][d:d + 1] != b'\x5b': return ('fail', 'jd')
            R.used.add(d); S.st = st[1:]; S.pc = d; return ('run', S)
        if o == 0x57 and lits(1) and len(st) >= 2:
            d, c = st[0][1], st[1]
            if isLit(c): cv = c[1] != 0
            else:
                cv = None
                for k, v in P['asm']:
                    if k == c: cv = v; break
                if cv is None: return ('fail', 'asm', c)
            S.st = st[2:]
            if not cv: S.pc += 1; return ('run', S)
            if P['code'][d:d + 1] != b'\x5b': return ('fail', 'jd')
            R.used.add(d); S.pc = d; return ('run', S)
        if o == 0x30: S.st = [('self',)] + st; S.pc += 1; return ('run', S)
        if o == 0x34: S.st = [('value',)] + st; S.pc += 1; return ('run', S)
        if o == 0x38: S.st = [Lt(P['L'] + 32)] + st; S.pc += 1; return ('run', S)
        if o == 0x3f and st:
            e = st[0]
            if e == ('arg',): h = P['hx']
            elif e[0] == 'var' and e[1] < S.md:
                h = R.ktLookup(R.cre[e[1]][10:])
            else: return ('fail', 'xh')
            S.st = [Lt(h)] + st[1:]; S.pc += 1; return ('run', S)
        if o == 0x20 and lits(2):
            a, n = st[0][1], st[1][1]
            if not (clear(S.ov, a, n) and a + n <= T): return ('fail', 'kec')
            b = bytes(S.mem[a:a + n]); h = R.ktLookup(b); R.kec.append(b)
            S.st = [Lt(h)] + st[2:]; S.pc += 1; return ('run', S)
        if o == 0xf0 and len(st) >= 3 and st[0] == Lt(0) and isLit(st[1]) and isLit(st[2]):
            a, n = st[1][1], st[2][1]
            if not (clear(S.ov, a, n) and a + n <= T): return ('fail', 'cr')
            R.cre.append(bytes(S.mem[a:a + n]))
            S.st = [('var', S.md)] + st[3:]; S.md += 1; S.pc += 1; return ('run', S)
        if o == 0x00: return ('ret', [], S.md)
        if o == 0xf3 and lits(2): return ('ret', sreadL(S.mem, S.ov, st[0][1], st[1][1]), S.md)
        if o == 0xfd and lits(2): return ('rev',)
        return ('fail', 'op', hex(o), S.pc)

# ---------------------------------------------------------------- Lean printing
def pe(e):
    t = e[0]
    if t == 'lit': return 'E.lit %d' % e[1] if e[1] < 2 ** 64 else 'E.lit 0x%x' % e[1]
    if t in ('arg', 'self', 'value'): return 'E.' + t
    if t == 'var': return 'E.var %d' % e[1]
    if t == 'byte': return 'E.byte %d (%s)' % (e[1], pe(e[2]))
    if t == 'bin': return 'E.bin %d (%s) (%s)' % (e[1], pe(e[2]), pe(e[3]))
    if t == 'un': return 'E.un %d (%s)' % (e[1], pe(e[2]))
    raise Exception(t)
def pl(es): return '[' + ', '.join('(%s)' % pe(e) for e in es) + ']'
def pS(S):
    N = int.from_bytes(S.mem, 'big')
    Ns = '0x%x' % N if N else '0'
    ov = '[' + ', '.join('(%d, %s)' % (a, pl(bs)) for a, bs in S.ov) + ']'
    return '⟨%d, %s,\n  %s,\n  %s, %d⟩' % (S.pc, pl(S.st), Ns, ov, S.md)
def hx(f): return bytes.fromhex(open(os.path.join(G, f)).read().strip())
def wrap(s, w=120): return s

LEVELS = {
    '44': dict(name='ZKNOX_dilithium', imm=[142, 867, 900, 1854, 1898, 2021], vals=[0, 1, 0, 0, 2, 3],
               rt=('L17a.v44Len', 'L17a.v44N'), mx=('L17a.matrix44Len', 'L17a.matrix44N'),
               fw=('L17c.fwd44Len', 'L17c.fwd44N'), imports=['L17a.Image44', 'L17c.FwdImage44']),
    '65': dict(name='ZKNOX_dilithium65', imm=[142, 867, 900, 2301, 2345, 2469], vals=[0, 1, 0, 0, 2, 3],
               rt=('L12.v65Len', 'L12.v65N'), mx=('L12.matrix65Len', 'L12.matrix65N'),
               fw=('L12d.fwd65Len', 'L12d.fwd65N'), imports=['L12.Image65', 'L12d.FwdImage65']),
    '87': dict(name='ZKNOX_dilithium87', imm=[142, 870, 903, 3342, 3386, 3515, 4194], vals=[0, 1, 0, 0, 2, 3, 3],
               rt=('L17b.v87Len', 'L17b.v87N'), mx=('L17b.matrix87Len', 'L17b.matrix87N'),
               fw=('L17d.fwd87Len', 'L17d.fwd87N'), imports=['L17b.Image87', 'L17d.FwdImage87']),
}

def gen(lv):
    cfg = LEVELS[lv]
    init = hx(cfg['name'] + '.bin')
    rt = hx(cfg['name'] + '.bin-runtime')
    mx = hx('matrix%s.hex' % lv); fw = hx('forward%s.hex' % lv); helper = hx('f1600_170.hex')
    h170 = int.from_bytes(keccak256(helper), 'big')
    asm = [(('value',), False)] + [(('un', 0x15, ('un', 0x15, ('var', k))), True) for k in range(2)]
    P = dict(L=len(init), code=init, kt=[], hx=h170, asm=asm)
    R = Run(P)
    S = GS(0, [], bytearray(T), [], 0)
    states = [pS(S)]; counts = []
    n = 0; res = None
    while True:
        k = 0
        while k < CHUNK:
            r = R.step(S); k += 1
            if r[0] != 'run': res = r; break
        counts.append(k)
        if res is not None: break
        states.append(pS(S))
    assert res[0] == 'ret' and res[2] == 2, res[:2]
    out = res[1]
    # the creations: stub ++ matrix, stub ++ forward
    def stub(n): return bytes([0x61, n >> 8, n & 255, 0x80, 0x60, 0x0a, 0x5f, 0x39, 0x5f, 0xf3])
    assert R.cre == [stub(len(mx)) + mx, stub(len(fw)) + fw], 'creates'
    # keccak inputs: seedM, imgM, seedF, imgF
    kins = R.kec
    assert len(kins) == 4 and kins[1] == mx and kins[3] == fw, [len(x) for x in kins]
    seedM, seedF = kins[0], kins[2]
    # expected output: runtime with immutables
    assert len(out) == len(rt)
    ws = [(p + 1, v) for p, v in zip(cfg['imm'], cfg['vals'])]
    terms = [('arg',), ('lit', h170), ('var', 1), ('var', 0)]
    for p in range(len(rt)):
        w = [x for x in ws if x[0] <= p < x[0] + 32]
        if w:
            q, i = w[0]; t = terms[i]
            exp = Lt((t[1] >> (8 * (31 - (p - q)))) & 255) if t[0] == 'lit' else ('byte', p - q, t)
        else: exp = Lt(rt[p])
        assert out[p] == exp, (p, out[p], exp)
    kt = {bytes(b): h for b, h in P['kt']}
    hs = [kt[seedM], kt[mx], kt[seedF], kt[fw]]
    jds = sorted(R.used)
    ns = 'V' + lv
    files = {}
    D = []
    D.append('/- SPDX-License-Identifier: MIT\n   Generated by tools/l19c_gen.py from tests/generic/%s.bin. Do not edit.\n'
             '   The data of the symbolic run of the constructor of the generic ML-DSA-%s verifier (L19c/Sym.lean): the init\n'
             '   code (%d bytes, then the 32-byte helper address), the jump targets of the run, the keccak table (the\n'
             '   matrix seed and image, the fused seed and the forward image, which the constructor hashes before each\n'
             '   CREATE), the init codes of the two CREATEs (stub ++ kernel image), the hash of the helper f1600_170.hex,\n'
             '   the assumptions (CALLVALUE 0, both created addresses nonzero), and the expected output `outE`: the\n'
             '   runtime with its immutables (helper, its code hash, forward kernel = var 1, matrix kernel = var 0). -/\n'
             % (cfg['name'], lv, len(init)))
    for imp in ['L19c.Img'] + cfg['imports']: D.append('import %s\n' % imp)
    D.append('set_option autoImplicit false\nset_option relaxedAutoImplicit false\n\nnamespace L19c.%s\nopen MLDSA.KS.Deploy (E)\n\n' % ns)
    D.append('/-- The init code without its argument. -/\ndef L : Nat := %d\n\ndef K : Nat :=\n  %s\n\n' % (len(init), wrap('0x' + init.hex())))
    D.append('/-- The matrix seed that the constructor inflates and hashes. -/\ndef seedMLen : Nat := %d\n\ndef seedM : Nat :=\n  %s\n\n' % (len(seedM), wrap('0x' + seedM.hex())))
    D.append('/-- The fused (forward) seed that the constructor inflates and hashes. -/\ndef seedFLen : Nat := %d\n\ndef seedF : Nat :=\n  %s\n\n' % (len(seedF), wrap('0x' + seedF.hex())))
    D.append('/-- keccak256 of the seeds, of the kernel images and of the helper (MATRIX%s_SEED_HASH, MATRIX%s_HASH,\n    FUSED%s_SEED_HASH, FUSED%s_HASH, F1600_CODEHASH of the sources). -/\n' % (lv, lv, lv, lv))
    D.append('def HSM : Nat := 0x%064x\ndef HM : Nat := 0x%064x\ndef HSF : Nat := 0x%064x\ndef HF : Nat := 0x%064x\n' % tuple(hs))
    D.append('def H170 : Nat := 0x%064x\n\n' % h170)
    D.append('/-- The jump targets of the run. -/\ndef jds : List Nat := %s\n\n' % wrap(str(jds)))
    D.append('/-- **The data of the run.** -/\ndef P : GP where\n  L := L\n  K := K\n  T := 0x10000\n  jds := jds\n'
             '  kt := [(seedMLen, seedM, HSM), (%s, %s, HM), (seedFLen, seedF, HSF), (%s, %s, HF)]\n' % (cfg['mx'][0], cfg['mx'][1], cfg['fw'][0], cfg['fw'][1]))
    D.append('  hx := H170\n  cr := [(%s + 10, kinit %s %s), (%s + 10, kinit %s %s)]\n' % (cfg['mx'][0], cfg['mx'][0], cfg['mx'][1], cfg['fw'][0], cfg['fw'][0], cfg['fw'][1]))
    D.append('  asm := [(.value, false), (.un 21 (.un 21 (.var 0)), true), (.un 21 (.un 21 (.var 1)), true)]\n\n')
    D.append('/-- The immutables: operand start, value (0 helper, 1 its code hash, 2 forward kernel, 3 matrix kernel). -/\n')
    D.append('def ws : List (Nat × Nat) := %s\n\n' % str(ws).replace(' ', '').replace(',(', ', (').replace('),', '),'))
    D.append('/-- The runtime that the constructor returns, as terms. -/\ndef outE : List E := immOutE %s %s ws [.arg, .lit H170, .var 1, .var 0]\n\n' % cfg['rt'])
    D.append('end L19c.%s\n' % ns)
    files['L19c/D%s.lean' % lv] = ''.join(D)
    letters = 'abcdefghijklmnop'
    for i, c in enumerate(counts):
        F = []
        F.append('/- SPDX-License-Identifier: MIT\n   Generated by tools/l19c_gen.py. Do not edit.\n'
                 '   Chunk %d of the symbolic run of the constructor of the generic ML-DSA-%s verifier (%d steps). -/\n' % (i, lv, c))
        F.append('import L19c.%s\n' % ('D' + lv if i == 0 else 'R%s%s' % (lv, letters[i - 1])))
        F.append('set_option autoImplicit false\nset_option relaxedAutoImplicit false\n\nnamespace L19c.%s\nopen MLDSA.KS.Deploy (E)\n\n' % ns)
        src = 'S0' if i == 0 else 'S%d' % i
        if i < len(counts) - 1:
            F.append('def S%d : GS := %s\n\n' % (i + 1, states[i + 1]))
            F.append('theorem run%d : srun P %d (.run %s) = .run S%d := by decide +kernel\n\n' % (i, c, src, i + 1))
        else:
            F.append('theorem run%d : srun P %d (.run %s) = .ret outE 2 := by decide +kernel\n\n' % (i, c, src))
        F.append('end L19c.%s\n' % ns)
        files['L19c/R%s%s.lean' % (lv, letters[i])] = ''.join(F)
    return files, counts

def main():
    check = '--check' in sys.argv
    lvs = [a for a in sys.argv[1:] if a in LEVELS] or list(LEVELS)
    bad = False
    for lv in lvs:
        files, counts = gen(lv)
        for f, txt in files.items():
            p = os.path.join(ROOT, f)
            if check:
                if not os.path.exists(p) or open(p).read() != txt:
                    print('l19c_gen: %s differs' % f); bad = True
            else:
                open(p, 'w').write(txt)
        print('l19c_gen: ML-DSA-%s: %d steps in %d chunks %s' % (lv, sum(counts), len(counts), 'checked' if check else 'written'))
    if bad: sys.exit(1)

if __name__ == '__main__':
    main()
