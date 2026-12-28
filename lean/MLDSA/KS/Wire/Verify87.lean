/- SPDX-License-Identifier: MIT
   L6b: `verify(bytes,bytes32,bytes)` of the wire front end on its bytecode, explicit ML-DSA-87 wire keys
   (as Verify44.lean and Front.lean for ML-DSA-44). Written by tools/wire_verify_gen.py from those files;
   the level constants are those of Wire/VPaths.lean. -/
import MLDSA.KS.Wire.Front

namespace MLDSA.KS.Wire
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4

/-- The expanded key that `verify` rebuilds from an explicit ML-DSA-87 wire key at 132 in its calldata. -/
def vkey87 (cd : Nat → UInt8) : Key := key87 (shift64 cd)

theorem vser87 (cd : Nat → UInt8) :
    (serialize (vkey87 cd)).map UInt8.toNat =
      polysBytes cd 6092 56 ++ (polysBytes cd 204 8 ++ (wbytes 64 ++ (List.range 64).map fun i => (cd (140 + i)).toNat)) := by
  unfold vkey87
  rw [ser87, polysBytes_shift, polysBytes_shift]
  congr 3

theorem vser87_length (cd : Nat → UInt8) : (serialize (vkey87 cd)).length = 0x10860 := ser87_length _

theorem vblob87 (M0 : Nat → Nat) (cd : Nat → UInt8) :
    readMem (polysMem cd (polysMem cd (writeMem (mstore M0 0x11020 64) 0x11040
      ((List.range 64).map fun i => (cd (140 + i)).toNat)) 0xef20 204 8) 0x820 6092 56) 0x820 0x10860 =
      (serialize (vkey87 cd)).map UInt8.toNat := by
  rw [vser87]
  simp only [mstore_wm, polysMem_eq]
  rw [show (0x10860 : Nat) = 59136 + (8448 + (32 + 64)) by decide]
  rw [readMem_add, readMem_add, readMem_add]
  simp only [Nat.reduceAdd, Nat.reduceMul]
  simp (disch := simp only [wbytes_length, polysBytes_length, List.length_map, List.length_range,
      Nat.reduceMul, Nat.reduceAdd, Nat.reduceLeDiff, Nat.le_refl, or_true, true_or, Nat.reduceEqDiff])
    only [readMem_exact3, readMem_disj]

theorem vcd87 (E : Env3) (wire : Bytes) (digest : Digest) (sig : Bytes) (D : VerifyCall E wire digest sig)
    (hlen : wire.length = 47176) (hs : sig.length < 2^32) :
    wshr 224 (cdword E.toEnv.cd 0) = 0x24ad318 ∧ cdword E.toEnv.cd 4 = 96 ∧ cdword E.toEnv.cd 68 = 47328 ∧
      cdword E.toEnv.cd 100 = 47176 ∧ cdword E.toEnv.cd 47332 = sig.length ∧
      E.cdsize = 47364 + ceil32 sig.length := by
  have hc : ceil32 wire.length = 47200 := by rw [hlen]; decide
  refine ⟨cd_sel _ D.sel, cdword_of _ _ _ (by decide) D.off, cdword_of _ _ _ (by decide) (fun i hi => ?_),
    cdword_of _ _ _ (by decide) (fun i hi => ?_), cdword_of _ _ _ (by omega) (fun i hi => ?_), ?_⟩
  · have := D.soff i hi; rw [hc] at this; exact this
  · have := D.len i hi; rw [hlen] at this; exact this
  · have := D.slen i hi; rw [hc] at this; rw [show 47332 + i = 132 + 47200 + i by omega]; exact this
  · rw [D.size, hc]

theorem vhdr87 (E : Env3) (wire : Bytes) (digest : Digest) (sig : Bytes) (D : VerifyCall E wire digest sig)
    (hhead : wire.take 8 = Wire.headerBytes .l87 false 0xffffffffffffff) :
    ∀ i, i < 8 → (E.toEnv.cd (132 + i)).toNat = ([0xc0, 0xff, 0xff, 0xff, 0xff, 0xff, 0xff, 0xff] : List Nat).getD i 0 := by
  have hbn : ∀ i, i < 8 → ((Wire.headerBytes .l87 false 0xffffffffffffff).getD i 0).toNat = ([0xc0, 0xff, 0xff, 0xff, 0xff, 0xff, 0xff, 0xff] : List Nat).getD i 0 := by
    decide
  intro i hi
  have hl : i < wire.length := by
    have := congrArg List.length hhead
    simp only [List.length_take] at this
    have h2 : (Wire.headerBytes .l87 false 0xffffffffffffff).length = 8 := by decide
    omega
  have e : wire.getD i 0 = (wire.take 8).getD i 0 := by
    simp only [List.getD_eq_getElem?_getD, List.getElem?_take, hi, if_true]
  rw [D.body i hl, e, hhead, hbn i hi]

/-- **verify, explicit ML-DSA-87 keys, from pc 0 to KECCAK256** (as `vrun44`). -/
theorem vrun87 (E : Env3) (v44 v65 v87 h44 h65 h87 : Nat) (C : WireCode E v44 v65 v87 h44 h65 h87)
    (S : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat) (wire : Bytes) (digest : Digest) (sig : Bytes)
    (D : VerifyCall E wire digest sig) (hlen : wire.length = 47176)
    (hhead : wire.take 8 = Wire.headerBytes .l87 false 0xffffffffffffff)
    (hs : sig.length < 2^32) (hv : v87 ≠ 0) :
    ∃ M, readMem M 0x820 0x10860 = (serialize (vkey87 E.toEnv.cd)).map UInt8.toNat ∧
      Run E ⟨0, S, mem, rds⟩ buf ⟨1340, 0x820 :: 0x10860 :: ceil32 sig.length :: 164 ::
        0xffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffff7c :: v87 :: 0x820 :: 0 :: 32 :: 0x10860 ::
        0x24ad318 :: S, frameMem M 0x820 0x10860 sig.length (cdword E.toEnv.cd 36)
        ((List.range sig.length).map fun i => (E.toEnv.cd (47364 + i)).toNat), rds⟩ buf := by
  obtain ⟨c0, c4, c68, c100, cSL, csz⟩ := vcd87 E wire digest sig D hlen hs
  have hcs := ceil32_le sig.length
  have hb := vhdr87 E wire digest sig D hhead
  have b0 : (E.toEnv.cd 132).toNat = 192 := hb 0 (by decide)
  have hmk : wordN 7 (fun x => (E.toEnv.cd x).toNat) 133 = 0xffffffffffffff := by
    rw [wordN_congr 7 _ (fun x => ([0xc0, 0xff, 0xff, 0xff, 0xff, 0xff, 0xff, 0xff] : List Nat).getD (x - 132) 0) 133 (fun i hi => by
      show (E.toEnv.cd (133 + i)).toNat = _
      rw [show 133 + i = 132 + (1 + i) by omega, hb (1 + i) (by omega)]
      congr 1; omega)]
    decide +kernel
  have w100 : wadd 4 96 = 100 := by decide +kernel
  have wSL : wadd 4 47328 = 47332 := by decide +kernel
  have hv160 : (wand v87 0xffffffffffffffffffffffffffffffffffffffff) % 2^256 = v87 := by
    rw [wand160 _ C.v87Lt]; exact Nat.mod_eq_of_lt (by have := C.v87Lt; omega)
  have s0 := wVer87_0 E v44 v65 v87 h44 h65 h87 C S mem rds buf
    (by rw [csz]; (repeat' split) <;> omega) (by rw [c0]; decide)
    D.value
    (by rw [csz, wadd_neg (47364 + ceil32 sig.length) 4 _ (by decide) (by omega) (by omega),
      wslt_small' (47364 + ceil32 sig.length - 4) 96 (by omega) (by decide)]; (repeat' split) <;> omega)
    (by rw [c4]; decide)
    (by rw [c4, w100, show wadd 100 31 = 131 by decide +kernel, csz,
      wslt_small' 131 (47364 + ceil32 sig.length) (by decide) (by omega)]; (repeat' split) <;> omega)
    (by rw [c4, w100, c100]; decide)
    (by rw [c4, w100, c100, csz, show wadd (wadd 100 47176) 32 = 47308 by decide +kernel]; (repeat' split) <;> omega)
    (by rw [c68]; decide)
    (by rw [c68, wSL, show wadd 47332 31 = 47363 by decide +kernel, csz,
      wslt_small' 47363 (47364 + ceil32 sig.length) (by decide) (by omega)]; (repeat' split) <;> omega)
    (by rw [c68, wSL, cSL]; (repeat' split) <;> omega)
    (by rw [c68, wSL, cSL, csz, wadd_of_lt 47332 sig.length (by omega),
      wadd_of_lt (47332 + sig.length) 32 (by omega)]; (repeat' split) <;> omega)
  rw [c4, w100, c100, c68, wSL, cSL, c0, show wadd 100 32 = 132 by decide +kernel,
    show wadd 47332 32 = 47364 by decide +kernel] at s0
  have s1 := wVer87_1 E v44 v65 v87 h44 h65 h87 C 132 sig.length 47364 sig.length 0x24ad318 S (mstore mem 64 128) rds buf
    (by rw [rd_same]) (by rw [if_pos (by decide), cdword_byte0, b0]; decide +kernel)
    (by rw [if_pos (by decide), cdword_byte0, b0]; decide +kernel)
    (by rw [cdword_mask7_87, hmk])
    (by rw [hv160, if_neg hv]; decide +kernel)
    (by decide +kernel)
  rw [show wadd (wadd 1 (wadd 132 7)) 64 = 204 by decide +kernel, show wadd 1 (wadd 132 7) = 140 by decide +kernel,
    hv160] at s1
  have r := run_trans s0 (run_trans s1 (run_trans (t1_loop E v44 v65 v87 h44 h65 h87 C 0x11020 7 320 8 _ 132 0xb848 63 0x43c v87 0x10860 0x820
    0xffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffff7c (164 :: 47364 :: 0 :: 32 :: sig.length :: 0x24ad318 :: S)
    rds buf (by decide) 8 0xef20 204 _ (by decide) (by decide))
    (run_trans (wT1Exit E v44 v65 v87 h44 h65 h87 C 0x11020 0x11020 7 (204 + 736 * 8) 320 8
    ((wand h87 0xffffffffffffffffffffffffffffffffffffffff) % 2^256) 132 0xb848 63 0x43c v87 0x10860 0x820
    0xffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffff7c (164 :: 47364 :: 0 :: 32 :: sig.length :: 0x24ad318 :: S)
    _ rds buf (by decide))
    (run_trans (a_loop E v44 v65 v87 h44 h65 h87 C 63 7 320 8 ((wand h87 0xffffffffffffffffffffffffffffffffffffffff) % 2^256)
    132 0xb848 0x43c v87 0x10860 0x820 0xffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffff7c 56
    (164 :: 47364 :: 0 :: 32 :: sig.length :: 0x24ad318 :: S) rds buf (by decide +kernel)
    (by
      intro f hf
      rw [show wsub 256 (wand 63 0xfffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffff8) = 200 by
        decide +kernel, cdword_mask7_87, hmk]
      revert f; decide)
    56 0 0x820 (204 + 736 * 8) _ (by decide) (by decide) (by decide) (by decide))
    (wVExit E v44 v65 v87 h44 h65 h87 C 63 7 (0x820 + 1056 * 56) 320 8
    ((wand h87 0xffffffffffffffffffffffffffffffffffffffff) % 2^256) (0 + 56) 132 0xb848 (204 + 736 * 8 + 736 * 56)
    v87 0x10860 0x820 0xffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffff7c 164 47364 0 32 sig.length 0x24ad318 S _
    rds buf (by decide +kernel) (by decide +kernel))))))
  have hframe : ∀ M, wVExit_mem E M 0x10860 0x820 47364 0 32 sig.length = frameMem M 0x820 0x10860 sig.length (cdword E.toEnv.cd 36)
      ((List.range sig.length).map fun i => (E.toEnv.cd (47364 + i)).toNat) := by
    intro M
    unfold wVExit_mem frameMem
    rw [wadd_neg 0x820 160 _ (by decide) (by decide) (by decide), wadd_neg 0x820 128 _ (by decide) (by decide) (by decide),
      wadd_neg 0x820 96 _ (by decide) (by decide) (by decide), wadd_neg 0x820 64 _ (by decide) (by decide) (by decide),
      wadd_neg 0x820 32 _ (by decide) (by decide) (by decide), show wadd 128 0x10860 = 128 + 0x10860 by decide +kernel,
      show wadd 0x820 0x10860 = 0x820 + 0x10860 by decide +kernel, pad_eq sig.length (by omega),
      wadd_of_lt (0x820 + 0x10860) (ceil32 sig.length) (by have := ceil32_le sig.length; omega),
      wadd_of_lt (0x820 + 0x10860) 32 (by decide)]
  rw [hframe, pad_eq sig.length (by omega)] at r
  exact ⟨_, vblob87 _ _, r⟩

/-- **verify on the bytecode, explicit ML-DSA-87 wire keys** (as `verify44_run`). -/
theorem verify87_run (X : Env5) (v44 v65 v87 h44 h65 h87 : Nat) (C : WireCode X.E v44 v65 v87 h44 h65 h87)
    (S : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat) (wire : Bytes) (digest : Digest) (sig : Bytes)
    (D : VerifyCall X.E wire digest sig) (hlen : wire.length = 47176)
    (hhead : wire.take 8 = Wire.headerBytes .l87 false 0xffffffffffffff)
    (hs : sig.length < 2^32) (hv : v87 ≠ 0) :
    RunEnd5 X ⟨0, S, mem, rds⟩ buf
      (frontOut (X.E.toEnv.call v87 (verifyInput ((serialize (vkey87 X.E.toEnv.cd)).map UInt8.toNat)
          (digest.val.map UInt8.toNat) (sig.map UInt8.toNat)))
        (X.keccak ((serialize (vkey87 X.E.toEnv.cd)).map UInt8.toNat))) := by
  obtain ⟨M, hM, r⟩ := vrun87 X.E v44 v65 v87 h44 h65 h87 C S mem rds buf wire digest sig D hlen hhead hs hv
  have f := vend X v44 v65 v87 h44 h65 h87 C S (frameMem M 0x820 0x10860 sig.length (cdword X.E.toEnv.cd 36)
    ((List.range sig.length).map fun i => (X.E.toEnv.cd (47364 + i)).toNat)) rds buf v87 0x820 0x10860 sig.length (by decide) (by decide)
    (by decide) (by omega)
  have hBl : ((serialize (vkey87 X.E.toEnv.cd)).map UInt8.toNat).length = 0x10860 := by
    rw [List.length_map, vser87_length]
  have hin : readMem (frameMem M 0x820 0x10860 sig.length (cdword X.E.toEnv.cd 36)
      ((List.range sig.length).map fun i => (X.E.toEnv.cd (47364 + i)).toNat)) (0x820 - 132)
      (0x10860 + ceil32 sig.length + 164) =
      verifyInput ((serialize (vkey87 X.E.toEnv.cd)).map UInt8.toNat) (digest.val.map UInt8.toNat)
        (sig.map UInt8.toNat) := by
    rw [frame_input _ _ _ _ _ _ (by decide) (by simp), hM, digest_bytes _ digest D.dig,
      cdBytes_sig _ 47364 sig (fun i hi => by have := D.sbody i hi; rw [hlen] at this; exact this),
      verifyInput, hBl, List.length_map]
  rw [frame_key _ _ _ _ _ _ (by decide), hM, hin] at f
  exact run5_end (run5_of_run r) f

theorem vdecode87 (H : Xof) (E : Env3) (wire : Bytes) (digest : Digest) (sig : Bytes)
    (D : VerifyCall E wire digest sig) (hlen : wire.length = 47176)
    (hhead : wire.take 8 = Wire.headerBytes .l87 false 0xffffffffffffff) :
    Wire.decode H wire = .ok (.l87, vkey87 E.toEnv.cd) := by
  have hw := cdBytes_wire132 E.toEnv.cd wire D.body
  rw [hlen] at hw
  have hh : cdBytes (shift64 E.toEnv.cd) 68 8 = Wire.headerBytes .l87 false 0xffffffffffffff := by
    rw [← hhead, ← hw, show (47176 : Nat) = 8 + 47168 from rfl, cdBytes_add,
      List.take_left' (cdBytes_length _ _ _)]
  rw [← hw]
  exact decode87 H (shift64 E.toEnv.cd) hh

@[deprecated "vacuous: see L10 REPORT (VACUOUS.md)" (since := "2026-12-25")]
theorem verify87_model (X : Env5) (v44 v65 v87 h44 h65 h87 : Nat) (C : WireCode X.E v44 v65 v87 h44 h65 h87)
    (S : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat) (x y : Nat) (err : PhaseError) (a b : Nat)
    (V : VerifierCall X.E v87 .l87 x y err a b) (wire : Bytes) (digest : Digest) (sig : Bytes)
    (D : VerifyCall X.E wire digest sig) (hlen : wire.length = 47176)
    (hhead : wire.take 8 = Wire.headerBytes .l87 false 0xffffffffffffff)
    (hs : sig.length < 2^32) (hv : v87 ≠ 0) :
    FrontRealizes X ⟨0, S, mem, rds⟩ buf x y err a b wire digest sig := by
  have r := verify87_run X v44 v65 v87 h44 h65 h87 C S mem rds buf wire digest sig D hlen hhead hs hv
  rw [V.spec] at r
  refine ⟨_, _, ?_, r⟩
  unfold Wire.verify
  rw [vdecode87 (fips x y) X.E wire digest sig D hlen hhead]

theorem encode87_shape (H : Xof) (pk : Bytes) (key : Key) (hk : expandFront .l87 H pk = some key)
    (hh : (H.hash pk 64).length = 64) :
    (Wire.encode .l87 H pk key explicitPlan).length = 47176 ∧
      (Wire.encode .l87 H pk key explicitPlan).take 8 = Wire.headerBytes .l87 false 0xffffffffffffff := by
  have htr := (expanded_layout .l87 H pk key hh hk).digest
  have he := encode_explicit .l87 H pk key (by decide)
  constructor
  · rw [he, List.length_append, encode_rest_length _ _ _ _ htr]
    rfl
  · rw [he, List.take_left' (by rfl)]
    rfl

/-- **wire_frontend_nist, ML-DSA-87** (as `wire_frontend44_nist`). -/
@[deprecated "vacuous: see L10 REPORT (VACUOUS.md)" (since := "2026-12-25")]
theorem wire_frontend87_nist (X : Env5) (v44 v65 v87 h44 h65 h87 : Nat) (C : WireCode X.E v44 v65 v87 h44 h65 h87)
    (S : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat) (x y : Nat) (err : PhaseError) (a b : Nat)
    (V : VerifierCall X.E v87 .l87 x y err a b) (hk256 : ∀ l, X.keccak l < 2^256)
    (pk : Bytes) (key : Key) (hpk : pk.length = Level.l87.pkBytes) (hk : expandFront .l87 (fips x y) pk = some key)
    (digest : Digest) (sig : Bytes) (D : VerifyCall X.E (Wire.encode .l87 (fips x y) pk key explicitPlan) digest sig)
    (hs : sig.length < 2^32) (hv : v87 ≠ 0) :
    RunEnd5 X ⟨0, S, mem, rds⟩ buf (.ret (acceptOut (X.keccak ((serialize key).map UInt8.toNat)))) ↔
      FIPS204.Verify .l87 (FIPS204.shake x y) pk digest.val sig [] = some true := by
  obtain ⟨hlen, hhead⟩ := encode87_shape (fips x y) pk key hk (fips_length x y 64 pk)
  exact front_nist X _ buf .l87 x y pk key explicitPlan digest sig err a b hpk hk (explicitPlan_valid _ _ _) hk256
    (verify87_model X v44 v65 v87 h44 h65 h87 C S mem rds buf x y err a b V _ digest sig D hlen hhead hs hv)

/-- **wire_frontend_sound, explicit ML-DSA-87 wire keys** (as `wire_frontend44_sound`). -/
@[deprecated "vacuous: see L10 REPORT (VACUOUS.md)" (since := "2026-12-25")]
theorem wire_frontend87_sound (X : Env5) (v44 v65 v87 h44 h65 h87 : Nat) (C : WireCode X.E v44 v65 v87 h44 h65 h87)
    (S : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat) (x y : Nat) (err : PhaseError) (a b : Nat)
    (V : VerifierCall X.E v87 .l87 x y err a b) (hk256 : ∀ l, X.keccak l < 2^256)
    (wire : Bytes) (digest : Digest) (sig : Bytes)
    (D : VerifyCall X.E wire digest sig) (hlen : wire.length = 47176)
    (hhead : wire.take 8 = Wire.headerBytes .l87 false 0xffffffffffffff)
    (hs : sig.length < 2^32) (hv : v87 ≠ 0)
    (p : Level) (pk : Bytes) (key : Key) (hpk : pk.length = p.pkBytes) (hk : expandFront p (fips x y) pk = some key)
    (hacc : RunEnd5 X ⟨0, S, mem, rds⟩ buf (.ret (acceptOut (X.keccak ((serialize key).map UInt8.toNat))))) :
    FIPS204.Verify p (FIPS204.shake x y) pk digest.val sig [] = some true ∨
      ∃ B : List Nat, B ≠ (serialize key).map UInt8.toNat ∧ X.keccak B = X.keccak ((serialize key).map UInt8.toNat) :=
  front_sound X _ buf p x y pk key wire digest sig err a b hpk hk hk256
    (verify87_model X v44 v65 v87 h44 h65 h87 C S mem rds buf x y err a b V wire digest sig D hlen hhead hs hv) hacc

end MLDSA.KS.Wire
