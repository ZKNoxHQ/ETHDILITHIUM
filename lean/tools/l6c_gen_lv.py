# Generate L6c/Run{lv}.lean and L6c/Expand{lv}D.lean from the ML-DSA-44 files.
import sys, re
lv = sys.argv[1]
P = {
 '65': dict(n23='37', l='5', k='6', kl='30', MB=4, sh='224', mode='0x80', modeN='128', rho='73', tr='105', t1='169',
            A='4585', nmin='4517', b80='0x1140', out='0x94e0', t1d='0x83e0', trw='0x9ca0', tra='0x9cc0',
            t1b='6336', rb='6432', Ab='31680', full='0x3fffffff', lvl='l65', hdr='5', fullc='2^30'),
 '87': dict(n23='63', l='7', k='8', kl='56', MB=7, sh='200', mode='0xc0', modeN='192', rho='76', tr='108', t1='172',
            A='6060', nmin='5992', b80='0x1700', out='0x10860', t1d='0xef20', trw='0x11020', tra='0x11040',
            t1b='8448', rb='8544', Ab='59136', full='0xffffffffffffff', lvl='l87', hdr='8', fullc='2^56'),
}[lv]
M8 = '0xfffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffff8'
def common(s):
    R = [
     ("C 23 4 (0x820 + 1056 * 16) 320 4", f"C {P['n23']} {P['l']} (0x820 + 1056 * {P['kl']}) 320 {P['k']}"),
     ("C 0x5aa0 4 320 4", f"C {P['trw']} {P['l']} 320 {P['k']}"), ("C 0x5aa0 0x5aa0 4", f"C {P['trw']} {P['trw']} {P['l']}"),
     ("(by decide) 4 0x4a20 167", f"(by decide) {P['k']} {P['t1d']} {P['t1']}"),
     ("167 + 736 * 4", f"{P['t1']} + 736 * {P['k']}"), (") 320 4 ((wand", f") 320 {P['k']} ((wand"),
     ("68 n 23 300", f"68 n {P['n23']} 300"),
     ("C 23 4 320 4", f"C {P['n23']} {P['l']} 320 {P['k']}"), ("0xf7c01dce 16 S", f"0xf7c01dce {P['kl']} S"),
     ("16 0 0x820 3111", f"{P['kl']} 0 0x820 {P['A']}"), ("(0 + 16)", f"(0 + {P['kl']})"),
     (") 4 (mask44 cd) 3111 16", f") {P['l']} (mask44 cd) {P['A']} {P['kl']}"),
     ("4 (mbit (mask44 cd)) 16 0 3111", f"{P['l']} (mbit (mask44 cd)) {P['kl']} 0 {P['A']}"),
     ("4 (mbit (mask44 E.toEnv.cd)) 16 0 3111", f"{P['l']} (mbit (mask44 E.toEnv.cd)) {P['kl']} 0 {P['A']}"),
     ("0 3111 16", f"0 {P['A']} {P['kl']}"), ("(mask44 cd) 3111 16 []", f"(mask44 cd) {P['A']} {P['kl']} []"),
     ("(T44 cd) 4 (mbit", f"(T44 cd) {P['l']} (mbit"), ("(T44 E.toEnv.cd) 4 (mbit", f"(T44 E.toEnv.cd) {P['l']} (mbit"),
     ("cd _ 4 (mask44 cd)", f"cd _ {P['l']} (mask44 cd)"),
     ("polyW_length]) 16]", f"polyW_length]) {P['kl']}]"), ("polyW_length _ _ _ _ _ _) 16 0x820", f"polyW_length _ _ _ _ _ _) {P['kl']} 0x820"),
     ("show wand v44 ", f"show wand v{lv} "), ("= wand v44 ", f"= wand v{lv} "),
     ("ML-DSA-44", f"ML-DSA-{lv}"), ("(level 44", f"(level {lv}"),
     ("wDerS44'", f"wDerS{lv}'"), ("pre44", f"pre{lv}"), ("mask44", f"mask{lv}"), ("T44", f"T{lv}"), ("P44", f"P{lv}"),
     ("polysA44", f"polysA{lv}"), ("key44D", f"key{lv}D"), ("ser44D", f"ser{lv}D"), ("decode44D", f"decode{lv}D"),
     ("run44D", f"run{lv}D"), ("header44", f"header{lv}"), ("expandKey44_derived", f"expandKey{lv}_derived"),
     ("(wand h44 ", f"(wand h{lv} "), ("(wand v44 ", f"(wand v{lv} "), ("hv : wand v44", f"hv : wand v{lv}"),
     ("0x52e0", P['out']), ("0x4a20", P['t1d']), ("0x5aa0", P['trw']), ("0x5ac0", P['tra']),
     ("3111", P['A']), ("3043", P['nmin']), ("0xb80", P['b80']),
     ("(wadd 68 2)", f"(wadd 68 {P['MB']})"), ("= 71 by", f"= {P['rho']} by"), ("E.cdsize 71", f"E.cdsize {P['rho']}"),
     ("= 103 by", f"= {P['tr']} by"), ("103 + i", f"{P['tr']} + i"), ("= 167 by", f"= {P['t1']} by"),
     ("(167 + 736 * i)", f"({P['t1']} + 736 * i)"), ("cd 167 4", f"cd {P['t1']} {P['k']}"), (" 167 4", f" {P['t1']} {P['k']}"), (" 167 ", f" {P['t1']} "),
     ("E.toEnv.cd 16 ", f"E.toEnv.cd {P['kl']} "), ("E.toEnv.cd 16)", f"E.toEnv.cd {P['kl']})"), ("cd 16 ", f"cd {P['kl']} "), ("cd 16)", f"cd {P['kl']})"),
     ("j < 16", f"j < {P['kl']}"), ("4320", P['rb']), ("4224", P['t1b']), ("16896", P['Ab']), ("1056 * 16", f"1056 * {P['kl']}"),
     ("(List.range 16)", f"(List.range {P['kl']})"),
     ("Wire.cdBytes cd 71 32", f"Wire.cdBytes cd {P['rho']} 32"), ("Wire.cdBytes cd 103 64", f"Wire.cdBytes cd {P['tr']} 64"),
     ("Level.l44", f"Level.{P['lvl']}"), (".l44", f".{P['lvl']}"),
     ("hmode : wire.take 1 = [0x40]", f"hmode : wire.take 1 = [{P['mode']}]"), ("= 0x40", f"= {P['mode']}"),
    ]
    for a,b in R:
        s = s.replace(a,b)
    return s
run = open('L6c/Run44.lean').read()
i = run.index('/-- **The run of expandKey')
body = common(run[i:])
# mask-specific parts
body = body.replace(f"(hmask : mask{lv} E.toEnv.cd ≠ 0xffff)", f"(hmask : mask{lv} E.toEnv.cd < {P['full']})")
body = body.replace(f"  have hmk : wshr 240 (wshl 8 (cdword E.toEnv.cd 68)) = mask{lv} E.toEnv.cd := cdword_mask2 _ _\n",
 f"""  have hmk : wshr {P['sh']} (wshl 8 (cdword E.toEnv.cd 68)) = mask{lv} E.toEnv.cd := mask{lv}_word E.toEnv.cd
""")
body = body.replace("(by rw [hmk]; exact xor_ne _ _ hmask)", "(by rw [hmk]; exact xor_ne _ _ (by omega))")
body = body.replace(f"(show ¬ (0xffff < mask{lv} E.toEnv.cd) by have := mask{lv}_lt E.toEnv.cd; omega)", f"(show ¬ ({P['full']} < mask{lv} E.toEnv.cd) by omega)")
body = body.replace("  have hbit := mask_bit44 E.toEnv.cd\n", f"""  have hbit : (fun g => decide ((wand (wshr g (wshr (wsub 256 (wand {P['n23']} {M8}))
      (wshl 8 (cdword E.toEnv.cd 68)))) 1) ≠ 0)) = mbit (mask{lv} E.toEnv.cd) := by
    rw [show wsub 256 (wand {P['n23']} {M8}) = {P['sh']} by decide +kernel, hmk]
    exact mask_bitG _ (Nat.lt_trans (mask{lv}_lt E.toEnv.cd) (by decide))
""")
hdr = f'''/- SPDX-License-Identifier: MIT
   Generated by tools/l6c_gen_lv.py from L6c/Run44.lean. L6c: expandKey on an ML-DSA-{lv} wire key
   of mode 0 whose mask has a clear bit: the run from pc 0 to RETURN (`run{lv}D`). -/
import L6c.DerS{lv}
import L6c.Run44

set_option autoImplicit false
set_option linter.deprecated false

namespace L6c
open MLDSA MLDSA.KS MLDSA.KS.Wire MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Host

/-- The mask of the ML-DSA-{lv} key at 68 in the calldata: {P['MB']} bytes, big endian. -/
def mask{lv} (cd : Nat → UInt8) : Nat := wordN {P['MB']} (fun x => (cd x).toNat) 69

/-- The template of rho of the key at 68. -/
def T{lv} (cd : Nat → UInt8) : Nat → Nat := tplLanes (Wire.cdBytes cd {P['rho']} 32)

/-- The start of polynomial j of A in the calldata. -/
def P{lv} (cd : Nat → UInt8) (j : Nat) : Nat := ptrAt cd (T{lv} cd) {P['l']} (mbit (mask{lv} cd)) 0 {P['A']} j

theorem mask{lv}_lt (cd : Nat → UInt8) : mask{lv} cd < 256 ^ {P['MB']} := wordN_lt _ _ _ (fun i _ => UInt8.toNat_lt _)

theorem mask{lv}_word (cd : Nat → UInt8) : wshr {P['sh']} (wshl 8 (cdword cd 68)) = mask{lv} cd := by
  obtain ⟨R, hR, h⟩ := cdword_split cd 68 {P['MB']} (by decide)
  have hY := mask{lv}_lt cd
  have hc := (cd 68).toNat_lt
  unfold mask{lv} at hY ⊢
  unfold wshr wshl W
  rw [if_pos (by decide), if_pos (by decide), h]
  simp only [Nat.reducePow, Nat.reduceSub, Nat.reduceAdd] at *
  omega

'''
open(f'L6c/Run{lv}.lean','w').write(hdr + body)
# Expand file
ex = open('L6c/Expand44D.lean').read()
i = ex.index('/-- The polynomials of A of the ML-DSA-44 key')
eb = common(ex[i:])
eb = eb.replace("ML-DSA-44", f"ML-DSA-{lv}")
eb = eb.replace(f"(h0 : (cd 68).toNat = {P['mode']}) (hmask : mask{lv} cd ≠ 0xffff)", f"(h0 : (cd 68).toNat = {P['mode']}) (hmask : mask{lv} cd < {P['full']})")
eb = eb.replace(f"(hmask : mask{lv} E.toEnv.cd ≠ 0xffff)", f"(hmask : mask{lv} E.toEnv.cd < {P['full']})")
eb = eb.replace(f"(Nat.lt_of_lt_of_le (mask{lv}_lt cd) (by decide))", f"(Nat.lt_of_lt_of_le hmask (by decide))")
eb = eb.replace(f"rw [if_neg (show ¬ (mask{lv} cd = 2 ^ (Level.{P['lvl']}.k * Level.{P['lvl']}.l) - 1) by intro h; apply hmask; rw [h]; decide)]",
 f"rw [if_neg (show ¬ (mask{lv} cd = 2 ^ (Level.{P['lvl']}.k * Level.{P['lvl']}.l) - 1) by intro h; rw [h] at hmask; revert hmask; decide)]")
eb = eb.replace("show (n = 3 + ", "show (n = 3 + ")
eb = eb.replace("rw [show n = 3 + (32 + (64 + (736 * 4 +", f"rw [show n = {P['hdr']} + (32 + (64 + (736 * {P['k']} +")
eb = eb.replace("many_poly23 cd 167 4", f"many_poly23 cd {P['t1']} {P['k']}")
eb = eb.replace(f"show Level.{P['lvl']}.k = 4 from rfl", f"show Level.{P['lvl']}.k = {P['k']} from rfl")
eb = eb.replace(f"show Level.{P['lvl']}.k * Level.{P['lvl']}.l = 16 from rfl", f"show Level.{P['lvl']}.k * Level.{P['lvl']}.l = {P['kl']} from rfl")
eb = eb.replace(f"show Level.{P['lvl']}.l = 4 from rfl", f"show Level.{P['lvl']}.l = {P['l']} from rfl")
eb = eb.replace(f"(List.range 4).flatMap fun i => serializePoly", f"(List.range {P['k']}).flatMap fun i => serializePoly")
eb = eb.replace(f"(List.range 4).flatMap fun i => Wire.cdBytes", f"(List.range {P['k']}).flatMap fun i => Wire.cdBytes")
eb = eb.replace("wPolys cd 167 4", f"wPolys cd {P['t1']} {P['k']}")
eb = eb.replace(f"wPolys cd {P['t1']} 4", f"wPolys cd {P['t1']} {P['k']}")
eb = eb.replace("ptrAt_ge cd (T", "ptrAt_ge cd (T").replace(f"4 (mbit (mask{lv} cd)) 16 0", f"{P['l']} (mbit (mask{lv} cd)) {P['kl']} 0")
eb = eb.replace(f"4 (mbit (mask{lv} E.toEnv.cd)) 16 0", f"{P['l']} (mbit (mask{lv} E.toEnv.cd)) {P['kl']} 0")
eb = eb.replace("(polyW cd (T", "(polyW cd (T").replace(f"(T{lv} cd) 4 (mbit", f"(T{lv} cd) {P['l']} (mbit")
eb = eb.replace(f"(T{lv} E.toEnv.cd) 4 (mbit", f"(T{lv} E.toEnv.cd) {P['l']} (mbit")
eb = eb.replace(f"show wadd 64 {P['out']} = 32 + (32 + (1056 * {P['kl']} + {P['rb']}))", f"show wadd 64 {P['out']} = 32 + (32 + (1056 * {P['kl']} + {P['rb']}))")
hdr2 = f'''/- SPDX-License-Identifier: MIT
   Generated by tools/l6c_gen_lv.py from L6c/Expand44D.lean. L6c: **expandKey on ML-DSA-{lv} wire keys
   with derived polynomials of Â** (mode 0, a mask with a clear bit). -/
import L6c.Run{lv}
import L6c.Expand44D

set_option autoImplicit false
set_option linter.deprecated false

namespace L6c
open MLDSA MLDSA.KS MLDSA.KS.Wire MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Host

theorem header{lv} (cd : Nat → UInt8) (h0 : (cd 68).toNat = {P['mode']}) (hm : mask{lv} cd < 256 ^ {P['MB']}) :
    Wire.cdBytes cd 68 {P['hdr']} = Wire.headerBytes .{P['lvl']} false (mask{lv} cd) := by
  have hb : Wire.cdBytes cd 68 {P['hdr']} = [cd 68] ++ Wire.cdBytes cd 69 {P['MB']} := by
    rw [show ({P['hdr']} : Nat) = 1 + {P['MB']} from rfl, cdBytes_add]
    simp [Wire.cdBytes]
  rw [hb]
  unfold Wire.headerBytes
  congr 1
  · have e0 : cd 68 = {P['modeN']} := UInt8.toNat_inj.1 (by rw [h0]; rfl)
    rw [e0]; rfl
  · apply big_inj _ _ (by rw [Wire.emitBE_length, Wire.cdBytes_length]; exact (rfl : {P['MB']} = (Level.{P['lvl']}.k * Level.{P['lvl']}.l + 7) / 8))
    rw [Wire.big_emitBE _ _ (Nat.lt_of_lt_of_le hm (by decide)), big_cdBytes]
    rfl

'''
eb = eb.replace(f"header{lv} cd h0, List.append_nil]", f"header{lv} cd h0 (mask{lv}_lt cd), List.append_nil]")
open(f'L6c/Expand{lv}D.lean','w').write(hdr2 + eb)
