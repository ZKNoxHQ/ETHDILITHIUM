import Standards.Basic.Lemmas
import Standards.Fips204

/-! High-order and low-order bits and hints (7.4), without Mathlib. -/
namespace Standards.Fips204

theorem mod_val (r : Z q) : (r.val mod q).val = r.val := by have := r.isLt; simp only [val_mod, q] at *; omega

/-- The division at step 3 is exact, and `r₀` is `r mod± 2^d`. -/
theorem Power2Round_spec (r : Z q) : r.val = (Power2Round r).1 * 2 ^ d + (Power2Round r).2 ∧
    -2 ^ (d - 1) < (Power2Round r).2 ∧ (Power2Round r).2 ≤ 2 ^ (d - 1) := by
  have := modPM_spec r.val (2 ^ d)
  simp only [Power2Round, mod_val, d] at *; omega

variable [P : ParameterSet]

/-- `r` is rounded to a multiple of `2γ₂`, except that `q - 1` is replaced by 0 and `r₀` by `r₀ - 1`. -/
theorem Decompose_spec (r : Z q) :
    r.val = HighBits r * (2 * γ₂) + LowBits r ∧ -γ₂ < LowBits r ∧ LowBits r ≤ γ₂ ∧ HighBits r * (2 * γ₂) < q - 1 ∨
    r.val = q + LowBits r ∧ -γ₂ ≤ LowBits r ∧ LowBits r < 0 ∧ HighBits r = 0 := by
  have := r.isLt
  have := modPM_spec r.val (2 * γ₂)
  simp only [HighBits, LowBits, Decompose, mod_val]
  generalize (r.val : Int) mod± (2 * γ₂) = r₀ at *
  rcases P.range.2.2.2.1 with h | h <;> simp only [h, q] at * <;> split <;> omega

theorem Decompose_eq (r : Z q) : Decompose r = (HighBits r, LowBits r) := rfl

omit P in
/-- An element of norm at most `b` is within `b` of 0 or of `q`. -/
theorem norm_Z_le_iff (z : Z q) (b : Nat) : ‖z‖∞ ≤ b ↔ z.val ≤ b ∨ q ≤ z.val + b := by
  have := z.isLt
  have := modPM_spec z.val q
  show (z.val mod± q).natAbs ≤ b ↔ _
  simp only [q] at *; omega

omit P in
private theorem val_add (r z : Z q) : (r + z).val = r.val + z.val ∨ (r + z).val + q = r.val + z.val := by
  have := r.isLt; have := z.isLt; simp only [Fin.val_add, q] at *; omega

/-- A hint moves the high bits to a neighbour modulo `m`, on the side of the low bits. -/
theorem UseHint_true (r : Z q) : let m : Int := ((q - 1) / (2 * γ₂) : Nat)
    UseHint true r = if LowBits r > 0 then (if HighBits r = m - 1 then 0 else HighBits r + 1)
      else if HighBits r = 0 then m - 1 else HighBits r - 1 := by
  have := HighBits_range r
  simp only [UseHint, Decompose_eq, val_mod, bit_one, true_and]
  rcases P.range.2.2.2.1 with h | h <;> simp only [h, q] at * <;> (repeat' split) <;> omega

theorem UseHint_false (r : Z q) : UseHint false r = HighBits r := by simp [UseHint, Decompose_eq]

/-- The hint recovers the high bits of `r + z` from `r`, if `z` is small. -/
theorem UseHint_MakeHint (z r : Z q) (h : ‖z‖∞ ≤ γ₂) : UseHint (MakeHint z r) r = HighBits (r + z) := by
  have := Decompose_spec r; have := Decompose_spec (r + z)
  have := HighBits_range r; have := HighBits_range (r + z)
  have := r.isLt; have := z.isLt
  rw [norm_Z_le_iff] at h
  have := val_add r z
  by_cases e : HighBits r = HighBits (r + z)
  · simp [MakeHint, e, UseHint_false]
  · simp only [MakeHint, ne_eq, e, not_false_eq_true, decide_true, UseHint_true]
    rcases P.range.2.2.2.1 with h | h <;> simp only [h, q] at * <;> (repeat' split) <;> omega

/-- A small change does not alter the high bits if the low bits are not near their bounds. -/
theorem HighBits_add (r s : Z q) (b : Nat) (hs : ‖s‖∞ ≤ b) (hr : ‖LowBits r‖∞ < γ₂ - b) :
    HighBits (r + s) = HighBits r := by
  have := Decompose_spec r; have := Decompose_spec (r + s)
  have := HighBits_range r; have := HighBits_range (r + s)
  have := r.isLt; have := s.isLt
  replace hr : (LowBits r).natAbs < γ₂ - b := hr
  rw [norm_Z_le_iff] at hs
  have := val_add r s
  rcases P.range.2.2.2.1 with h | h <;> simp only [h, q] at * <;> omega

end Standards.Fips204
