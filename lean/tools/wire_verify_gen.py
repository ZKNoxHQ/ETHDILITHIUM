#!/usr/bin/env python3
# SPDX-License-Identifier: MIT
"""L6b: writes MLDSA/KS/Wire/Verify65.lean and Verify87.lean, the proofs of `verify(bytes,bytes32,bytes)` of the
wire front end for explicit ML-DSA-65 and ML-DSA-87 wire keys, from the proof of Verify44.lean and Front.lean
(ML-DSA-44), with the level constants of Wire/VPaths.lean. Run from the root of the Lake project
(--check: compare instead of writing)."""
import sys
from pathlib import Path

ROOT = Path.cwd()
NEG132 = "0xffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffff7c"
M160 = "0xffffffffffffffffffffffffffffffffffffffff"
NOT7 = "0xfffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffff8"
LV = {"65": dict(L="l65", code=2, k=6, l=5, m=4, mask=0x3fffffff),
      "87": dict(L="l87", code=3, k=8, l=7, m=7, mask=0xffffffffffffff)}


def gen(tag):
    d = LV[tag]
    L, k, l, m, MASK = d["L"], d["k"], d["l"], d["m"], d["mask"]
    nA = k * l
    LEN = 1 + m + 64 + 736 * (k + nA)
    C32 = (LEN + 31) // 32 * 32
    OFFS = 128 + C32
    SL = 4 + OFFS
    SD = SL + 32
    TR = 133 + m
    T1 = TR + 64
    A = T1 + 736 * k
    TB = 0x820 + 1056 * nA
    TE = TB + 1056 * k
    N = 1056 * (nA + k) + 96
    N23 = nA + 7
    SH = 256 - 8 * m
    HB = [64 * d["code"]] + list(MASK.to_bytes(m, "big"))
    HBs = "[" + ", ".join(hex(b) for b in HB) + "]"
    v, h = f"v{tag}", f"h{tag}"
    hm = f"((wand {h} {M160}) % 2^256)"
    return f'''/- SPDX-License-Identifier: MIT
   L6b: `verify(bytes,bytes32,bytes)` of the wire front end on its bytecode, explicit ML-DSA-{tag} wire keys
   (as Verify44.lean and Front.lean for ML-DSA-44). Written by tools/wire_verify_gen.py from those files;
   the level constants are those of Wire/VPaths.lean. -/
import MLDSA.KS.Wire.Front

namespace MLDSA.KS.Wire
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4

/-- The expanded key that `verify` rebuilds from an explicit ML-DSA-{tag} wire key at 132 in its calldata. -/
def vkey{tag} (cd : Nat → UInt8) : Key := key{tag} (shift64 cd)

theorem vser{tag} (cd : Nat → UInt8) :
    (serialize (vkey{tag} cd)).map UInt8.toNat =
      polysBytes cd {A} {nA} ++ (polysBytes cd {T1} {k} ++ (wbytes 64 ++ (List.range 64).map fun i => (cd ({TR} + i)).toNat)) := by
  unfold vkey{tag}
  rw [ser{tag}, polysBytes_shift, polysBytes_shift]
  congr 3

theorem vser{tag}_length (cd : Nat → UInt8) : (serialize (vkey{tag} cd)).length = {hex(N)} := ser{tag}_length _

theorem vblob{tag} (M0 : Nat → Nat) (cd : Nat → UInt8) :
    readMem (polysMem cd (polysMem cd (writeMem (mstore M0 {hex(TE)} 64) {hex(TE + 32)}
      ((List.range 64).map fun i => (cd ({TR} + i)).toNat)) {hex(TB)} {T1} {k}) 0x820 {A} {nA}) 0x820 {hex(N)} =
      (serialize (vkey{tag} cd)).map UInt8.toNat := by
  rw [vser{tag}]
  simp only [mstore_wm, polysMem_eq]
  rw [show ({hex(N)} : Nat) = {1056 * nA} + ({1056 * k} + (32 + 64)) by decide]
  rw [readMem_add, readMem_add, readMem_add]
  simp only [Nat.reduceAdd, Nat.reduceMul]
  simp (disch := simp only [wbytes_length, polysBytes_length, List.length_map, List.length_range,
      Nat.reduceMul, Nat.reduceAdd, Nat.reduceLeDiff, Nat.le_refl, or_true, true_or, Nat.reduceEqDiff])
    only [readMem_exact3, readMem_disj]

theorem vcd{tag} (E : Env3) (wire : Bytes) (digest : Digest) (sig : Bytes) (D : VerifyCall E wire digest sig)
    (hlen : wire.length = {LEN}) (hs : sig.length < 2^32) :
    wshr 224 (cdword E.toEnv.cd 0) = 0x24ad318 ∧ cdword E.toEnv.cd 4 = 96 ∧ cdword E.toEnv.cd 68 = {OFFS} ∧
      cdword E.toEnv.cd 100 = {LEN} ∧ cdword E.toEnv.cd {SL} = sig.length ∧
      E.cdsize = {SD} + ceil32 sig.length := by
  have hc : ceil32 wire.length = {C32} := by rw [hlen]; decide
  refine ⟨cd_sel _ D.sel, cdword_of _ _ _ (by decide) D.off, cdword_of _ _ _ (by decide) (fun i hi => ?_),
    cdword_of _ _ _ (by decide) (fun i hi => ?_), cdword_of _ _ _ (by omega) (fun i hi => ?_), ?_⟩
  · have := D.soff i hi; rw [hc] at this; exact this
  · have := D.len i hi; rw [hlen] at this; exact this
  · have := D.slen i hi; rw [hc] at this; rw [show {SL} + i = 132 + {C32} + i by omega]; exact this
  · rw [D.size, hc]

theorem vhdr{tag} (E : Env3) (wire : Bytes) (digest : Digest) (sig : Bytes) (D : VerifyCall E wire digest sig)
    (hhead : wire.take {1 + m} = Wire.headerBytes .{L} false {hex(MASK)}) :
    ∀ i, i < {1 + m} → (E.toEnv.cd (132 + i)).toNat = ({HBs} : List Nat).getD i 0 := by
  have hbn : ∀ i, i < {1 + m} → ((Wire.headerBytes .{L} false {hex(MASK)}).getD i 0).toNat = ({HBs} : List Nat).getD i 0 := by
    decide
  intro i hi
  have hl : i < wire.length := by
    have := congrArg List.length hhead
    simp only [List.length_take] at this
    have h2 : (Wire.headerBytes .{L} false {hex(MASK)}).length = {1 + m} := by decide
    omega
  have e : wire.getD i 0 = (wire.take {1 + m}).getD i 0 := by
    simp only [List.getD_eq_getElem?_getD, List.getElem?_take, hi, if_true]
  rw [D.body i hl, e, hhead, hbn i hi]

/-- **verify, explicit ML-DSA-{tag} keys, from pc 0 to KECCAK256** (as `vrun44`). -/
theorem vrun{tag} (E : Env3) (v44 v65 v87 h44 h65 h87 : Nat) (C : WireCode E v44 v65 v87 h44 h65 h87)
    (S : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat) (wire : Bytes) (digest : Digest) (sig : Bytes)
    (D : VerifyCall E wire digest sig) (hlen : wire.length = {LEN})
    (hhead : wire.take {1 + m} = Wire.headerBytes .{L} false {hex(MASK)})
    (hs : sig.length < 2^32) (hv : {v} ≠ 0) :
    ∃ M, readMem M 0x820 {hex(N)} = (serialize (vkey{tag} E.toEnv.cd)).map UInt8.toNat ∧
      Run E ⟨0, S, mem, rds⟩ buf ⟨1340, 0x820 :: {hex(N)} :: ceil32 sig.length :: 164 ::
        {NEG132} :: {v} :: 0x820 :: 0 :: 32 :: {hex(N)} ::
        0x24ad318 :: S, frameMem M 0x820 {hex(N)} sig.length (cdword E.toEnv.cd 36)
        ((List.range sig.length).map fun i => (E.toEnv.cd ({SD} + i)).toNat), rds⟩ buf := by
  obtain ⟨c0, c4, c68, c100, cSL, csz⟩ := vcd{tag} E wire digest sig D hlen hs
  have hcs := ceil32_le sig.length
  have hb := vhdr{tag} E wire digest sig D hhead
  have b0 : (E.toEnv.cd 132).toNat = {HB[0]} := hb 0 (by decide)
  have hmk : wordN {m} (fun x => (E.toEnv.cd x).toNat) 133 = {hex(MASK)} := by
    rw [wordN_congr {m} _ (fun x => ({HBs} : List Nat).getD (x - 132) 0) 133 (fun i hi => by
      show (E.toEnv.cd (133 + i)).toNat = _
      rw [show 133 + i = 132 + (1 + i) by omega, hb (1 + i) (by omega)]
      congr 1; omega)]
    decide +kernel
  have w100 : wadd 4 96 = 100 := by decide +kernel
  have wSL : wadd 4 {OFFS} = {SL} := by decide +kernel
  have hv160 : (wand {v} {M160}) % 2^256 = {v} := by
    rw [wand160 _ C.{v}Lt]; exact Nat.mod_eq_of_lt (by have := C.{v}Lt; omega)
  have s0 := wVer{tag}_0 E v44 v65 v87 h44 h65 h87 C S mem rds buf
    (by rw [csz]; (repeat' split) <;> omega) (by rw [c0]; decide)
    D.value
    (by rw [csz, wadd_neg ({SD} + ceil32 sig.length) 4 _ (by decide) (by omega) (by omega),
      wslt_small' ({SD} + ceil32 sig.length - 4) 96 (by omega) (by decide)]; (repeat' split) <;> omega)
    (by rw [c4]; decide)
    (by rw [c4, w100, show wadd 100 31 = 131 by decide +kernel, csz,
      wslt_small' 131 ({SD} + ceil32 sig.length) (by decide) (by omega)]; (repeat' split) <;> omega)
    (by rw [c4, w100, c100]; decide)
    (by rw [c4, w100, c100, csz, show wadd (wadd 100 {LEN}) 32 = {132 + LEN} by decide +kernel]; (repeat' split) <;> omega)
    (by rw [c68]; decide)
    (by rw [c68, wSL, show wadd {SL} 31 = {SL + 31} by decide +kernel, csz,
      wslt_small' {SL + 31} ({SD} + ceil32 sig.length) (by decide) (by omega)]; (repeat' split) <;> omega)
    (by rw [c68, wSL, cSL]; (repeat' split) <;> omega)
    (by rw [c68, wSL, cSL, csz, wadd_of_lt {SL} sig.length (by omega),
      wadd_of_lt ({SL} + sig.length) 32 (by omega)]; (repeat' split) <;> omega)
  rw [c4, w100, c100, c68, wSL, cSL, c0, show wadd 100 32 = 132 by decide +kernel,
    show wadd {SL} 32 = {SD} by decide +kernel] at s0
  have s1 := wVer{tag}_1 E v44 v65 v87 h44 h65 h87 C 132 sig.length {SD} sig.length 0x24ad318 S (mstore mem 64 128) rds buf
    (by rw [rd_same]) (by rw [if_pos (by decide), cdword_byte0, b0]; decide +kernel)
    (by rw [if_pos (by decide), cdword_byte0, b0]; decide +kernel)
    (by rw [cdword_mask{m}_{tag}, hmk])
    (by rw [hv160, if_neg hv]; decide +kernel)
    (by decide +kernel)
  rw [show wadd (wadd 1 (wadd 132 {m})) 64 = {T1} by decide +kernel, show wadd 1 (wadd 132 {m}) = {TR} by decide +kernel,
    hv160] at s1
  have r := run_trans s0 (run_trans s1 (run_trans (t1_loop E v44 v65 v87 h44 h65 h87 C {hex(TE)} {l} 320 {k} _ 132 {hex(LEN)} {N23} 0x43c {v} {hex(N)} 0x820
    {NEG132} (164 :: {SD} :: 0 :: 32 :: sig.length :: 0x24ad318 :: S)
    rds buf (by decide) {k} {hex(TB)} {T1} _ (by decide) (by decide))
    (run_trans (wT1Exit E v44 v65 v87 h44 h65 h87 C {hex(TE)} {hex(TE)} {l} ({T1} + 736 * {k}) 320 {k}
    {hm} 132 {hex(LEN)} {N23} 0x43c {v} {hex(N)} 0x820
    {NEG132} (164 :: {SD} :: 0 :: 32 :: sig.length :: 0x24ad318 :: S)
    _ rds buf (by decide))
    (run_trans (a_loop E v44 v65 v87 h44 h65 h87 C {N23} {l} 320 {k} {hm}
    132 {hex(LEN)} 0x43c {v} {hex(N)} 0x820 {NEG132} {nA}
    (164 :: {SD} :: 0 :: 32 :: sig.length :: 0x24ad318 :: S) rds buf (by decide +kernel)
    (by
      intro f hf
      rw [show wsub 256 (wand {N23} {NOT7}) = {SH} by
        decide +kernel, cdword_mask{m}_{tag}, hmk]
      revert f; decide)
    {nA} 0 0x820 ({T1} + 736 * {k}) _ (by decide) (by decide) (by decide) (by decide))
    (wVExit E v44 v65 v87 h44 h65 h87 C {N23} {l} (0x820 + 1056 * {nA}) 320 {k}
    {hm} (0 + {nA}) 132 {hex(LEN)} ({T1} + 736 * {k} + 736 * {nA})
    {v} {hex(N)} 0x820 {NEG132} 164 {SD} 0 32 sig.length 0x24ad318 S _
    rds buf (by decide +kernel) (by decide +kernel))))))
  have hframe : ∀ M, wVExit_mem E M {hex(N)} 0x820 {SD} 0 32 sig.length = frameMem M 0x820 {hex(N)} sig.length (cdword E.toEnv.cd 36)
      ((List.range sig.length).map fun i => (E.toEnv.cd ({SD} + i)).toNat) := by
    intro M
    unfold wVExit_mem frameMem
    rw [wadd_neg 0x820 160 _ (by decide) (by decide) (by decide), wadd_neg 0x820 128 _ (by decide) (by decide) (by decide),
      wadd_neg 0x820 96 _ (by decide) (by decide) (by decide), wadd_neg 0x820 64 _ (by decide) (by decide) (by decide),
      wadd_neg 0x820 32 _ (by decide) (by decide) (by decide), show wadd 128 {hex(N)} = 128 + {hex(N)} by decide +kernel,
      show wadd 0x820 {hex(N)} = 0x820 + {hex(N)} by decide +kernel, pad_eq sig.length (by omega),
      wadd_of_lt (0x820 + {hex(N)}) (ceil32 sig.length) (by have := ceil32_le sig.length; omega),
      wadd_of_lt (0x820 + {hex(N)}) 32 (by decide)]
  rw [hframe, pad_eq sig.length (by omega)] at r
  exact ⟨_, vblob{tag} _ _, r⟩

/-- **verify on the bytecode, explicit ML-DSA-{tag} wire keys** (as `verify44_run`). -/
theorem verify{tag}_run (X : Env5) (v44 v65 v87 h44 h65 h87 : Nat) (C : WireCode X.E v44 v65 v87 h44 h65 h87)
    (S : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat) (wire : Bytes) (digest : Digest) (sig : Bytes)
    (D : VerifyCall X.E wire digest sig) (hlen : wire.length = {LEN})
    (hhead : wire.take {1 + m} = Wire.headerBytes .{L} false {hex(MASK)})
    (hs : sig.length < 2^32) (hv : {v} ≠ 0) :
    RunEnd5 X ⟨0, S, mem, rds⟩ buf
      (frontOut (X.E.toEnv.call {v} (verifyInput ((serialize (vkey{tag} X.E.toEnv.cd)).map UInt8.toNat)
          (digest.val.map UInt8.toNat) (sig.map UInt8.toNat)))
        (X.keccak ((serialize (vkey{tag} X.E.toEnv.cd)).map UInt8.toNat))) := by
  obtain ⟨M, hM, r⟩ := vrun{tag} X.E v44 v65 v87 h44 h65 h87 C S mem rds buf wire digest sig D hlen hhead hs hv
  have f := vend X v44 v65 v87 h44 h65 h87 C S (frameMem M 0x820 {hex(N)} sig.length (cdword X.E.toEnv.cd 36)
    ((List.range sig.length).map fun i => (X.E.toEnv.cd ({SD} + i)).toNat)) rds buf {v} 0x820 {hex(N)} sig.length (by decide) (by decide)
    (by decide) (by omega)
  have hBl : ((serialize (vkey{tag} X.E.toEnv.cd)).map UInt8.toNat).length = {hex(N)} := by
    rw [List.length_map, vser{tag}_length]
  have hin : readMem (frameMem M 0x820 {hex(N)} sig.length (cdword X.E.toEnv.cd 36)
      ((List.range sig.length).map fun i => (X.E.toEnv.cd ({SD} + i)).toNat)) (0x820 - 132)
      ({hex(N)} + ceil32 sig.length + 164) =
      verifyInput ((serialize (vkey{tag} X.E.toEnv.cd)).map UInt8.toNat) (digest.val.map UInt8.toNat)
        (sig.map UInt8.toNat) := by
    rw [frame_input _ _ _ _ _ _ (by decide) (by simp), hM, digest_bytes _ digest D.dig,
      cdBytes_sig _ {SD} sig (fun i hi => by have := D.sbody i hi; rw [hlen] at this; exact this),
      verifyInput, hBl, List.length_map]
  rw [frame_key _ _ _ _ _ _ (by decide), hM, hin] at f
  exact run5_end (run5_of_run r) f

theorem vdecode{tag} (H : Xof) (E : Env3) (wire : Bytes) (digest : Digest) (sig : Bytes)
    (D : VerifyCall E wire digest sig) (hlen : wire.length = {LEN})
    (hhead : wire.take {1 + m} = Wire.headerBytes .{L} false {hex(MASK)}) :
    Wire.decode H wire = .ok (.{L}, vkey{tag} E.toEnv.cd) := by
  have hw := cdBytes_wire132 E.toEnv.cd wire D.body
  rw [hlen] at hw
  have hh : cdBytes (shift64 E.toEnv.cd) 68 {1 + m} = Wire.headerBytes .{L} false {hex(MASK)} := by
    rw [← hhead, ← hw, show ({LEN} : Nat) = {1 + m} + {LEN - 1 - m} from rfl, cdBytes_add,
      List.take_left' (cdBytes_length _ _ _)]
  rw [← hw]
  exact decode{tag} H (shift64 E.toEnv.cd) hh

@[deprecated "vacuous: see L10 REPORT (VACUOUS.md)" (since := "2026-12-25")]
theorem verify{tag}_model (X : Env5) (v44 v65 v87 h44 h65 h87 : Nat) (C : WireCode X.E v44 v65 v87 h44 h65 h87)
    (S : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat) (x y : Nat) (err : PhaseError) (a b : Nat)
    (V : VerifierCall X.E {v} .{L} x y err a b) (wire : Bytes) (digest : Digest) (sig : Bytes)
    (D : VerifyCall X.E wire digest sig) (hlen : wire.length = {LEN})
    (hhead : wire.take {1 + m} = Wire.headerBytes .{L} false {hex(MASK)})
    (hs : sig.length < 2^32) (hv : {v} ≠ 0) :
    FrontRealizes X ⟨0, S, mem, rds⟩ buf x y err a b wire digest sig := by
  have r := verify{tag}_run X v44 v65 v87 h44 h65 h87 C S mem rds buf wire digest sig D hlen hhead hs hv
  rw [V.spec] at r
  refine ⟨_, _, ?_, r⟩
  unfold Wire.verify
  rw [vdecode{tag} (fips x y) X.E wire digest sig D hlen hhead]

theorem encode{tag}_shape (H : Xof) (pk : Bytes) (key : Key) (hk : expandFront .{L} H pk = some key)
    (hh : (H.hash pk 64).length = 64) :
    (Wire.encode .{L} H pk key explicitPlan).length = {LEN} ∧
      (Wire.encode .{L} H pk key explicitPlan).take {1 + m} = Wire.headerBytes .{L} false {hex(MASK)} := by
  have htr := (expanded_layout .{L} H pk key hh hk).digest
  have he := encode_explicit .{L} H pk key (by decide)
  constructor
  · rw [he, List.length_append, encode_rest_length _ _ _ _ htr]
    rfl
  · rw [he, List.take_left' (by rfl)]
    rfl

/-- **wire_frontend_nist, ML-DSA-{tag}** (as `wire_frontend44_nist`). -/
@[deprecated "vacuous: see L10 REPORT (VACUOUS.md)" (since := "2026-12-25")]
theorem wire_frontend{tag}_nist (X : Env5) (v44 v65 v87 h44 h65 h87 : Nat) (C : WireCode X.E v44 v65 v87 h44 h65 h87)
    (S : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat) (x y : Nat) (err : PhaseError) (a b : Nat)
    (V : VerifierCall X.E {v} .{L} x y err a b) (hk256 : ∀ l, X.keccak l < 2^256)
    (pk : Bytes) (key : Key) (hpk : pk.length = Level.{L}.pkBytes) (hk : expandFront .{L} (fips x y) pk = some key)
    (digest : Digest) (sig : Bytes) (D : VerifyCall X.E (Wire.encode .{L} (fips x y) pk key explicitPlan) digest sig)
    (hs : sig.length < 2^32) (hv : {v} ≠ 0) :
    RunEnd5 X ⟨0, S, mem, rds⟩ buf (.ret (acceptOut (X.keccak ((serialize key).map UInt8.toNat)))) ↔
      FIPS204.Verify .{L} (FIPS204.shake x y) pk digest.val sig [] = some true := by
  obtain ⟨hlen, hhead⟩ := encode{tag}_shape (fips x y) pk key hk (fips_length x y 64 pk)
  exact front_nist X _ buf .{L} x y pk key explicitPlan digest sig err a b hpk hk (explicitPlan_valid _ _ _) hk256
    (verify{tag}_model X v44 v65 v87 h44 h65 h87 C S mem rds buf x y err a b V _ digest sig D hlen hhead hs hv)

/-- **wire_frontend_sound, explicit ML-DSA-{tag} wire keys** (as `wire_frontend44_sound`). -/
@[deprecated "vacuous: see L10 REPORT (VACUOUS.md)" (since := "2026-12-25")]
theorem wire_frontend{tag}_sound (X : Env5) (v44 v65 v87 h44 h65 h87 : Nat) (C : WireCode X.E v44 v65 v87 h44 h65 h87)
    (S : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat) (x y : Nat) (err : PhaseError) (a b : Nat)
    (V : VerifierCall X.E {v} .{L} x y err a b) (hk256 : ∀ l, X.keccak l < 2^256)
    (wire : Bytes) (digest : Digest) (sig : Bytes)
    (D : VerifyCall X.E wire digest sig) (hlen : wire.length = {LEN})
    (hhead : wire.take {1 + m} = Wire.headerBytes .{L} false {hex(MASK)})
    (hs : sig.length < 2^32) (hv : {v} ≠ 0)
    (p : Level) (pk : Bytes) (key : Key) (hpk : pk.length = p.pkBytes) (hk : expandFront p (fips x y) pk = some key)
    (hacc : RunEnd5 X ⟨0, S, mem, rds⟩ buf (.ret (acceptOut (X.keccak ((serialize key).map UInt8.toNat))))) :
    FIPS204.Verify p (FIPS204.shake x y) pk digest.val sig [] = some true ∨
      ∃ B : List Nat, B ≠ (serialize key).map UInt8.toNat ∧ X.keccak B = X.keccak ((serialize key).map UInt8.toNat) :=
  front_sound X _ buf p x y pk key wire digest sig err a b hpk hk hk256
    (verify{tag}_model X v44 v65 v87 h44 h65 h87 C S mem rds buf x y err a b V wire digest sig D hlen hhead hs hv) hacc

end MLDSA.KS.Wire
'''


bad = 0
for tag in ("65", "87"):
    dst = ROOT / f"MLDSA/KS/Wire/Verify{tag}.lean"
    text = gen(tag)
    if "--check" in sys.argv:
        if not dst.exists() or dst.read_text() != text:
            print(f"{dst.relative_to(ROOT)}: differs")
            bad = 1
    else:
        dst.write_text(text)
if "--check" in sys.argv:
    print("wire_verify_gen: " + ("DIFFERENT" if bad else "all files match"))
    sys.exit(bad)
print("wrote Verify65.lean, Verify87.lean")
