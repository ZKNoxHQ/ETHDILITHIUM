# Generate the ML-DSA-65/87 mode-1 files of L6f (Run, RunF, Expand, ExpandF, Fips) from the ML-DSA-44 ones.
# Usage: python3 tools/l6f_gen_lv.py 65|87 [--check]
import sys, re
lv = sys.argv[1]
check = '--check' in sys.argv
P = {
 '65': dict(n23='37', l='5', k='6', kl='30', MB='4', hdr='5', sh='224', mode='0x81', modeN='129', rho='73', tr='105',
            t1='169', A='2089', nmin='2021', b='0x780', out='0x94e0', t1d='0x8e00', trw='0xa6c0', tra='0xa6e0',
            t1b='6336', Ab='31680', full='0x3fffffff', lvl='l65',
            t1F='137', AF='2057', nF='24069', endF='24137', fp='0xa720',
            R64='137', TR64='169', T164='233', T1F64='201', A64='2153', AF64='2121', ENDF64='24201'),
 '87': dict(n23='63', l='7', k='8', kl='56', MB='7', hdr='8', sh='200', mode='0xc1', modeN='193', rho='76', tr='108',
            t1='172', A='2732', nmin='2664', b='0xa00', out='0x10860', t1d='0xf940', trw='0x11a40', tra='0x11a60',
            t1b='8448', Ab='59136', full='0xffffffffffffff', lvl='l87',
            t1F='140', AF='2700', nF='43848', endF='43916', fp='0x11aa0',
            R64='140', TR64='172', T164='236', T1F64='204', A64='2796', AF64='2764', ENDF64='43980'),
}[lv]
M8 = '0xfffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffff8'
p = P
HBIT = f"""  have hbit : (fun g => decide ((wand (wshr g (wshr (wsub 256 (wand {p['n23']} {M8}))
      (wshl 8 (cdword E.toEnv.cd 68)))) 1) ≠ 0)) = mbit (mask{lv} E.toEnv.cd) := by
    rw [show wsub 256 (wand {p['n23']} {M8}) = {p['sh']} by decide +kernel, hmk]
    exact mask_bitG _ (Nat.lt_trans (mask{lv}_lt E.toEnv.cd) (by decide))
"""
def num(s, a, b):
    return re.sub(r'(?<![0-9a-fA-Fx_])' + re.escape(a) + r'(?![0-9a-fA-F])', b, s)

def ctx(s):
    R = [
     # hypotheses on the mask
     ("(hmask : mask44 E.toEnv.cd ≠ 0xffff)", f"(hmask : mask{lv} E.toEnv.cd < {p['full']})"),
     ("(hmask : mask44 cd ≠ 0xffff)", f"(hmask : mask{lv} cd < {p['full']})"),
     ("(hmask : mask44 E.toEnv.cd = 0xffff)", f"(hmask : mask{lv} E.toEnv.cd = {p['full']})"),
     ("(hmask : mask44 cd = 0xffff)", f"(hmask : mask{lv} cd = {p['full']})"),
     ("cdword_mask2 _ _", f"mask{lv}_word E.toEnv.cd"), ("wshr 240 (wshl 8", f"wshr {p['sh']} (wshl 8"),
     ("320·4", f"320·{p['k']}"),
     ("(by rw [hmk]; exact xor_ne _ _ hmask)", "(by rw [hmk]; exact xor_ne _ _ (by omega))"),
     ("(show ¬ (0xffff < mask44 E.toEnv.cd) by have := mask44_lt E.toEnv.cd; omega)", f"(show ¬ ({p['full']} < mask{lv} E.toEnv.cd) by omega)"),
     ("  have hbit := mask_bit44 E.toEnv.cd\n", HBIT),
     ("""      have hb : mbit 0xffff f = true := by revert f hf; decide
      have := congrFun (mask_bit44 E.toEnv.cd) f
      rw [hmask] at this
      rw [hb] at this
      exact of_decide_eq_true this)""",
      f"""      rw [show wsub 256 (wand {p['n23']} {M8}) = {p['sh']} by decide +kernel, hmk, hmask]
      revert f hf; decide)"""),
     ("(Nat.lt_of_lt_of_le (mask44_lt cd) (by decide))", "(Nat.lt_of_lt_of_le hmask (by decide))"),
     ("by intro h; apply hmask; rw [h]; decide)", "by intro h; rw [h] at hmask; revert hmask; decide)"),
     ("by intro h'; apply hmask; rw [h']; decide)", "by intro h'; rw [h'] at hmask; revert hmask; decide)"),
     # loops
     ("nttLoopB C 1 4 4 [hm, 68, n, 23,", f"nttLoopB C 1 {p['l']} {p['k']} [hm, 68, n, {p['n23']},"),
     ("nttLoopB C 1 4 4 [hm, 68, 13123, 23,", f"nttLoopB C 1 {p['l']} {p['k']} [hm, 68, 13123, {p['n23']},"),
     ("    4 0 0x5440 ", f"    {p['k']} 0 0x5440 "),
     ("C 0x140 (0x5440 + 1056 * 4) 4 1 4 (167 + 320 * 4) 0xb60 4 hm 68 n 23 300",
      f"C 0x140 (0x5440 + 1056 * {p['k']}) {p['k']} 1 {p['l']} (167 + 320 * {p['k']}) 0xb60 {p['k']} hm 68 n {p['n23']} 300"),
     ("C 0x140 (0x5440 + 1056 * 4) 4 1 4 (135 + 320 * 4) 0xb60 4 hm 68 13123 23",
      f"C 0x140 (0x5440 + 1056 * {p['k']}) {p['k']} 1 {p['l']} (135 + 320 * {p['k']}) 0xb60 {p['k']} hm 68 13123 {p['n23']}"),
     ("C 23 4 0xb60 4 hm 68 n 300 vm 0x52e0 0x1240 0xf7c01dce 16 S",
      f"C {p['n23']} {p['l']} 0xb60 {p['k']} hm 68 n 300 vm 0x52e0 0x1240 0xf7c01dce {p['kl']} S"),
     ("C 23 4 0xb60 4 hm 68 13123 300 vm 0x52e0 0x1240 0xf7c01dce 16 S",
      f"C {p['n23']} {p['l']} 0xb60 {p['k']} hm 68 13123 300 vm 0x52e0 0x1240 0xf7c01dce {p['kl']} S"),
     ("⟨by omega, by omega⟩) 16 0 0x1240", f"⟨by omega, by omega⟩) {p['kl']} 0 0x1240"),
     ("    16 0 0x1240 1415 M1", f"    {p['kl']} 0 0x1240 1415 M1"),
     ("C 23 4 (0x1240 + 1056 * 16) 0xb60 4 hm (0 + 16)", f"C {p['n23']} {p['l']} (0x1240 + 1056 * {p['kl']}) 0xb60 {p['k']} hm (0 + {p['kl']})"),
     ("polysMem_props E.toEnv.cd 16 ", f"polysMem_props E.toEnv.cd {p['kl']} "),
     ("0x1240 1415 16", f"0x1240 1415 {p['kl']}"),
     # setKey
     ("nttLoopB C 1 4 4 [hm, 68, n, 23, 699,", f"nttLoopB C 1 {p['l']} {p['k']} [hm, 68, n, {p['n23']}, 699,"),
     ("C 0x140 (0x5440 + 1056 * 4) 4 1 4 (167 + 320 * 4) 0xb60 4 hm 68 n 23 699",
      f"C 0x140 (0x5440 + 1056 * {p['k']}) {p['k']} 1 {p['l']} (167 + 320 * {p['k']}) 0xb60 {p['k']} hm 68 n {p['n23']} 699"),
     ("C 0x140 (0x5440 + 1056 * 4) 4 1 4 (135 + 320 * 4) 0xb60 4 hm 68 n 23 699",
      f"C 0x140 (0x5440 + 1056 * {p['k']}) {p['k']} 1 {p['l']} (135 + 320 * {p['k']}) 0xb60 {p['k']} hm 68 n {p['n23']} 699"),
     ("C 23 4 0xb60 4 hm 68 n 699 vm 0x52e0 0x1240 68 16", f"C {p['n23']} {p['l']} 0xb60 {p['k']} hm 68 n 699 vm 0x52e0 0x1240 68 {p['kl']}"),
     ("C 23 4 (0x1240 + 1056 * 16) 0xb60 4 hm\n", f"C {p['n23']} {p['l']} (0x1240 + 1056 * {p['kl']}) 0xb60 {p['k']} hm\n"),
     ("(0 + 16)", f"(0 + {p['kl']})"),
     ("(wand 23 0xfffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffff8) = 240", f"(wand {p['n23']} {M8}) = {p['sh']}"),
     ("D 3 hn", f"D {p['hdr']} hn"), ("0x6520", p['fp']), ("setRun44M1", f"setRun{lv}M1"), ("setKey44", f"setKey{lv}"),
     ("sm1D44", f"sm1D{lv}"), ("sm1F44", f"sm1F{lv}"),
     # header and split
     ("rw [show n = 3 + (32 + (64 + (320 * 4 +", f"rw [show n = {p['hdr']} + (32 + (64 + (320 * {p['k']} +"),
     ("show 68 + (3 + (32 + (64 + (320 * 4 +", f"show 68 + ({p['hdr']} + (32 + (64 + (320 * {p['k']} +"),
     ("(13123 : Nat) = 3 + (64 + (320 * 4 + 736 * 16))", f"(13123 : Nat) = {p['hdr']} + (64 + (320 * {p['k']} + 736 * {p['kl']}))"),
     ("headerBytes .l44 true 0xffff", f"headerBytes .l44 true {p['full']}"),
     ("Wire.full_bit 16 f hf", f"Wire.full_bit {p['kl']} f hf"),
     ("show 2 = (Level.l44.k", f"show {p['MB']} = (Level.l44.k"),
     # widths
     ("Level.l44.k * Level.l44.l = 16", f"Level.l44.k * Level.l44.l = {p['kl']}"),
     ("Level.l44.k = 4", f"Level.l44.k = {p['k']}"), ("Level.l44.l = 4", f"Level.l44.l = {p['l']}"),
     ("(List.range 4)", f"(List.range {p['k']})"), ("(List.range 16)", f"(List.range {p['kl']})"),
     (" 4 (mbit (mask44", f" {p['l']} (mbit (mask44"), ("4\n        (mbit (mask44", f"{p['l']}\n        (mbit (mask44"),
     ("(mbit (mask44 cd)) 16 0", f"(mbit (mask44 cd)) {p['kl']} 0"), ("(mbit (mask44 E.toEnv.cd)) 16 0", f"(mbit (mask44 E.toEnv.cd)) {p['kl']} 0"),
     (" 4 (mask44 cd)", f" {p['l']} (mask44 cd)"), ("(mask44 cd) 1447 16", f"(mask44 cd) 1447 {p['kl']}"),
     ("(mask44 cd) 16 0 1447", f"(mask44 cd) {p['kl']} 0 1447"), ("(mask44 cd)) 0 16", f"(mask44 cd)) 0 {p['kl']}"),
     ("E.toEnv.cd 16)", f"E.toEnv.cd {p['kl']})"), ("E.toEnv.cd 16 ", f"E.toEnv.cd {p['kl']} "),
     ("cd 16 =", f"cd {p['kl']} ="), ("P44M1 cd 16)", f"P44M1 cd {p['kl']})"),
     ("0 1447 16 -", f"0 1447 {p['kl']} -"),      ("j < 16", f"j < {p['kl']}"), ("t < 4", f"t < {p['k']}"),
     ("cd 167 4", f"cd 167 {p['k']}"), ("cd 135 4", f"cd 135 {p['k']}"), ("cd 1415 16", f"cd 1415 {p['kl']}"),
     ("1056 * 16", f"1056 * {p['kl']}"), ("1056 * 4", f"1056 * {p['k']}"), ("320 * 4", f"320 * {p['k']}"),
     ("1056\n    (fun j => by rw [L6c.flatMap_wbytes_length, polyW_length]) 16", f"1056\n    (fun j => by rw [L6c.flatMap_wbytes_length, polyW_length]) {p['kl']}"),
     ("polyWords_length]) 16", f"polyWords_length]) {p['kl']}"),
     ("t1Words_length]) 4]", f"t1Words_length]) {p['k']}]"),
     ("(fun j => polyW_length _ _ _ _ _ _) 16 0x1240", f"(fun j => polyW_length _ _ _ _ _ _) {p['kl']} 0x1240"),
     ("(fun j => polyWords_length _ _) 16 0x1240", f"(fun j => polyWords_length _ _) {p['kl']} 0x1240"),
     ("(fun t => t1Words_length _ _) 4 0x5440", f"(fun t => t1Words_length _ _) {p['k']} 0x5440"),
     ("wadd 68 2", f"wadd 68 {p['MB']}"), ("0x500", p['b']),
     # fips
     ("encode_take .l44 (fips x y) pk key plan 3 rfl", f"encode_take .l44 (fips x y) pk key plan {p['hdr']} rfl"),
     ("take 3", f"take {p['hdr']}"), ("(3 : Nat)", f"({p['hdr']} : Nat)"), ("3 ≤ wire.length", f"{p['hdr']} ≤ wire.length"),
     ("3 ≤ (Wire.encode", f"{p['hdr']} ≤ (Wire.encode"), (".length = 3 by", f".length = {p['hdr']} by"),
     ("Wire.cdBytes E.toEnv.cd 68 3", f"Wire.cdBytes E.toEnv.cd 68 {p['hdr']}"),
     ("wire.length = 3 + (wire.length - 3)", f"wire.length = {p['hdr']} + (wire.length - {p['hdr']})"),
     ("maskOf 16", f"maskOf {p['kl']}"), ("2^16", f"2^{p['kl']}"),
     ("hmask : mask44 E.toEnv.cd ≠ 0xffff := by rw [hmk]; exact hfull", f"hmask : mask{lv} E.toEnv.cd < {p['full']} := by\n      rw [hmk]; exact (Nat.lt_of_le_of_ne (Nat.le_sub_one_of_lt hm) hfull : _)"),
    ]
    s = s.replace("take 32", "@@T32@@")
    for a, b in R:
        s = s.replace(a, b)
    s = s.replace("@@T32@@", "take 32")
    for a, b in [("0x5440", p['t1d']), ("0x64c0", p['trw']), ("0x64e0", p['tra']), ("0x52e0", p['out']),
                 ("16896", p['Ab']), ("4224", p['t1b']), ("1447", p['A']), ("1379", p['nmin']),
                 ("13123", p['nF']), ("13191", p['endF']), ("1415", p['AF']), ("135", p['t1F']),
                 ("167", p['t1']), ("103", p['tr']), ("71", p['rho']), ("0x41", p['mode'])]:
        s = num(s, a, b)
    for a, b in [("mask44", f"mask{lv}"), ("T44", f"T{lv}"), ("44M1", f"{lv}M1"), ("M1D44", f"M1D{lv}"),
                 ("M1F44", f"M1F{lv}"), ("m1D44", f"m1D{lv}"), ("m1F44", f"m1F{lv}"), ("wand h44 ", f"wand h{lv} "),
                 ("wand v44 ", f"wand v{lv} "), ("ML-DSA-44", f"ML-DSA-{lv}"), ("Level.l44", f"Level.{p['lvl']}"),
                 (".l44", f".{p['lvl']}"), ("run44M1", f"run{lv}M1"), ("expandKey44", f"expandKey{lv}"),
                 ("level 44", f"level {lv}"), ("Run44", f"Run{lv}"), ("Expand44", f"Expand{lv}"),
                 ("polysA44", f"polysA{lv}"), ("shape44", f"shape{lv}"), ("Fips44", f"Fips{lv}")]:
        s = s.replace(a, b)
    return s

HEADER = f'''theorem header{lv}M1 (cd : Nat → UInt8) (h0 : (cd 68).toNat = {p['mode']}) :
    Wire.cdBytes cd 68 {p['hdr']} = Wire.headerBytes .{p['lvl']} true (mask{lv} cd) := by
  have hb : Wire.cdBytes cd 68 {p['hdr']} = [cd 68] ++ Wire.cdBytes cd 69 {p['MB']} := by
    rw [show ({p['hdr']} : Nat) = 1 + {p['MB']} from rfl, cdBytes_add]
    simp [Wire.cdBytes]
  rw [hb]
  unfold Wire.headerBytes
  congr 1
  · have e0 : cd 68 = {p['modeN']} := UInt8.toNat_inj.1 (by rw [h0]; rfl)
    rw [e0]; rfl
  · apply L6c.big_inj _ _ (by rw [Wire.emitBE_length, Wire.cdBytes_length]; exact (rfl : {p['MB']} = (Level.{p['lvl']}.k * Level.{p['lvl']}.l + 7) / 8))
    rw [Wire.big_emitBE _ _ (Nat.lt_of_lt_of_le (mask{lv}_lt cd) (by decide)), big_cdBytes]
    rfl

'''
GEN = f"Generated by tools/l6f_gen_lv.py {lv} from the @@44@@ file of L6f."
out = {}
def sec(s, start, end=None):
    i = s.index(start)
    j = s.index(end) if end else len(s)
    return s[i:j]

src = open('L6f/Run44.lean').read()
hdr = src[:src.index('namespace L6f')]
hdr = hdr.replace("import L6c.Final44", f"import L6c.Final{lv}\nimport L6f.@@R44@@").replace("L6f: expandKey", GEN + "\n   L6f: expandKey")
out[f'L6f/Run{lv}.lean'] = ctx(hdr) + ctx(src[src.index('namespace L6f'):])
src = open('L6f/Run44F.lean').read()
out[f'L6f/Run{lv}F.lean'] = ctx(src.replace("L6f: expandKey", GEN + "\n   L6f: expandKey").replace("import L6f.Run44\n", f"import L6f.Run{lv}\nimport L6f.Run44F\n")).replace(f"import L6f.Run{lv}F", "import L6f.Run44F")
src = open('L6f/Expand44.lean').read()
h0 = src.index('theorem header44M1'); h1 = src.index('/-- The polynomials of A')
body = src[:h0] + HEADER + src[h1:]
body = body.replace("import L6f.Run44", f"import L6f.Run{lv}\nimport L6f.Expand44")
out[f'L6f/Expand{lv}.lean'] = ctx(body.replace("L6f: **expandKey", GEN + "\n   L6f: **expandKey")).replace(f"import L6f.Expand{lv}\n", "import L6f.Expand44\n", 1)
src = open('L6f/Expand44F.lean').read()
body = src.replace("import L6f.Expand44\nimport L6f.Run44F\n", f"import L6f.Expand{lv}\nimport L6f.Run{lv}F\nimport L6f.Expand44F\n")
out[f'L6f/Expand{lv}F.lean'] = ctx(body.replace("L6f: **expandKey", GEN + "\n   L6f: **expandKey")).replace(f"import L6f.Expand{lv}F\n", "import L6f.Expand44F\n")
src = open('L6f/Fips44.lean').read()
a = src.index('theorem headerBytes_injT'); b = src.index('/-- The shape of a mode-1')
body = src[:a] + src[b:]
body = body.replace("import L6f.Expand44F\n", f"import L6f.Expand{lv}F\nimport L6f.Fips44\n").replace("import L6d.VFront44\n", "")
out[f'L6f/Fips{lv}.lean'] = ctx(body.replace("L6f: **expandKey", GEN + "\n   L6f: **expandKey")).replace(f"import L6f.Fips{lv}\n", "import L6f.Fips44\n")
src = open('L6f/Set44.lean').read()
body = src.replace("import L6f.Fips44\n", f"import L6f.Fips{lv}\nimport L6f.@@S44@@\n").replace("import L6d.SetRun44\n", "")
out[f'L6f/Set{lv}.lean'] = ctx(body.replace("L6f: `setKey", GEN + "\n   L6f: `setKey"))

# --- verify (VRun, VFront): the constants of the key at 132 (shifted by 64) first go to placeholders.
VPRE = [
 ("E.cdsize 135", "E.cdsize @R64@"), ("(E.toEnv.cd (167 + i))", "(E.toEnv.cd (@TR64@ + i))"),
 ("(E.toEnv.cd (135 + i))", "(E.toEnv.cd (@R64@ + i))"), ("wadd 1 (wadd 132 2) = 135", "wadd 1 (wadd 132 2) = @R64@"),
 ("wadd (wadd 132 2) 33 = 167", "wadd (wadd 132 2) 33 = @TR64@"),
 ("range_shift E.toEnv.cd 103 167 64", "range_shift E.toEnv.cd 103 @TR64@ 64"),
 ("range_shift E.toEnv.cd 71 135 64", "range_shift E.toEnv.cd 71 @R64@ 64"),
 ("show 167 + 320 * t + 64 = 231 + 320 * t", "show 167 + 320 * t + 64 = @T164@ + 320 * t"),
 ("show 135 + 320 * t + 64 = 199 + 320 * t", "show 135 + 320 * t + 64 = @T1F64@ + 320 * t"),
 ("show 1415 + 736 * j + 64 = 1479 + 736 * j", "show 1415 + 736 * j + 64 = @AF64@ + 736 * j"),
 ("231", "@T164@"), ("199", "@T1F64@"), ("1511", "@A64@"), ("1479", "@AF64@"), ("13255", "@ENDF64@"),
 ("v44 v65 v87 h44 h65 h87", "@VH@"),
]
def vctx(s):
    for a, b in VPRE:
        s = num(s, a, b) if a.isdigit() else s.replace(a, b)
    R = [
     ("(hmask : mask44 (shift64 E.toEnv.cd) ≠ 0xffff)", f"(hmask : mask{lv} (shift64 E.toEnv.cd) < {p['full']})"),
     ("(hmask : mask44 (shift64 E.toEnv.cd) = 0xffff)", f"(hmask : mask{lv} (shift64 E.toEnv.cd) = {p['full']})"),
     ("have hmask : mask44 (shift64 X.E.toEnv.cd) ≠ 0xffff := by rw [hmk]; exact hfull",
      f"have hmask : mask{lv} (shift64 X.E.toEnv.cd) < {p['full']} := by\n      rw [hmk]; exact (Nat.lt_of_le_of_ne (Nat.le_sub_one_of_lt hm) hfull : _)"),
     ("have hmask : mask44 (shift64 X.E.toEnv.cd) = 0xffff := by rw [hmk, hfull]",
      f"have hmask : mask{lv} (shift64 X.E.toEnv.cd) = {p['full']} := by rw [hmk, hfull]"),
     ("(show ¬ (0xffff < mask44 (shift64 E.toEnv.cd)) by have := mask44_lt (shift64 E.toEnv.cd); omega)",
      f"(show ¬ ({p['full']} < mask{lv} (shift64 E.toEnv.cd)) by omega)"),
     ("""  have hbit : (fun g => decide ((wand (wshr g (wshr (wsub 256 (wand 23 0xfffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffff8))
      (wshl 8 (cdword E.toEnv.cd 132)))) 1) ≠ 0)) = mbit (mask44 (shift64 E.toEnv.cd)) := mask_bit E.toEnv.cd 132
""", f"""  have hbit : (fun g => decide ((wand (wshr g (wshr (wsub 256 (wand {p['n23']} {M8}))
      (wshl 8 (cdword E.toEnv.cd 132)))) 1) ≠ 0)) = mbit (mask{lv} (shift64 E.toEnv.cd)) := by
    rw [show wsub 256 (wand {p['n23']} {M8}) = {p['sh']} by decide +kernel, hmk]
    exact mask_bitG _ (Nat.lt_trans (mask{lv}_lt _) (by decide))
"""),
     ("nttLoopB C 1 4 4 [hm, 132, n, 23,", f"nttLoopB C 1 {p['l']} {p['k']} [hm, 132, n, {p['n23']},"),
     ("C 0x140 (0x5440 + 1056 * 4) 4 1 4 (@T164@ + 320 * 4) 0xb60 4 hm 132 n 23",
      f"C 0x140 (0x5440 + 1056 * {p['k']}) {p['k']} 1 {p['l']} (@T164@ + 320 * {p['k']}) 0xb60 {p['k']} hm 132 n {p['n23']}"),
     ("C 0x140 (0x5440 + 1056 * 4) 4 1 4 (@T1F64@ + 320 * 4) 0xb60 4 hm 132 n 23",
      f"C 0x140 (0x5440 + 1056 * {p['k']}) {p['k']} 1 {p['l']} (@T1F64@ + 320 * {p['k']}) 0xb60 {p['k']} hm 132 n {p['n23']}"),
     ("C 23 4 0xb60 4 hm 132 n 0x43c", f"C {p['n23']} {p['l']} 0xb60 {p['k']} hm 132 n 0x43c"),
     ("0xffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffff7c 16\n",
      f"0xffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffff7c {p['kl']}\n"),
     ("C 23 4 (0x1240 + 1056 * 16) 0xb60 4 hm (0 + 16) 132 n", f"C {p['n23']} {p['l']} (0x1240 + 1056 * {p['kl']}) 0xb60 {p['k']} hm (0 + {p['kl']}) 132 n"),
     ("    16 0 0x1240 @AF64@ M1", f"    {p['kl']} 0 0x1240 @AF64@ M1"), ("0x1240 @AF64@ 16", f"0x1240 @AF64@ {p['kl']}"),
     ("polysMem_props E.toEnv.cd 16 ", f"polysMem_props E.toEnv.cd {p['kl']} "),
     ("(shift64 E.toEnv.cd)) 4 (mbit", f"(shift64 E.toEnv.cd)) {p['l']} (mbit"), ("(shift64 cd)) 4 (mbit", f"(shift64 cd)) {p['l']} (mbit"),
     ("(shift64 X.E.toEnv.cd)) 4\n", f"(shift64 X.E.toEnv.cd)) {p['l']}\n"),
     (" 16 0 1447", f" {p['kl']} 0 1447"), ("(shift64 E.toEnv.cd) 16", f"(shift64 E.toEnv.cd) {p['kl']}"),
     ("hW 16 0x1240 hA", f"hW {p['kl']} 0x1240 hA"),
     ("wadd 132 2", f"wadd 132 {p['MB']}"), ("C.v44Lt", f"C.v{lv}Lt"), ("vmask44", f"vmask{lv}"), ("T44_shift", f"T{lv}_shift"),
     ("vrun44M1", f"vrun{lv}M1"), ("vm1D44", f"vm1D{lv}"), ("vm1F44", f"vm1F{lv}"), ("vkey44M1", f"vkey{lv}M1"),
     ("vend44M1", f"vend{lv}M1"), ("vshape44M1", f"vshape{lv}M1"), ("verify44_mode1", f"verify{lv}_mode1"),
     ("wire_frontend44", f"wire_frontend{lv}"),
    ]
    for a, b in R:
        s = s.replace(a, b)
    s = s.replace("v44", f"v{lv}").replace("h44", f"h{lv}")
    s = ctx(s)
    for a, b in [("@R64@", p['R64']), ("@TR64@", p['TR64']), ("@T164@", p['T164']), ("@T1F64@", p['T1F64']),
                 ("@A64@", p['A64']), ("@AF64@", p['AF64']), ("@ENDF64@", p['ENDF64']), ("@VH@", "v44 v65 v87 h44 h65 h87")]:
        s = s.replace(a, b)
    return s
src = open('L6f/VRun44.lean').read()
a = src.index('theorem t1v_shift'); b = src.index('/-- The memory at the head of the loop over t1 in `verify`')
body = src[:a] + src[b:]
body = body.replace("import L6f.Set44\nimport L6d.VRun44\n", f"import L6f.Set{lv}\nimport L6f.@@V44@@\nimport L6d.VRun{lv}\n")
out[f'L6f/VRun{lv}.lean'] = vctx(body.replace("L6f: `verify", GEN + "\n   L6f: `verify"))
src = open('L6f/VFront44.lean').read()
body = src.replace("import L6f.VRun44\nimport L6d.VFront44\n", f"import L6f.VRun{lv}\nimport L6f.@@F44@@\nimport L6d.VFront{lv}\n")
out[f'L6f/VFront{lv}.lean'] = vctx(body.replace("L6f: **verify", GEN + "\n   L6f: **verify"))
bad = 0
for f, s in out.items():
    s = s.replace("@@44@@", "ML-DSA-44").replace("@@R44@@", "Run44").replace("@@S44@@", "Set44").replace("@@V44@@", "VRun44").replace("@@F44@@", "VFront44")
    if check:
        if open(f).read() != s:
            print('stale:', f); bad = 1
    else:
        open(f, 'w').write(s)
sys.exit(bad)
