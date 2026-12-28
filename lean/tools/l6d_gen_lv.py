#!/usr/bin/env python3
# Generate L6d/VRun{65,87}.lean and L6d/VFront{65,87}.lean from the ML-DSA-44 files (L6d/VRun44.lean,
# L6d/VFront44.lean). Usage: python3 tools/l6d_gen_lv.py [--check]
import sys
M8 = '0xfffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffff8'
PAR = {
 '65': dict(n23='37', l='5', k='6', kl='30', MB='4', hdr='5', sh='224', mode='0x80', full='0x3fffffff',
            rho='137', tr='105', trv='169', t1v='233', A='4585', Av='4649', nmin='4517', b80='0x1140', out='0x94e0',
            t1d='0x83e0', trw='0x9ca0', tra='0x9cc0', t1b='6336', rb='6432', Ab='31680'),
 '87': dict(n23='63', l='7', k='8', kl='56', MB='7', hdr='8', sh='200', mode='0xc0', full='0xffffffffffffff',
            rho='140', tr='108', trv='172', t1v='236', A='6060', Av='6124', nmin='5992', b80='0x1700', out='0x10860',
            t1d='0xef20', trw='0x11020', tra='0x11040', t1b='8448', rb='8544', Ab='59136'),
}
FF7C = '0xffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffff7c'

def gen(src, lv):
    P = PAR[lv]
    s = src
    def R(a, b, count=None):
        nonlocal s
        if a not in s:
            raise SystemExit(f'pattern not found ({lv}): {a!r}')
        s = s.replace(a, b)
    KEEP = 'v44 v65 v87 h44 h65 h87'
    R(KEEP, '@KEEP@')
    # mask-specific statements
    if 'theorem vmask44' in s: R('theorem vmask44 (cd : Nat → UInt8) : wshr 240 (wshl 8 (cdword cd 132)) = mask44 (shift64 cd) := by\n'
      '  rw [show (132 : Nat) = 68 + 64 from rfl, ← cdword_shift]; exact cdword_mask2 _ 68',
      f'theorem vmask{lv} (cd : Nat → UInt8) : wshr {P["sh"]} (wshl 8 (cdword cd 132)) = mask{lv} (shift64 cd) := by\n'
      f'  rw [show (132 : Nat) = 68 + 64 from rfl, ← cdword_shift]; exact mask{lv}_word _')
    R('(hmask : mask44 (shift64 E.toEnv.cd) ≠ 0xffff)', f'(hmask : mask{lv} (shift64 E.toEnv.cd) < {P["full"]})') if '(hmask : mask44 (shift64 E.toEnv.cd) ≠ 0xffff)' in s else None
    if '(hmask : mask44 (shift64 X.E.toEnv.cd) ≠ 0xffff)' in s:
        R('(hmask : mask44 (shift64 X.E.toEnv.cd) ≠ 0xffff)', f'(hmask : mask{lv} (shift64 X.E.toEnv.cd) < {P["full"]})')
    if 'have hmask : mask44 (shift64 X.E.toEnv.cd) ≠ 0xffff := by rw [hmk]; omega' in s:
        R('have hmask : mask44 (shift64 X.E.toEnv.cd) ≠ 0xffff := by rw [hmk]; omega',
          f'have hmask : mask{lv} (shift64 X.E.toEnv.cd) < {P["full"]} := by rw [hmk]; omega')
    if '(by rw [hmk]; exact xor_ne _ _ hmask)' in s:
        R('(by rw [hmk]; exact xor_ne _ _ hmask)', '(by rw [hmk]; exact xor_ne _ _ (by omega))')
        R('(show ¬ (0xffff < mask44 (shift64 E.toEnv.cd)) by have := mask44_lt (shift64 E.toEnv.cd); omega)',
          f'(show ¬ ({P["full"]} < mask{lv} (shift64 E.toEnv.cd)) by omega)')
        R('''  have hbit : (fun g => decide ((wand (wshr g (wshr (wsub 256 (wand 23 %s))
      (wshl 8 (cdword E.toEnv.cd 132)))) 1) ≠ 0)) = mbit (mask44 (shift64 E.toEnv.cd)) := mask_bit E.toEnv.cd 132''' % M8,
          f'''  have hbit : (fun g => decide ((wand (wshr g (wshr (wsub 256 (wand {P["n23"]} {M8}))
      (wshl 8 (cdword E.toEnv.cd 132)))) 1) ≠ 0)) = mbit (mask{lv} (shift64 E.toEnv.cd)) := by
    rw [show wsub 256 (wand {P["n23"]} {M8}) = {P["sh"]} by decide +kernel, hmk]
    exact mask_bitG _ (Nat.lt_trans (mask{lv}_lt _) (by decide))''')
    if 'have hh := header44 (shift64 E.toEnv.cd) h0' in s:
        R('have hh := header44 (shift64 E.toEnv.cd) h0', f'have hh := header{lv} (shift64 E.toEnv.cd) h0 (mask{lv}_lt _)')
        R('Wire.cdBytes (shift64 E.toEnv.cd) 68 3 = E.toEnv.cd 132 :: Wire.cdBytes (shift64 E.toEnv.cd) 69 2 :=\n      L6c.cdBytes_cons _ 68 2',
          f'Wire.cdBytes (shift64 E.toEnv.cd) 68 {P["hdr"]} = E.toEnv.cd 132 :: Wire.cdBytes (shift64 E.toEnv.cd) 69 {P["MB"]} :=\n      L6c.cdBytes_cons _ 68 {P["MB"]}')
        R('shift_bytes E wire digest sig D 3 (by omega)', f'shift_bytes E wire digest sig D {P["hdr"]} (by omega)')
        R('encode_take .l44 (fips x y) pk key plan 3 rfl', f'encode_take .l44 (fips x y) pk key plan {P["hdr"]} rfl')
        R('wire.take 3', f'wire.take {P["hdr"]}')
        R('2^16', f'2^{P["kl"]}')
        R('Wire.maskOf 16', f'Wire.maskOf {P["kl"]}')
        R('ptrAt_le (shift64 X.E.toEnv.cd) (T44 (shift64 X.E.toEnv.cd)) 4 (mbit (mask44 (shift64 X.E.toEnv.cd))) 16 0 3111',
          f'ptrAt_le (shift64 X.E.toEnv.cd) (T44 (shift64 X.E.toEnv.cd)) {P["l"]} (mbit (mask44 (shift64 X.E.toEnv.cd))) {P["kl"]} 0 {P["A"]}')
    # loop arguments (44 has l = k = 4)
    for a, b in [
        ('C 0x5aa0 0x5aa0 4 (231 + 736 * 4) 320 4', f'C @TRW@ @TRW@ {P["l"]} (@T1V@ + 736 * {P["k"]}) 320 {P["k"]}'),
        ('C 0x5aa0 4 320 4', f'C @TRW@ {P["l"]} 320 {P["k"]}'),
        ('(by decide) 4 0x4a20 231', f'(by decide) {P["k"]} @T1D@ @T1V@'),
        ('C 23 4 (0x820 + 1056 * 16) 320 4', f'C {P["n23"]} {P["l"]} (0x820 + 1056 * {P["kl"]}) 320 {P["k"]}'),
        ('C 23 4 320 4', f'C {P["n23"]} {P["l"]} 320 {P["k"]}'),
        (FF7C + ' 16\n', FF7C + f' {P["kl"]}\n'),
        ('(fun f hf => ⟨by omega, by omega⟩) 16 0 0x820 3175', f'(fun f hf => ⟨by omega, by omega⟩) {P["kl"]} 0 0x820 @AV@'),
        ('(0 + 16) 132 n', f'(0 + {P["kl"]}) 132 n'),
        ('(T44 (shift64 E.toEnv.cd)) 4 (mbit', f'(T44 (shift64 E.toEnv.cd)) {P["l"]} (mbit'),
        ('(T44 (shift64 X.E.toEnv.cd)) 4 (mbit', f'(T44 (shift64 X.E.toEnv.cd)) {P["l"]} (mbit'),
        ('j 0 3111', f'j 0 {P["A"]}'), ('0 3175 j', f'0 @AV@ j'),
        ('P44 (shift64 E.toEnv.cd) 16', f'P44 (shift64 E.toEnv.cd) {P["kl"]}'),
        ('P44 (shift64 X.E.toEnv.cd) 16', f'P44 (shift64 X.E.toEnv.cd) {P["kl"]}'),
        ('j < 16', f'j < {P["kl"]}'), ('(List.range 16)', f'(List.range {P["kl"]})'), ('1056 * 16', f'1056 * {P["kl"]}'),
        ('polyW_length _ _ _ _ _ _) 16 0x820', f'polyW_length _ _ _ _ _ _) {P["kl"]} 0x820'),
        ('readMem memF 0x820 16896', f'readMem memF 0x820 {P["Ab"]}'), ('polysBytes_length E.toEnv.cd 231 4', f'polysBytes_length E.toEnv.cd @T1V@ {P["k"]}'),
        ('132 n 23 0x43c', f'132 n {P["n23"]} 0x43c'),
        ('(16896 : Nat)', f'({P["Ab"]} : Nat)'), ('16896 + 4320', f'{P["Ab"]} + {P["rb"]}'),
        ('4224 + (32 + 64)', f'{P["t1b"]} + (32 + 64)'),
        ('polysBytes E.toEnv.cd 231 4', f'polysBytes E.toEnv.cd @T1V@ {P["k"]}'),
        ('0x4a20 231 4', f'@T1D@ @T1V@ {P["k"]}'),
        ('range_shift E.toEnv.cd 103 167 64 rfl', f'range_shift E.toEnv.cd {P["tr"]} @TRV@ 64 rfl'),
        ('(wadd 132 2)', f'(wadd 132 {P["MB"]})'), ('0xb80', P['b80']),
        ('4320', P['rb']), ('3175', '@AV@'), ('3111', P['A']), ('3043', P['nmin']),
        ('= 135 by', f'= {P["rho"]} by'), ('E.cdsize 135', f'E.cdsize {P["rho"]}'), ('cdBytes cd 135 32', f'cdBytes cd {P["rho"]} 32'),
        ('= 167 by', '= @TRV@ by'), ('(167 + i)', '(@TRV@ + i)'), ('= 231 by', '= @T1V@ by'),
        ('0x52e0', P['out']), ('0x4a20', '@T1D@'), ('0x5aa0', '@TRW@'), ('0x5ac0', P['tra']),
        ('= 0x40', f'= {P["mode"]}'),
        ('wVer44_0', f'wVer{lv}_0'), ("wDerS44'", f"wDerS{lv}'"), ('pre44', f'pre{lv}'), ('mask44', f'mask{lv}'),
        ('T44', f'T{lv}'), ('P44', f'P{lv}'), ('key44D', f'key{lv}D'), ('ser44D', f'ser{lv}D'), ('decode44D', f'decode{lv}D'),
        ('decode44_inv', f'decode{lv}_inv'), ('vrun44D', f'vrun{lv}D'), ('verify44D_run', f'verify{lv}D_run'),
        ('vshape44', f'vshape{lv}'), ('verify44_modelD', f'verify{lv}_modelD'), ('vmask44', f'vmask{lv}'),
        ('wire_frontend44_', f'wire_frontend{lv}_'), ('C.v44Lt', f'C.v{lv}Lt'),
        ('v44', f'v{lv}'), ('h44', f'h{lv}'), ('Level.l44', f'Level.l{lv}'), ('.l44', f'.l{lv}'),
        ('ML-DSA-44', f'ML-DSA-{lv}'), ('expandKey44_derived', f'expandKey{lv}_derived'), ('level 44', f'level {lv}'), ('L6d.VRun44', f'L6d.VRun{lv}'),
    ]:
        if a in s:
            s = s.replace(a, b)
    for a, b in [('@TRW@', P['trw']), ('@T1D@', P['t1d']), ('@T1V@', P['t1v']), ('@TRV@', P['trv']), ('@AV@', P['Av']),
                 ('@KEEP@', KEEP)]:
        s = s.replace(a, b)
    return s

def header(name, lv, body):
    return body

def build(lv):
    out = {}
    v = open('L6d/VRun44.lean').read()
    i = v.index('/-- The mask of the ML-DSA-44 key of `verify`')
    j = v.index('end L6d')
    out[f'L6d/VRun{lv}.lean'] = (f'''/- SPDX-License-Identifier: MIT
   Generated by tools/l6d_gen_lv.py from L6d/VRun44.lean. L6d: verify on ML-DSA-{lv} wire keys of mode 0
   whose mask has a clear bit, key of any length: the run from pc 0 to KECCAK256 (`vrun{lv}D`). -/
import L6d.VRun44

set_option autoImplicit false
set_option relaxedAutoImplicit false
set_option linter.deprecated false

namespace L6d
open MLDSA MLDSA.KS MLDSA.KS.Wire MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Host L6c

''' + gen(v[i:j], lv) + 'end L6d\n')
    f = open('L6d/VFront44.lean').read()
    i = f.index('/-! ### ML-DSA-44 -/')
    j = f.index('end L6d')
    out[f'L6d/VFront{lv}.lean'] = (f'''/- SPDX-License-Identifier: MIT
   Generated by tools/l6d_gen_lv.py from L6d/VFront44.lean. L6d: verify of the wire front end on ML-DSA-{lv}
   wire keys with derived polynomials of Â (mode 0, a mask with a clear bit), against `Wire.verify` and
   FIPS 204 (`verify{lv}D_run`, `verify{lv}_modelD`, `wire_frontend{lv}_nistD`, `wire_frontend{lv}_nistP`,
   `wire_frontend{lv}_soundD`). -/
import L6d.VRun{lv}
import L6d.VFront44

set_option autoImplicit false
set_option relaxedAutoImplicit false
set_option linter.deprecated false

namespace L6d
open MLDSA MLDSA.KS MLDSA.KS.Wire MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Host L6c

''' + gen(f[i:j], lv) + 'end L6d\n')
    return out

check = '--check' in sys.argv
bad = False
for lv in ('65', '87'):
    for path, text in build(lv).items():
        if check:
            if open(path).read() != text:
                print('differs:', path); bad = True
        else:
            open(path, 'w').write(text)

# ---- setKey (L6d/SetRun{65,87}.lean from L6d/SetRun44.lean) ----
SP = {
 '65': dict(F='0x9d00', t1e='137', tre='73', elen='26565'),
 '87': dict(F='0x11080', t1e='140', tre='76', elen='47176'),
}
def gen_set(src, lv):
    P = dict(PAR[lv]); P.update(SP[lv])
    s = src
    def R(a, b):
        nonlocal s
        if a not in s:
            raise SystemExit(f'set pattern not found ({lv}): {a!r}')
        s = s.replace(a, b)
    KEEP = 'v44 v65 v87 h44 h65 h87'
    R(KEEP, '@KEEP@')
    R('have hmk : wshr 240 (wshl 8 (cdword E.toEnv.cd 68)) = mask44 E.toEnv.cd := cdword_mask2 _ _',
      f'have hmk : wshr {P["sh"]} (wshl 8 (cdword E.toEnv.cd 68)) = mask{lv} E.toEnv.cd := mask{lv}_word E.toEnv.cd')
    R('(hmask : mask44 E.toEnv.cd ≠ 0xffff)', f'(hmask : mask{lv} E.toEnv.cd < {P["full"]})')
    R('(hmask : mask44 E.toEnv.cd = 0xffff)', f'(hmask : mask{lv} E.toEnv.cd = {P["full"]})')
    R('(by rw [hmk]; exact xor_ne _ _ hmask)', '(by rw [hmk]; exact xor_ne _ _ (by omega))')
    R('(show ¬ (0xffff < mask44 E.toEnv.cd) by have := mask44_lt E.toEnv.cd; omega)', f'(show ¬ ({P["full"]} < mask{lv} E.toEnv.cd) by omega)')
    R('  have hbit := mask_bit44 E.toEnv.cd\n', f'''  have hbit : (fun g => decide ((wand (wshr g (wshr (wsub 256 (wand {P["n23"]} {M8}))
      (wshl 8 (cdword E.toEnv.cd 68)))) 1) ≠ 0)) = mbit (mask{lv} E.toEnv.cd) := by
    rw [show wsub 256 (wand {P["n23"]} {M8}) = {P["sh"]} by decide +kernel, hmk]
    exact mask_bitG _ (Nat.lt_trans (mask{lv}_lt E.toEnv.cd) (by decide))
''')
    R(f'rw [show wsub 256 (wand 23 {M8}) = 240 by\n        decide +kernel, hmk, hmask]',
      f'rw [show wsub 256 (wand {P["n23"]} {M8}) = {P["sh"]} by\n        decide +kernel, hmk, hmask]')
    R('have hmask : mask44 E.toEnv.cd ≠ 0xffff := by rw [hmk]; omega', f'have hmask : mask{lv} E.toEnv.cd < {P["full"]} := by rw [hmk]; omega')
    R('have hh := header44 E.toEnv.cd h0', f'have hh := header{lv} E.toEnv.cd h0 (mask{lv}_lt _)')
    R('Wire.cdBytes E.toEnv.cd 68 3 = E.toEnv.cd 68 :: Wire.cdBytes E.toEnv.cd 69 2 := L6c.cdBytes_cons _ 68 2',
      f'Wire.cdBytes E.toEnv.cd 68 {P["hdr"]} = E.toEnv.cd 68 :: Wire.cdBytes E.toEnv.cd 69 {P["MB"]} := L6c.cdBytes_cons _ 68 {P["MB"]}')
    R('set_bytes E wire D 3 hn1', f'set_bytes E wire D {P["hdr"]} hn1')
    R('(hn1 : 3 ≤ wire.length)', f'(hn1 : {P["hdr"]} ≤ wire.length)')
    R('wire.take 3', f'wire.take {P["hdr"]}')
    R('show 1 + (Level.l44.k * Level.l44.l + 7) / 8 = 3 from rfl', f'show 1 + (Level.l{lv}.k * Level.l{lv}.l + 7) / 8 = {P["hdr"]} from rfl')
    R('2^16', f'2^{P["kl"]}')
    R('ptrAt_le E.toEnv.cd (T44 E.toEnv.cd) 4 (mbit (mask44 E.toEnv.cd)) 16 0 3111',
      f'ptrAt_le E.toEnv.cd (T44 E.toEnv.cd) {P["l"]} (mbit (mask44 E.toEnv.cd)) {P["kl"]} 0 {P["A"]}')
    R('(hlen : wire.length = 14787)', f'(hlen : wire.length = {P["elen"]})')
    for a, b in [
        ('C 0x5aa0 0x5aa0 4 (167 + 736 * 4) 320 4', f'C @TRW@ @TRW@ {P["l"]} (@T1@ + 736 * {P["k"]}) 320 {P["k"]}'),
        ('C 0x5aa0 0x5aa0 4 (135 + 736 * 4) 320 4', f'C @TRW@ @TRW@ {P["l"]} (@T1E@ + 736 * {P["k"]}) 320 {P["k"]}'),
        ('C 0x5aa0 4 320 4', f'C @TRW@ {P["l"]} 320 {P["k"]}'),
        ('(by decide) 4 0x4a20 167', f'(by decide) {P["k"]} @T1D@ @T1@'),
        ('(by decide) 4 0x4a20 135', f'(by decide) {P["k"]} @T1D@ @T1E@'),
        ('C 23 4 (0x820 + 1056 * 16) 320 4', f'C {P["n23"]} {P["l"]} (0x820 + 1056 * {P["kl"]}) 320 {P["k"]}'),
        ('C 23 4 320 4', f'C {P["n23"]} {P["l"]} 320 {P["k"]}'),
        ('68 n 23 699', f'68 n {P["n23"]} 699'),
        ('0x820 68 16 (n', f'0x820 68 {P["kl"]} (n'),
        ('(fun f hf => ⟨by omega, by omega⟩) 16 0 0x820 3111', f'(fun f hf => ⟨by omega, by omega⟩) {P["kl"]} 0 0x820 {P["A"]}'),
        ('16 0 0x820 (135 + 736 * 4)', f'{P["kl"]} 0 0x820 (@T1E@ + 736 * {P["k"]})'),
        ('0x4a20 135 4) 0x820 (135 + 736 * 4) 16', f'@T1D@ @T1E@ {P["k"]}) 0x820 (@T1E@ + 736 * {P["k"]}) {P["kl"]}'),
        ('(0 + 16)', f'(0 + {P["kl"]})'), ('(135 + 736 * 4 + 736 * 16)', f'(@T1E@ + 736 * {P["k"]} + 736 * {P["kl"]})'),
        ('(T44 E.toEnv.cd) 4 (mbit', f'(T44 E.toEnv.cd) {P["l"]} (mbit'), ('0 3111 16', f'0 {P["A"]} {P["kl"]}'),
        ('E.toEnv.cd 16 =', f'E.toEnv.cd {P["kl"]} ='), ('j < 16', f'j < {P["kl"]}'),
        ('0x4a20 167 4', f'@T1D@ @T1@ {P["k"]}'), ('0x4a20 135 4', f'@T1D@ @T1E@ {P["k"]}'),
        ('(wadd 68 2)', f'(wadd 68 {P["MB"]})'), ('0xb80', P['b80']), ('3111', P['A']), ('3043', P['nmin']),
        ('= 167 by', '= @T1@ by'), ('= 71 by', f'= {P["rho"] if False else "@RHO@"} by'), ('= 103 by', '= @TR@ by'),
        ('(103 + i)', '(@TR@ + i)'), ('E.cdsize 71', 'E.cdsize @RHO@'), ('(71 + i)', '(@TRE@ + i)'),
        ('= 135 by', '= @T1E@ by'),
        ('0x5b00', P['F']), ('0x52e0', P['out']), ('0x4a20', '@T1D@'), ('0x5aa0', '@TRW@'), ('0x5ac0', P['tra']),
        ('= 0x40', f'= {P["mode"]}'),
        ("wDerS44'", f"wDerS{lv}'"), ('wExpS44', f'wExpS{lv}'), ('pre44', f'pre{lv}'), ('mask44', f'mask{lv}'),
        ('T44', f'T{lv}'), ('P44', f'P{lv}'), ('decode44_inv', f'decode{lv}_inv'), ('setRun44D', f'setRun{lv}D'),
        ('setRun44E', f'setRun{lv}E'), ('sshape44', f'sshape{lv}'), ('setKey44_', f'setKey{lv}_'),
        ('v44', f'v{lv}'), ('h44', f'h{lv}'), ('Level.l44', f'Level.l{lv}'), ('.l44', f'.l{lv}'), ('ML-DSA-44', f'ML-DSA-{lv}'),
        ('level 44', f'level {lv}'), ('encode44_shape', f'encode{lv}_shape'),
        ('Wire.maskOf 16', f'Wire.maskOf {P["kl"]}'), ('pk key plan 3 rfl', f'pk key plan {P["hdr"]} rfl'),
        ('(by decide) this', '(by decide) this'),
    ]:
        if a in s:
            s = s.replace(a, b)
    rho = str(68 + 1 + int(P['MB']))
    for a, b in [('@TRW@', P['trw']), ('@T1D@', P['t1d']), ('@T1@', str(int(rho) + 32 + 64)), ('@T1E@', P['t1e']),
                 ('@RHO@', rho), ('@TR@', str(int(rho) + 32)), ('@TRE@', P['tre']), ('@KEEP@', KEEP)]:
        s = s.replace(a, b)
    return s

def build_set(lv):
    v = open('L6d/SetRun44.lean').read()
    i = v.index('/-! ### ML-DSA-44 -/')
    j = v.index('end L6d')
    return {f'L6d/SetRun{lv}.lean': f'''/- SPDX-License-Identifier: MIT
   Generated by tools/l6d_gen_lv.py from L6d/SetRun44.lean. L6d: setKey(bytes) on ML-DSA-{lv} wire keys of
   mode 0, explicit (`setRun{lv}E`) and with derived polynomials (`setRun{lv}D`), and on every such key that
   the model decodes (`setKey{lv}_model`). -/
import L6d.SetRun44

set_option autoImplicit false
set_option relaxedAutoImplicit false
set_option linter.deprecated false

namespace L6d
open MLDSA MLDSA.KS MLDSA.KS.Wire MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Host L6c

''' + gen_set(v[i:j], lv) + 'end L6d\n'}

for lv in ('65', '87'):
    for path, text in build_set(lv).items():
        if check:
            if open(path).read() != text:
                print('differs:', path); bad = True
        else:
            open(path, 'w').write(text)
if check:
    print('l6d_gen_lv (setKey): FAIL' if bad else 'l6d_gen_lv (setKey): OK')
    sys.exit(1 if bad else 0)
