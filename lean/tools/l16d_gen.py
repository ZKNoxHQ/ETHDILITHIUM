#!/usr/bin/env python3
# SPDX-License-Identifier: MIT
"""L16d generator: DFS44G3 and DFS44G3C (ML-DSA-44, S layout, Bogota profile; keyspecific2 aa1686a, sring 1.0.1).

From tests/deploy/DFS44G3{,C}.bin (copies of KSROOT/artifacts, sha256 in KSROOT/sring/checksums) it writes, under
L16d/:
  Img{S,C}.lean    the runtime image (51091 bytes, three immutables at 1, 48627, 48664 holding 0), the JUMPDESTs;
  Jd{S,C}.lean     the JUMPDEST analysis of the whole runtime (`chainG`, L3c), in chunks;
  CtorRun.lean     the run of the 68-byte constructor (the same bytes in both artifacts), step by step;
  HCode{S,C}.lean  the regions of the host that the proved paths run, their segments and what they compute.
Layout facts (checked here, used by the Lean statements): the dispatcher block at 803, the SHAKE helper
shake/gen_f1600_65.py build(32) relocated to 1135 (DFQ65G3 has the same code relocated to 1130: L4e), the hint
parser of deep/generated/forward44.hex at 18313 (736 bytes), the tail of sring/kernel.py at 19049 (29367 bytes),
the end tag at 48416, the Solidity host at [0, 803) and [48423, 51040).

usage: l16d_gen.py [--check] [--artifacts KSROOT]
  --check            compare the committed files with the generator's output
  --artifacts KSROOT compare tests/deploy/DFS44G3{,C}.bin with KSROOT/artifacts and with KSROOT/sring/checksums,
                     and the embedded helper with KSROOT/fast/f1600_65.hex (build() prefix) and with L4e's image."""
import sys, os, hashlib
from pathlib import Path

HERE = Path(__file__).resolve().parent
ROOT = HERE.parent
ART = ROOT / 'tests/deploy'
OUT = ROOT / 'L16d'
CHECK = '--check' in sys.argv
NAMES = {'S': 'DFS44G3', 'C': 'DFS44G3C'}
CTOR = 68
TOP = 51091
PS = [1, 48627, 48664]
SK, FW, FWLEN, TAIL, TAG = 1135, 18313, 736, 19049, 48416
CH = 5000


def load(tag):
    h = (ART / (NAMES[tag] + '.bin')).read_text().strip()
    return bytes.fromhex(h[2:] if h.startswith('0x') else h)


def artifacts(ks):
    ks = Path(ks)
    sums = {}
    for line in (ks / 'sring/checksums').read_text().splitlines():
        if line.strip():
            d, f = line.split()
            sums[f] = d
    bad = 0
    for tag, n in NAMES.items():
        a = (ks / 'artifacts' / (n + '.bin')).read_text().strip()
        b = (ART / (n + '.bin')).read_text().strip()
        if a != b:
            print('FAIL: tests/deploy/%s.bin differs from the artifact' % n); bad = 1
        d = hashlib.sha256((ks / 'artifacts' / (n + '.bin')).read_bytes()).hexdigest()
        if sums.get('artifacts/%s.bin' % n) != d:
            print('FAIL: sha256 of artifacts/%s.bin is not the one of sring/checksums' % n); bad = 1
    # the embedded helper: build() of shake/gen_f1600_65.py is fast/f1600_65.hex; the runtime holds build(32)
    # relocated to 1135, the same code that DFQ65G3 holds relocated to 1130 (L4e).
    rt = load('S')[CTOR:]
    g3 = bytes.fromhex((ks / 'artifacts/DFQ65G3.bin').read_text().strip())[45:]
    n = 17177
    mine, theirs = rt[SK:SK + n], g3[1130:1130 + n]
    diff = [i for i in range(n) if mine[i] != theirs[i]]
    ok = True
    # every differing byte lies in a PUSH2 operand whose value is 5 more in DFS44G3
    k = 0
    offs = set()
    while k < n:
        o = theirs[k]
        w = o - 0x5f if 0x60 <= o <= 0x7f else 0
        if w == 2 and (k + 1 in diff or k + 2 in diff):
            if int.from_bytes(mine[k + 1:k + 3], 'big') != int.from_bytes(theirs[k + 1:k + 3], 'big') + 5:
                ok = False
            offs.add(k)
        k += 1 + w
    covered = set()
    for k in offs:
        covered |= {k + 1, k + 2}
    if not ok or not set(diff) <= covered:
        print('FAIL: the embedded helper is not the one of DFQ65G3 relocated by +5'); bad = 1
    else:
        print('OK: helper [1135, %d) = DFQ65G3 [1130, %d) with %d PUSH2 label operands moved by +5'
              % (SK + n, 1130 + n, len(offs)))
    print('l16d_gen --artifacts: ' + ('FAIL' if bad else 'OK'))
    sys.exit(bad)


def jumpdests(rt):
    jd, i = [], 0
    while i < len(rt):
        o = rt[i]
        if o == 0x5b:
            jd.append(i)
        i += (o - 0x5f + 1) if 0x60 <= o <= 0x7f else 1
    return jd


def layout_checks(b):
    rt = b[CTOR:]
    assert len(rt) == TOP, len(rt)
    for p in PS:
        assert rt[p - 1] == 0x7f and rt[p:p + 32] == bytes(32), p
    assert rt[803:815] == bytes.fromhex('5f3560e01c8063face650114')
    assert rt[TAG:TAG + 7] == bytes.fromhex('5b63c0ffee0750')
    assert rt[SK - 1] == 0x5b and rt[FW - 1] == 0x5b and rt[TAIL] == 0x5b
    assert rt.count(bytes.fromhex('61') + TAIL.to_bytes(2, 'big') + bytes.fromhex('56fe')) >= 1
    return rt


def ctor_bytes():
    return [0x60, 0xe0, 0x80, 0x60, 0x40, 0x52, 0x34, 0x60, 0x3f, 0x57, 0x30, 0x60, 0x80, 0x52, 0x30, 0x60, 0xa0, 0x52,
            0x30, 0x60, 0xc0, 0x52, 0x61, TOP // 256, TOP % 256, 0x90, 0x81, 0x61, 0x00, 0x44, 0x82, 0x39, 0x60, 0x80,
            0x51, 0x81, 0x81, 0x81, 0x60, 0x01, 0x01, 0x52, 0x61, 0xbd, 0xf3, 0x01, 0x52, 0x60, 0xa0, 0x51, 0x81,
            0x50, 0x50, 0x60, 0xc0, 0x51, 0x81, 0x61, 0xbe, 0x18, 0x01, 0x52, 0xf3, 0x5b, 0x5f, 0x80, 0xfd, 0xfe]


def img_file(tag, b, chunks, jd):
    rt = b[CTOR:]
    n = NAMES[tag]
    L = ['/- SPDX-License-Identifier: MIT',
         '   Generated by tools/l16d_gen.py from tests/deploy/%s.bin (= KSROOT/artifacts/%s.bin). Do not edit.' % (n, n),
         '   The runtime image of %s (%d bytes; its three immutables at 1, 48627 and 48664 hold 0) and the' % (n, TOP),
         '   JUMPDEST instructions of the runtime. -/',
         'import L16d.Ctor', '', 'set_option autoImplicit false', '', 'namespace L16d.%s' % tag,
         'open MLDSA.KS.Deploy', '',
         '/-- The runtime image as one big-endian number. -/', 'def N : Nat :=', '  0x%s' % rt.hex(), '',
         '/-- The init code of %s: the 68-byte constructor `ctorS`, then the runtime image. -/' % n,
         'def initCode : Nat → Nat := initS N', '']
    for k, c in enumerate(chunks):
        L += ['/-- JUMPDESTs of the runtime, part %d. -/' % k, 'def jd%d : List Nat := [%s]' % (k, ', '.join(map(str, c))), '']
    L += ['/-- The %d JUMPDEST instructions of the runtime. -/' % len(jd),
          'def jds : List Nat := ' + ' ++ '.join('jd%d' % k for k in range(len(chunks))), '', 'end L16d.%s' % tag]
    return '\n'.join(L) + '\n'


def jd_file(tag, chunks):
    n = NAMES[tag]
    L = ['/- SPDX-License-Identifier: MIT',
         '   Generated by tools/l16d_gen.py. The JUMPDEST analysis of the runtime of %s, in %d chunks. -/' % (n, len(chunks)),
         'import L16d.Img%s' % tag, '', 'set_option autoImplicit false', '', 'namespace L16d.%s' % tag,
         'open L3c', '']
    for k, c in enumerate(chunks):
        start = 0 if k == 0 else chunks[k - 1][-1]
        L.append('theorem chain%d : chainG TOP N ps %d jd%d = true := by decide +kernel\n' % (k, start, k))
    expr = 'chain%d' % (len(chunks) - 1)
    for k in range(len(chunks) - 2, -1, -1):
        expr = 'chainG_join TOP N ps %d _ (%s) jd%d _ chain%d rfl' % (chunks[k][-1], expr, k, k)
    L.append('theorem jds_eq : jds = ' + ' ++ ('.join('jd%d' % k for k in range(len(chunks))) + ')' * (len(chunks) - 1) + ' := by')
    L.append('  simp only [jds, List.append_assoc]\n')
    L.append('/-- **The JUMPDEST analysis of the whole runtime.** -/')
    L.append('theorem chain_all : chainG TOP N ps 0 jds = true := by')
    L.append('  rw [jds_eq]')
    L.append('  exact ' + expr + '\n')
    L.append('end L16d.%s' % tag)
    return '\n'.join(L) + '\n'


def ctor_run():
    """The constructor, simulated on symbolic values; each step of the Lean run is `rfl`."""
    code = ctor_bytes()
    st, mem, pc = [], 'fun _ => 0', 0
    states = [(0, [], mem)]
    mems = {}
    while True:
        o = code[pc]
        if 0x60 <= o <= 0x7f:
            w = o - 0x5f
            v = int.from_bytes(bytes(code[pc + 1:pc + 1 + w]), 'big')
            st = ['TOP' if v == TOP else hex(v) if v > 9 else str(v)] + st
            pc += 1 + w
        elif o == 0x5f:
            st = ['0'] + st; pc += 1
        elif 0x80 <= o <= 0x8f:
            st = [st[o - 0x80]] + st; pc += 1
        elif 0x90 <= o <= 0x9f:
            k = o - 0x8f
            st = list(st); st[0], st[k] = st[k], st[0]; pc += 1
        elif o == 0x50:
            st = st[1:]; pc += 1
        elif o == 0x01:
            a, b2 = st[0], st[1]
            st = [hex(int(a, 0) + int(b2, 0))] + st[2:]; pc += 1
        elif o == 0x52:
            a = st[0]
            mem = {'0x40': 'm1', '0x80': '(m2 self)', '0xa0': '(m3 self)', '0xc0': '(m4 self)', '0xe1': '(m6 N self)',
                   '0xbed3': '(m7 N self)', '0xbef8': '(m8 N self)'}[a]
            st = st[2:]; pc += 1
        elif o == 0x34:
            st = ['0'] + st; pc += 1
        elif o == 0x57:
            st = st[2:]; pc += 1          # CALLVALUE 0: no jump
        elif o == 0x30:
            st = ['self'] + st; pc += 1
        elif o == 0x39:
            mem = '(m5 N self)'; st = st[3:]; pc += 1
        elif o == 0x51:
            a = st[0]
            v = {'0x80': '(vS N self)', '0xa0': '(uS N self)', '0xc0': '(wS N self)'}[a]
            st = [v] + st[1:]; pc += 1
        elif o == 0xf3:
            break
        else:
            raise SystemExit('ctor opcode %#x' % o)
        states.append((pc, st, mem))
    S = lambda pc, st, m: '.run ⟨%d, [%s], %s, []⟩' % (pc, ', '.join(st), m)
    ctx = '⟨initS N, size, self, 0, ch, kec, cr⟩'
    L = ['/- SPDX-License-Identifier: MIT',
         '   Generated by tools/l16d_gen.py. The run of the constructor of DFS44G3 / DFS44G3C (the same 68 bytes), step',
         '   by step (each step `rfl`), for any runtime image N. -/',
         'import L16d.Ctor', '', 'set_option autoImplicit false', 'set_option linter.deprecated false', '',
         'namespace L16d', 'open MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Deploy L3c', '',
         '/-- The frame of the constructor with CALLVALUE 0 returns `FI.rd (m8 N self) 0xe0 TOP` and creates nothing. -/',
         'theorem run_ret (N size self : Nat) (ch : Nat → Nat) (kec : List Nat → Nat)',
         '    (cr : Nat → List Nat → Option (Nat × List Nat)) :',
         '    Reach FI %s Deploy.start (.ret (FI.rd (m8 N self) 0xe0 TOP) []) := by' % ctx]
    for k in range(len(states) - 1):
        L.append('  have s%d : Reach FI %s (%s) (%s) := reach_step rfl' % (k, ctx, S(*states[k]), S(*states[k + 1])))
    n = len(states) - 1
    L.append('  have s%d : Reach FI %s (%s) (.ret (FI.rd (m8 N self) 0xe0 TOP) []) := reach_step rfl' % (n, ctx, S(*states[-1])))
    chain = 's%d' % n
    for k in range(n - 1, -1, -1):
        chain = 'reach_trans s%d (%s)' % (k, chain)
    L.append('  exact ' + chain + '\n')
    ctxv = '⟨initS N, size, self, w + 1, ch, kec, cr⟩'
    rs = [(0, [], 'fun _ => 0'), (2, ['0xe0'], 'fun _ => 0'), (3, ['0xe0', '0xe0'], 'fun _ => 0'),
          (5, ['0x40', '0xe0', '0xe0'], 'fun _ => 0'), (6, ['0xe0'], 'm1'), (7, ['w + 1', '0xe0'], 'm1'),
          (9, ['0x3f', 'w + 1', '0xe0'], 'm1'), (63, ['0xe0'], 'm1'), (64, ['0xe0'], 'm1'), (65, ['0', '0xe0'], 'm1'),
          (66, ['0', '0', '0xe0'], 'm1')]
    L += ['/-- With CALLVALUE v ≠ 0 the constructor reverts. -/',
          'theorem run_rev (N size self v : Nat) (hv : v ≠ 0) (ch : Nat → Nat) (kec : List Nat → Nat)',
          '    (cr : Nat → List Nat → Option (Nat × List Nat)) (hj : isJD (initS N) 63 = true) :',
          '    Reach FI ⟨initS N, size, self, v, ch, kec, cr⟩ Deploy.start (.rev []) := by',
          '  obtain ⟨w, rfl⟩ := Nat.exists_eq_succ_of_ne_zero hv']
    for k in range(len(rs) - 1):
        if k == 6:
            L.append('  have e6 := step_jumpi %s 9 0x3f (w + 1) [0xe0] m1 [] (show initS N 9 = 0x57 by rfl)' % ctxv)
            L.append('  have s6 : Reach FI %s (%s) (%s) := reach_step (by dsimp only at e6; rw [e6, if_neg (Nat.succ_ne_zero w), if_pos hj])'
                     % (ctxv, S(*rs[6]), S(*rs[7])))
            continue
        L.append('  have s%d : Reach FI %s (%s) (%s) := reach_step rfl' % (k, ctxv, S(*rs[k]), S(*rs[k + 1])))
    L.append('  have s10 : Reach FI %s (%s) (.rev []) := reach_step rfl' % (ctxv, S(*rs[-1])))
    chain = 's10'
    for k in range(9, -1, -1):
        chain = 'reach_trans s%d (%s)' % (k, chain)
    L.append('  exact ' + chain + '\n')
    L.append('end L16d')
    return '\n'.join(L) + '\n'


def chunks_of(jd):
    chunks, cur, lim = [], [], CH
    for d in jd:
        cur.append(d)
        if d >= lim:
            chunks.append(cur); cur = []; lim = d + CH
    if cur:
        chunks.append(cur)
    return chunks


def main():
    if '--artifacts' in sys.argv:
        artifacts(sys.argv[sys.argv.index('--artifacts') + 1])
    files = {}
    rts = {}
    for tag in NAMES:
        b = load(tag)
        assert list(b[:CTOR]) == ctor_bytes(), 'constructor shape'
        rt = layout_checks(b)
        rts[tag] = rt
        jd = jumpdests(rt)
        ch = chunks_of(jd)
        files['Img%s.lean' % tag] = img_file(tag, b, ch, jd)
        files['Jd%s.lean' % tag] = jd_file(tag, ch)
    d = [i for i in range(TOP) if rts['S'][i] != rts['C'][i]]
    assert d[:4] == [48713, 48714, 48723, 48724] and min(d[4:]) >= 51040, d  # and the solc metadata hash
    assert [j for j in jumpdests(rts['S']) if j < 51040] == [j for j in jumpdests(rts['C']) if j < 51040]
    files['CtorRun.lean'] = ctor_run()
    try:
        import l16d_host
        files.update(l16d_host.files(rts))
    except ImportError:
        pass
    bad = 0
    for fn, txt in sorted(files.items()):
        p = OUT / fn
        if CHECK:
            if not p.exists() or p.read_text() != txt:
                print('MISMATCH', fn); bad = 1
        else:
            p.write_text(txt)
    if CHECK:
        print('l16d_gen: ' + ('FAIL' if bad else 'OK (%d files)' % len(files)))
        sys.exit(bad)
    print('l16d_gen: wrote ' + ', '.join(sorted(files)))


main()
