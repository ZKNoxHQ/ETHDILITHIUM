/- SPDX-License-Identifier: MIT
   L22a: `PreDecode` (L22a/Split.lean) from the bytecode, given the two decoding routines as exact obligations:

   * `HintRun E` — `_parseHintCalldata44` (pc 4425 → its return at pc 3500): it allocates the four masks at the
     free pointer M, answers ok = 0 when `hintsNoble` rejects the hint section and ok ≠ 0 with bit k of mask i =
     h[i][k] when it accepts, and writes nothing below M;
   * `ZRun E` — `_unpackZRotCalldata` (pc 3508 → the return of `dilithiumCore1DotCalldata` at pc 2753): it
     allocates zp at the free pointer Z (0x6540 bytes), answers b = 0 iff `goodN` rejects z, and on acceptance
     leaves the four packed lazy rows of `Core2In`/`DecIn`; it writes nothing below Z.

   Proved from the bytecode here: pc 0 → 4425 (`front_run`), the hint reject 3500 → 2753 (`dH0`), the hint
   accept 3500 → 3508 (`dZ`), the decoding reject 2753 → RETURN false (`dF`), the decoding accept 2753 → 2790
   (`dT`: c̃ copied to a `bytes memory`, tau ≤ 64), and the memory facts of `SampleIn` at pc 2790.
   `preDecode_of : HintRun X.E → ZRun X.E → PreDecode X`. -/
import L22a.Decode
set_option autoImplicit false

namespace L22a
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Wire L19f L19f.EthMLDSA L20f
open L21c

/-- The 2420 signature bytes at calldata offset `so` (`argB E so 2420 = sigAt E (4 + so + 32)`). -/
def sigAt (E : Env3) (so : Nat) : Bytes := (List.range 2420).map fun i => E.toEnv.cd (so + i)

theorem argB_sigAt (E : Env3) (so : Nat) : argB E so 2420 = sigAt E (4 + so + 32) := rfl

/-- **Obligation: `_parseHintCalldata44`** (pc 4425 → pc 3500, the signature's bytes at calldata offset `so`, the
    free pointer M). -/
def HintRun (E : Env3) : Prop :=
  ECode E → ∀ (so M : Nat) (T : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat),
    so + 2420 ≤ E.cdsize → E.cdsize < 2 ^ 30 → wordAt mem 64 = M → 96 ≤ M → M + 0x10000 < 2 ^ 32 →
    ∃ (mem' : Nat → Nat) (buf' : List Nat) (ok : Nat),
      Run E ⟨4425, wadd so 0x920 :: 3500 :: T, mem, rds⟩ buf ⟨3500, M :: ok :: T, mem', rds⟩ buf' ∧
      wordAt mem' 64 = M + 128 ∧ (∀ y, 96 ≤ y → y < M → mem' y = mem y) ∧
      (hintsNoble .l44 (indices .l44 (sigAt E so)) (counts .l44 (sigAt E so)) = none → ok = 0) ∧
      (∀ hr : Rows, hintsNoble .l44 (indices .l44 (sigAt E so)) (counts .l44 (sigAt E so)) = some hr →
        ok ≠ 0 ∧ ∀ i k, i < 4 → k < 256 → (wordAt mem' (M + 32 * i)).testBit k = (hr[i]?.getD (fun _ => false)) k)

/-- **Obligation: `_unpackZRotCalldata`** (pc 3508 → pc 2753, the free pointer Z, the masks pointer hm). -/
def ZRun (E : Env3) : Prop :=
  ECode E → ∀ (so hm Z : Nat) (T : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat),
    so + 2420 ≤ E.cdsize → E.cdsize < 2 ^ 30 → wordAt mem 64 = Z → 96 ≤ Z → Z + 0x10000 < 2 ^ 32 →
    ∃ (mem' : Nat → Nat) (buf' : List Nat) (b : Nat),
      Run E ⟨3508, 0x974 :: 0xac1 :: so :: hm :: T, mem, rds⟩ buf ⟨2753, hm :: Z :: b :: T, mem', rds⟩ buf' ∧
      wordAt mem' 64 = Z + 0x6540 ∧ (∀ y, 96 ≤ y → y < Z → mem' y = mem y) ∧
      (b = 0 ↔ goodN .l44 (fields .l44 (sigAt E so)) = false) ∧
      (goodN .l44 (fields .l44 (sigAt E so)) = true → wordAt mem' Z = 4 ∧
        ∀ j, j < 4 → wordAt mem' (Z + 32 + 32 * j) = Z + 2176 + 4096 * j ∧
          Packed mem' (Z + 2176 + 4096 * j) (fun k => q + 131072 - fieldN 18 (fields .l44 (sigAt E so)) (256 * j + k)))

theorem ret_false (mem : Nat → Nat) (fp : Nat) (hfp : wordAt mem 64 = fp) (h : fp + 32 < 2 ^ 64) :
    readMem (mstore mem (wordAt mem 64) 0) (wordAt mem 64) (wsub (wadd (wordAt mem 64) 32) (wordAt mem 64)) =
      wbytes 0 := by
  rw [hfp, wadd_s _ _ h, wsub_s _ _ (by omega) h, show fp + 32 - fp = 32 by omega, rm_mstore_at _ _ _ 32 (by omega),
    List.take_of_length_le (by simp [wbytes_length])]

section
variable (X : Env6) (C : ECode X.E) (H : HintRun X.E) (Z : ZRun X.E) (po mo so co pl ml sl cl : Nat)
  (A : EAbi4 X.E po mo so co pl ml sl cl) (hs : sl = 2420) (hp : pl = 20) (hc : cl ≤ 255)
  (hsz : X.E.cdsize < 2 ^ 30) (key : Key) (K : KeyCode X (keyPtr X.E po) key) (hkl : KeyLt key)
  (S : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat)

include C H Z A hs hp hc hsz K hkl in
/-- **The decoding rejects**: on a bad hint encoding or a z coefficient out of bound, `verify` returns the ABI
    word of false. -/
theorem dec_reject (hrej : DecReject (argB X.E so 2420)) : RunEnd6 X ⟨0, S, mem, rds⟩ buf (.ret (wbytes 0)) := by
  have hsob := A.sob
  have hmob := A.mob
  have hml : ml < 2 ^ 30 := by omega
  have hsl : 4 + so + 32 + 2420 ≤ X.E.cdsize := by rw [hs] at hsob; omega
  obtain ⟨M4, r1, _, hfp, _, _⟩ := front_run X C po mo so co pl ml sl cl A hs hp hc hsz key K hkl S mem rds buf
  have hb := mpP_bounds cl ml
  obtain ⟨mem5, buf5, ok, r2, hfp5, _, hnone, hsome⟩ := H C (4 + so + 32) (mpP cl ml + 128) _ M4 rds buf hsl hsz
    hfp (by omega) (by omega)
  have r12 := run6_trans r1 (run6_of_run X r2)
  rw [argB_sigAt] at hrej
  rcases hrej with hn | ⟨hr, hh, hg⟩
  · have h0 := hnone hn
    have r3 := dH0 X.E C (mpP cl ml + 128) ok (4 + so + 32) (4 + so + 32) (wshr 224 (cdword X.E.toEnv.cd 0)) S mem5 rds
      buf5 (by rw [h0]; decide)
    have r4 := dF X.E C (mpP cl ml + 128) 96 0 (4 + so + 32) (wshr 224 (cdword X.E.toEnv.cd 0)) S mem5 rds buf5
      (by decide)
    rw [ret_false mem5 _ hfp5 (by omega)] at r4
    exact run6_end (run6_trans r12 (run6_of_run X r3)) (end6_of_end X (by simp) r4)
  · have hok := (hsome hr hh).1
    have r3 := dZ X.E C (mpP cl ml + 128) ok (4 + so + 32) (4 + so + 32) (wshr 224 (cdword X.E.toEnv.cd 0)) S mem5 rds
      buf5 (by rw [if_neg hok])
    obtain ⟨mem6, buf6, b, r4, hfp6, _, hb0, _⟩ := Z C (4 + so + 32) (mpP cl ml + 128) (mpP cl ml + 128 + 128) _ mem5
      rds buf5 hsl hsz hfp5 (by omega) (by omega)
    have b0 := hb0.mpr hg
    subst b0
    have r5 := dF X.E C (mpP cl ml + 128) (mpP cl ml + 128 + 128) 0 (4 + so + 32) (wshr 224 (cdword X.E.toEnv.cd 0)) S
      mem6 rds buf6 (by decide)
    rw [ret_false mem6 _ hfp6 (by omega)] at r5
    exact run6_end (run6_trans (run6_trans r12 (run6_of_run X r3)) (run6_of_run X r4)) (end6_of_end X (by simp) r5)

include C H Z A hs hp hc hsz K hkl in
/-- **The decoding accepts**: with hint rows hr and z in bound, the run reaches pc 2790 with `SampleIn`. -/
theorem dec_accept (hr : Rows)
    (hh : hintsNoble .l44 (indices .l44 (argB X.E so 2420)) (counts .l44 (argB X.E so 2420)) = some hr)
    (hg : goodN .l44 (fields .l44 (argB X.E so 2420)) = true) :
    ∃ (mem' : Nat → Nat) (buf' S' : List Nat) (F pk mP L zp hm ctp sel : Nat),
      Run6 X ⟨0, S, mem, rds⟩ buf ⟨2790, sampleStack zp ctp hm mP pk (4 + so + 32) sel S', mem', rds⟩ buf' ∧
      SampleIn mem' F pk mP L zp hm ctp key (mPrime (argB X.E co cl) (argB X.E mo ml))
        (fields .l44 (argB X.E so 2420)) hr ((argB X.E so 2420).take 32) := by
  have hsob := A.sob
  have hmob := A.mob
  have hml : ml < 2 ^ 30 := by omega
  have hsl : 4 + so + 32 + 2420 ≤ X.E.cdsize := by rw [hs] at hsob; omega
  obtain ⟨M4, r1, KI, hfp, hL, hmp⟩ := front_run X C po mo so co pl ml sl cl A hs hp hc hsz key K hkl S mem rds buf
  have hb := mpP_bounds cl ml
  obtain ⟨mem5, buf5, ok, r2, hfp5, fr5, _, hsome⟩ := H C (4 + so + 32) (mpP cl ml + 128) _ M4 rds buf hsl hsz
    hfp (by omega) (by omega)
  rw [argB_sigAt] at hh hg
  obtain ⟨hok, hmask⟩ := hsome hr hh
  have r3 := dZ X.E C (mpP cl ml + 128) ok (4 + so + 32) (4 + so + 32) (wshr 224 (cdword X.E.toEnv.cd 0)) S mem5 rds
    buf5 (by rw [if_neg hok])
  obtain ⟨mem6, buf6, b, r4, hfp6, fr6, hb0, hz⟩ := Z C (4 + so + 32) (mpP cl ml + 128) (mpP cl ml + 128 + 128) _ mem5
    rds buf5 hsl hsz hfp5 (by omega) (by omega)
  have hbn : b ≠ 0 := fun e => by have := hb0.mp e; rw [hg] at this; cases this
  obtain ⟨zl, zr⟩ := hz hg
  -- the abbreviations of the layout
  have r5 := dT X.E C (mpP cl ml + 128) (mpP cl ml + 128 + 128) b (4 + so + 32) (wshr 224 (cdword X.E.toEnv.cd 0)) S
    mem6 rds buf6 (by rw [if_neg hbn])
    (by rw [hfp6, wadd_s _ _ (by omega)]; unfold wor; rw [if_neg (by omega), if_neg (by omega)]; rfl)
    (by rw [wadd_s _ _ (by omega), if_neg (by omega)])
  rw [hfp6, wadd_s (mpP cl ml + 128 + 128 + 0x6540) 64 (by omega), wadd_s (mpP cl ml + 128 + 128 + 0x6540) 32 (by omega),
    wadd_s (mpP cl ml + 128 + 128 + 0x6540 + 32) 32 (by omega)] at r5
  refine ⟨_, buf6, S, mpP cl ml + 128 + 128 + 0x6540 + 64, 0x5ca0, 0x5d00, 2 + cl + ml, mpP cl ml + 128 + 128,
    mpP cl ml + 128, mpP cl ml + 128 + 128 + 0x6540, wshr 224 (cdword X.E.toEnv.cd 0),
    run6_trans (run6_trans (run6_trans (run6_trans r1 (run6_of_run X r2)) (run6_of_run X r3)) (run6_of_run X r4))
      (run6_of_run X r5), ?_⟩
  -- the memory at 2790 agrees with mem6 below ctp, with mem5 below Z, with M4 below M
  generalize hP : mpP cl ml = P at *
  have f7 : ∀ y, 96 ≤ y → y < P + 128 + 128 + 0x6540 →
      (mstore (writeMem (mstore (mstore mem6 64 (P + 128 + 128 + 0x6540 + 64)) (P + 128 + 128 + 0x6540) 32)
        (P + 128 + 128 + 0x6540 + 32) ((List.range 32).map fun i => (X.E.toEnv.cd (4 + so + 32 + i)).toNat))
        (P + 128 + 128 + 0x6540 + 32 + 32) 0) y = mem6 y := by
    intro y h1 h2
    rw [mstore_app_out _ _ _ _ (by omega), wm_range_out _ _ _ _ _ (by omega), mstore_app_out _ _ _ _ (by omega),
      mstore_app_out _ _ _ _ (by omega)]
  have f75 : ∀ y, 96 ≤ y → y < P + 128 + 128 → _ := fun y h1 h2 => (f7 y h1 (by omega)).trans (fr6 y h1 h2)
  have f754 : ∀ y, 96 ≤ y → y < P + 128 → _ := fun y h1 h2 => (f75 y h1 (by omega)).trans (fr5 y h1 h2)
  have KI7 := KI.frame (fun y h1 h2 => f754 y h1 (by omega))
  obtain ⟨aP, tP, lo, trl, trb, trB, pkB, klt⟩ := KI7
  refine ⟨?_, ⟨aP, tP, lo, trl, trb, trB, pkB, klt, ?_, ?_, ⟨by decide, by omega⟩, fun i k hi hk => ?_, by omega, ?_,
    fun j hj => ?_, by omega⟩, ?_, ?_, by omega, by omega⟩
  · -- the free pointer
    rw [rd_ne _ _ _ _ (by omega), rd_wm _ _ _ _ (by simp only [List.length_map, List.length_range]; omega),
      rd_ne _ _ _ _ (by omega), rd_same]
    exact Nat.mod_eq_of_lt (by omega)
  · rw [wordAt_fr _ _ _ (fun y h1 h2 => f754 y (by omega) (by omega))]; exact hL
  · rw [show (0x5d00 : Nat) + 32 = 0x5d20 from rfl, readMem_fr _ _ _ _ (fun y h1 h2 => f754 y (by omega) (by omega))]
    exact hmp
  · rw [wordAt_fr _ _ _ (fun y h1 h2 => f75 y (by omega) (by omega))]; exact hmask i k hi hk
  · rw [wordAt_fr _ _ _ (fun y h1 h2 => f7 y (by omega) (by omega))]; exact zl
  · obtain ⟨z1, z2⟩ := zr j hj
    refine ⟨?_, packed_fr _ _ _ _ (fun y h1 h2 => f7 y (by omega) (by omega)) z2⟩
    rw [wordAt_fr _ _ _ (fun y h1 h2 => f7 y (by omega) (by omega))]; exact z1
  · -- c~: length word
    rw [rd_ne _ _ _ _ (by omega), rd_wm _ _ _ _ (by simp only [List.length_map, List.length_range]; omega), rd_same]
  · -- c~: bytes
    rw [rm_mstore_out _ _ _ _ _ (by omega), rm_wm_exact _ _ _ _ (by simp only [List.length_map, List.length_range])]
    unfold argB
    rw [← List.map_take, List.take_range, show min 32 2420 = 32 from rfl, List.map_map]
    rfl

include C H Z in
/-- **`PreDecode` from the two decoding routines** (everything else from the bytecode). -/
theorem preDecode_of : PreDecode X := by
  intro C' po mo so co pl ml sl cl A hs hp hc hsz key K hkl S mem rds buf
  exact ⟨dec_reject X C H Z po mo so co pl ml sl cl A hs hp hc hsz key K hkl S mem rds buf,
    fun hr hh hg => dec_accept X C H Z po mo so co pl ml sl cl A hs hp hc hsz key K hkl S mem rds buf hr hh hg⟩

end

end L22a
