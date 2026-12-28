#!/usr/bin/env python3
# SPDX-License-Identifier: MIT
"""L23a: write (or with --check, compare) the generated Lean files of the SHAKE helper V20 (f1600_65.hex of ZKNOX
ETHDILITHIUM main, 17,286 bytes, keccak 0xae0a741a..., the helper deployed on the Hegota devnet with ZKNOX_dilithium65
V22 and ZKNOX_mldsa_wire).

Input: tests/l23a/f1600_65_v20.hex (with `--artifacts MAINWT [DEVNET]`: compared with MAINWT/test/f1600_65.hex, with
the output of MAINWT/pythonref/gen_f1600_65.py and with DEVNET/contracts/src/vendor/ethdilithium-main/bin/f1600_65.hex).
V20 is L2's helper (keyspecific2 shake/gen_f1600_65.py build(0), tests/helper/f1600_65.hex) with the same 24 rounds
(byte for byte, moved by -26/-27, without the JUMPDEST THETA48 inside round 0) and a different glue (dispatch,
FIRST chain windows, OUTPUT, SHORT48). Outputs, under L23a/H/ (namespace MLDSA.KS.Helper.V; the Lean checks run every
piece against the image, `codeOK`, so these files carry no trust):
  Image.lean     the image as one number (`helperByte`);
  RoundOps.lean  the pieces of the 24 rounds, roundStart/roundEnd;
  PathOps.lean   the raw route 0 -> 1000 and its exit 12370 -> RETURN;
  S/LegOps.lean  the legs of the inputs of n < 136 bytes (48 included) and the output leg;
  T/LegOps2.lean the legs on 832 and 1088 bytes;
  U/LegOps3.lean the legs of the generic absorb loop.
The legs are read off traces of the concrete interpreter tools/helper_sim.py.
usage: l23a_gen.py [--check] [--artifacts MAINWT [DEVNET]]"""
import hashlib
import sys
from pathlib import Path
HERE = Path(__file__).resolve().parent
sys.dont_write_bytecode = True
sys.path.insert(0, str(HERE))
from helper_pieces import decode, pieces as lin_pieces, lean_pieces  # noqa: E402
from helper_sim import run  # noqa: E402

ROOT = HERE.parent
OUT = ROOT / 'L23a' / 'H'
R0, RE, RAWRET, OUTPUT = 1000, 12370, 12372, 12715
SPONGE, AFTER, FULL, SHORT3, BRIDGE, BRIDGE2 = 646, 655, 729, 12938, 13157, 13164
DISPATCH = 254
CTRL = {0x5b: '.old .jdest', 0x56: '.old .jump', 0x53: '.old .mstore8'}
KECCAK = 'ae0a741ae4e522baeb93134dfa0378854516e1b9e06f049761997f800becac11'


def keccak256(b):
    # Keccak-256 (pre-NIST padding 0x01), straight from the permutation, to check the deployed code hash
    RC = [0x0000000000000001, 0x0000000000008082, 0x800000000000808A, 0x8000000080008000, 0x000000000000808B,
          0x0000000080000001, 0x8000000080008081, 0x8000000000008009, 0x000000000000008A, 0x0000000000000088,
          0x0000000080008009, 0x000000008000000A, 0x000000008000808B, 0x800000000000008B, 0x8000000000008089,
          0x8000000000008003, 0x8000000000008002, 0x8000000000000080, 0x000000000000800A, 0x800000008000000A,
          0x8000000080008081, 0x8000000000008080, 0x0000000080000001, 0x8000000080008008]
    ROT = [0, 1, 62, 28, 27, 36, 44, 6, 55, 20, 3, 10, 43, 25, 39, 41, 45, 15, 21, 8, 18, 2, 61, 56, 14]
    M = (1 << 64) - 1
    rol = lambda x, n: ((x << n) | (x >> (64 - n))) & M if n else x

    def f(A):
        for rc in RC:
            C = [A[x] ^ A[x + 5] ^ A[x + 10] ^ A[x + 15] ^ A[x + 20] for x in range(5)]
            D = [C[(x - 1) % 5] ^ rol(C[(x + 1) % 5], 1) for x in range(5)]
            A = [A[i] ^ D[i % 5] for i in range(25)]
            B = [0] * 25
            for x in range(5):
                for y in range(5):
                    B[y + 5 * ((2 * x + 3 * y) % 5)] = rol(A[x + 5 * y], ROT[x + 5 * y])
            A = [B[i] ^ (~B[(i % 5 + 1) % 5 + 5 * (i // 5)] & B[(i % 5 + 2) % 5 + 5 * (i // 5)]) for i in range(25)]
            A[0] ^= rc
        return A
    r = 136
    p = bytearray(b) + b'\x01' + bytes((-len(b) - 2) % r) + b'\x80' if (len(b) + 1) % r else bytearray(b) + b'\x81'
    if (len(b) + 1) % r == 0:
        p = bytearray(b) + b'\x81'
    A = [0] * 25
    for o in range(0, len(p), r):
        for i in range(r // 8):
            A[i] ^= int.from_bytes(p[o + 8 * i:o + 8 * i + 8], 'little')
        A = f(A)
    return b''.join(A[i].to_bytes(8, 'little') for i in range(4)).hex()


def load():
    h = (ROOT / 'tests/l23a/f1600_65_v20.hex').read_text().strip()
    return h, bytes.fromhex(h)


def msg(n):
    return bytes((7 * i + 3) % 256 for i in range(n))


def trace(code, n):
    tr = []
    out, _ = run(code, msg(n), tr)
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


def pieces(code, pcs):
    out, seg = [], []

    def flush():
        if seg:
            a, b = seg[0], seg[-1]
            w = code[b] - 0x5f if 0x60 <= code[b] <= 0x7f else 0
            out.append('.seg [' + ', '.join(decode(code, a, b + 1 + w)) + ']')
            seg.clear()
    for i, pc in enumerate(pcs):
        o = code[pc]
        if o == 0xf3:
            assert i == len(pcs) - 1
            break
        if o in CTRL:
            flush()
            out.append(CTRL[o])
        elif o == 0x57:
            flush()
            nxt = pcs[i + 1] if i + 1 < len(pcs) else None
            out.append('.old .jumpiNo' if nxt == pc + 1 else '.jumpiYes')
        else:
            if seg:
                p = seg[-1]
                w = code[p] - 0x5f if 0x60 <= code[p] <= 0x7f else 0
                assert p + 1 + w == pc
            seg.append(pc)
    flush()
    return out


def lean(ps):
    return '[' + ',\n  '.join(ps) + ']'


def cut(tr, a, stops):
    i = tr.index(a)
    j = i + 1
    while tr[j] not in stops:
        j += 1
    return tr[i:j], tr[j]


HDR = '''/- SPDX-License-Identifier: MIT
   Generated by tools/l23a_gen.py from tests/l23a/f1600_65_v20.hex (the SHAKE helper V20): %s
   Each piece is checked against the image by `codeOK` in the checks, so this file carries no trust. -/'''


def header(what, imp):
    return [HDR % what, 'import %s' % imp, '', 'set_option autoImplicit false', '',
            'namespace MLDSA.KS.Helper.V', 'open MLDSA.KS.Evm', '']


def image(h):
    return '''/- SPDX-License-Identifier: MIT
   Generated by tools/l23a_gen.py: the runtime code of the SHAKE helper V20 (ZKNOX ETHDILITHIUM main test/f1600_65.hex,
   the helper deployed on the Hegota devnet, 17,286 bytes, keccak256 0x%s), as one big-endian number:
   byte `pc` is `helperByte pc`. The names shadow L2's `MLDSA.KS.Helper.helperByte` inside `MLDSA.KS.Helper.V`. -/
set_option autoImplicit false

namespace MLDSA.KS.Helper.V

def helperLen : Nat := %d

def helperN : Nat := 0x%s

def helperByte (pc : Nat) : Nat := helperN / 256 ^ (helperLen - 1 - pc) %% 256

end MLDSA.KS.Helper.V
''' % (KECCAK, len(h) // 2, h)


def roundops(code):
    old = bytes.fromhex((ROOT / 'tests/helper/f1600_65.hex').read_text().strip())
    mp = [list(map(int, l.split())) for l in (ROOT / 'tests/helper/keccak65.map').read_text().splitlines()]
    # the rounds of V20 are those of L2's image without the JUMPDEST THETA48 (old pc 1070, inside round 0)
    assert old[1070] == 0x5b and old[1026:1070] + old[1071:12397] == code[R0:RE]
    out = header('the pieces of the 24 rounds (L2\'s rounds moved by -26 / -27, without the JUMPDEST THETA48).',
                 'L23a.H.Prog')
    starts = []
    for k, a, b, _, _ in mp:
        s = R0 if k == 0 else 1026 + 1 + a - 27
        e = 1026 + 1 + b - 27
        if k:
            assert code[s:e] == old[s + 27:e + 27]
        starts.append((s, e))
        out.append('def roundPieces%d : List Piece := %s\n' % (k, lean_pieces(code, lin_pieces(code, s, e))))
    assert starts[-1][1] == RE
    out.append('def roundPieces (k : Nat) : List Piece :=\n  match k with\n' +
               '\n'.join('  | %d => roundPieces%d' % (k, k) for k in range(24)) + '\n  | _ => []\n')
    out.append('def roundStart (k : Nat) : Nat := %s.getD k 0\n' % str([s for s, e in starts]))
    out.append('def roundEnd (k : Nat) : Nat := %s.getD k 0\n' % str([e for s, e in starts]))
    out.append('end MLDSA.KS.Helper.V\n')
    return '\n'.join(out)


def pathops(code):
    import random
    random.seed(1)
    st = b''.join(random.randrange(1 << 64).to_bytes(32, 'big') for _ in range(25))
    tr = []
    out, _ = run(code, st, tr)
    assert len(out) == 800
    i = tr.index(R0)
    assert tr[:i] == [p for p in tr[:i]] and tr[i - 1] == SPONGE - 1 and code[SPONGE] == 0x5b
    j = len(tr) - 1
    assert code[tr[j]] == 0xf3 and tr[j] == OUTPUT - 1
    o = header('the raw route of the helper (pc 0 to the rounds at 1000) and its exit (12370 to RETURN at 12714).',
               'L23a.H.Prog')
    o.append('def entryPieces : List Piece := %s\n' % lean_pieces(code, lin_pieces(code, 0, SPONGE)))
    o.append('def exitPieces : List Piece := %s\n' % lean_pieces(code, lin_pieces(code, RE, tr[j])))
    o.append('end MLDSA.KS.Helper.V\n')
    return '\n'.join(o)


def legops(code):
    groups, out_leg = {}, None
    for n in range(136):
        ls = legs(trace(code, n))
        assert len(ls) == 3 and ls[1][0] == R0 and ls[2][0] == RE, n
        p = tuple(pieces(code, ls[0]))
        groups.setdefault(p, []).append(n)
        o = pieces(code, ls[2])
        assert out_leg is None or out_leg == o
        out_leg = o
    out = header('the legs of the inputs of fewer than 136 bytes and the output leg.', 'L23a.H.S.ProgS')
    names = []
    for i, (p, ns) in enumerate(sorted(groups.items(), key=lambda x: x[1][0])):
        out.append('/-- Lengths %s: from pc 0 to the jump to 1000. -/' % ns)
        out.append('def legShort%d : List PieceS := %s\n' % (i, lean(list(p))))
        names.append((i, ns))
    out.append('/-- The leg of an input of n < 136 bytes from pc 0 to the jump to 1000. -/')
    out.append('def legShort (n : Nat) : List PieceS :=')
    for i, ns in names[:-1]:
        out.append('  if n ∈ (%s : List Nat) then legShort%d else' % (ns, i))
    out.append('  legShort%d\n' % names[-1][0])
    out.append('/-- From pc 12370 (end of the rounds) through the jump to OUTPUT to the final RETURN. -/')
    out.append('def legOut : List PieceS := %s\n' % lean(out_leg))
    out.append('end MLDSA.KS.Helper.V\n')
    return '\n'.join(out)


def first_legs(code, n):
    ls = legs(trace(code, n))
    out = [pieces(code, ls[0])]
    for k in range(2, len(ls) - 1, 2):
        out.append(pieces(code, ls[k]))
    return out


def legops2(code):
    a, b = first_legs(code, 832), first_legs(code, 1088)
    assert len(a) == 7 and len(b) == 9
    for k in range(1, 5):
        assert a[k] == b[k]
    out = header('the legs of the helper on 832 and 1088 bytes (the FIRST chain).', 'L23a.H.S.ProgS')
    out.append('/-- 832 bytes: from pc 0 to the jump to 1000 (block 0). -/')
    out.append('def legF832 : List PieceS := %s\n' % lean(a[0]))
    out.append('/-- 1088 bytes: from pc 0 to the jump to 1000 (block 0). -/')
    out.append('def legF1088 : List PieceS := %s\n' % lean(b[0]))
    for k in range(1, 5):
        out.append('/-- 832 and 1088 bytes: block %d, from pc 12370 to the jump to 1000. -/' % k)
        out.append('def legB%d : List PieceS := %s\n' % (k, lean(a[k])))
    out.append('/-- 832 bytes: block 5 (BLOCK5, the test of the size, then TAIL16 as continuation). -/')
    out.append('def legB5a : List PieceS := %s\n' % lean(a[5]))
    out.append('/-- 1088 bytes: block 5 (BLOCK5, the test of the size, then LONG5). -/')
    out.append('def legB5b : List PieceS := %s\n' % lean(b[5]))
    out.append('/-- 832 bytes: TAIL16, the last 16 bytes and the padding. -/')
    out.append('def legT16 : List PieceS := %s\n' % lean(a[6]))
    for k in (6, 7):
        out.append('/-- 1088 bytes: block %d. -/' % k)
        out.append('def legB%d : List PieceS := %s\n' % (k, lean(b[k])))
    out.append('/-- 1088 bytes: BLOCK8, the padding block. -/')
    out.append('def legB8 : List PieceS := %s\n' % lean(b[8]))
    out.append('end MLDSA.KS.Helper.V\n')
    return '\n'.join(out)


def legops3(code):
    tr = trace(code, 300)
    g0a, e = cut(tr, 0, {DISPATCH}); assert e == DISPATCH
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
    out = header('the legs of the generic absorb loop (inputs of at least 136 bytes).', 'L23a.H.S.ProgS')
    out.append('/-- From pc 0 to the dispatch on the calldata size at pc %d. -/' % DISPATCH)
    out.append('def legG0a : List PieceS := %s\n' % lean(pieces(code, g0a)))
    out.append('/-- From pc %d (after the dispatch) through COPY_FIRST and FIRST_FULL to the jump to 1000. -/' % AFTER)
    out.append('def legG0b : List PieceS := %s\n' % lean(pieces(code, g0b)))
    out.append('/-- From pc %d (FULL) to the jump to 1000. -/' % FULL)
    out.append('def legFull : List PieceS := %s\n' % lean(pieces(code, full)))
    names = []
    for i, (p, rs) in enumerate(sorted(tails.items(), key=lambda x: x[1][0])):
        assert rs == list(range(rs[0], rs[-1] + 1))
        out.append('/-- Tail lengths %d to %d: from pc %d to the jump to 1000 or to pc %d. -/'
                   % (rs[0], rs[-1], SHORT3, BRIDGE))
        out.append('def legTail%d : List PieceS := %s\n' % (i, lean(list(p))))
        names.append((i, rs))
    out.append('/-- The tail leg of r bytes. -/')
    out.append('def legTail (r : Nat) : List PieceS :=')
    for i, rs in names[:-1]:
        out.append('  if r ≤ %d then legTail%d else' % (rs[-1], i))
    out.append('  legTail%d\n' % names[-1][0])
    out.append('/-- From pc %d (after the test of the size mod 136, r >= 56) to the jump to 1000. -/' % BRIDGE2)
    out.append('def legTailB : List PieceS := %s\n' % lean(tailB))
    out.append('end MLDSA.KS.Helper.V\n')
    return '\n'.join(out)


def artifacts(code, mainwt, devnet):
    import subprocess
    ok = (mainwt / 'test/f1600_65.hex').read_text().strip() == code.hex()
    gen = subprocess.run([sys.executable, '-B', str(mainwt / 'pythonref/gen_f1600_65.py')], cwd=str(mainwt),
                         capture_output=True, text=True, check=True,
                         env={'PATH': '/usr/bin:/bin'}).stdout.strip()
    ok = ok and gen == code.hex()
    if devnet is not None:
        dv = (devnet / 'contracts/src/vendor/ethdilithium-main/bin/f1600_65.hex').read_text().strip()
        ok = ok and dv == code.hex()
        dep = (devnet / 'contracts/script/DeployMldsaMain.s.sol').read_text()
        ok = ok and ('0x' + KECCAK) in dep
    ok = ok and keccak256(code) == KECCAK and ('0x' + KECCAK) in (mainwt / 'src/ZKNOX_dilithium65.sol').read_text()
    print('l23a_gen: artifacts', 'match' if ok else 'MISMATCH')
    return ok


def main():
    args = sys.argv[1:]
    check = args[:1] == ['--check']
    if check:
        args = args[1:]
    h, code = load()
    assert keccak256(code) == KECCAK
    if args[:1] == ['--artifacts']:
        sys.exit(0 if artifacts(code, Path(args[1]).resolve(),
                                Path(args[2]).resolve() if len(args) > 2 else None) else 1)
    files = {'Image.lean': image(h), 'RoundOps.lean': roundops(code), 'PathOps.lean': pathops(code),
             'S/LegOps.lean': legops(code), 'T/LegOps2.lean': legops2(code), 'U/LegOps3.lean': legops3(code)}
    bad = 0
    for name, text in files.items():
        p = OUT / name
        if check:
            ok = p.exists() and p.read_text() == text
            print(('same: ' if ok else 'DIFFERENT: ') + str(p))
            bad += not ok
        else:
            p.parent.mkdir(parents=True, exist_ok=True)
            p.write_text(text)
    if bad:
        raise SystemExit(1)


if __name__ == '__main__':
    main()
