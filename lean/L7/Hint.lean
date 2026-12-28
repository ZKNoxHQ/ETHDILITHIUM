/- SPDX-License-Identifier: MIT -/
import L7.Ntt

/-!
# L7.6: Decompose, UseHint (Algorithms 36, 40) and the infinity norm (Section 2.3)
-/

namespace L7

open Standards Standards.Fips204

theorem gamma2_eq (p : MLDSA.Level) : (PS p).γ₂ = p.gamma2 := by cases p <;> rfl

theorem modpm_eq (m : Int) (α : Nat) [NeZero α] : MLDSA.FIPS204.modpm m α = m mod± α := by
  have hα := NeZero.ne α
  have h1 := Int.emod_nonneg m (b := α) (by omega)
  have h2 := Int.emod_lt_of_pos m (b := α) (by omega)
  unfold MLDSA.FIPS204.modpm
  simp only [modPM, Standards.mod, Int.toNat_of_nonneg, *]
  split <;> split <;> omega

theorem decompose_eq (p : MLDSA.Level) (r : Z q) :
    MLDSA.FIPS204.Decompose p (r.val : Int) = Decompose (P := PS p) r := by
  have hr := r.isLt
  simp only [Decompose, ← modpm_eq, Standards.mod, Fin.val_mk]
  simp only [MLDSA.FIPS204.Decompose, gamma2_eq, MLDSA.q, q]
  have h0 : (0 : Int) ≤ ((r.val : Nat) : Int) % ((8380417 : Nat) : Int) := Int.emod_nonneg _ (by decide)
  simp only [Int.toNat_of_nonneg h0, Int.natCast_mul]
  rfl

theorem useHint_eq (p : MLDSA.Level) (h : Bool) (r : Z q) :
    MLDSA.FIPS204.UseHint p h (r.val : Int) = UseHint (P := PS p) (if h then 1 else 0) r := by
  simp only [UseHint, ← decompose_eq]
  unfold MLDSA.FIPS204.UseHint
  simp only [gamma2_eq, Standards.mod, Fin.val_mk, q, MLDSA.q]
  generalize MLDSA.FIPS204.Decompose p (r.val : Int) = d
  obtain ⟨r1, r0⟩ := d
  have hm : 0 < (8380417 - 1) / (2 * p.gamma2) := by cases p <;> decide
  cases h <;> simp only [Bool.false_eq_true, false_and, ite_false, true_and, ite_true]
  · rfl
  · have hm' : (0 : Int) < (((8380417 - 1) / (2 * p.gamma2) : Nat) : Int) := by omega
    rw [Int.toNat_of_nonneg (Int.emod_nonneg _ (by omega)),
      Int.toNat_of_nonneg (Int.emod_nonneg _ (by omega))]

end L7
