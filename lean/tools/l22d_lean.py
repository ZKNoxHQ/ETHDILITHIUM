"""Parser and evaluator for the generated pieces of L21d (L21d/P*.lean): s-expressions over
wadd/wsub/wmul/... , wordAt reads of `mem`, piece variables y0..y5 and references to earlier defs."""
import re

M256 = (1 << 256) - 1

def tok(s):
    return re.findall(r'\(|\)|[A-Za-z_][A-Za-z_0-9.]*|0x[0-9a-fA-F]+|\d+', s)

def parse(ts, i=0):
    t = ts[i]
    if t == '(':
        out = []
        i += 1
        while ts[i] != ')':
            e, i = parse(ts, i)
            out.append(e)
        return out, i + 1
    if t.startswith('0x'):
        return ('n', int(t, 16)), i + 1
    if t.isdigit():
        return ('n', int(t)), i + 1
    return ('s', t), i + 1

def load_defs(path):
    """name -> (params, body tree) for every `def name (E : Env3) (y0 ... : Nat) (mem : Nat → Nat) : T :=` body."""
    src = open(path).read()
    defs = {}
    for m in re.finditer(r'^def (\w+) \(E : Env3\) \(([^)]*) : Nat\) \(mem : Nat → Nat\) : [^\n]*:=\n((?:  .*\n)+)', src, re.M):
        name, ps, body = m.group(1), m.group(2).split(), m.group(3)
        ts = tok(body)
        if ts[0] != '(':
            ts = ['('] + ts + [')']
        e, j = parse(ts, 0)
        assert j == len(ts), name
        defs[name] = (ps, e)
    return defs

def norm(e, defs):
    """Turn the parse into nested tuples: ('k',n) | ('y',name) | ('mem',) | (op, args...) | ('rd', addr) ;
    references to defs are inlined (with the same variable names)."""
    if isinstance(e, tuple):
        if e[0] == 'n':
            return ('k', e[1])
        if e[1] == 'mem':
            return ('mem',)
        return ('y', e[1])
    head = e[0]
    assert head[0] == 's', e
    h = head[1]
    if h in defs:
        ps, body = defs[h]
        args = e[1:]
        assert len(args) == len(ps) + 2, h
        for a, p in zip(args[1:-1], ps):
            assert a == ('s', p), (h, a, p)
        return norm(body, defs)
    if h == 'wordAt':
        assert e[1] == ('s', 'mem'), e
        return ('rd', norm(e[2], defs))
    return (h,) + tuple(norm(a, defs) for a in e[1:])

def ev(e, y, mem):
    """Concrete evaluation: y = dict of variables, mem = word reader (addr -> word)."""
    h = e[0]
    if h == 'k': return e[1]
    if h == 'y': return y[e[1]]
    if h == 'rd': return mem(ev(e[1], y, mem))
    a = [ev(x, y, mem) for x in e[1:]]
    if h == 'wadd': return (a[0] + a[1]) & M256
    if h == 'wsub': return (a[0] - a[1]) & M256
    if h == 'wmul': return (a[0] * a[1]) & M256
    if h == 'wand': return a[0] & a[1]
    if h == 'wor': return a[0] | a[1]
    if h == 'wxor': return a[0] ^ a[1]
    if h == 'wshl': return (a[1] << a[0]) & M256 if a[0] < 256 else 0
    if h == 'wshr': return a[1] >> a[0] if a[0] < 256 else 0
    if h == 'wmod': return a[0] % a[1] if a[1] else 0
    if h == 'wmulmod': return (a[0] * a[1]) % a[2] if a[2] else 0
    raise ValueError(h)

def stores(e):
    """An mstore chain -> (base, [(addr, value)]) in program order."""
    out = []
    while e[0] == 'mstore':
        out.append((e[2], e[3]))
        e = e[1]
    return e, out[::-1]
