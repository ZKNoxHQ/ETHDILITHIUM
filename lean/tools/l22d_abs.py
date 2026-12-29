"""Python mirror of the Lean abstract interpreter of L22d (L22d/Abs.lean): flattened SSA programs over
reads/constants, forms over variables (KS Fwd domain), phase extractions, dot products. Used by the generator
to compute the interval tables and to pre-check the kernel decisions."""
import sys, os
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
from l22d_lean import load_defs, norm, stores, ev

q = 8380417
PB = 1 << 512
B = 1 << 64
M256 = (1 << 256) - 1
HI = sum(0xffffffff00000000 << (64 * i) for i in range(4))
LO = sum(0xffffffff << (64 * i) for i in range(4))
SC = q << 192
MX = M256
X13 = 0x00000000000000000000000007ffffff00000000000000000000000007ffffff
D13 = 0x7fe00100000000007ffffff0000000007fe00100000000007ffffff
SPL = 1 + (1 << 64) + (1 << 128) + (1 << 192)

# ---------------------------------------------------------------- programs
OPS2 = ['wadd', 'wsub', 'wmul', 'wand', 'wor', 'wxor', 'wshl', 'wshr', 'wmod']

class Prog:
    """Flattened SSA: entries are (op, args) with args ('k', v) | ('r', i) | ('v', j)."""
    def __init__(self):
        self.reads = []   # read address expressions (normalized trees)
        self.ents = []
        self.memo = {}
    def leaf(self, e):
        if e[0] == 'k':
            return ('k', e[1])
        if e[0] == 'rd':
            a = e[1]
            if a not in self.reads:
                self.reads.append(a)
            return ('r', self.reads.index(a))
        key = e
        if key in self.memo:
            return ('v', self.memo[key])
        args = tuple(self.leaf(x) for x in e[1:])
        self.ents.append((e[0], args))
        self.memo[key] = len(self.ents) - 1
        return ('v', len(self.ents) - 1)

def build(defs, name, nvals=None):
    base, st = stores(norm(defs[name][1], defs))
    assert base == ('mem',)
    P = Prog()
    outs = []
    for a, v in st[:nvals] if nvals else st:
        r = P.leaf(v)
        outs.append((a, r))
    return P, outs, st

# ---------------------------------------------------------------- concrete evaluation
def cval(op, a):
    if op == 'wadd': return (a[0] + a[1]) & M256
    if op == 'wsub': return (a[0] - a[1]) & M256
    if op == 'wmul': return (a[0] * a[1]) & M256
    if op == 'wand': return a[0] & a[1]
    if op == 'wor': return a[0] | a[1]
    if op == 'wxor': return a[0] ^ a[1]
    if op == 'wshl': return (a[1] << a[0]) & M256 if a[0] < 256 else 0
    if op == 'wshr': return a[1] >> a[0] if a[0] < 256 else 0
    if op == 'wmod': return a[0] % a[1] if a[1] else 0
    if op == 'wmulmod': return (a[0] * a[1]) % a[2] if a[2] else 0
    raise ValueError(op)

def run_conc(P, env):
    vals = []
    def g(x):
        return x[1] if x[0] == 'k' else env[x[1]] if x[0] == 'r' else vals[x[1]]
    for op, args in P.ents:
        vals.append(cval(op, [g(x) for x in args]))
    return vals

# ---------------------------------------------------------------- forms (KS Fwd)
def ins(k, a, L):
    out = []
    for i, p in enumerate(L):
        if p[0] == k:
            return out + [(k, p[1] + a)] + L[i + 1:]
        out.append(p)
    return out + [(k, a)]

def addT(L, M):
    for p in M:
        L = ins(p[0], p[1], L)
    return L

def scaleT(c, L): return [(p[0], c * p[1]) for p in L]
def fadd(f, g): return (f[0] + g[0], addT(f[1], g[1]))
def fscale(c, f): return (c * f[0], scaleT(c, f[1]))
def fsub(f, g): return fadd(f, fscale(-1, g))

def ivT(G, L):
    lo = hi = 0
    for (k, a) in reversed(L):
        if k < len(G):
            v = G[k]
            lo += min(a * v[0], a * v[1]); hi += max(a * v[0], a * v[1])
    return lo, hi

def iv(G, f):
    lo, hi = ivT(G, f[1])
    return f[0] + lo, f[0] + hi

def aOf(a): return (a * q + (1 << 63)) // (1 << 64)
def rOf(a): return a * q - aOf(a) * (1 << 64)
def formA(f): return (aOf(f[0]), [(k, aOf(a)) for k, a in f[1]])
def formR(f): return (rOf(f[0]), [(k, rOf(a)) for k, a in f[1]])

def meanP(G, L):
    m = mb = mc = 0
    for (k, a) in reversed(L):
        if k < len(G):
            v = G[k]
            m = (a % q) * v[2] + m; mb = (a % q) * v[3] + mb; mc = a * v[4] + mc
    return m, mb, mc

def extractOK(G, f):
    P = iv(G, f); R = iv(G, formR(f))
    W = (1 << 64) - 1
    return (0 <= R[0] + (min(P[0], 0) // W) * q - 0xffffffff * q) and (R[1] + (max(P[1], 0) // W) * q < (1 << 64))

def newVar(G, f):
    A = formA(f)
    m = meanP(G, A[1])
    return (0, q - 1, m[0], m[1], (m[2] + A[0]) % q)

# ---------------------------------------------------------------- abstract values
# ('c', v) | ('lin', f) | ('hi', f) | ('rot', f) | ('xr', f) | ('ng', f) | ('mk', f, neg, K) | ('dt', f, neg, K)
# | ('sh', f, neg, K) | ('out', f1, n1, K1, f2, n2, K2)

def splat(v):
    c = v % B
    return c if v == c * SPL else None

def aslin(a):
    if a[0] == 'lin': return a[1]
    if a[0] == 'c':
        c = splat(a[1])
        if c is not None: return (c, [])
    return None

class Fail(Exception): pass

def astep(G, op, a):
    """One entry: returns (G', aw)."""
    if all(x[0] == 'c' for x in a):
        return G, ('c', cval(op, [x[1] for x in a]))
    if op == 'wadd':
        f, g = aslin(a[0]), aslin(a[1])
        if f is not None and g is not None: return G, ('lin', fadd(f, g))
    if op == 'wsub':
        if a[0] == ('c', D13) and a[1][0] == 'xr': return G, ('ng', a[1][1])
        f, g = aslin(a[0]), aslin(a[1])
        if f is not None and g is not None: return G, ('lin', fsub(f, g))
    if op == 'wmul':
        for x, y in ((a[0], a[1]), (a[1], a[0])):
            if x[0] == 'c' and y[0] == 'lin':
                if x[1] < B: return G, ('lin', fscale(x[1], y[1]))
                return G, ('mk', y[1], False, x[1])
            if x[0] == 'c' and y[0] == 'ng':
                return G, ('mk', y[1], True, x[1])
    if op == 'wand':
        for x, y in ((a[0], a[1]), (a[1], a[0])):
            if x == ('c', HI) and y[0] == 'lin': return G, ('hi', y[1])
            if x == ('c', LO) and y[0] == 'rot':
                f = y[1]
                if not extractOK(G, f): raise Fail('extract %r' % (iv(G, f),))
                G2 = G + [newVar(G, f)]
                return G2, ('lin', (0, [(len(G), 1)]))
    if op == 'wmulmod':
        x, y, n = a
        if n == ('c', MX):
            if x[0] == 'hi' and y == ('c', SC): return G, ('rot', x[1])
            if y[0] == 'hi' and x == ('c', SC): return G, ('rot', y[1])
    if op == 'wxor':
        for x, y in ((a[0], a[1]), (a[1], a[0])):
            if x == ('c', X13) and y[0] == 'lin': return G, ('xr', y[1])
    if op == 'wmod':
        if a[0][0] == 'mk' and a[1] == ('c', q): return G, ('dt',) + a[0][1:]
    if op == 'wshl':
        if a[0] == ('c', 64) and a[1][0] == 'dt': return G, ('sh',) + a[1][1:]
    if op == 'wor':
        if a[0][0] == 'dt' and a[1][0] == 'sh': return G, ('out',) + a[0][1:] + a[1][1:]
    raise Fail('no rule %s %r' % (op, [x[0] for x in a]))

def arun(P, G, inp):
    avs = []
    def g(x):
        return ('c', x[1]) if x[0] == 'k' else inp[x[1]] if x[0] == 'r' else avs[x[1]]
    for op, args in P.ents:
        G, aw = astep(G, op, [g(x) for x in args])
        avs.append(aw)
    return G, avs

# ---------------------------------------------------------------- NTT tables (KS Fwd Stages0)
def rev8(k):
    r = 0
    for i in range(8): r = r * 2 + ((k >> i) & 1)
    return r
def zeta(k): return pow(1753, rev8(k), q)
def gI(s, n): return n if n % (2 * 2 ** (5 - s)) < 2 ** (5 - s) else n - 2 ** (5 - s)
def gJ(s, n): return n + 2 ** (5 - s) if n % (2 * 2 ** (5 - s)) < 2 ** (5 - s) else n
def gW(s, n): return zeta(2 ** s + n // (2 * 2 ** (5 - s)))
def gPlus(s, n): return n % (2 * 2 ** (5 - s)) < 2 ** (5 - s)
def gstep(s, T, n):
    if gPlus(s, n): return T[gI(s, n)] + gW(s, n) * T[gJ(s, n)]
    return T[gI(s, n)] + (q - gW(s, n)) * T[gJ(s, n)]
_gt = {0: [PB ** n for n in range(64)]}
def gtab(s):
    if s not in _gt:
        T = gtab(s - 1)
        _gt[s] = [gstep(s - 1, T, n) for n in range(64)]
    return _gt[s]
def gbound(s): return 1 if s == 0 else gbound(s - 1) + q * gbound(s - 1)

def congP(k, sig, P, R):
    for _ in range(k):
        if sig * (P % PB) % q != R % PB % q: return False
        P //= PB; R //= PB
    return True
