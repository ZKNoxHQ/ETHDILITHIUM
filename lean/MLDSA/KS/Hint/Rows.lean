/- SPDX-License-Identifier: MIT
   The words of the hint decoder against the bytes of the calldata.

   A row of n ≤ 31 indices that ends at the running count c is read in the
   word loaded at c: its last n bytes. `chainAcc` is the accumulator of the
   chain of one-hot ORs over these bytes, `orRange` the OR of the one-hot
   words of a range of calldata bytes.

   chain_or: the chain over the last n bytes of the word at `off`.
   dec_iff: the order test (`Dec`) on these bytes.
   small_row: a row of at most 31 indices. big_row: a row of 32 to 55
   indices, read in two overlapping words. -/
import MLDSA.KS.Hint.Counts

namespace MLDSA.KS.Hint
open MLDSA MLDSA.KS MLDSA.KS.Evm
open MLDSA.KS.Dec (bt cdword_bt bt_lt)

/-- The accumulator after the last n blocks of the chain: bytes 32 - n, ..., 31 of w. -/
def chainAcc (w : Nat) : Nat → Nat → Nat
  | acc, 0 => acc
  | acc, n + 1 => chainAcc w (wor (wshl (bt (31 - n) w) 1) acc) n

/-- OR of the one-hot words of the calldata bytes a, ..., a + n - 1. -/
def orRange (cd : Nat → UInt8) (a : Nat) : Nat → Nat
  | 0 => 0
  | n + 1 => 2^(cd a).toNat ||| orRange cd (a + 1) n

theorem orRange_bit (cd : Nat → UInt8) (x : Nat) : ∀ (n a : Nat),
    ((orRange cd a n).testBit x = true ↔ ∃ t, a ≤ t ∧ t < a + n ∧ (cd t).toNat = x) := by
  intro n
  induction n with
  | zero => intro a; exact ⟨fun h => absurd h (by simp [orRange]), fun ⟨t, h1, h2, _⟩ => absurd h2 (by omega)⟩
  | succ n ih =>
    intro a
    show (2^(cd a).toNat ||| orRange cd (a + 1) n).testBit x = true ↔ _
    rw [Nat.testBit_or, Bool.or_eq_true, Nat.testBit_two_pow, decide_eq_true_eq, ih (a + 1)]
    constructor
    · rintro (h | ⟨t, h1, h2, h3⟩)
      · exact ⟨a, Nat.le_refl _, by omega, h⟩
      · exact ⟨t, by omega, by omega, h3⟩
    · rintro ⟨t, h1, h2, h3⟩
      by_cases e : t = a
      · subst e; exact Or.inl h3
      · exact Or.inr ⟨t, by omega, by omega, h3⟩

theorem orRange_lt (cd : Nat → UInt8) : ∀ (n a : Nat), orRange cd a n < 2^256 := by
  intro n
  induction n with
  | zero => intro a; exact Nat.two_pow_pos 256
  | succ n ih =>
    intro a
    exact Nat.or_lt_two_pow (Nat.pow_lt_pow_of_lt (by decide) (UInt8.toNat_lt _)) (ih (a + 1))

theorem one_shl (p : Nat) (hp : p < 256) : wshl p 1 = 2^p := by
  show (if p < 256 then (1 * 2^p) % 2^256 else 0) = _
  rw [if_pos hp, Nat.one_mul, Nat.mod_eq_of_lt (Nat.pow_lt_pow_of_lt (by decide) hp)]

/-- The chain over the last n bytes of the calldata word at `off`. -/
theorem chain_or (cd : Nat → UInt8) (off : Nat) : ∀ (n acc : Nat), n ≤ 32 →
    chainAcc (cdword cd off) acc n = acc ||| orRange cd (off + 32 - n) n := by
  intro n
  induction n with
  | zero => intro acc _; exact (Nat.or_zero acc).symm
  | succ n ih =>
    intro acc hn
    show chainAcc (cdword cd off) (wor (wshl (bt (31 - n) (cdword cd off)) 1) acc) n = _
    rw [ih _ (by omega), cdword_bt cd off (31 - n) (by omega), one_shl _ (UInt8.toNat_lt _),
      show off + 32 - (n + 1) = off + (31 - n) by omega]
    show (2^(cd (off + (31 - n))).toNat ||| acc) ||| orRange cd (off + 32 - n) n =
      acc ||| (2^(cd (off + (31 - n))).toNat ||| orRange cd (off + (31 - n) + 1) n)
    rw [show off + (31 - n) + 1 = off + 32 - n by omega, Nat.or_comm (2^(cd (off + (31 - n))).toNat) acc,
      Nat.or_assoc]

theorem lb_bt (w i : Nat) (hi : i ≤ 31) : lb w i = bt (31 - i) w := by
  unfold lb bt
  rw [if_pos (by omega), show 31 - (31 - i) = i by omega]

/-- Strict order of the calldata bytes with indices in [a, b). -/
def RowInc (cd : Nat → UInt8) (a b : Nat) : Prop := ∀ t, a ≤ t → t + 1 < b → (cd t).toNat < (cd (t + 1)).toNat

/-- The order test on the last n bytes of the calldata word at `off`. -/
theorem dec_iff (cd : Nat → UInt8) (off n : Nat) (hn : n ≤ 32) :
    Dec (cdword cd off) (n - 1) ↔ RowInc cd (off + 32 - n) (off + 32) := by
  have key (i : Nat) (hi : i + 1 ≤ 31) :
      (lb (cdword cd off) (i + 1) < lb (cdword cd off) i) ↔ (cd (off + 30 - i)).toNat < (cd (off + 30 - i + 1)).toNat := by
    rw [lb_bt _ _ hi, lb_bt _ _ (by omega), cdword_bt cd off _ (by omega), cdword_bt cd off _ (by omega),
      show off + (31 - (i + 1)) = off + 30 - i by omega, show off + (31 - i) = off + 30 - i + 1 by omega]
  constructor
  · intro h t h1 h2
    have := (key (off + 30 - t) (by omega)).mp (h (off + 30 - t) (by omega))
    rw [show off + 30 - (off + 30 - t) = t by omega] at this
    exact this
  · intro h i hi
    exact (key i (by omega)).mpr (h (off + 30 - i) (by omega) (by omega))

/-- A row of d ≤ 31 indices that ends at the count c. -/
theorem small_row (cd : Nat → UInt8) (c d : Nat) (hd : d ≤ 31) (hdc : d ≤ c) :
    (Dec (cdword cd c) (d - 1) ↔ RowInc cd (32 + (c - d)) (32 + c)) ∧
    chainAcc (cdword cd c) 0 d = orRange cd (32 + (c - d)) d := by
  constructor
  · rw [dec_iff cd c d (by omega), show c + 32 - d = 32 + (c - d) by omega, show c + 32 = 32 + c by omega]
  · rw [chain_or cd c d 0 (by omega), Nat.zero_or, show c + 32 - d = 32 + (c - d) by omega]

/-- A row of 32 ≤ d ≤ 55 indices: its last 31 indices in the word at c, its first d - 30 in the word
    at c - 30. The index d - 31 is in both. -/
theorem big_row (cd : Nat → UInt8) (c d : Nat) (hd : 32 ≤ d) (hd55 : d ≤ 55) (hdc : d ≤ c) :
    ((Dec (cdword cd c) 30 ∧ Dec (cdword cd (c - 30)) (d - 31)) ↔ RowInc cd (32 + (c - d)) (32 + c)) ∧
    wor (chainAcc (cdword cd (c - 30)) 0 (d - 30)) (wor (chainAcc (cdword cd c) 0 31) 0) =
      orRange cd (32 + (c - d)) d := by
  constructor
  · have e1 := dec_iff cd c 31 (by omega)
    have e2 := dec_iff cd (c - 30) (d - 30) (by omega)
    rw [show 31 - 1 = 30 from rfl] at e1
    rw [show d - 30 - 1 = d - 31 by omega] at e2
    rw [e1, e2]
    constructor
    · rintro ⟨h1, h2⟩ t ht1 ht2
      by_cases hc : t ≤ c
      · exact h2 t (by omega) (by omega)
      · exact h1 t (by omega) (by omega)
    · intro h
      exact ⟨fun t ht1 ht2 => h t (by omega) (by omega), fun t ht1 ht2 => h t (by omega) (by omega)⟩
  · rw [chain_or cd (c - 30) (d - 30) 0 (by omega), chain_or cd c 31 0 (by omega), Nat.zero_or, Nat.zero_or]
    show orRange cd (c - 30 + 32 - (d - 30)) (d - 30) ||| (orRange cd (c + 32 - 31) 31 ||| 0) = _
    rw [Nat.or_zero]
    apply Nat.eq_of_testBit_eq
    intro x
    apply Bool.eq_iff_iff.mpr
    rw [Nat.testBit_or, Bool.or_eq_true, orRange_bit, orRange_bit, orRange_bit]
    constructor
    · rintro (⟨t, h1, h2, h3⟩ | ⟨t, h1, h2, h3⟩)
      · exact ⟨t, by omega, by omega, h3⟩
      · exact ⟨t, by omega, by omega, h3⟩
    · rintro ⟨t, h1, h2, h3⟩
      by_cases hc : t ≤ c
      · exact Or.inl ⟨t, by omega, by omega, h3⟩
      · exact Or.inr ⟨t, by omega, by omega, h3⟩

end MLDSA.KS.Hint
