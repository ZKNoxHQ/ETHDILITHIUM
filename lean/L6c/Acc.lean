/- SPDX-License-Identifier: MIT
   L6c: the words that `derive` writes and the fields it keeps pending.

   The accepted coefficients so far are a list A. Word w (w < |A| / 8) of the polynomial holds
   `packN 32` of the eight coefficients 8w .. 8w + 7 of A (`chunk`), the pending word `acc` holds the last
   |A| mod 8 of them at bits 32t, and `s = 32 (|A| mod 8)`. A group of eight accepted fields is written in one
   word with the pending ones (`word_join`, `acc_join`); one accepted field is OR-ed in (`acc_snoc`). -/
import L6c.Bits

set_option autoImplicit false
set_option linter.deprecated false

namespace L6c
open MLDSA MLDSA.KS MLDSA.KS.Wire

theorem packN_append (w : Nat) : ∀ (A B : List Nat), packN w (A ++ B) = packN w A + 2^(w * A.length) * packN w B
  | [], B => by simp [packN]
  | a :: A, B => by
    have ih := packN_append w A B
    have e1 : packN w (a :: (A ++ B)) = a % 2^w + 2^w * packN w (A ++ B) := rfl
    have e2 : packN w (a :: A) = a % 2^w + 2^w * packN w A := rfl
    rw [List.cons_append, e1, e2, ih, List.length_cons, Nat.mul_succ, Nat.pow_add, Nat.mul_add, Nat.add_assoc,
      ← Nat.mul_assoc (2^w), Nat.mul_comm (2^w) (2^(w * A.length))]

theorem packN_lt (w : Nat) : ∀ (A : List Nat), packN w A < 2^(w * A.length)
  | [] => by simp [packN]
  | a :: A => by
    have ih := packN_lt w A
    have h1 : a % 2^w < 2^w := Nat.mod_lt _ (Nat.two_pow_pos w)
    simp only [packN, List.foldr_cons, List.length_cons] at *
    rw [Nat.mul_succ, Nat.pow_add]
    have : 2^w * (packN w A) + 2^w ≤ 2^w * 2^(w * A.length) := by
      rw [← Nat.mul_succ]
      exact Nat.mul_le_mul_left _ ih
    unfold packN at this
    rw [Nat.mul_comm (2^(w * A.length))]
    omega

theorem packN_take_drop (w k : Nat) (A : List Nat) :
    packN w A = packN w (A.take k) + 2^(w * (A.take k).length) * packN w (A.drop k) := by
  rw [← packN_append, List.take_append_drop]

/-- Coefficients 8w .. 8w + 7. -/
def chunk (A : List Nat) (w : Nat) : List Nat := (A.drop (8 * w)).take 8

/-- The pending coefficients: the last |A| mod 8. -/
def pend (A : List Nat) : List Nat := A.drop (8 * (A.length / 8))

theorem pend_length (A : List Nat) : (pend A).length = A.length % 8 := by
  unfold pend
  rw [List.length_drop]
  omega

/-- The word of a group written with the pending fields: the pending fields, then the first
    8 - m fields of the group (m = |P|). -/
theorem word_join (P g : List Nat) (hP : P.length < 8) (hg : g.length = 8) :
    wor (wshl (32 * P.length) (packN 32 g)) (packN 32 P) % 2^256 = packN 32 (P ++ g.take (8 - P.length)) := by
  have hG := packN_take_drop 32 (8 - P.length) g
  have hlt := packN_lt 32 P
  have ht : (g.take (8 - P.length)).length = 8 - P.length := by rw [List.length_take, hg]; omega
  rw [ht] at hG
  have hlt2 := packN_lt 32 (g.take (8 - P.length))
  rw [ht] at hlt2
  rw [packN_append]
  unfold wor wshl W
  rw [if_pos (by omega)]
  have e : packN 32 g * 2 ^ (32 * P.length) % 2 ^ 256 = 2^(32 * P.length) * packN 32 (g.take (8 - P.length)) := by
    have e0 : (packN 32 (g.take (8 - P.length)) + 2 ^ (32 * (8 - P.length)) * packN 32 (g.drop (8 - P.length)))
        * 2 ^ (32 * P.length) = 2 ^ (32 * P.length) * packN 32 (g.take (8 - P.length))
          + 2^256 * packN 32 (g.drop (8 - P.length)) := by
      rw [Nat.add_mul, Nat.mul_comm (packN 32 (List.take _ _)), Nat.mul_assoc,
        Nat.mul_comm (packN 32 (List.drop _ _)), ← Nat.mul_assoc, ← Nat.pow_add,
        show 32 * (8 - P.length) + 32 * P.length = 256 by omega]
    rw [hG, e0, Nat.add_mul_mod_self_left]
    apply Nat.mod_eq_of_lt
    have : 2 ^ (32 * P.length) * packN 32 (List.take (8 - P.length) g) <
        2 ^ (32 * P.length) * 2 ^ (32 * (8 - P.length)) := Nat.mul_lt_mul_of_pos_left hlt2 (Nat.two_pow_pos _)
    rw [← Nat.pow_add, show 32 * P.length + 32 * (8 - P.length) = 256 by omega] at this
    exact this
  rw [e, Nat.mul_comm (2 ^ (32 * P.length)), ← Nat.shiftLeft_eq, Nat.or_comm,
    Nat.shiftLeft_eq, Nat.mul_comm, or_shift _ _ _ hlt]
  have : packN 32 P + 2 ^ (32 * P.length) * packN 32 (List.take (8 - P.length) g) < 2^256 := by
    have h3 : 2 ^ (32 * P.length) * packN 32 (List.take (8 - P.length) g) + 2 ^ (32 * P.length) ≤
        2 ^ (32 * P.length) * 2 ^ (32 * (8 - P.length)) := by
      rw [← Nat.mul_succ]; exact Nat.mul_le_mul_left _ hlt2
    rw [← Nat.pow_add, show 32 * P.length + 32 * (8 - P.length) = 256 by omega] at h3
    omega
  rw [Nat.mod_eq_of_lt (by omega)]
  omega

/-- The pending word after a group: its last m fields. -/
theorem acc_join (P g : List Nat) (hP : P.length < 8) (hg : g.length = 8) :
    wshr (wsub 256 (32 * P.length)) (packN 32 g) = packN 32 (g.drop (8 - P.length)) := by
  have hG := packN_take_drop 32 (8 - P.length) g
  have ht : (g.take (8 - P.length)).length = 8 - P.length := by rw [List.length_take, hg]; omega
  rw [ht] at hG
  have hlt2 := packN_lt 32 (g.take (8 - P.length))
  rw [ht] at hlt2
  unfold wshr wsub W
  have e : (256 + (2 ^ 256 - 32 * P.length % 2 ^ 256)) % 2 ^ 256 = 32 * (8 - P.length) := by
    rw [Nat.mod_eq_of_lt (show 32 * P.length < 2^256 by omega)]
    omega
  rw [e]
  by_cases h0 : P.length = 0
  · rw [if_neg (by omega), h0, Nat.sub_zero, List.drop_of_length_le (by omega)]
    rfl
  · rw [if_pos (by omega), hG, Nat.add_comm, Nat.mul_add_div (Nat.two_pow_pos _), Nat.div_eq_of_lt hlt2,
      Nat.add_zero]

/-- One accepted field OR-ed into the pending word. -/
theorem acc_snoc (P : List Nat) (f : Nat) (hP : P.length < 8) (hf : f < 2^23) :
    wor (wshl (32 * P.length) f) (packN 32 P) = packN 32 (P ++ [f]) := by
  have hlt := packN_lt 32 P
  rw [packN_append]
  unfold wor wshl W
  rw [if_pos (by omega)]
  have e : f * 2 ^ (32 * P.length) % 2 ^ 256 = 2 ^ (32 * P.length) * f := by
    rw [Nat.mul_comm]
    apply Nat.mod_eq_of_lt
    have : 2 ^ (32 * P.length) * f < 2 ^ (32 * P.length) * 2^23 := Nat.mul_lt_mul_of_pos_left hf (Nat.two_pow_pos _)
    have h2 : 2 ^ (32 * P.length) * 2^23 ≤ 2^256 := by
      rw [← Nat.pow_add]; exact Nat.pow_le_pow_right (by decide) (by omega)
    omega
  rw [e, Nat.or_comm, or_shift _ _ _ hlt]
  simp only [packN, List.foldr_cons, List.foldr_nil, Nat.mul_zero, Nat.add_zero]
  rw [Nat.mod_eq_of_lt (show f < 2^32 by omega)]
  omega

end L6c
