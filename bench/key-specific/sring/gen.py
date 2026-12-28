# SPDX-License-Identifier: MIT
"""Small code generator for the kernels of the S layout.

A body is first written as a list of abstract instructions over named values
(sched). The scheduler then derives the stack moves: an operand is consumed in
place at its last use and copied otherwise, with DUP/SWAP, and DUPN, SWAPN and
EXCHANGE of EIP-8024 below the sixteenth item. The moves of an instruction are
the shortest sequence found by a breadth-first search (seven moves at most).

Output: items as tail/asm.py takes them (bytes, ('label', n), ('push2', n)).
"""
from collections import Counter

DUPN, SWAPN, EXCHANGE = 0xE6, 0xE7, 0xE8
ADD, MUL, SUB, MOD, MULMOD, AND, OR, XOR, NOT, BYTE, SHL, SHR = 1, 2, 3, 6, 9, 0x16, 0x17, 0x18, 0x19, 0x1A, 0x1B, 0x1C
POP, MLOAD, MSTORE, JUMP, JUMPI, JUMPDEST, MCOPY = 0x50, 0x51, 0x52, 0x56, 0x57, 0x5B, 0x5E
COMM = {ADD, MUL, AND, OR, XOR}
GASOF = {ADD: 3, MUL: 5, SUB: 3, MOD: 5, MULMOD: 8, AND: 3, OR: 3, XOR: 3, NOT: 3, BYTE: 3, SHL: 3, SHR: 3,
         POP: 2, MLOAD: 3, MSTORE: 3, JUMP: 8, JUMPI: 10, JUMPDEST: 1, 0x15: 3, 0x14: 3, 0x35: 3, 0x36: 2}


def enc_single(n):
    assert 17 <= n <= 235, n
    return (n + 111) % 256


def enc_pair(n, m):
    assert 1 <= n < m and n + m <= 30, (n, m)
    k = (n - 1) * 16 + (m - 1) if m <= 16 else (29 - m) * 16 + (n - 1)
    return k ^ 143


class Gen:
    def __init__(self, stack=()):
        self.items = []
        self.buf = bytearray()
        self.st = list(stack)       # symbolic stack, top last
        self.gas = 0                # static gas of the emitted instructions (MCOPY and memory excluded)
        self.peak = len(self.st)
        self.fresh = 0

    # -- raw emission -------------------------------------------------------
    def flush(self):
        if self.buf:
            self.items.append(bytes(self.buf))
            self.buf = bytearray()

    def label(self, name):
        self.flush()
        self.items.append(('label', name))
        self.gas += 1

    def ref(self, name, tag=None):
        """PUSH2 of a label."""
        self.flush()
        self.items.append(('push2', name))
        self.st.append(tag)
        self.gas += 3
        self.peak = max(self.peak, len(self.st))

    def push(self, v, tag=None, width=None):
        n = max(width or 0, (v.bit_length() + 7) // 8)
        self.buf.append(0x5F + n)
        self.buf += v.to_bytes(n, 'big')
        self.st.append(tag)
        self.gas += 2 if n == 0 else 3
        self.peak = max(self.peak, len(self.st))

    def op(self, code, pops, out=None, push=True):
        assert len(self.st) >= pops, (hex(code), self.st[-4:])
        self.buf.append(code)
        del self.st[len(self.st) - pops:]
        if push:
            self.st.append(out)
        self.gas += GASOF.get(code, 3)

    def dupd(self, d, tag=None):
        assert 1 <= d <= len(self.st), (d, len(self.st))
        if d <= 16:
            self.buf.append(0x7F + d)
        else:
            self.buf += bytes([DUPN, enc_single(d)])
        self.st.append(self.st[-d] if tag is None else tag)
        self.gas += 3
        self.peak = max(self.peak, len(self.st))

    def swapd(self, d):
        """Exchange the top with item d + 1."""
        assert 1 <= d < len(self.st), (d, len(self.st))
        if d <= 16:
            self.buf.append(0x8F + d)
        else:
            self.buf += bytes([SWAPN, enc_single(d)])
        self.st[-1], self.st[-d - 1] = self.st[-d - 1], self.st[-1]
        self.gas += 3

    def exch(self, n, m):
        """Exchange items n + 1 and m + 1."""
        self.buf += bytes([EXCHANGE, enc_pair(n, m)])
        self.st[-n - 1], self.st[-m - 1] = self.st[-m - 1], self.st[-n - 1]
        self.gas += 3

    def depth(self, name):
        for d in range(1, len(self.st) + 1):
            if self.st[-d] == name:
                return d
        raise KeyError(name)

    def dup(self, name):
        self.dupd(self.depth(name))

    def tmp(self, base='t'):
        self.fresh += 1
        return f'{base}%{self.fresh}'

    # -- operand placement --------------------------------------------------
    def arrange(self, orders, last, consts=()):
        """Bring operands to the top. orders: acceptable tuples (top, second, ...).
        last: names consumed by this instruction (no copy may remain). Names in
        consts are residents: copied from wherever they lie."""
        names = set(orders[0])
        vals = [x for x in orders[0] if x not in consts]
        depths = {x: self.depth(x) for x in vals}
        for x in vals:
            assert self.st.count(x) == 1, (x, self.st[-20:])
        D = max(list(depths.values()) + [0])
        # Reduced problem: the top D items, operands by role, the others anonymous.
        role = {x: f'v{i}' for i, x in enumerate(vals)}
        role.update({c: 'c:' + c for c in names if c in consts})
        rs = tuple(role.get(x, f'o{i}') if x in role and x not in consts else f'o{i}' for i, x in enumerate(self.st[len(self.st) - D:]))
        key = (rs, tuple(tuple(role[x] for x in o) for o in orders), tuple(sorted(role[x] for x in vals if x in last)))
        plan = PLANS.get(key)
        if plan is None:
            plan = PLANS[key] = search(*key)
        for mv in plan:
            if mv[0] == 'dup':
                self.dupd(mv[1])
            elif mv[0] == 'dupc':
                self.dup(mv[1])
            elif mv[0] == 'swap':
                self.swapd(mv[1])
            else:
                self.exch(mv[1], mv[2])
        assert tuple(self.st[-1:-len(orders[0]) - 1:-1]) in orders, (orders, self.st[-6:])


PLANS = {}
QPRIME = 8380417


def search(rs, orders, last, limit=7):
    """Shortest moves from the reduced stack rs (top last) to one of the orders."""
    k = len(orders[0])
    need = {}
    for x in orders[0]:
        need[x] = need.get(x, 0) + 1
    cs = [x for x in need if x.startswith('c:')]

    def done(st):
        if tuple(st[-1:-k - 1:-1]) not in orders:
            return False
        for x, n in need.items():
            c = st.count(x)
            if x in cs:
                if c != n:
                    return False
            elif (c != n) if x in last else (c != n + 1):
                return False
        return True

    if done(rs):
        return ()
    seen = {rs}
    frontier = [(rs, ())]
    for _ in range(limit):
        nxt = []
        for st, path in frontier:
            n = len(st)
            pos = sorted({d for d in range(1, n + 1) if st[-d] in need})
            moves = [('dupc', c[2:]) for c in cs if st.count(c) < need[c]]
            for d in pos:
                x = st[-d]
                if x not in cs and x not in last and st.count(x) <= need[x]:
                    moves.append(('dup', d))
            for d in sorted(set([1, 2, 3, 4] + [x - 1 for x in pos if x > 1])):
                if 1 <= d < n:
                    moves.append(('swap', d))
            for a in (1, 2, 3):
                for b in sorted(set([2, 3, 4] + [x - 1 for x in pos])):
                    if a < b < n and a + b <= 30:
                        moves.append(('exch', a, b))
            for mv in moves:
                s = list(st)
                if mv[0] == 'dupc':
                    s.append('c:' + mv[1])
                elif mv[0] == 'dup':
                    s.append(s[-mv[1]])
                elif mv[0] == 'swap':
                    s[-1], s[-mv[1] - 1] = s[-mv[1] - 1], s[-1]
                else:
                    s[-mv[1] - 1], s[-mv[2] - 1] = s[-mv[2] - 1], s[-mv[1] - 1]
                t = tuple(s)
                if t in seen:
                    continue
                seen.add(t)
                p = path + (mv,)
                if done(t):
                    return p
                nxt.append((t, p))
        frontier = nxt
    raise RuntimeError(('no placement', rs, orders, last))


def sched(g, prog, consts=()):
    """Run abstract instructions on generator g.

    Values named in `consts` are stack residents: always copied, never consumed.
      ('mload', out, addr)             out = mload(addr)
      ('mstore', x, addr)              mstore(addr, x)
      ('imm', op, out, x, value)       out = op(value, x)   value pushed last (on top): SHL/SHR/MUL/AND/ADD by a constant
      ('bin', op, out, a, b)           out = op(a, b)       a is the top operand (SUB: a - b)
      ('phaseu', op, out, a, b)        out = LOU & (HI & op(a, b)) * q: the residues of the lanes, one lane up (residents HI, LOU)
      ('smul', out, x, value)          out = mulmod(value, x, NP)                  (resident NP; value: a number or a resident)
      ('rotbin', op, out, a, b, value) out = mulmod(value, op(a, b), NP): NP is placed under the operands
      ('pmul', op, out, a, b, value)   out = mulmod(value, phaseu(op(a, b)), NP)
      ('lmul', out, addr, value)       out = mulmod(value, mload(addr), NP)
      ('top', x)                       x is brought to the top (no use)
      ('accum', NAME, x)               resident NAME |= x, in place
      ('jump', x), ('pop', x)          jump to x, drop x
    """
    uses = Counter()
    for ins in prog:
        for x in operands(ins):
            if x not in consts:
                uses[x] += 1

    def last_of(names):
        c = Counter(n for n in names if n not in consts)
        out = set()
        for n, k in c.items():
            assert uses[n] >= k, (n, uses[n], k)
            if uses[n] == k:
                out.add(n)
            uses[n] -= k
        return out

    for ins in prog:
        kind = ins[0]
        if kind == 'mload':
            g.push(ins[2]); g.op(MLOAD, 1, ins[1])
        elif kind == 'mstore':
            g.arrange([(ins[1],)], last_of([ins[1]]))
            g.push(ins[2]); g.op(MSTORE, 2, push=False)
        elif kind == 'imm':
            _, op, out, x, value = ins
            g.arrange([(x,)], last_of([x]))
            if isinstance(value, str):
                g.dup(value)
            else:
                g.push(value)
            g.op(op, 2, out)
        elif kind == 'bin':
            _, op, out, a, b = ins
            orders = [(a, b), (b, a)] if op in COMM else [(a, b)]
            g.arrange(orders, last_of([a, b]))
            g.op(op, 2, out)
        elif kind == 'phaseu':
            _, op, out, a, b = ins
            orders = [(a, b), (b, a)] if op in COMM else [(a, b)]
            g.arrange(orders, last_of([a, b]))
            g.op(op, 2, 'p')
            g.dup('HI'); g.op(AND, 2, 'h')
            g.push(QPRIME); g.op(MUL, 2, 'm')
            g.dup('LOU'); g.op(AND, 2, out)
        elif kind == 'smul':
            _, out, x, value = ins
            g.arrange([(x, 'NP')], last_of([x]), consts)
            g.dup(value) if isinstance(value, str) else g.push(value)
            g.op(MULMOD, 3, out)
        elif kind in ('rotbin', 'pmul'):
            _, op, out, a, b, value = ins
            orders = [(a, b, 'NP'), (b, a, 'NP')] if op in COMM else [(a, b, 'NP')]
            g.arrange(orders, last_of([a, b]), consts)
            g.op(op, 2, 'p')
            if kind == 'pmul':
                g.dup('HI'); g.op(AND, 2, 'h')
                g.push(QPRIME); g.op(MUL, 2, 'm')
                g.dup('LOU'); g.op(AND, 2, 'r')
            g.dup(value) if isinstance(value, str) else g.push(value)
            g.op(MULMOD, 3, out)
        elif kind == 'lmul':
            _, out, addr, value = ins
            g.dup('NP'); g.push(addr); g.op(MLOAD, 1, 'l')
            g.push(value)
            g.op(MULMOD, 3, out)
        elif kind == 'top':
            g.arrange([(ins[1],)], {ins[1]})
        elif kind == 'accum':
            _, acc, x = ins
            g.arrange([(x,)], last_of([x]))
            d = g.depth(acc)
            g.dupd(d); g.op(OR, 2, 'u')
            g.swapd(d - 1); g.op(POP, 1, push=False)
            g.st[-(d - 1)] = acc
        elif kind == 'jump':
            g.arrange([(ins[1],)], last_of([ins[1]]))
            g.op(JUMP, 1, push=False)
        elif kind == 'pop':
            g.arrange([(ins[1],)], last_of([ins[1]]))
            g.op(POP, 1, push=False)
        else:
            raise ValueError(ins)
    left = {n for n, k in uses.items() if k}
    assert not left, left


def operands(ins):
    k = ins[0]
    if k in ('mload', 'lmul', 'top'):
        return []
    if k in ('mstore', 'jump', 'pop'):
        return [ins[1]]
    if k in ('smul', 'accum'):
        return [ins[2]]
    if k == 'imm':
        return [ins[3]] + ([ins[4]] if isinstance(ins[4], str) else [])
    return [ins[3], ins[4]]


M256 = (1 << 256) - 1


def run(prog, env, mem=None, R=None):
    """Interpret abstract instructions on integers (the model of the body)."""
    mem = {} if mem is None else mem
    for ins in prog:
        k = ins[0]
        if k == 'mload':
            env[ins[1]] = int.from_bytes(mem[ins[2]:ins[2] + 32], 'big') if isinstance(mem, bytearray) else mem[ins[2]]
        elif k == 'mstore':
            if isinstance(mem, bytearray):
                mem[ins[2]:ins[2] + 32] = env[ins[1]].to_bytes(32, 'big')
            else:
                mem[ins[2]] = env[ins[1]]
        elif k in ('jump', 'pop', 'top'):
            pass
        elif k == 'imm':
            _, op, out, x, value = ins
            v = env[value] if isinstance(value, str) else value
            env[out] = alu(op, v, env[x])
        elif k == 'bin':
            _, op, out, a, b = ins
            env[out] = alu(op, env[a], env[b])
        elif k == 'phaseu':
            _, op, out, a, b = ins
            env[out] = (((alu(op, env[a], env[b]) & R['HI']) * QPRIME) & M256) & R['LOU']
        elif k == 'smul':
            env[ins[1]] = env[ins[2]] * (env[ins[3]] if isinstance(ins[3], str) else ins[3]) % R['NP']
        elif k in ('rotbin', 'pmul'):
            _, op, out, a, b, value = ins
            v = alu(op, env[a], env[b])
            if k == 'pmul':
                v = (((v & R['HI']) * QPRIME) & M256) & R['LOU']
            env[out] = v * (env[value] if isinstance(value, str) else value) % R['NP']
        elif k == 'lmul':
            env[ins[1]] = int.from_bytes(mem[ins[2]:ins[2] + 32], 'big') * ins[3] % R['NP']
        elif k == 'accum':
            env[ins[1]] = env[ins[1]] | env[ins[2]]
    return env


def alu(op, a, b):
    """a is the top operand."""
    if op == ADD: return (a + b) & M256
    if op == SUB: return (a - b) & M256
    if op == MUL: return (a * b) & M256
    if op == AND: return a & b
    if op == OR: return a | b
    if op == XOR: return a ^ b
    if op == SHL: return (b << a) & M256 if a < 256 else 0
    if op == SHR: return b >> a if a < 256 else 0
    raise ValueError(op)
