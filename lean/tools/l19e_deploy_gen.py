#!/usr/bin/env python3
# SPDX-License-Identifier: MIT
"""L19e generator: the deployment of DFQ44G3 and DFQ44G2 (ML-DSA-44, slab key layout of the Bogota profile; G3 = the
G2 layout with the EIP-8024 forward kernel of deep/; keyspecific aa1686a). tools/l18c_gen.py retargeted to 44.

From tests/deploy/DFQ44G{3,2}.bin (copies of KSROOT/artifacts) it writes, under L19e/:
  Ctor{3,2}.lean     the 71-byte constructor (solc, three immutables, all `address(this)`, stored at four places of
                     the runtime), its memory and `out_eq` (the output is the runtime with its immutables set);
  CtorRun{3,2}.lean  the run of the constructor, step by step (each step `rfl`), both branches;
  Img{3,2}.lean      the runtime image (immutables holding 0) and its JUMPDESTs;
  Jd{3,2}.lean       the JUMPDEST analysis of the whole runtime (`chainG`, L3c), in chunks.
Layout facts checked here: constructor shape, the four PUSH32 operands of the immutables, the root key contract
check of the host (SLOAD 0, EXTCODESIZE = 51,898 = 51,834 + 64, EXTCODECOPY of the 64-byte directory (tr) at 51,834).

usage: l19e_deploy_gen.py [--check] [--artifacts KSROOT]
  --check            compare the committed files with the generator's output
  --artifacts KSROOT compare tests/deploy/DFQ44G{3,2}.bin with KSROOT/artifacts, and the key contract shape of
                     KSROOT/slab/slab44.json (contracts 'G': one contract 64@2080 of 51,834 bytes)."""
import sys, json
from pathlib import Path

HERE = Path(__file__).resolve().parent
ROOT = HERE.parent
ART = ROOT / 'tests/deploy'
OUT = ROOT / 'L19e'
CHECK = '--check' in sys.argv
NAMES = {'3': 'DFQ44G3', '2': 'DFQ44G2'}
CTOR = 71
CH = 5000


def load(tag):
    h = (ART / (NAMES[tag] + '.bin')).read_text().strip()
    return bytes.fromhex(h[2:] if h.startswith('0x') else h)


def ctor_params(b):
    """TOP and the three runtime offsets P2 (first immutable, second place), P3 (second immutable), P4 (third)."""
    c = b[:CTOR]
    TOP = int.from_bytes(c[23:25], 'big')
    P2 = int.from_bytes(c[43:45], 'big')
    P3 = int.from_bytes(c[52:54], 'big')
    P4 = int.from_bytes(c[61:63], 'big')
    return TOP, P2, P3, P4


def ctor_bytes(TOP, P2, P3, P4):
    return [0x60, 0xe0, 0x80, 0x60, 0x40, 0x52, 0x34, 0x60, 0x42, 0x57, 0x30, 0x60, 0x80, 0x52, 0x30, 0x60, 0xa0, 0x52,
            0x30, 0x60, 0xc0, 0x52, 0x61, TOP // 256, TOP % 256, 0x90, 0x81, 0x61, 0x00, 0x47, 0x82, 0x39, 0x60, 0x80,
            0x51, 0x81, 0x81, 0x81, 0x60, 0x01, 0x01, 0x52, 0x61, P2 // 256, P2 % 256, 0x01, 0x52, 0x60, 0xa0, 0x51,
            0x81, 0x61, P3 // 256, P3 % 256, 0x01, 0x52, 0x60, 0xc0, 0x51, 0x81, 0x61, P4 // 256, P4 % 256, 0x01,
            0x52, 0xf3, 0x5b, 0x5f, 0x80, 0xfd, 0xfe]


def jumpdests(rt):
    jd, i = [], 0
    while i < len(rt):
        o = rt[i]
        if o == 0x5b:
            jd.append(i)
        i += (o - 0x5f + 1) if 0x60 <= o <= 0x7f else 1
    return jd


def starts(rt):
    s, i = set(), 0
    while i < len(rt):
        s.add(i)
        o = rt[i]
        i += (o - 0x5f + 1) if 0x60 <= o <= 0x7f else 1
    return s


def layout_checks(b, prm):
    TOP, P2, P3, P4 = prm
    rt = b[CTOR:]
    assert len(rt) == TOP, (len(rt), TOP)
    st = starts(rt)
    for p in [1, P2, P3, P4]:
        assert rt[p - 1] == 0x7f and rt[p:p + 32] == bytes(32) and (p - 1) in st, p
    w = sorted([1, P2, P3, P4])
    assert all(w[k] + 32 <= w[k + 1] for k in range(3))
    # the root key contract check of the host: SLOAD 0, EXTCODESIZE(root) = 51898, EXTCODECOPY(root, 0x940, 51834, 64)
    k = rt.find(bytes.fromhex('5f5461caba813b03'))
    assert k > 0 and rt.count(bytes.fromhex('5f5461caba813b03')) == 1
    seg = rt[k:k + 40]
    assert bytes.fromhex('61ca7a610940') in seg and bytes.fromhex('6040') in seg and seg.find(bytes.fromhex('3c')) > 0
    return rt


def ctor_file(tag, prm):
    TOP, P2, P3, P4 = prm
    n = NAMES[tag]
    cb = ctor_bytes(*prm)
    rows = []
    for i in range(0, len(cb), 18):
        rows.append('   ' + ', '.join('0x%02x' % x for x in cb[i:i + 18]))
    A2, A3, A4 = 0xe0 + P2, 0xe0 + P3, 0xe0 + P4
    # windows in write order: 1 (m6), P2 (m7), P3 (m8), P4 (m9)
    W = [(1, 'm6', 'v1', 0xe1), (P2, 'm7', 'v1', A2), (P3, 'm8', 'v2', A3), (P4, 'm9', 'v3', A4)]

    def notin(q):
        return ('rw [show (decide (%d ≤ i) && decide (i < %d + 32)) = false by\n'
                '            simp only [Bool.and_eq_false_iff, decide_eq_false_iff_not]; omega]' % (q, q))
    ps_list = '[1, %d, %d, %d]' % (P2, P3, P4)

    def case(k, indent):
        """Case analysis on window W[k] (k from 3 down to 0); the memory is W[k]'s, the windows above are excluded."""
        q, mem, v, addr = W[k]
        I = ' ' * indent
        L = []
        L.append(I + 'by_cases h%d : %d ≤ i ∧ i < %d + 32' % (k, q, q))
        L.append(I + '· have hf : ps.find? (inW i) = some %d := by' % q)
        L.append(I + '    simp only [ps, List.find?, inW]')
        for j in range(k):
            L.append(I + '    rw [show (decide (%d ≤ i) && decide (i < %d + 32)) = false by' % (W[j][0], W[j][0]))
            L.append(I + '      simp only [Bool.and_eq_false_iff, decide_eq_false_iff_not]; omega]')
        L.append(I + '    simp only [show (decide (%d ≤ i) && decide (i < %d + 32)) = true by' % (q, q))
        L.append(I + '      simp only [Bool.and_eq_true, decide_eq_true_eq]; omega]')
        L.append(I + '  rw [hf]')
        L.append(I + '  simp only')
        L.append(I + '  rw [%s, L3c.writeMem_in _ _ _ _ (by omega) (by rw [be32_length]; omega), be32_getD _ _ (by omega),'
                 % mem)
        L.append(I + '    show 0xe0 + i - %d = i - %d by omega, %s_byte _ _ _ (by omega)]' % (addr, q, v))
        L.append(I + '· rw [%s, L3c.writeMem_out _ _ _ _ (by rw [be32_length]; omega)]' % mem)
        if k > 0:
            L += case(k - 1, indent + 2)
        else:
            I2 = I + '  '
            L.append(I2 + 'have hf : ps.find? (inW i) = none := by')
            L.append(I2 + '  simp only [ps, List.find?, inW]')
            for j in range(4):
                L.append(I2 + '  rw [show (decide (%d ≤ i) && decide (i < %d + 32)) = false by' % (W[j][0], W[j][0]))
                L.append(I2 + '    simp only [Bool.and_eq_false_iff, decide_eq_false_iff_not]; omega]')
            L.append(I2 + 'rw [hf]')
            L.append(I2 + 'simp only')
            L.append(I2 + 'rw [m5, L3c.writeMem_in _ _ _ _ (by omega) (by simp [codeBytes]; omega), '
                     'show 0xe0 + i - 0xe0 = i by omega]')
            L.append(I2 + 'unfold codeBytes')
            L.append(I2 + 'rw [List.getD_eq_getElem?_getD, List.getElem?_map, List.getElem?_range hi]')
            L.append(I2 + 'simp only [Option.map_some, Option.getD_some]')
            L.append(I2 + 'unfold initS')
            L.append(I2 + 'rw [if_neg (by omega), show 0x47 + i - 71 = i by omega, imgB, if_pos hi]')
        return L

    T = '''/- SPDX-License-Identifier: MIT
   Generated by tools/l19e_deploy_gen.py. Do not edit.
   L19e: the constructor of %(n)s (solc's constructor with three immutables, all `address(this)`).

   init code = `ctor` (71 bytes) ++ the runtime image (TOP = %(TOP)d bytes). The constructor
   * stores the free-memory pointer 0xe0, reverts if CALLVALUE ≠ 0 (JUMPI to 66: JUMPDEST PUSH0 DUP1 REVERT);
   * stores ADDRESS at 0x80, 0xa0 and 0xc0, then CODECOPY(0xe0, 71, TOP);
   * MLOAD(0x80) and MSTOREs it at 0xe0 + 1 and 0xe0 + %(P2)d, MLOAD(0xa0) and MSTOREs it at 0xe0 + %(P3)d,
     MLOAD(0xc0) and MSTOREs it at 0xe0 + %(P4)d;
   * RETURN(0xe0, TOP).
   No CREATE, no EXTCODEHASH, no KECCAK256, no constructor argument.

   `out_eq`: `readMem (m9 N s) 0xe0 TOP` is the runtime `rtO TOP N ps s`, its four immutable words set to s. -/
import L3c.Ctor

set_option autoImplicit false
set_option relaxedAutoImplicit false
set_option maxRecDepth 200000
set_option linter.deprecated false

namespace L19e.G%(tag)s
open MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Deploy L3c

/-- The length of the runtime. -/
def TOP : Nat := %(TOP)d

/-- The places of the immutables in the runtime (operands of PUSH32), in the order the constructor writes them. -/
def ps : List Nat := %(ps)s

/-- The constructor of %(n)s. -/
def ctor : List Nat :=
%(rows)s]

/-- The init code: the constructor, then the runtime image N (0 past the end). -/
def initS (N : Nat) (p : Nat) : Nat := if p < 71 then ctor.getD p 0 else imgB TOP N (p - 71)

/-! The memory of the run. -/

def m1 : Nat → Nat := writeMem (fun _ => 0) 0x40 (be32 0xe0)
def m2 (s : Nat) : Nat → Nat := writeMem m1 0x80 (be32 s)
def m3 (s : Nat) : Nat → Nat := writeMem (m2 s) 0xa0 (be32 s)
def m4 (s : Nat) : Nat → Nat := writeMem (m3 s) 0xc0 (be32 s)
def m5 (N s : Nat) : Nat → Nat := writeMem (m4 s) 0xe0 (codeBytes (initS N) 0x47 TOP)
/-- The word that MLOAD(0x80) reads back. -/
def v1 (N s : Nat) : Nat := ofBE (readMem (m5 N s) 0x80 32)
def m6 (N s : Nat) : Nat → Nat := writeMem (m5 N s) 0xe1 (be32 (v1 N s))
def m7 (N s : Nat) : Nat → Nat := writeMem (m6 N s) %(A2)s (be32 (v1 N s))
/-- The word that MLOAD(0xa0) reads back. -/
def v2 (N s : Nat) : Nat := ofBE (readMem (m7 N s) 0xa0 32)
def m8 (N s : Nat) : Nat → Nat := writeMem (m7 N s) %(A3)s (be32 (v2 N s))
/-- The word that MLOAD(0xc0) reads back. -/
def v3 (N s : Nat) : Nat := ofBE (readMem (m8 N s) 0xc0 32)
def m9 (N s : Nat) : Nat → Nat := writeMem (m8 N s) %(A4)s (be32 (v3 N s))

theorem readMem_word (m : Nat → Nat) (a : Nat) (s : Nat) (h : ∀ i, i < 32 → m (a + i) = (be32 s).getD i 0) :
    readMem m a 32 = be32 s := by
  apply List.ext_getElem
  · simp [readMem, be32_length]
  · intro i h1 h2
    have hi : i < 32 := by simpa [readMem] using h1
    simp only [readMem, List.getElem_map, List.getElem_range]
    rw [h i hi, List.getD_eq_getElem?_getD, List.getElem?_eq_getElem h2]
    rfl

theorem ofBE_byte (s k : Nat) (hk : k < 32) :
    ofBE (be32 s) / 256 ^ (31 - k) %% 256 = s / 256 ^ (31 - k) %% 256 := by
  have := nthB_ofBE (be32 s) (be32_lt s) k (by rw [be32_length]; exact hk)
  rw [be32_length, be32_getD s k hk] at this
  rw [← this]
  unfold nthB
  rw [show (256 : Nat) ^ (31 - k) = 2 ^ (8 * (32 - 1 - k)) by
    rw [show 32 - 1 - k = 31 - k by omega, Nat.pow_mul]]

theorem readMem_m5_80 (N s : Nat) : readMem (m5 N s) 0x80 32 = be32 s := by
  apply readMem_word
  intro i hi
  rw [m5, L3c.writeMem_out _ _ _ _ (by omega), m4, L3c.writeMem_out _ _ _ _ (by rw [be32_length]; omega), m3,
    L3c.writeMem_out _ _ _ _ (by rw [be32_length]; omega), m2, L3c.writeMem_in _ _ _ _ (by omega) (by rw [be32_length]; omega),
    show 0x80 + i - 0x80 = i by omega]

theorem readMem_m7_a0 (N s : Nat) : readMem (m7 N s) 0xa0 32 = be32 s := by
  apply readMem_word
  intro i hi
  rw [m7, L3c.writeMem_out _ _ _ _ (by rw [be32_length]; omega), m6, L3c.writeMem_out _ _ _ _ (by rw [be32_length]; omega),
    m5, L3c.writeMem_out _ _ _ _ (by omega), m4, L3c.writeMem_out _ _ _ _ (by rw [be32_length]; omega), m3,
    L3c.writeMem_in _ _ _ _ (by omega) (by rw [be32_length]; omega), show 0xa0 + i - 0xa0 = i by omega]

theorem readMem_m8_c0 (N s : Nat) : readMem (m8 N s) 0xc0 32 = be32 s := by
  apply readMem_word
  intro i hi
  rw [m8, L3c.writeMem_out _ _ _ _ (by rw [be32_length]; omega), m7, L3c.writeMem_out _ _ _ _ (by rw [be32_length]; omega),
    m6, L3c.writeMem_out _ _ _ _ (by rw [be32_length]; omega), m5, L3c.writeMem_out _ _ _ _ (by omega), m4,
    L3c.writeMem_in _ _ _ _ (by omega) (by rw [be32_length]; omega), show 0xc0 + i - 0xc0 = i by omega]

theorem v1_byte (N s k : Nat) (hk : k < 32) : v1 N s / 256 ^ (31 - k) %% 256 = s / 256 ^ (31 - k) %% 256 := by
  unfold v1; rw [readMem_m5_80]; exact ofBE_byte s k hk

theorem v2_byte (N s k : Nat) (hk : k < 32) : v2 N s / 256 ^ (31 - k) %% 256 = s / 256 ^ (31 - k) %% 256 := by
  unfold v2; rw [readMem_m7_a0]; exact ofBE_byte s k hk

theorem v3_byte (N s k : Nat) (hk : k < 32) : v3 N s / 256 ^ (31 - k) %% 256 = s / 256 ^ (31 - k) %% 256 := by
  unfold v3; rw [readMem_m8_c0]; exact ofBE_byte s k hk

attribute [local irreducible] TOP in
/-- **The output of the constructor is the runtime with its immutables set to s**. -/
theorem out_eq (N s : Nat) : readMem (m9 N s) 0xe0 TOP = rtO TOP N ps s := by
  apply List.ext_getElem
  · simp [readMem, rtO_length]
  · intro i hi1 hi2
    have hi : i < TOP := by simpa [readMem] using hi1
    simp only [readMem, List.getElem_map, List.getElem_range]
    have e : (rtO TOP N ps s)[i] = (rtO TOP N ps s).getD i 0 := by
      rw [List.getD_eq_getElem?_getD, List.getElem?_eq_getElem hi2]; rfl
    erw [e, rtO_getD _ _ _ _ _ hi]
    unfold outV
%(cases)s

end L19e.G%(tag)s
'''
    return T % dict(n=n, TOP=TOP, P2=P2, P3=P3, P4=P4, tag=tag, ps=ps_list, rows='  [' + ',\n'.join(rows)[3:],
                    A2=hex(A2), A3=hex(A3), A4=hex(A4), cases='\n'.join(case(3, 4)))


def img_file(tag, b, chunks, jd, prm):
    rt = b[CTOR:]
    n = NAMES[tag]
    TOP, P2, P3, P4 = prm
    L = ['/- SPDX-License-Identifier: MIT',
         '   Generated by tools/l19e_deploy_gen.py from tests/deploy/%s.bin (= KSROOT/artifacts/%s.bin). Do not edit.' % (n, n),
         '   The runtime image of %s (%d bytes; its immutables at 1, %d, %d and %d hold 0) and the' % (n, TOP, P2, P3, P4),
         '   JUMPDEST instructions of the runtime. -/',
         'import L19e.Ctor%s' % tag, '', 'set_option autoImplicit false', '', 'namespace L19e.G%s' % tag,
         'open MLDSA.KS.Deploy', '',
         '/-- The runtime image as one big-endian number. -/', 'def N : Nat :=', '  0x%s' % rt.hex(), '',
         '/-- The init code of %s: the 71-byte constructor `ctor`, then the runtime image. -/' % n,
         'def initCode : Nat → Nat := initS N', '']
    for k, c in enumerate(chunks):
        L += ['/-- JUMPDESTs of the runtime, part %d. -/' % k, 'def jd%d : List Nat := [%s]' % (k, ', '.join(map(str, c))), '']
    L += ['/-- The %d JUMPDEST instructions of the runtime. -/' % len(jd),
          'def jds : List Nat := ' + ' ++ '.join('jd%d' % k for k in range(len(chunks))), '', 'end L19e.G%s' % tag]
    return '\n'.join(L) + '\n'


def jd_file(tag, chunks):
    n = NAMES[tag]
    L = ['/- SPDX-License-Identifier: MIT',
         '   Generated by tools/l19e_deploy_gen.py. The JUMPDEST analysis of the runtime of %s, in %d chunks. -/' % (n, len(chunks)),
         'import L19e.Img%s' % tag, '', 'set_option autoImplicit false', '', 'namespace L19e.G%s' % tag,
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
    L.append('end L19e.G%s' % tag)
    return '\n'.join(L) + '\n'


def ctor_run(tag, prm):
    """The constructor, simulated on symbolic values; each step of the Lean run is `rfl`."""
    TOP, P2, P3, P4 = prm
    code = ctor_bytes(*prm)
    st, mem, pc = [], 'fun _ => 0', 0
    states = [(0, [], mem)]
    stores = {0x40: 'm1', 0x80: '(m2 self)', 0xa0: '(m3 self)', 0xc0: '(m4 self)', 0xe1: '(m6 N self)',
              0xe0 + P2: '(m7 N self)', 0xe0 + P3: '(m8 N self)', 0xe0 + P4: '(m9 N self)'}
    loads = {0x80: '(v1 N self)', 0xa0: '(v2 N self)', 0xc0: '(v3 N self)'}
    while True:
        o = code[pc]
        if 0x60 <= o <= 0x7f:
            w = o - 0x5f
            v = int.from_bytes(bytes(code[pc + 1:pc + 1 + w]), 'big')
            st = ['TOP' if (v == TOP and w == 2) else hex(v) if v > 9 else str(v)] + st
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
            mem = stores[int(st[0], 0)]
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
            st = [loads[int(st[0], 0)]] + st[1:]; pc += 1
        elif o == 0xf3:
            break
        else:
            raise SystemExit('ctor opcode %#x' % o)
        states.append((pc, st, mem))
    assert pc == 65 and states[-1][1] == ['0xe0', 'TOP'], states[-1]
    S = lambda pc, st, m: '.run ⟨%d, [%s], %s, []⟩' % (pc, ', '.join(st), m)
    ctx = '⟨initS N, size, self, 0, ch, kec, cr⟩'
    L = ['/- SPDX-License-Identifier: MIT',
         '   Generated by tools/l19e_deploy_gen.py. The run of the constructor of %s, step by step (each step `rfl`),' % NAMES[tag],
         '   for any runtime image N. -/',
         'import L19e.Ctor%s' % tag, '', 'set_option autoImplicit false', 'set_option linter.deprecated false', '',
         'namespace L19e.G%s' % tag, 'open MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Deploy L3c', '',
         '/-- The frame of the constructor with CALLVALUE 0 returns `FI.rd (m9 N self) 0xe0 TOP` and creates nothing. -/',
         'theorem run_ret (N size self : Nat) (ch : Nat → Nat) (kec : List Nat → Nat)',
         '    (cr : Nat → List Nat → Option (Nat × List Nat)) :',
         '    Reach FI %s Deploy.start (.ret (FI.rd (m9 N self) 0xe0 TOP) []) := by' % ctx]
    for k in range(len(states) - 1):
        L.append('  have s%d : Reach FI %s (%s) (%s) := reach_step rfl' % (k, ctx, S(*states[k]), S(*states[k + 1])))
    n = len(states) - 1
    L.append('  have s%d : Reach FI %s (%s) (.ret (FI.rd (m9 N self) 0xe0 TOP) []) := reach_step rfl' % (n, ctx, S(*states[-1])))
    chain = 's%d' % n
    for k in range(n - 1, -1, -1):
        chain = 'reach_trans s%d (%s)' % (k, chain)
    L.append('  exact ' + chain + '\n')
    ctxv = '⟨initS N, size, self, w + 1, ch, kec, cr⟩'
    rs = [(0, [], 'fun _ => 0'), (2, ['0xe0'], 'fun _ => 0'), (3, ['0xe0', '0xe0'], 'fun _ => 0'),
          (5, ['0x40', '0xe0', '0xe0'], 'fun _ => 0'), (6, ['0xe0'], 'm1'), (7, ['w + 1', '0xe0'], 'm1'),
          (9, ['0x42', 'w + 1', '0xe0'], 'm1'), (66, ['0xe0'], 'm1'), (67, ['0xe0'], 'm1'), (68, ['0', '0xe0'], 'm1'),
          (69, ['0', '0', '0xe0'], 'm1')]
    L += ['/-- With CALLVALUE v ≠ 0 the constructor reverts. -/',
          'theorem run_rev (N size self v : Nat) (hv : v ≠ 0) (ch : Nat → Nat) (kec : List Nat → Nat)',
          '    (cr : Nat → List Nat → Option (Nat × List Nat)) (hj : isJD (initS N) 66 = true) :',
          '    Reach FI ⟨initS N, size, self, v, ch, kec, cr⟩ Deploy.start (.rev []) := by',
          '  obtain ⟨w, rfl⟩ := Nat.exists_eq_succ_of_ne_zero hv']
    for k in range(len(rs) - 1):
        if k == 6:
            L.append('  have e6 := step_jumpi %s 9 0x42 (w + 1) [0xe0] m1 [] (show initS N 9 = 0x57 by rfl)' % ctxv)
            L.append('  have s6 : Reach FI %s (%s) (%s) := reach_step (by dsimp only at e6; rw [e6, if_neg (Nat.succ_ne_zero w), if_pos hj])'
                     % (ctxv, S(*rs[6]), S(*rs[7])))
            continue
        L.append('  have s%d : Reach FI %s (%s) (%s) := reach_step rfl' % (k, ctxv, S(*rs[k]), S(*rs[k + 1])))
    L.append('  have s10 : Reach FI %s (%s) (.rev []) := reach_step rfl' % (ctxv, S(*rs[-1])))
    chain = 's10'
    for k in range(9, -1, -1):
        chain = 'reach_trans s%d (%s)' % (k, chain)
    L.append('  exact ' + chain + '\n')
    L.append('end L19e.G%s' % tag)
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


def artifacts(ks):
    ks = Path(ks)
    bad = 0
    for tag, n in NAMES.items():
        a = (ks / 'artifacts' / (n + '.bin')).read_text().strip()
        b = (ART / (n + '.bin')).read_text().strip()
        if a != b:
            print('FAIL: tests/deploy/%s.bin differs from the artifact' % n); bad = 1
    s = json.loads((ks / 'slab/slab44.json').read_text())
    if s['contracts']['G'] != [[64, 2080, '64@2080']]:
        print('FAIL: slab44.json contracts G'); bad = 1
    if s['shapes']['64@2080']['size'] != 51834:
        print('FAIL: slab44.json shape size'); bad = 1
    print('l19e_deploy_gen --artifacts: ' + ('FAIL' if bad else 'OK'))
    sys.exit(bad)


def main():
    if '--artifacts' in sys.argv:
        artifacts(sys.argv[sys.argv.index('--artifacts') + 1])
    files = {}
    for tag in NAMES:
        b = load(tag)
        prm = ctor_params(b)
        assert list(b[:CTOR]) == ctor_bytes(*prm), 'constructor shape'
        rt = layout_checks(b, prm)
        jd = jumpdests(rt)
        ch = chunks_of(jd)
        files['Ctor%s.lean' % tag] = ctor_file(tag, prm)
        files['CtorRun%s.lean' % tag] = ctor_run(tag, prm)
        files['Img%s.lean' % tag] = img_file(tag, b, ch, jd, prm)
        files['Jd%s.lean' % tag] = jd_file(tag, ch)
    bad = 0
    for fn, txt in sorted(files.items()):
        p = OUT / fn
        if CHECK:
            if not p.exists() or p.read_text() != txt:
                print('MISMATCH', fn); bad = 1
        else:
            p.write_text(txt)
    if CHECK:
        print('l19e_deploy_gen: ' + ('FAIL' if bad else 'OK (%d files)' % len(files)))
        sys.exit(bad)
    print('l19e_deploy_gen: wrote ' + ', '.join(sorted(files)))


main()
