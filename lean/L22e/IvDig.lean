/- SPDX-License-Identifier: MIT
   L22e: the 64-bit digits of a packed dot product of MLDSA.Phase (no bias, no hint): digit i of
   dot (coeffs o) (pack xs) mod 2^256 is the raw product of stream i with an incoming carry in `Carry o`, hence a
   phase (`L21d.K.PhaseLane`) of the residue of the exact inverse weights (`Phase.error_bound`, `Phase.exact_eq`).
   The digit induction follows the private `Phase.digits_eq` without the bias. -/
import MLDSA.Phase
import L21d.Kernels
set_option autoImplicit false

namespace L22e
open MLDSA MLDSA.Phase
open L21d.K (lane PhaseLane)

theorem dot_add_mul (w x y : Four) :
    dot w (x.1 + B * y.1, x.2.1 + B * y.2.1, x.2.2.1 + B * y.2.2.1, x.2.2.2 + B * y.2.2.2) =
      dot w x + B * dot w y := by
  unfold dot
  simp only [Int.mul_add]
  rw [Int.mul_left_comm w.1 B, Int.mul_left_comm w.2.1 B, Int.mul_left_comm w.2.2.1 B,
    Int.mul_left_comm w.2.2.2 B]
  omega

theorem dot_pack_cons (o : Out) (x : Four) (xs : List Four) :
    dot (coeffs o) (pack (x :: xs)) = dot (coeffs o) x + B * dot (coeffs o) (pack xs) := by
  show dot (coeffs o) (_, _, _, _) = _
  exact dot_add_mul _ _ _

/-- The digits of a packed product from an incoming carry k. -/
theorem digits_raw (o : Out) (xs : List Four) (k : Int) (i : Nat) (hi : i < xs.length)
    (hx : ∀ x ∈ xs, Inputs o x) (hk : Carry o k) :
    ∃ k', Carry o k' ∧ digit (dot (coeffs o) (pack xs) + k) i = raw o xs[i] k' % B := by
  induction xs generalizing k i with
  | nil => simp at hi
  | cons x xs ih =>
    have hx0 := hx x (by simp)
    have he : dot (coeffs o) (pack (x :: xs)) + k = raw o x k + B * dot (coeffs o) (pack xs) := by
      rw [dot_pack_cons]; unfold raw; omega
    rw [he]
    cases i with
    | zero =>
      refine ⟨k, hk, ?_⟩
      rw [digit, Int.add_mul_emod_self_left]
      rfl
    | succ i =>
      have hB : B ≠ 0 := by unfold B; decide
      rw [digit, Int.add_mul_ediv_left _ _ hB, Int.add_comm]
      exact ih _ i (by simpa using hi) (fun y hy => hx y (by simp [hy])) (step o x k hx0 hk).1

theorem digit_mod4 (u : Int) (i : Nat) (hi : i < 4) : digit (u % (2 ^ 256)) i = digit u i := by
  have hc : i = 0 ∨ i = 1 ∨ i = 2 ∨ i = 3 := by omega
  rcases hc with rfl | rfl | rfl | rfl <;> simp [digit, B] <;> omega

theorem digit_nat (W l : Nat) : digit (W : Int) l = ((W / 2 ^ (64 * l) % 2 ^ 64 : Nat) : Int) := by
  induction l generalizing W with
  | zero =>
    simp only [digit, B, Nat.mul_zero, Nat.pow_zero, Nat.div_one]
    rfl
  | succ l ih =>
    simp only [digit, B]
    have e : (W : Int) / 18446744073709551616 = ((W / 2 ^ 64 : Nat) : Int) := by
      rw [Int.natCast_ediv]; rfl
    rw [e, ih, Nat.div_div_eq_div_mul, ← Nat.pow_add]
    congr 4
    omega

/-- Lane i of a packed product word. -/
theorem lane_packed (o : Out) (xs : List Four) (hl : xs.length = 4) (hx : ∀ x ∈ xs, Inputs o x)
    (i : Nat) (hi : i < 4) :
    ∃ k, Carry o k ∧ ((lane ((dot (coeffs o) (pack xs) % 2 ^ 256).toNat) i : Nat) : Int) =
      raw o (xs[i]'(by omega)) k % B := by
  obtain ⟨k, hk, hd⟩ := digits_raw o xs 0 i (by omega) hx (carry_zero o)
  refine ⟨k, hk, ?_⟩
  rw [Int.add_zero] at hd
  rw [← hd, ← digit_mod4 _ i hi]
  have h0 : (0 : Int) ≤ dot (coeffs o) (pack xs) % 2 ^ 256 := Int.emod_nonneg _ (by decide)
  have hW := Int.toNat_of_nonneg h0
  generalize (dot (coeffs o) (pack xs) % 2 ^ 256).toNat = W at hW ⊢
  rw [← hW, digit_nat]
  rfl

/-- A raw product digit is a phase of the residue of the weights. -/
theorem phase_raw (o : Out) (x : Four) (k : Int) (hx : Inputs o x) (hk : Carry o k) (n : Nat)
    (hn : (n : Int) = raw o x k % B) : PhaseLane n (residue (dot (weights o) x)) := by
  obtain ⟨he1, he2⟩ := error_bound o x k hx hk
  unfold error at he1 he2
  generalize dot (weights o) x = s at he1 he2
  generalize raw o x k = u at he1 he2 hn
  have hr : ((residue s * 2 ^ 64 / q : Nat) : Int) = (residue s : Int) * B / q := by
    rw [Int.natCast_ediv, Int.natCast_mul]; rfl
  refine ⟨u - B * (s / q) - (residue s : Int) * B / q, he1, Int.le_trans he2 (by decide), ?_⟩
  rw [hr, hn]
  unfold B at *
  omega

/-- The residue of the reduced weights is that of the exact inverse weights. -/
theorem residue_weights (o : Out) (x : Four) : residue (dot (weights o) x) = residue (dot (inverse o) x) := by
  unfold residue; rw [exact_eq]

end L22e
