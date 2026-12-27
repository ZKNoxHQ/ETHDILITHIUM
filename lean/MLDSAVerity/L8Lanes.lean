-- SPDX-License-Identifier: MIT
-- Copyright (C) 2026 - ZKNOX
import L8Swar

/-! Kernel-checked replacements for the SAT-based bit-vector decisions in the packed range checks: lane-wise
    reduction of 256-bit additions and subtractions to `Nat` arithmetic, decided by `omega`. -/
namespace L8

theorem toNat_append' {m n : Nat} (x : BitVec m) (y : BitVec n) :
    (x ++ y).toNat = y.toNat + 2^n * x.toNat := by
  rw [BitVec.toNat_append, ← Nat.shiftLeft_add_eq_or_of_lt y.isLt, Nat.shiftLeft_eq]
  rw [Nat.mul_comm, Nat.add_comm]

theorem getLsbD_div {w : Nat} (x : BitVec w) (k : Nat) :
    x.getLsbD k = decide (x.toNat / 2^k % 2 = 1) := by
  rw [← BitVec.testBit_toNat, Nat.testBit_eq_decide_div_mod_eq]

/-- A test against a constant mask is a test of the listed bit positions. -/
theorem forall_mask {w : Nat} (M : BitVec w) (L : List Nat)
    (hM : ∀ k < w, M.getLsbD k = true ↔ k ∈ L) (hL : ∀ k ∈ L, k < w) (P : Nat → Prop) :
    (∀ k < w, M.getLsbD k = true → P k) ↔ ∀ k ∈ L, P k := by
  constructor
  · intro h k hk; exact h k (hL k hk) ((hM k (hL k hk)).mpr hk)
  · intro h k hk hm; exact h k ((hM k hk).mp hm)

theorem and_mask_zero {w : Nat} (z M : BitVec w) (L : List Nat)
    (hM : ∀ k < w, M.getLsbD k = true ↔ k ∈ L) (hL : ∀ k ∈ L, k < w) :
    z &&& M = 0 ↔ ∀ k ∈ L, z.getLsbD k = false := by
  rw [and_eq_zero_iff', forall_mask M L hM hL]

theorem beq_zero_and {w : Nat} (z M : BitVec w) (L : List Nat)
    (hM : ∀ k < w, M.getLsbD k = true ↔ k ∈ L) (hL : ∀ k ∈ L, k < w) :
    (z &&& M == 0) = true ↔ ∀ k ∈ L, z.getLsbD k = false := by
  rw [beq_iff_eq, and_eq_zero_iff', forall_mask M L hM hL]

theorem mod_split (r q n : Nat) (hr : r < 2^64) : (r + 2^64 * q) % 2^(n+64) = r + 2^64 * (q % 2^n) := by
  rw [Nat.pow_add, Nat.mul_comm (2^n), Nat.mod_mul, Nat.add_mul_mod_self_left, Nat.mod_eq_of_lt hr,
    Nat.add_mul_div_left _ _ (Nat.two_pow_pos 64), Nat.div_eq_of_lt hr, Nat.zero_add]

/-- Split a word addition with carry-in at the lowest 64-bit lane. -/
theorem append_add3 {n : Nat} (x1 y1 : BitVec n) (x0 y0 : BitVec 64) (γ : Nat) (hγ : γ ≤ 1) :
    (x1 ++ x0) + (y1 ++ y0) + BitVec.ofNat (n+64) γ =
      (x1 + y1 + BitVec.ofNat n ((x0.toNat + y0.toNat + γ) / 2^64)) ++ (x0 + y0 + BitVec.ofNat 64 γ) := by
  have := x0.isLt; have := y0.isLt
  apply BitVec.eq_of_toNat_eq
  have hM : γ < 2^(n+64) := Nat.lt_of_le_of_lt hγ (Nat.one_lt_two_pow (by omega))
  simp only [toNat_append', BitVec.toNat_add, BitVec.toNat_ofNat, Nat.mod_add_mod, Nat.add_mod_mod,
    Nat.mod_eq_of_lt hM]
  have e1 : x0.toNat + 2^64 * x1.toNat + (y0.toNat + 2^64 * y1.toNat) + γ =
      (x0.toNat + y0.toNat + γ) % 2^64 + 2^64 * (x1.toNat + y1.toNat + (x0.toNat + y0.toNat + γ) / 2^64) := by
    have := Nat.div_add_mod (x0.toNat + y0.toNat + γ) (2^64)
    rw [Nat.mul_add, Nat.mul_add]
    omega
  rw [e1, mod_split _ _ _ (Nat.mod_lt _ (Nat.two_pow_pos 64))]

theorem append_not {n m : Nat} (a1 : BitVec n) (a0 : BitVec m) :
    ~~~(a1 ++ a0) = (~~~a1) ++ (~~~a0) := by
  apply BitVec.eq_of_getLsbD_eq; intro i hi
  simp only [BitVec.getLsbD_not, BitVec.getLsbD_append, hi, decide_true, Bool.true_and]
  split
  · have : i < n + m := hi
    simp [show i < m by omega]
  · simp only [show i - m < n by omega, decide_true, Bool.true_and]

theorem append_xor {n : Nat} (a1 b1 : BitVec n) (a0 b0 : BitVec 64) :
    (a1 ++ a0) ^^^ (b1 ++ b0) = (a1 ^^^ b1) ++ (a0 ^^^ b0) := by
  apply BitVec.eq_of_getLsbD_eq; intro i _
  simp only [BitVec.getLsbD_xor, BitVec.getLsbD_append]
  split <;> rfl

theorem append_and {n : Nat} (a1 b1 : BitVec n) (a0 b0 : BitVec 64) :
    (a1 ++ a0) &&& (b1 ++ b0) = (a1 &&& b1) ++ (a0 &&& b0) := by
  apply BitVec.eq_of_getLsbD_eq; intro i _
  simp only [BitVec.getLsbD_and, BitVec.getLsbD_append]
  split <;> rfl

theorem append_eq_zero' {n m : Nat} (a1 : BitVec n) (a0 : BitVec m) :
    (a1 ++ a0 = 0) ↔ (a1 = 0 ∧ a0 = 0) := by
  constructor
  · intro h
    have e := congrArg BitVec.toNat h
    have z : (0 : BitVec (n + m)).toNat = 0 := rfl
    rw [toNat_append', z] at e
    have h1 : a0.toNat = 0 := by omega
    have h2 : 2^m * a1.toNat = 0 := by omega
    rcases Nat.mul_eq_zero.mp h2 with h3 | h3
    · exact absurd h3 (Nat.pos_iff_ne_zero.mp (Nat.two_pow_pos m))
    · exact ⟨BitVec.eq_of_toNat_eq (by rw [h3]; rfl), BitVec.eq_of_toNat_eq (by rw [h1]; rfl)⟩
  · rintro ⟨rfl, rfl⟩; apply BitVec.eq_of_toNat_eq; simp

theorem append_eq_zero {n : Nat} (a1 : BitVec n) (a0 : BitVec 64) :
    (a1 ++ a0 = 0) ↔ (a1 = 0 ∧ a0 = 0) := append_eq_zero' a1 a0

theorem xor_decide_false (p q : Prop) [Decidable p] [Decidable q] :
    (decide p ^^ decide q) = false ↔ (p ↔ q) := by
  by_cases hp : p <;> by_cases hq : q <;> simp [hp, hq]

theorem and_decide_false (p q : Prop) [Decidable p] [Decidable q] :
    (decide p && decide q) = false ↔ ¬ (p ∧ q) := by
  by_cases hp : p <;> by_cases hq : q <;> simp [hp, hq]

theorem carry_le (x y : BitVec 64) (γ : Nat) (h : γ ≤ 1) : (x.toNat + y.toNat + γ) / 2^64 ≤ 1 := by
  have := x.isLt; have := y.isLt; omega

/-- Lane sums as natural numbers. -/
theorem toNat_add3 (x y : BitVec 64) (γ : Nat) (h : γ ≤ 1) :
    (x + y + BitVec.ofNat 64 γ).toNat = (x.toNat + y.toNat + γ) % 2^64 := by
  rw [BitVec.toNat_add, BitVec.toNat_add, BitVec.toNat_ofNat, Nat.mod_eq_of_lt (by omega : γ < 2^64),
    Nat.mod_add_mod]

theorem toNat_not64 (x : BitVec 64) : (~~~x).toNat = 2^64 - 1 - x.toNat := BitVec.toNat_not

/-- First-violation induction over four lanes, low lane first: `O i` says that the carries
    into lane `i` are the canonical ones. -/
theorem chain4 {E0 E1 E2 E3 W0 W1 W2 W3 O1 O2 O3 : Prop} (h0 : E0 ↔ W0) (h1 : O1 → (E1 ↔ W1))
    (h2 : O2 → (E2 ↔ W2)) (h3 : O3 → (E3 ↔ W3)) (c1 : W0 → O1) (c2 : O1 → W1 → O2)
    (c3 : O2 → W2 → O3) :
    (((E3 ∧ E2) ∧ E1) ∧ E0) ↔ (((W0 ∧ W1) ∧ W2) ∧ W3) := by
  constructor
  · rintro ⟨⟨⟨e3, e2⟩, e1⟩, e0⟩
    have w0 := h0.mp e0; have o1 := c1 w0
    have w1 := (h1 o1).mp e1; have o2 := c2 o1 w1
    have w2 := (h2 o2).mp e2; have o3 := c3 o2 w2
    exact ⟨⟨⟨w0, w1⟩, w2⟩, (h3 o3).mp e3⟩
  · rintro ⟨⟨⟨w0, w1⟩, w2⟩, w3⟩
    have o1 := c1 w0; have o2 := c2 o1 w1; have o3 := c3 o2 w2
    exact ⟨⟨⟨(h3 o3).mpr w3, (h2 o2).mpr w2⟩, (h1 o1).mpr w1⟩, h0.mpr w0⟩

end L8
