/- SPDX-License-Identifier: MIT
   W4: the prologue of `_expand` (6876 → 7385), for the three levels and the two modes: the level, the verifier and
   the Keccak helper of the level, and, in mode 1, the table of the transform. -/
import W4.Tbl
import W4.P.wPro44
import W4.P.wPro65
import W4.P.wPro87
import W4.P.wProM44
import W4.P.wProM65
import W4.P.wProM87

set_option autoImplicit false
set_option linter.deprecated false

namespace W4
open L6c MLDSA MLDSA.KS MLDSA.KS.Wire MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Host

/-- The verifier of a level. -/
def Imms.v (K : Imms) : Level → Nat
  | .l44 => K.v44
  | .l65 => K.v65
  | .l87 => K.v87

/-- The Keccak helper of a level. -/
def Imms.h (K : Imms) : Level → Nat
  | .l44 => K.h44
  | .l65 => K.h65
  | .l87 => K.h87

theorem v_lt {E : Env3} {K : Imms} (C : W4Code E K) (p : Level) : K.v p < 2^160 := by
  cases p <;> exact C.lt _ (by simp [Imms.all, Imms.v])

theorem h_lt {E : Env3} {K : Imms} (C : W4Code E K) (p : Level) : K.h p < 2^160 := by
  cases p <;> exact C.lt _ (by simp [Imms.all, Imms.h])

/-- The memory of the prologue: the two arrays of addresses. -/
def proMem (E : Env3) (mem : Nat → Nat) (K : Imms) : Nat → Nat := wPro44_mem E mem K

theorem proMem_w (E : Env3) (mem : Nat → Nat) (K : Imms) (C : W4Code E K) :
    wordAt (proMem E mem K) 64 = 544 ∧ wordAt (proMem E mem K) 352 = K.v44 ∧ wordAt (proMem E mem K) 384 = K.v65 ∧
      wordAt (proMem E mem K) 416 = K.v87 ∧ wordAt (proMem E mem K) 448 = K.h44 ∧ wordAt (proMem E mem K) 480 = K.h65 ∧
      wordAt (proMem E mem K) 512 = K.h87 := by
  have a1 := v_lt C .l44; have a2 := v_lt C .l65; have a3 := v_lt C .l87
  have b1 := h_lt C .l44; have b2 := h_lt C .l65; have b3 := h_lt C .l87
  simp only [Imms.v, Imms.h] at a1 a2 a3 b1 b2 b3
  unfold proMem wPro44_mem
  rw [wand160 _ a1, wand160 _ a2, wand160 _ a3, wand160 _ b1, wand160 _ b2, wand160 _ b3]
  refine ⟨?_, ?_, ?_, ?_, ?_, ?_, ?_⟩ <;>
    (repeat rw [wordAt_mstore_ne _ _ _ _ (by decide)]) <;> exact Rec.wordAt_mstore _ _ _ (by omega)

theorem proMem_lt (E : Env3) (mem : Nat → Nat) (K : Imms) (h : ∀ x, mem x < 256) : ∀ x, proMem E mem K x < 256 := by
  unfold proMem wPro44_mem
  repeat (first | exact h | apply Rec.mstore_lt)

theorem sel_bits : ∀ (p : Level) (f : Bool), 64 * Wire.code p + f.toNat < 256 ∧
    wand (64 * Wire.code p + f.toNat) 63 = f.toNat ∧ wshr 6 (64 * Wire.code p + f.toNat) = Wire.code p := by
  intro p f; cases p <;> cases f <;> decide +kernel

/-- The prologue. -/
theorem proRun (E : Env3) (K : Imms) (C : W4Code E K) (p : Level) (f : Bool) (w n sel s0 ret : Nat) (S : List Nat)
    (mem : Nat → Nat) (rds : Nat) (buf : List Nat) (h64 : wordAt mem 64 = 352) (hb : ∀ x, mem x < 256)
    (hn : n ≠ 0) (h0 : (E.toEnv.cd w).toNat = 64 * Wire.code p + f.toNat) (hv : K.v p ≠ 0) :
    ∃ m, Run E ⟨6876, w :: n :: sel :: s0 :: ret :: S, mem, rds⟩ buf
        ⟨7385, s0 :: sel :: (if f then 0x220 else 96) :: f.toNat :: p.l :: p.k :: w :: n :: K.h p :: ret :: K.v p :: S, m, rds⟩ buf ∧
      (∀ x, m x < 256) ∧ wordAt m 64 = (if f then 0xc40 else 0x220) ∧ (f = true → TabOK m) := by
  obtain ⟨g0, g1, g2⟩ := sel_bits p f
  have hbyte : (if 0 < 32 then (cdword E.toEnv.cd w) / 256 ^ (31 - 0) % 256 else 0) = 64 * Wire.code p + f.toNat := by
    rw [if_pos (by decide), cdword_byte0, h0]
  have hnn : (if (if n = 0 then 1 else 0) = 0 then 1 else 0) = 1 := by rw [if_neg hn]; rfl
  obtain ⟨w0, w1, w2, w3, w4, w5, w6⟩ := proMem_w E mem K C
  have hbp := proMem_lt E mem K hb
  have run : Run E ⟨6876, w :: n :: sel :: s0 :: ret :: S, mem, rds⟩ buf
      ⟨if f then 18893 else 7385, s0 :: sel :: 96 :: f.toNat :: p.l :: p.k :: w :: n :: K.h p :: ret :: K.v p :: S,
        proMem E mem K, rds⟩ buf := by
    cases p <;> cases f
    · have s := wPro44 E K C w n sel s0 ret S mem rds buf h64
        (by rw [hbyte, hnn, g2]; decide +kernel)
        (by rw [hbyte, hnn, g2, g1]; show wor (if wordAt (proMem E mem K) 352 = 0 then 1 else 0) _ = 0
            rw [w1, if_neg (show ¬ K.v44 = 0 from hv)]; decide +kernel)
        (by rw [hbyte, g1]; rfl)
      rw [hbyte, hnn, g2, g1] at s
      change Run E _ _ ⟨7385, s0 :: sel :: 96 :: 0 :: 4 :: 4 :: w :: n :: wordAt (proMem E mem K) 448 :: ret ::
        wordAt (proMem E mem K) 352 :: S, proMem E mem K, rds⟩ buf at s
      rw [w1, w4] at s
      exact s
    · have s := wProM44 E K C w n sel s0 ret S mem rds buf h64
        (by rw [hbyte, hnn, g2]; decide +kernel)
        (by rw [hbyte, hnn, g2, g1]; show wor (if wordAt (proMem E mem K) 352 = 0 then 1 else 0) _ = 0
            rw [w1, if_neg (show ¬ K.v44 = 0 from hv)]; decide +kernel)
        (by rw [hbyte, g1]; decide)
      rw [hbyte, hnn, g2, g1] at s
      change Run E _ _ ⟨18893, s0 :: sel :: 96 :: 1 :: 4 :: 4 :: w :: n :: wordAt (proMem E mem K) 448 :: ret ::
        wordAt (proMem E mem K) 352 :: S, proMem E mem K, rds⟩ buf at s
      rw [w1, w4] at s
      exact s
    · have s := wPro65 E K C w n sel s0 ret S mem rds buf h64
        (by rw [hbyte, hnn, g2]; decide +kernel) (by rw [hbyte, hnn, g2]; decide +kernel)
        (by rw [hbyte, hnn, g2, g1]; show wor (if wordAt (proMem E mem K) 384 = 0 then 1 else 0) _ = 0
            rw [w2, if_neg (show ¬ K.v65 = 0 from hv)]; decide +kernel)
        (by rw [hbyte, g1]; rfl)
      rw [hbyte, hnn, g2, g1] at s
      change Run E _ _ ⟨7385, s0 :: sel :: 96 :: 0 :: 5 :: 6 :: w :: n :: wordAt (proMem E mem K) 480 :: ret ::
        wordAt (proMem E mem K) 384 :: S, proMem E mem K, rds⟩ buf at s
      rw [w2, w5] at s
      exact s
    · have s := wProM65 E K C w n sel s0 ret S mem rds buf h64
        (by rw [hbyte, hnn, g2]; decide +kernel) (by rw [hbyte, hnn, g2]; decide +kernel)
        (by rw [hbyte, hnn, g2, g1]; show wor (if wordAt (proMem E mem K) 384 = 0 then 1 else 0) _ = 0
            rw [w2, if_neg (show ¬ K.v65 = 0 from hv)]; decide +kernel)
        (by rw [hbyte, g1]; decide)
      rw [hbyte, hnn, g2, g1] at s
      change Run E _ _ ⟨18893, s0 :: sel :: 96 :: 1 :: 5 :: 6 :: w :: n :: wordAt (proMem E mem K) 480 :: ret ::
        wordAt (proMem E mem K) 384 :: S, proMem E mem K, rds⟩ buf at s
      rw [w2, w5] at s
      exact s
    · have s := wPro87 E K C w n sel s0 ret S mem rds buf h64
        (by rw [hbyte, hnn, g2]; decide +kernel) (by rw [hbyte, hnn, g2]; decide +kernel)
        (by rw [hbyte, hnn, g2]; decide +kernel)
        (by rw [hbyte, hnn, g2, g1]; show wor (if wordAt (proMem E mem K) 416 = 0 then 1 else 0) _ = 0
            rw [w3, if_neg (show ¬ K.v87 = 0 from hv)]; decide +kernel)
        (by rw [hbyte, g1]; rfl)
      rw [hbyte, hnn, g2, g1] at s
      change Run E _ _ ⟨7385, s0 :: sel :: 96 :: 0 :: 7 :: 8 :: w :: n :: wordAt (proMem E mem K) 512 :: ret ::
        wordAt (proMem E mem K) 416 :: S, proMem E mem K, rds⟩ buf at s
      rw [w3, w6] at s
      exact s
    · have s := wProM87 E K C w n sel s0 ret S mem rds buf h64
        (by rw [hbyte, hnn, g2]; decide +kernel) (by rw [hbyte, hnn, g2]; decide +kernel)
        (by rw [hbyte, hnn, g2]; decide +kernel)
        (by rw [hbyte, hnn, g2, g1]; show wor (if wordAt (proMem E mem K) 416 = 0 then 1 else 0) _ = 0
            rw [w3, if_neg (show ¬ K.v87 = 0 from hv)]; decide +kernel)
        (by rw [hbyte, g1]; decide)
      rw [hbyte, hnn, g2, g1] at s
      change Run E _ _ ⟨18893, s0 :: sel :: 96 :: 1 :: 7 :: 8 :: w :: n :: wordAt (proMem E mem K) 512 :: ret ::
        wordAt (proMem E mem K) 416 :: S, proMem E mem K, rds⟩ buf at s
      rw [w3, w6] at s
      exact s
  cases f with
  | false => exact ⟨_, run, hbp, w0, fun h => absurd h (by decide)⟩
  | true =>
    have t := wTbl E K C s0 sel 96 (true.toNat :: p.l :: p.k :: w :: n :: K.h p :: ret :: K.v p :: S) (proMem E mem K) rds buf w0
    rw [wTbl_mem_eq] at t
    exact ⟨_, run_trans run t, L6f.mstores_lt _ _ hbp, tblList_64 _, fun _ => tblList_ok _⟩

end W4
