/- SPDX-License-Identifier: MIT
   L23d: from symbolic cells to lanes: an 18-cell run of input bits is the number `bitsV`, and the lanes of a
   window word are its fields (`lane_one`, `lane_three`). -/
import L23d.Win
set_option autoImplicit false

namespace L23d
open MLDSA.KS MLDSA.KS.Evm L21c

/-- The number whose bit t (t < n) is f t. -/
def bitsV (f : Nat → Bool) : Nat → Nat
  | 0 => 0
  | n + 1 => (if f 0 then 1 else 0) + 2 * bitsV (fun t => f (t + 1)) n

theorem bitsV_lt (f : Nat → Bool) : ∀ n, bitsV f n < 2 ^ n
  | 0 => by simp [bitsV]
  | n + 1 => by
    have := bitsV_lt (fun t => f (t + 1)) n
    simp only [bitsV, Nat.pow_succ]
    split <;> omega

theorem bitsV_testBit (f : Nat → Bool) : ∀ n t, (bitsV f n).testBit t = (decide (t < n) && f t)
  | 0, t => by simp [bitsV]
  | n + 1, t => by
    cases t with
    | zero =>
      simp only [bitsV, Nat.testBit_zero]
      cases f 0 <;> simp <;> omega
    | succ t =>
      rw [Nat.testBit_succ]
      have e : (bitsV f (n + 1)) / 2 = bitsV (fun t => f (t + 1)) n := by
        simp only [bitsV]; split <;> omega
      rw [e, bitsV_testBit _ n t]
      simp

/-- The cells of n consecutive input bits from b. -/
def fieldL (b n : Nat) : List Nat := (List.range n).map fun t => b + t + 3

theorem fieldL_succ (b n : Nat) : fieldL b (n + 1) = (b + 3) :: fieldL (b + 1) n := by
  unfold fieldL
  rw [List.range_succ_eq_map, List.map_cons, List.map_map]
  congr 2
  funext t
  simp only [Function.comp, Nat.succ_eq_add_one]
  omega

theorem matchL_field (ρ : Nat → Bool) : ∀ (n b v : Nat), MatchL ρ v (fieldL b n) → v = bitsV (fun t => ρ (b + t)) n
  | 0, b, v, h => by simp only [fieldL, List.range_zero, List.map_nil, MatchL] at h; subst h; rfl
  | n + 1, b, v, h => by
    rw [fieldL_succ] at h
    obtain ⟨h1, h2⟩ := h
    have ih := matchL_field ρ n (b + 1) (v / 2) h2
    simp only [cOK] at h1
    rw [if_neg (by omega), if_neg (by omega), if_neg (by omega), show b + 3 - 3 = b by omega] at h1
    simp only [bitsV, Nat.add_zero]
    have e : (fun t => ρ (b + (t + 1))) = (fun t => ρ (b + 1 + t)) := by funext t; congr 1; omega
    rw [e, ← ih]
    rcases Nat.mod_two_eq_zero_or_one v with hv | hv
    · rw [hv] at h1
      have : ρ b = false := by simpa using h1.symm
      simp only [this, Bool.false_eq_true, ite_false]; omega
    · rw [hv] at h1
      have : ρ b = true := by simpa using h1.symm
      simp only [this, ite_true]; omega

theorem matchL_zeros_inv (ρ : Nat → Bool) : ∀ (n v : Nat), MatchL ρ v (List.replicate n 0) → v = 0
  | 0, v, h => h
  | n + 1, v, ⟨h1, h2⟩ => by
    have := matchL_zeros_inv ρ n (v / 2) h2
    have := bit_of_zero ρ v h1
    omega

theorem matchL_lane (ρ : Nat → Bool) (x : Nat) (L : List Nat) (h : MatchL ρ x L) (l : Nat) :
    MatchL ρ (lane x l) ((L.drop (64 * l)).take 64) := by
  unfold lane
  exact matchL_take ρ 64 _ _ (matchL_drop ρ (64 * l) L x h)

theorem matchL_split (ρ : Nat → Bool) (A B : List Nat) (v : Nat) (h : MatchL ρ v (A ++ B)) :
    MatchL ρ (v % 2 ^ A.length) A ∧ MatchL ρ (v / 2 ^ A.length) B := by
  have h1 := matchL_take ρ A.length _ v h
  have h2 := matchL_drop ρ A.length _ v h
  rw [List.take_left] at h1
  rw [List.drop_left] at h2
  exact ⟨h1, h2⟩

/-- A lane holding one field (18 bits from b) and zeros. -/
theorem lane_one (ρ : Nat → Bool) (x : Nat) (L : List Nat) (h : MatchL ρ x L) (l b : Nat)
    (hL : (L.drop (64 * l)).take 64 = fieldL b 18 ++ List.replicate 46 0) :
    lane x l = bitsV (fun t => ρ (b + t)) 18 := by
  have h1 := matchL_lane ρ x L h l
  rw [hL] at h1
  obtain ⟨a1, a2⟩ := matchL_split ρ _ _ _ h1
  have e1 : (fieldL b 18).length = 18 := by simp [fieldL]
  rw [e1] at a1 a2
  have := matchL_zeros_inv ρ _ _ a2
  rw [← matchL_field ρ 18 b _ a1]
  omega

/-- A lane holding three fields (18 bits from b0, b1, b2 at bits 0, 18, 36) and zeros. -/
theorem lane_three (ρ : Nat → Bool) (x : Nat) (L : List Nat) (h : MatchL ρ x L) (l b0 b1 b2 : Nat)
    (hL : (L.drop (64 * l)).take 64 = fieldL b0 18 ++ (fieldL b1 18 ++ (fieldL b2 18 ++ List.replicate 10 0))) :
    lane x l = bitsV (fun t => ρ (b0 + t)) 18 + 2 ^ 18 * bitsV (fun t => ρ (b1 + t)) 18 +
      2 ^ 36 * bitsV (fun t => ρ (b2 + t)) 18 := by
  have h1 := matchL_lane ρ x L h l
  rw [hL] at h1
  have e1 : ∀ b, (fieldL b 18).length = 18 := fun b => by simp [fieldL]
  obtain ⟨a1, a2⟩ := matchL_split ρ _ _ _ h1
  rw [e1] at a1 a2
  obtain ⟨a3, a4⟩ := matchL_split ρ _ _ _ a2
  rw [e1] at a3 a4
  obtain ⟨a5, a6⟩ := matchL_split ρ _ _ _ a4
  rw [e1] at a5 a6
  have z := matchL_zeros_inv ρ _ _ a6
  rw [← matchL_field ρ 18 b0 _ a1, ← matchL_field ρ 18 b1 _ a3, ← matchL_field ρ 18 b2 _ a5]
  generalize lane x l = v at z ⊢
  rw [Nat.div_div_eq_div_mul, Nat.div_div_eq_div_mul] at z
  rw [Nat.div_div_eq_div_mul] at *
  omega

end L23d
