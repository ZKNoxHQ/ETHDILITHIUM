/- SPDX-License-Identifier: MIT
   MULMOD by a constant modulo 2^256 - 1 on abstract words.

   A multiplication by 2^s modulo 2^256 - 1 rotates the 256 bits of a word
   by s. `mulmodN c a` adds the rotations of a for the set bits of c, as an
   exact sum (the sum of the upper bounds of the rotations stays below
   2^256 - 1), and returns it: the sum is then the residue itself. Rotated
   copies may overlap: their carries are part of the sum. `astepN` is
   `astepM` (MULMOD modulo 2^244 - 1, BitsM.lean) with this rule for the
   modulus 2^256 - 1, and `arunN_sound` its soundness. The ML-DSA-44
   decoder of DFQ44X2 routes its fields with these rotations. -/
import MLDSA.KS.BitsM

set_option autoImplicit false

namespace MLDSA.KS.Bits
open MLDSA.KS MLDSA.KS.Evm

def N256 : Nat := 2^256 - 1

/-- Rotation by s < 256 of a word. -/
def rotN (s : Nat) (l : AW) : AW := l.drop (256 - s) ++ l.take (256 - s)

theorem rotN_length (s : Nat) (l : AW) (hl : l.length = 256) (hs : s ≤ 256) : (rotN s l).length = 256 := by
  simp only [rotN, List.length_append, List.length_drop, List.length_take, hl]
  omega

theorem rotN_cong (L s : Nat) (hs : s ≤ 256) :
    2^s * L = (L / 2^(256 - s) + 2^s * (L % 2^(256 - s))) + N256 * (L / 2^(256 - s)) := by
  have hp : 2^s * 2^(256 - s) = 2^256 := by rw [← Nat.pow_add]; congr 1; omega
  have hd := Nat.div_add_mod L (2^(256 - s))
  generalize L / 2^(256 - s) = d at *
  generalize L % 2^(256 - s) = r at *
  rw [← hd, Nat.mul_add, ← Nat.mul_assoc, hp]
  generalize 2^s * r = t
  unfold N256
  omega

theorem bv_rotN (σ : Nat → Bool) (s : Nat) (l : AW) (hl : l.length = 256) (hs : s ≤ 256) :
    bv σ (rotN s l) = bv σ l / 2^(256 - s) + 2^s * (bv σ l % 2^(256 - s)) := by
  have hd : (l.drop (256 - s)).length = s := by
    simp only [List.length_drop, hl]; omega
  unfold rotN
  rw [bv_append, hd, bv_drop, bv_take σ (256 - s) l]

/-- The sum of the rotations for the bits below k of c, and the sum of their bounds. -/
def mmAccN (c : Nat) (a : AW) : Nat → AW × Nat
  | 0 => (zerosW 256, 0)
  | k+1 =>
    match mmAccN c a k with
    | (w, u) => if c.testBit k then (addW w (rotN k a), u + ubW (rotN k a)) else (w, u)

theorem mmAccN_inv (σ : Nat → Bool) (c : Nat) (a : AW) (ha : a.length = 256) :
    ∀ k, k ≤ 256 → (mmAccN c a k).2 < 2^256 →
      (mmAccN c a k).1.length = 256 ∧ bv σ (mmAccN c a k).1 ≤ (mmAccN c a k).2 ∧
      ∃ Q, (c % 2^k) * bv σ a = bv σ (mmAccN c a k).1 + N256 * Q := by
  intro k
  induction k with
  | zero =>
    intro _ _
    have e0 : mmAccN c a 0 = (zerosW 256, 0) := rfl
    rw [e0]
    refine ⟨List.length_replicate .., ?_, 0, ?_⟩
    · show bv σ (zerosW 256) ≤ 0
      rw [bv_zeros]; exact Nat.le_refl _
    · show c % 2^0 * _ = bv σ (zerosW 256) + N256 * 0
      rw [bv_zeros, Nat.pow_zero, Nat.mod_one, Nat.zero_mul, Nat.mul_zero]
  | succ k ih =>
    intro hk hu
    have step : mmAccN c a (k+1) = (match mmAccN c a k with
      | (w, u) => if c.testBit k then (addW w (rotN k a), u + ubW (rotN k a)) else (w, u)) := rfl
    rw [step] at hu ⊢
    cases hm : mmAccN c a k with
    | mk w u =>
      rw [hm] at ih hu
      simp only [] at ih hu ⊢
      have hpow : c % 2^(k+1) = c % 2^k + 2^k * (c / 2^k % 2) := Nat.mod_pow_succ
      have htb : c.testBit k = decide (c / 2^k % 2 = 1) := Nat.testBit_eq_decide_div_mod_eq
      by_cases hb : c.testBit k = true
      · rw [if_pos hb] at hu ⊢
        simp only [] at hu ⊢
        obtain ⟨hl, hle, Q, hQ⟩ := ih (by omega) (by omega)
        have hr := rotN_length k a ha (by omega)
        have hb1 := bv_le_ub σ (rotN k a)
        have hadd : bv σ (addW w (rotN k a)) = bv σ w + bv σ (rotN k a) := by
          rw [bv_addW σ w _ hl hr]
          unfold wadd W
          exact Nat.mod_eq_of_lt (by omega)
        refine ⟨addW_length _ _ hl hr, by rw [hadd]; omega, Q + bv σ a / 2^(256 - k), ?_⟩
        have h1 : c / 2^k % 2 = 1 := by rw [htb] at hb; exact of_decide_eq_true hb
        rw [hpow, h1, Nat.mul_one, Nat.add_mul, hQ, hadd, bv_rotN σ k _ ha (by omega),
          rotN_cong (bv σ a) k (by omega), Nat.mul_add]
        omega
      · rw [if_neg hb] at hu ⊢
        simp only [] at hu ⊢
        obtain ⟨hl, hle, Q, hQ⟩ := ih (by omega) hu
        refine ⟨hl, hle, Q, ?_⟩
        have h0 : c / 2^k % 2 = 0 := by
          have : ¬ (c / 2^k % 2 = 1) := by
            intro h; apply hb; rw [htb]; exact decide_eq_true h
          omega
        rw [hpow, h0, Nat.mul_zero, Nat.add_zero, hQ]

/-- (c · a) mod (2^256 - 1): the exact sum of the rotations, when the sum of their bounds stays
    below the modulus. -/
def mulmodN (c : Nat) (a : AW) : Option AW :=
  match mmAccN c a 256 with
  | (w, u) => if c < 2^256 ∧ u < N256 then some w else none

theorem mulmodN_sound (σ : Nat → Bool) (c : Nat) (a r : AW) (x : Nat) (ha : WAg σ a x)
    (h : mulmodN c a = some r) : WAg σ r (wmulmod c x N256) := by
  unfold mulmodN at h
  cases hm : mmAccN c a 256 with
  | mk w u =>
    rw [hm] at h
    simp only [] at h
    by_cases hc : c < 2^256 ∧ u < N256
    · rw [if_pos hc] at h
      cases h
      obtain ⟨hc1, hc2⟩ := hc
      have inv := mmAccN_inv σ c a ha.1 256 (Nat.le_refl _) (by rw [hm]; unfold N256 at hc2; omega)
      rw [hm] at inv
      obtain ⟨hl, hle, Q, hQ⟩ := inv
      simp only [] at hl hle hQ
      refine ⟨hl, ?_⟩
      rw [Nat.mod_eq_of_lt hc1, ← ha.2] at hQ
      unfold wmulmod
      rw [if_neg (by decide), hQ, Nat.add_mul_mod_self_left]
      exact Nat.mod_eq_of_lt (Nat.lt_of_le_of_lt hle hc2)
    · rw [if_neg hc] at h; cases h

/-- `astepM` with MULMOD by a constant modulo 2^256 - 1. -/
def astepN (cdA : Nat → Option AW) (r : AR) (op : Op) : AR :=
  match op, r with
  | .mulmod, .run ⟨a :: b :: n :: st, mem⟩ =>
    if constOf n = some N256 then
      match constOf a with
      | some c => match mulmodN c b with
        | some w => .run ⟨w :: st, mem⟩
        | none => .fail
      | none => .fail
    else astepM cdA r op
  | _, _ => astepM cdA r op

def arunN (cdA : Nat → Option AW) (prog : List Op) (r : AR) : AR := prog.foldl (astepN cdA) r

theorem astepN_sound (σ : Nat → Bool) (cd : Nat → UInt8) (cdA : Nat → Option AW)
    (hcd : ∀ n w, cdA n = some w → WAg σ w (cdword cd n)) (ar : AR) (r : Result) (op : Op)
    (h : RAg σ ar r) : RAg σ (astepN cdA ar op) (step cd r op) := by
  by_cases hop : op = .mulmod
  · subst hop
    match ar, r, h with
    | .fail, r, h => exact astepM_sound σ cd cdA hcd .fail r .mulmod h
    | .ret o, r, h => exact astepM_sound σ cd cdA hcd (.ret o) r .mulmod h
    | .run ⟨st, am⟩, r, h =>
      match st with
      | a :: b :: n :: st =>
        by_cases hn : constOf n = some N256
        · match r, h with
          | .returned _, h => exact h.elim
          | .failed, h => exact h.elim
          | .running ⟨cst, cm⟩, ⟨hs, hm⟩ =>
            match cst, hs with
            | x :: y :: z :: cst, ⟨hax, hby, hnz, hrest⟩ =>
              simp only [astepN, step]
              rw [if_pos hn]
              cases hca : constOf a with
              | none => trivial
              | some c =>
                simp only []
                cases hw : mulmodN c b with
                | none => trivial
                | some w =>
                  simp only []
                  rw [const_eq σ n z N256 hnz hn, const_eq σ a x c hax hca]
                  exact ⟨⟨mulmodN_sound σ c b w y hby hw, hrest⟩, hm⟩
            | [], hs => exact hs.elim
            | [_], hs => exact hs.2.elim
            | [_, _], hs => exact hs.2.2.elim
        · have e : astepN cdA (.run ⟨a :: b :: n :: st, am⟩) .mulmod =
              astepM cdA (.run ⟨a :: b :: n :: st, am⟩) .mulmod := by
            simp only [astepN, if_neg hn]
          rw [e]
          exact astepM_sound σ cd cdA hcd _ r .mulmod h
      | [] => exact astepM_sound σ cd cdA hcd _ r .mulmod h
      | [_] => exact astepM_sound σ cd cdA hcd _ r .mulmod h
      | [_, _] => exact astepM_sound σ cd cdA hcd _ r .mulmod h
  · have e : astepN cdA ar op = astepM cdA ar op := by
      cases op <;> first | (exact absurd rfl hop) | rfl
    rw [e]
    exact astepM_sound σ cd cdA hcd ar r op h

theorem arunN_sound (σ : Nat → Bool) (cd : Nat → UInt8) (cdA : Nat → Option AW)
    (hcd : ∀ n w, cdA n = some w → WAg σ w (cdword cd n)) (prog : List Op) :
    ∀ (ar : AR) (r : Result), RAg σ ar r → RAg σ (arunN cdA prog ar) (run cd prog r) := by
  induction prog with
  | nil => intro ar r h; exact h
  | cons op prog ih =>
    intro ar r h
    exact ih _ _ (astepN_sound σ cd cdA hcd ar r op h)

end MLDSA.KS.Bits
