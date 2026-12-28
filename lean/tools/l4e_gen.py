#!/usr/bin/env python3
# SPDX-License-Identifier: MIT
"""L4e: write (or with --check, compare) the generated Lean files of the SHAKE helper inlined in DFQ65G2/G3.

Input: tests/helper/g_870_18307.hex, the runtime bytes [870, 18307) of DFQ65G2 (identical in DFQ65G3; with KSROOT,
`--artifacts` compares it with artifacts/DFQ65G{2,3}.bin and with shake/gen_f1600_65.py build(32) relocated by
+1130). From 870: the raw route (JUMPDEST, the register prefix, PUSH2 1472 JUMP), the JUMPDEST at 1129, and
build(32) at 1130. Outputs, all under L4e/ (the Lean checks run every piece against the image, `codeOK`, so
these files carry no trust):
  Image.lean     the bytes as one number (`gByte`);
  RoundOps.lean  roundStart/roundEnd (the round pieces are L2's `roundPieces k`, checked equal here);
  PathOps.lean   the raw route 870 -> 2156 and the raw exit 13527 -> RETURN;
  LegOps.lean    the legs of the marked inputs of n < 136 bytes (n != 48) and the output leg;
  LegOps2.lean   the legs on 48, 832 and 1088 bytes;
  LegOps3.lean   the legs of the generic absorb loop.
The legs are read off traces of the concrete interpreter below, entered at 1130 with the stack [marker, self]
and the calldata marker ++ input (or at 870 with [800, self] and 800 bytes for the raw route).
usage: l4e_gen.py [--check] [--artifacts KSROOT]"""
import sys
from pathlib import Path
HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE))
from helper_pieces import decode, pieces as lin_pieces, lean_pieces  # noqa: E402
from helper_sponge import pieces, lean  # noqa: E402

ROOT = HERE.parent
BASE, END, B = 870, 18307, 1130
R0, RE, THETA48, RAW = 1026 + B, 12397 + B, 1070 + B, 1472
MARK = 0xface6504 << 224
SELF = 1
M = (1 << 256) - 1


def load():
    h = (ROOT / 'tests/helper/g_870_18307.hex').read_text().strip()
    reg = bytes.fromhex(h)
    assert len(reg) == END - BASE
    return h, bytes(BASE) + reg


def run(code, cd, start, stack, trace=None):
    st, mem, pc = list(reversed(stack)), bytearray(4096), start
    jds = set()
    i = 0
    while i < len(code):
        if code[i] == 0x5b:
            jds.add(i)
        i += 1 + (code[i] - 0x5f if 0x60 <= code[i] <= 0x7f else 0)

    def cdl(o):
        return int.from_bytes(bytes(cd[o + k] if o + k < len(cd) else 0 for k in range(32)), 'big')
    while True:
        o = code[pc]
        if trace is not None:
            trace.append(pc)
        if 0x5f <= o <= 0x7f:
            w = o - 0x5f
            st.append(int.from_bytes(code[pc + 1:pc + 1 + w], 'big'))
            pc += 1 + w
            continue
        if 0x80 <= o <= 0x8f:
            st.append(st[-(o - 0x7f)])
        elif 0x90 <= o <= 0x9f:
            k = o - 0x8f
            st[-1], st[-1 - k] = st[-1 - k], st[-1]
        elif o == 0x01: a, b = st.pop(), st.pop(); st.append((a + b) & M)
        elif o == 0x02: a, b = st.pop(), st.pop(); st.append((a * b) & M)
        elif o == 0x03: a, b = st.pop(), st.pop(); st.append((a - b) & M)
        elif o == 0x06: a, b = st.pop(), st.pop(); st.append(a % b if b else 0)
        elif o == 0x10: a, b = st.pop(), st.pop(); st.append(int(a < b))
        elif o == 0x11: a, b = st.pop(), st.pop(); st.append(int(a > b))
        elif o == 0x14: a, b = st.pop(), st.pop(); st.append(int(a == b))
        elif o == 0x15: a = st.pop(); st.append(int(a == 0))
        elif o == 0x16: a, b = st.pop(), st.pop(); st.append(a & b)
        elif o == 0x17: a, b = st.pop(), st.pop(); st.append(a | b)
        elif o == 0x18: a, b = st.pop(), st.pop(); st.append(a ^ b)
        elif o == 0x19: a = st.pop(); st.append(M ^ a)
        elif o == 0x1b: a, b = st.pop(), st.pop(); st.append((b << a) & M if a < 256 else 0)
        elif o == 0x1c: a, b = st.pop(), st.pop(); st.append(b >> a if a < 256 else 0)
        elif o == 0x35: a = st.pop(); st.append(cdl(a))
        elif o == 0x36: st.append(len(cd))
        elif o == 0x37:
            d, off, n = st.pop(), st.pop(), st.pop()
            for k in range(n):
                mem[d + k] = cd[off + k] if off + k < len(cd) else 0
        elif o == 0x50: st.pop()
        elif o == 0x51: a = st.pop(); st.append(int.from_bytes(mem[a:a + 32], 'big'))
        elif o == 0x52: a, v = st.pop(), st.pop(); mem[a:a + 32] = v.to_bytes(32, 'big')
        elif o == 0x53: a, v = st.pop(), st.pop(); mem[a] = v & 255
        elif o == 0x56:
            d = st.pop(); assert d in jds, d; pc = d; continue
        elif o == 0x57:
            d, c = st.pop(), st.pop()
            if c:
                assert d in jds, d; pc = d; continue
        elif o == 0x5b:
            pass
        elif o == 0xf3:
            a, n = st.pop(), st.pop()
            assert st[:2] == list(reversed(stack)), 'bottom of the stack changed'
            return bytes(mem[a:a + n])
        else:
            raise ValueError('opcode %x at %d' % (o, pc))
        pc += 1


def msg(n):
    return bytes((7 * i + 3) % 256 for i in range(n))


def trace(code, n):
    tr = []
    out = run(code, MARK.to_bytes(32, 'big') + msg(n), B, [MARK, SELF], tr)
    import hashlib
    assert out == hashlib.shake_256(msg(n)).digest(136), n
    return tr


def legs(tr):
    out, cur = [], [tr[0]]
    for pc in tr[1:]:
        if pc in (R0, RE):
            out.append(cur)
            cur = []
        cur.append(pc)
    out.append(cur)
    return out


def cut(tr, a, stops):
    i = tr.index(a)
    j = i + 1
    while tr[j] not in stops:
        j += 1
    return tr[i:j], tr[j]


HDR = ['/- SPDX-License-Identifier: MIT',
       '   Generated by tools/l4e_gen.py from tests/helper/g_870_18307.hex (DFQ65G2/G3 runtime [870, 18307)): %s',
       '   Each piece is checked against the image by `codeOK` in the checks, so this file carries no trust. -/']


def header(what, imp):
    return [HDR[0], HDR[1] % what, HDR[2], 'import %s' % imp, '', 'set_option autoImplicit false', '',
            'namespace MLDSA.KS.Helper.G', 'open MLDSA.KS.Evm', '']


def image(h):
    return '''/- SPDX-License-Identifier: MIT
   Generated by tools/l4e_gen.py: the runtime bytes [870, 18307) of DFQ65G2 (the same in DFQ65G3) as one big-endian
   number: the raw route from 870 (JUMPDEST, the register prefix of the helper, PUSH2 1472 JUMP), the JUMPDEST at
   1129, and from 1130 on shake/gen_f1600_65.py build(32) with its label fixups moved by +1130 (checked by
   tools/ks_routeg_gen.py and by `l4e_gen.py --artifacts`). Byte `pc` is `gByte pc` for 870 <= pc < 18307. -/
set_option autoImplicit false

namespace MLDSA.KS.Helper.G

def gBase : Nat := %d

def gLen : Nat := %d

def gN : Nat := 0x%s

def gByte (pc : Nat) : Nat := gN / 256 ^ (gBase + gLen - 1 - pc) %% 256

end MLDSA.KS.Helper.G
''' % (BASE, END - BASE, h)


def roundops(code, oldcode, mp):
    starts = []
    for k, a, b, _, _ in mp:
        s = 1026 if k == 0 else 1026 + 1 + a
        e = 1026 + 1 + b
        assert lean_pieces(code, lin_pieces(code, s + B, e + B)) == lean_pieces(oldcode, lin_pieces(oldcode, s, e)), k
        starts.append((s + B, e + B))
    out = header('the bounds of the 24 rounds (the pieces are those of L2, `roundPieces k`, compared by the generator).',
                 'MLDSA.KS.Helper.RoundOps')
    out.append('def roundStart (k : Nat) : Nat := %s.getD k 0\n' % str([s for s, e in starts]))
    out.append('def roundEnd (k : Nat) : Nat := %s.getD k 0\n' % str([e for s, e in starts]))
    out.append('end MLDSA.KS.Helper.G\n')
    return '\n'.join(out)


def pathops(code):
    # the raw route: 870 .. JUMP at 1128, then RAW 1472 .. the JUMP to R0
    tr = []
    import random
    random.seed(1)
    st = b''.join(random.randrange(1 << 64).to_bytes(32, 'big') for _ in range(25))
    out = run(code, st, BASE, [800, SELF], tr)
    assert len(out) == 800
    i = tr.index(R0)
    pcs = tr[:i]
    assert pcs[0] == BASE and RAW in pcs
    ent = lin_pieces(code, BASE, 1129) + lin_pieces(code, RAW, pcs[-1] + 1)
    j = tr.index(RE)
    k = len(tr) - 1
    assert code[tr[k]] == 0xf3
    ex = lin_pieces(code, RE, tr[k])
    o = header('the raw route of the helper (870 to the rounds at 2156) and its exit (13527 to RETURN).',
               'L4e.Prog')
    o.append('def entryPieces : List Piece := %s\n' % lean_pieces(code, ent))
    o.append('def exitPieces : List Piece := %s\n' % lean_pieces(code, ex))
    o.append('/-- The pc of the final RETURN of the raw route. -/')
    o.append('def exitRet : Nat := %d\n' % tr[k])
    o.append('end MLDSA.KS.Helper.G\n')
    return '\n'.join(o)


def legops(code):
    groups, out_leg = {}, None
    for n in range(136):
        if n == 48:
            continue
        ls = legs(trace(code, n))
        assert len(ls) == 3 and ls[1][0] == R0 and ls[2][0] == RE, n
        p = tuple(pieces(code, ls[0]))
        groups.setdefault(p, []).append(n)
        o = pieces(code, ls[2])
        assert out_leg is None or out_leg == o
        out_leg = o
    out = header('the legs of the marked inputs of fewer than 136 bytes.', 'L4e.ProgS')
    names = []
    for i, (p, ns) in enumerate(sorted(groups.items(), key=lambda x: x[1][0])):
        out.append('/-- Lengths %s: from pc 1130 to the jump to 2156. -/' % ns)
        out.append('def legShort%d : List PieceS := %s\n' % (i, lean(list(p))))
        names.append((i, ns))
    out.append('/-- The leg of a marked input of n < 136 bytes (n ≠ 48) from pc 1130 to the jump to 2156. -/')
    out.append('def legShort (n : Nat) : List PieceS :=')
    for i, ns in names[:-1]:
        out.append('  if n ∈ (%s : List Nat) then legShort%d else' % (ns, i))
    out.append('  legShort%d\n' % names[-1][0])
    out.append('/-- From pc 13527 (end of the rounds) through the jump to OUTPUT to the final RETURN. -/')
    out.append('def legOut : List PieceS := %s\n' % lean(out_leg))
    out.append('end MLDSA.KS.Helper.G\n')
    return '\n'.join(out)


def first_legs(code, n):
    ls = legs(trace(code, n))
    out = [pieces(code, ls[0])]
    for k in range(2, len(ls) - 1, 2):
        out.append(pieces(code, ls[k]))
    return out


def legops2(code):
    tr = trace(code, 48)
    l48 = pieces(code, tr[:tr.index(THETA48)])
    a, b = first_legs(code, 832), first_legs(code, 1088)
    assert len(a) == 7 and len(b) == 9
    for k in range(1, 5):
        assert a[k] == b[k]
    out = header('the legs of the helper on marked inputs of 48, 832 and 1088 bytes.', 'L4e.ProgS')
    out.append('/-- 48 bytes: from pc 1130 to the jump to 2200 (THETA48, inside round 0). -/')
    out.append('def leg48 : List PieceS := %s\n' % lean(l48))
    out.append('/-- 832 bytes: from pc 1130 to the jump to 2156 (block 0). -/')
    out.append('def legF832 : List PieceS := %s\n' % lean(a[0]))
    out.append('/-- 1088 bytes: from pc 1130 to the jump to 2156 (block 0). -/')
    out.append('def legF1088 : List PieceS := %s\n' % lean(b[0]))
    for k in range(1, 5):
        out.append('/-- 832 and 1088 bytes: block %d, from pc 13527 to the jump to 2156. -/' % k)
        out.append('def legB%d : List PieceS := %s\n' % (k, lean(a[k])))
    out.append('/-- 832 bytes: block 5. -/')
    out.append('def legB5a : List PieceS := %s\n' % lean(a[5]))
    out.append('/-- 1088 bytes: block 5. -/')
    out.append('def legB5b : List PieceS := %s\n' % lean(b[5]))
    out.append('/-- 832 bytes: TAIL16, the last 16 bytes and the padding. -/')
    out.append('def legT16 : List PieceS := %s\n' % lean(a[6]))
    for k in (6, 7):
        out.append('/-- 1088 bytes: block %d. -/' % k)
        out.append('def legB%d : List PieceS := %s\n' % (k, lean(b[k])))
    out.append('/-- 1088 bytes: BLOCK8, the padding block. -/')
    out.append('def legB8 : List PieceS := %s\n' % lean(b[8]))
    out.append('end MLDSA.KS.Helper.G\n')
    return '\n'.join(out)


DISPATCH, AFTER, FULL, SHORT3, BRIDGE, BRIDGE2 = 254 + B, 1807, 755 + B, 12963 + B, 14312, 14322


def legops3(code):
    tr = trace(code, 300)
    g0a, e = cut(tr, B, {DISPATCH}); assert e == DISPATCH
    g0b, e = cut(tr, AFTER, {R0}); assert e == R0
    k = [i for i, p in enumerate(tr) if p == FULL]
    full, e = cut(tr[k[0]:], FULL, {R0}); assert e == R0
    tails, tailB = {}, None
    for r in range(136):
        t = trace(code, 272 + r)
        a, e = cut(t, SHORT3, {R0, BRIDGE})
        if e == BRIDGE and r >= 56:
            c, e3 = cut(t, BRIDGE2, {R0}); assert e3 == R0
            pc = pieces(code, c)
            assert tailB is None or tailB == pc
            tailB = pc
        tails.setdefault(tuple(pieces(code, a)), []).append(r)
    out = header('the legs of the generic absorb loop (marked inputs of at least 136 bytes).', 'L4e.ProgS')
    out.append('/-- From pc 1130 to the dispatch on the calldata size at pc 1384. -/')
    out.append('def legG0a : List PieceS := %s\n' % lean(pieces(code, g0a)))
    out.append('/-- From pc 1807 (after the dispatch) through COPY_FIRST and FIRST_FULL to the jump to 2156. -/')
    out.append('def legG0b : List PieceS := %s\n' % lean(pieces(code, g0b)))
    out.append('/-- From pc 1885 (FULL) to the jump to 2156. -/')
    out.append('def legFull : List PieceS := %s\n' % lean(pieces(code, full)))
    names = []
    for i, (p, rs) in enumerate(sorted(tails.items(), key=lambda x: x[1][0])):
        assert rs == list(range(rs[0], rs[-1] + 1))
        out.append('/-- Tail lengths %d to %d: from pc 14093 to the jump to 2156 or to pc 14312. -/' % (rs[0], rs[-1]))
        out.append('def legTail%d : List PieceS := %s\n' % (i, lean(list(p))))
        names.append((i, rs))
    out.append('/-- The tail leg of r bytes. -/')
    out.append('def legTail (r : Nat) : List PieceS :=')
    for i, rs in names[:-1]:
        out.append('  if r ≤ %d then legTail%d else' % (rs[-1], i))
    out.append('  legTail%d\n' % names[-1][0])
    out.append('/-- From pc 14322 (after the test of the size mod 136, r >= 56) to the jump to 2156. -/')
    out.append('def legTailB : List PieceS := %s\n' % lean(tailB))
    out.append('end MLDSA.KS.Helper.G\n')
    return '\n'.join(out)


def artifacts(ks, reg):
    sys.path.insert(0, str(ks / 'pythonref'))
    sys.path.insert(0, str(ks / 'shake'))
    import gen_f1600_65 as g
    img, labels = g.build(32)
    rel = bytearray(img)
    for pos, _ in g.FIXUPS:
        rel[pos:pos + 2] = (int.from_bytes(img[pos:pos + 2], 'big') + B).to_bytes(2, 'big')
    ok = reg[B:] == bytes(rel) and len(reg) == END
    for name in ('DFQ65G2', 'DFQ65G3'):
        run_ = bytes.fromhex((ks / ('artifacts/%s.bin' % name)).read_text().strip())[45:]
        ok = ok and run_[BASE:END] == reg[BASE:]
    pre = img[:labels['INIT_END']]
    ok = ok and reg[871:871 + len(pre)] == pre and labels['RAW'] + B == RAW
    print('l4e_gen: artifacts', 'match' if ok else 'MISMATCH')
    return ok


def main():
    args = sys.argv[1:]
    check = args[:1] == ['--check']
    if check:
        args = args[1:]
    h, code = load()
    if args[:1] == ['--artifacts']:
        sys.exit(0 if artifacts(Path(args[1]).resolve(), code) else 1)
    oldcode = bytes.fromhex((ROOT / 'tests/helper/f1600_65.hex').read_text().strip())
    mp = [list(map(int, l.split())) for l in (ROOT / 'tests/helper/keccak65.map').read_text().splitlines()]
    files = {'Image.lean': image(h), 'RoundOps.lean': roundops(code, oldcode, mp), 'PathOps.lean': pathops(code),
             'LegOps.lean': legops(code), 'LegOps2.lean': legops2(code), 'LegOps3.lean': legops3(code)}
    bad = 0
    for name, text in files.items():
        p = ROOT / 'L4e' / name
        if check:
            ok = p.exists() and p.read_text() == text
            print(('same: ' if ok else 'DIFFERENT: ') + str(p))
            bad += not ok
        else:
            p.write_text(text)
    if bad:
        raise SystemExit(1)


if __name__ == '__main__':
    main()
