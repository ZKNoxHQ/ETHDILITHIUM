/- SPDX-License-Identifier: MIT
   W4: `verify(bytes,bytes32,bytes)` of the front end with the 4-way helper on its bytecode, for ML-DSA-44, 65 and 87,
   the two forms of t1 and every mask: the run from pc 0 to KECCAK256 (`vrun4`), then the whole call (`runs4`):
   KECCAK256 of the expanded key, the STATICCALL of the verifier of the level and the return conventions, as
   `FrontRuns4` says, on every wire key that the model decodes. -/
import W4.Whole
import W4.Front
import W4.P.wVer
import L6d.VRun44
import W4.P.wEndV
import W4.P.wVCall
import W4.P.wVRet
import W4.P.wVFail
import W4.P.wVLen

set_option autoImplicit false
set_option linter.deprecated false

namespace W4
open X4 (X4Perm)
open L6c MLDSA MLDSA.KS MLDSA.KS.Wire MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Host

/-- **verify from pc 0 to KECCAK256**, on a wire key that the model decodes to the key K0 of level p. -/
theorem vrun4 (E : Env3) (K : Imms) (C : W4Code E K) (hx : K.k4 ≠ 0 → X4Perm E K.k4)
    (hcz : ∀ i, E.toEnv.cd (E.cdsize + i) = 0) (S : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat)
    (hmem : ∀ x, mem x < 256) (wire : Bytes) (digest : Digest) (sig : Bytes) (D : VerifyCall E wire digest sig)
    (hs : sig.length < 2^32) (p : Level) (hv : K.v p ≠ 0) (x y : Nat) (hx0 : 255 ≤ x) (K0 : Key)
    (hd : Wire4x.decode (fips x y) wire = .ok (p, K0))
    (hperm : ∀ T, (∀ i, T i < 2^64) → E.toEnv.call (K.h p) (encState T) = some (encState (keccakF T))) :
    ∃ M rds' buf' pk, 160 ≤ pk ∧ pk < 2^64 ∧ readMem M pk (lenK p) = (serialize K0).map UInt8.toNat ∧
      Run E ⟨0, S, mem, rds⟩ buf ⟨1469, pk :: lenK p :: ceil32 sig.length :: 164 ::
        0xffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffff7c :: K.v p :: pk :: 0 :: 32 :: lenK p ::
        0x24ad318 :: S, frameMem M pk (lenK p) sig.length (cdword E.toEnv.cd 36)
        ((List.range sig.length).map fun i => (E.toEnv.cd (164 + ceil32 wire.length + i)).toNat), rds'⟩ buf' := by
  have hw : Wire.cdBytes E.toEnv.cd 132 wire.length = wire := by
    have := cdBytes_wire132 E.toEnv.cd wire D.body
    rwa [cdBytes_shift] at this
  rw [← hw] at hd
  obtain ⟨hn2', M, rds', buf', pk, hp1, hp2, s2, hN, hpk, hkey⟩ := wholeRun E K C hx hcz 132 wire.length 0x24ad318
    sig.length 0x497 (sig.length :: 0 :: 32 :: (164 + ceil32 wire.length) :: 0x24ad318 :: S) (wVer_mem E mem) rds buf
    (by unfold wVer_mem; exact Rec.wordAt_mstore _ _ _ (by decide))
    (by unfold wVer_mem; exact Rec.mstore_lt _ _ _ hmem) (by decide) (by decide) p hv x y hx0 K0 hd hperm
  have hn2 : wire.length < 2^32 := by omega
  obtain ⟨c0, c4, c68, c100, cS, csz⟩ := L6d.vcdN E wire digest sig D hn2 hs
  have hcn := ceil32_le wire.length
  have hcs' := ceil32_le sig.length
  have w100 : wadd 4 96 = 100 := by decide +kernel
  have wS : wadd 4 (128 + ceil32 wire.length) = 132 + ceil32 wire.length := by
    rw [wadd_of_lt 4 (128 + ceil32 wire.length) (by omega)]; omega
  have s0 := wVer E K C S mem rds buf
    (by rw [csz]; (repeat' split) <;> omega) (by rw [c0]; decide)
    D.value
    (by rw [csz, wadd_neg _ 4 0xfffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffc (by decide) (by omega) (by omega),
      wslt_small' _ 96 (by omega) (by decide)]; (repeat' split) <;> omega)
    (by rw [c4]; decide)
    (by rw [c4, w100, show wadd 100 31 = 131 by decide +kernel, csz, wslt_small' 131 _ (by decide) (by omega)]
        (repeat' split) <;> omega)
    (by rw [c4, w100, c100]; (repeat' split) <;> omega)
    (by rw [c4, w100, c100, csz, wadd_of_lt 100 _ (by omega), wadd_of_lt _ 32 (by omega)]
        (repeat' split) <;> omega)
    (by rw [c68]; (repeat' split) <;> omega)
    (by rw [c68, wS, wadd_of_lt _ 31 (by omega), csz, wslt_small' _ _ (by omega) (by omega)]
        (repeat' split) <;> omega)
    (by rw [c68, wS, cS]; (repeat' split) <;> omega)
    (by rw [c68, wS, cS, csz, wadd_of_lt (132 + ceil32 wire.length) _ (by omega), wadd_of_lt _ 32 (by omega)]
        (repeat' split) <;> omega)
  rw [c4, w100, c100, c68, wS, cS, c0, show wadd 100 32 = 132 by decide +kernel,
    wadd_of_lt (132 + ceil32 wire.length) 32 (by omega),
    show 132 + ceil32 wire.length + 32 = 164 + ceil32 wire.length by omega] at s0
  have hNb : 160 ≤ lenK p ∧ lenK p < 2^32 := by unfold lenK; cases p <;> decide
  generalize hNe : lenK p = N at *
  have s3 := wEndV E K C p.l (p.k * p.l + 7) (pk + 1056 * (p.k * p.l)) p.k (p.k * p.l) 132 wire.length (132 + wire.length)
    (K.v p) sig.length 0 32 (164 + ceil32 wire.length) N pk (0x24ad318 :: S) M rds' buf' hN hpk
    (by rw [show wmul p.k p.l = p.k * p.l by cases p <;> decide +kernel, if_neg (Nat.lt_irrefl _)])
    (by rw [wadd_of_lt 132 _ (by omega)]; exact Nat.xor_self _)
  have hframe : wEndV_mem E M sig.length 0 32 (164 + ceil32 wire.length) N pk = frameMem M pk N sig.length (cdword E.toEnv.cd 36)
      ((List.range sig.length).map fun i => (E.toEnv.cd (164 + ceil32 wire.length + i)).toNat) := by
    unfold wEndV_mem frameMem
    rw [wadd_neg pk 160 _ (by decide) (by omega) (by omega), wadd_neg pk 128 _ (by decide) (by omega) (by omega),
      wadd_neg pk 96 _ (by decide) (by omega) (by omega), wadd_neg pk 64 _ (by decide) (by omega) (by omega),
      wadd_neg pk 32 _ (by decide) (by omega) (by omega), wadd_of_lt 128 N (by omega), wadd_of_lt pk N (by omega),
      Wire.pad_eq _ (by omega), wadd_of_lt (pk + N) (ceil32 sig.length) (by omega), wadd_of_lt (pk + N) 32 (by omega)]
  rw [hframe, Wire.pad_eq _ (by omega)] at s3
  exact ⟨M, rds', buf', pk, hp1, by omega, hkey, run_trans s0 (run_trans s2 s3)⟩

/-- The end of `verify` from KECCAK256 on. -/
theorem vend4 (X : Env5) (K : Imms) (C : W4Code X.E K)
    (S : List Nat) (M : Nat → Nat) (rds : Nat) (buf : List Nat) (v pk n s : Nat) (hpk : 160 ≤ pk) (hpk' : pk < 2^64)
    (hn : n < 2^64) (hs : s < 2^64) :
    RunEnd5 X ⟨1469, pk :: n :: ceil32 s :: 164 ::
        0xffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffff7c :: v :: pk :: 0 :: 32 :: n ::
        0x24ad318 :: S, M, rds⟩ buf
      (frontOut (X.E.toEnv.call v (readMem M (pk - 132) (n + ceil32 s + 164))) (X.keccak (readMem M pk n))) := by
  have hcs := ceil32_le s
  have k := run5_keccak X 1469 1470 rfl pk n (ceil32 s :: 164 ::
    0xffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffff7c :: v :: pk :: 0 :: 32 :: n :: 0x24ad318 :: S) M rds buf
    (C.byte 1469 0x20 (by decide +kernel))
  have h1 := wVCall X.E K C (X.keccak (readMem M pk n)) (ceil32 s) 164
    0xffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffff7c v pk 0 32 n (0x24ad318 :: S) M rds buf
  rw [wadd_neg pk 132 _ (by decide) (by omega) (by omega), wadd_of_lt n (ceil32 s) (by omega),
    wadd_of_lt (n + ceil32 s) 164 (by omega)] at h1
  have r := run5_trans k (run5_of_run h1)
  have hcode : X.E.toEnv.code 1477 = 0xfa := C.byte 1477 0xfa (by decide +kernel)
  cases hc : X.E.toEnv.call v (readMem M (pk - 132) (n + ceil32 s + 164)) with
  | none =>
    have c := run_call_fail X.E 1477 1478 rfl X.E.toEnv.gas v (pk - 132) (n + ceil32 s + 164) 0 32
      (X.keccak (readMem M pk n) :: 0x24ad318 :: S) M rds buf hcode hc
    have f := wVFail X.E K C 0 (X.keccak (readMem M pk n) :: 0x24ad318 :: S) M 0 [] (by decide) (by simp)
    simp only [List.drop_zero, List.take_nil] at f
    have e : readMem (writeMem M 0 []) 0 0 = [] := rfl
    rw [e] at f
    simp only [frontOut]
    exact run5_end r (run5_end (run5_of_run c) (end5_of_end (by simp) f))
  | some out =>
    have c := run_call X.E 1477 1478 rfl X.E.toEnv.gas v (pk - 132) (n + ceil32 s + 164) 0 32
      (X.keccak (readMem M pk n) :: 0x24ad318 :: S) M rds buf hcode out hc
    simp only [frontOut]
    by_cases hl : out.length = 32
    · rw [if_pos hl]
      have f := wVRet X.E K C 1 (X.keccak (readMem M pk n)) (0x24ad318 :: S)
        (writeMem M 0 (out.take 32)) out.length out (by decide) (by rw [hl]; decide)
      unfold wVRet_mem at f
      have e : readMem (mstore (writeMem M 0 (out.take 32)) 32 (X.keccak (readMem M pk n))) 0 64 =
          out ++ wbytes (X.keccak (readMem M pk n)) := by
        rw [show (64 : Nat) = 32 + 32 from rfl, readMem_add, Wire.mstore_wm,
          readMem_disj _ _ _ _ _ (by left; omega), readMem_exact2 _ _ _ _ (by rw [List.length_take, hl]; rfl),
          List.take_of_length_le (by omega), Nat.zero_add, readMem_exact2 _ _ _ _ (wbytes_length _)]
      rw [e] at f
      exact run5_end r (run5_end (run5_of_run c) (end5_of_end (by simp) f))
    · rw [if_neg hl]
      have f := wVLen X.E K C 1 (X.keccak (readMem M pk n) :: 0x24ad318 :: S)
        (writeMem M 0 (out.take 32)) out.length out (by decide)
        (by intro h0; apply hl; unfold wxor at h0; exact xor_eq_zero' _ _ h0)
      unfold wVLen_mem at f
      have e : readMem (mstore (writeMem M 0 (out.take 32)) 0 0xbeee77b7) 28 4 = [0xbe, 0xee, 0x77, 0xb7] := by
        rw [Wire.mstore_wm, readMem_sub _ _ _ _ _ (by omega) (by rw [wbytes_length]; omega)]
        decide
      rw [e] at f
      exact run5_end r (run5_end (run5_of_run c) (end5_of_end (by simp) f))

/-- **The run of `verify` on every wire key that the model decodes**, for the three levels. -/
theorem runs4 (X : Env5) (K : Imms) (C : W4Code X.E K) (hx : K.k4 ≠ 0 → X4Perm X.E K.k4)
    (hcz : ∀ i, X.E.toEnv.cd (X.E.cdsize + i) = 0) (S : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat)
    (hmem : ∀ x, mem x < 256) (wire : Bytes) (digest : Digest) (sig : Bytes) (D : VerifyCall X.E wire digest sig)
    (hs : sig.length < 2^32) (p : Level) (hv : K.v p ≠ 0) (x y : Nat) (hx0 : 255 ≤ x)
    (hdec : ∃ K0, Wire4x.decode (fips x y) wire = .ok (p, K0))
    (hperm : ∀ T, (∀ i, T i < 2^64) → X.E.toEnv.call (K.h p) (encState T) = some (encState (keccakF T))) :
    FrontRuns4 X ⟨0, S, mem, rds⟩ buf (K.v p) p (fips x y) wire digest sig := by
  obtain ⟨K0, hd⟩ := hdec
  obtain ⟨M, rds', buf', pk, h1, h2, hM, r⟩ := vrun4 X.E K C hx hcz S mem rds buf hmem wire digest sig D hs p hv x y hx0 K0 hd hperm
  have hN : lenK p < 2^32 := by unfold lenK; cases p <;> decide
  have hl : (serialize K0).length = lenK p := by
    rw [← List.length_map (f := UInt8.toNat), ← hM]; simp [readMem]
  refine ⟨K0, hd, by omega, ?_⟩
  have f := vend4 X K C S (frameMem M pk (lenK p) sig.length (cdword X.E.toEnv.cd 36)
    ((List.range sig.length).map fun i => (X.E.toEnv.cd (164 + ceil32 wire.length + i)).toNat)) rds' buf' (K.v p) pk (lenK p)
    sig.length h1 h2 (by omega) (by omega)
  have hin : readMem (frameMem M pk (lenK p) sig.length (cdword X.E.toEnv.cd 36)
      ((List.range sig.length).map fun i => (X.E.toEnv.cd (164 + ceil32 wire.length + i)).toNat)) (pk - 132)
      (lenK p + ceil32 sig.length + 164) =
      verifyInput ((serialize K0).map UInt8.toNat) (digest.val.map UInt8.toNat) (sig.map UInt8.toNat) := by
    rw [frame_input _ _ _ _ _ _ h1 (by simp), hM, digest_bytes _ digest D.dig,
      cdBytes_sig _ (164 + ceil32 wire.length) sig D.sbody, verifyInput, List.length_map, hl, List.length_map]
  rw [frame_key _ _ _ _ _ _ h1, hM, hin] at f
  exact run5_end (run5_of_run r) f

end W4
