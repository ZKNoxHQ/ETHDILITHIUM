/- SPDX-License-Identifier: MIT
   L23c: the order test of the row helper of `_parseHintCalldata44`.

   For the 32-byte word x loaded at j (the row is its low n bytes, 1 ≤ n ≤ 32) the helper computes
     err = not(x xor ((x - (x >> 8) - ones) xor (x >> 8))) and not(~0 << 8n) and 0x0101..0100
   (`errW x n`). `not_eq_XW`: the first factor is the word `XW x` of the key-specific hint decoder
   (MLDSA/KS/Hint/Carry.lean, x - y - ones is the complement of KH + y - x). `errW_zero`: err = 0 exactly
   when the low n bytes of x decrease strictly from the least significant one (`Dec x (n - 1)`), by
   `flags_dec`. -/
import MLDSA.KS.Hint.Rows
set_option autoImplicit false

namespace L23c
open MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Hint

theorem testBit_not256' (x i : Nat) (hx : x < 2 ^ 256) :
    (2 ^ 256 - 1 - x).testBit i = (decide (i < 256) && !x.testBit i) := by
  have := BitVec.toNat_not (x := BitVec.ofNat 256 x)
  rw [BitVec.toNat_ofNat, Nat.mod_eq_of_lt hx] at this
  rw [← this, ← BitVec.getLsbD, BitVec.getLsbD_not, BitVec.getLsbD_ofNat]
  by_cases hi : i < 256 <;> simp [hi]

theorem testBit_ge256 (x i : Nat) (hx : x < 2 ^ 256) (hi : 256 ≤ i) : x.testBit i = false :=
  Nat.testBit_lt_two_pow (Nat.lt_of_lt_of_le hx (Nat.pow_le_pow_right (by decide) hi))

theorem kh_lit : KH = 0x101010101010101010101010101010101010101010101010101010101010100 := by decide

/-- The order word of the helper. -/
def errW (x n : Nat) : Nat :=
  wand (wand (2^256 - 1 - (wxor x (wxor (wadd (wsub x (wshr 8 x))
      0xfefefefefefefefefefefefefefefefefefefefefefefefefefefefefefefeff) (wshr 8 x))))
    (2^256 - 1 - (wshl (wshl 3 n) 0xffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffff)))
    0x101010101010101010101010101010101010101010101010101010101010100

theorem wadd_lt (a b : Nat) : wadd a b < 2 ^ 256 := Nat.mod_lt _ (by decide)
theorem wsub_lt (a b : Nat) : wsub a b < 2 ^ 256 := Nat.mod_lt _ (by decide)

theorem xor_lt256 (a b : Nat) (ha : a < 2 ^ 256) (hb : b < 2 ^ 256) : a ^^^ b < 2 ^ 256 :=
  Nat.xor_lt_two_pow ha hb

/-- The complement identity: x - y - ones = not (KH + y - x) modulo 2^256. -/
theorem sub_compl (x : Nat) (hx : x < 2 ^ 256) :
    wadd (wsub x (wshr 8 x)) 0xfefefefefefefefefefefefefefefefefefefefefefefefefefefefefefefeff +
      wadd KH (wsub (wshr 8 x) x) = 2 ^ 256 - 1 := by
  rw [kh_lit]
  have hy : wshr 8 x = x / 256 := by show (if 8 < 256 then x / 2^8 else 0) = _; rw [if_pos (by decide)]
  rw [hy]
  have h1 : x / 256 ≤ x := Nat.div_le_self _ _
  unfold wadd wsub W
  omega

theorem not_eq_XW (x : Nat) (hx : x < 2 ^ 256) :
    2^256 - 1 - (wxor x (wxor (wadd (wsub x (wshr 8 x))
      0xfefefefefefefefefefefefefefefefefefefefefefefefefefefefefefefeff) (wshr 8 x))) = XW x := by
  have hc := sub_compl x hx
  generalize hA : wadd (wsub x (wshr 8 x)) 0xfefefefefefefefefefefefefefefefefefefefefefefefefefefefefefefeff = A at hc
  have hAl : A < 2 ^ 256 := hA ▸ wadd_lt _ _
  have hB : wadd KH (wsub (wshr 8 x) x) < 2 ^ 256 := wadd_lt _ _
  have hy : wshr 8 x < 2 ^ 256 := by
    show (if 8 < 256 then x / 2^8 else 0) < _; rw [if_pos (by decide)]; exact Nat.lt_of_le_of_lt (Nat.div_le_self _ _) hx
  have hA' : A = 2 ^ 256 - 1 - wadd KH (wsub (wshr 8 x) x) := by omega
  unfold XW
  generalize wadd KH (wsub (wshr 8 x) x) = B at hA' hB
  generalize wshr 8 x = y at hy
  subst hA'
  have hxor : wxor x (wxor (2 ^ 256 - 1 - B) y) < 2 ^ 256 :=
    xor_lt256 _ _ hx (xor_lt256 _ _ (by omega) hy)
  apply Nat.eq_of_testBit_eq
  intro i
  rw [testBit_not256' _ _ hxor]
  by_cases hi : i < 256
  · simp only [wxor, Nat.testBit_xor, testBit_not256' _ _ hB, hi, decide_true, Bool.true_and]
    cases x.testBit i <;> cases B.testBit i <;> cases y.testBit i <;> rfl
  · rw [decide_eq_false hi, Bool.false_and]
    exact (testBit_ge256 _ _ (xor_lt256 _ _ (xor_lt256 _ _ hB hy) hx) (by omega)).symm

theorem lowmask_bit (n i : Nat) (hn : n ≤ 32) :
    (2^256 - 1 - (wshl (wshl 3 n) 0xffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffff)).testBit i =
      decide (i < 8 * n) := by
  have h3 : wshl 3 n = 8 * n := by
    show (if 3 < 256 then (n * 2^3) % 2^256 else 0) = _; rw [if_pos (by decide)]; omega
  rw [h3]
  have hl : wshl (8 * n) 0xffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffff < 2 ^ 256 := by
    unfold wshl; split
    · exact Nat.mod_lt _ (by decide)
    · decide
  rw [testBit_not256' _ _ hl]
  by_cases h : 8 * n < 256
  · have e : wshl (8 * n) 0xffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffff =
        (2 ^ 256 - 1) * 2 ^ (8 * n) % 2 ^ 256 := by
      show (if 8 * n < 256 then _ else 0) = _; rw [if_pos h]; rfl
    rw [e, Nat.testBit_mod_two_pow, ← Nat.shiftLeft_eq, Nat.testBit_shiftLeft, Nat.testBit_two_pow_sub_one]
    by_cases hi : i < 256
    · by_cases hj : i < 8 * n
      · simp [hi, hj]
      · simp [hi, hj]; omega
    · simp [hi]; omega
  · have e : wshl (8 * n) 0xffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffff = 0 := by
      show (if 8 * n < 256 then _ else 0) = _; rw [if_neg h]
    rw [e, Nat.zero_testBit]
    by_cases hi : i < 256 <;> simp [hi] <;> omega

/-- The order test of the helper: zero exactly when the low n bytes decrease strictly. -/
theorem errW_zero (x n : Nat) (hx : x < 2 ^ 256) (h1 : 1 ≤ n) (hn : n ≤ 32) : errW x n = 0 ↔ Dec x (n - 1) := by
  rw [← (flags_dec x hx (n - 1) (by omega)).1]
  unfold errW
  rw [not_eq_XW x hx, ← kh_lit]
  constructor
  · intro h i hi1 hi2
    have := congrArg (fun z => Nat.testBit z (8 * i)) h
    simp only [wand, Nat.testBit_and, lowmask_bit n _ hn, kh_bit _ (show 8 * i < 256 by omega), Nat.zero_testBit] at this
    have d1 : decide (8 * i < 8 * n) = true := decide_eq_true (by omega)
    have d2 : decide (8 * i % 8 = 0 ∧ 8 ≤ 8 * i) = true := decide_eq_true ⟨by omega, by omega⟩
    rw [d1, d2, Bool.and_true, Bool.and_true] at this
    exact this
  · intro h
    apply Nat.eq_of_testBit_eq
    intro t
    simp only [wand, Nat.testBit_and, lowmask_bit n _ hn, Nat.zero_testBit]
    by_cases ht : t < 256
    · rw [kh_bit t ht]
      by_cases c : t % 8 = 0 ∧ 8 ≤ t ∧ t < 8 * n
      · have := h (t / 8) (by omega) (by omega)
        rw [show 8 * (t / 8) = t by omega] at this
        rw [this, Bool.false_and, Bool.false_and]
      · by_cases c2 : t < 8 * n
        · rw [decide_eq_true c2, decide_eq_false (by omega), Bool.and_false]
        · rw [decide_eq_false c2, Bool.and_false, Bool.false_and]
    · rw [decide_eq_false (by omega : ¬ t < 8 * n), Bool.and_false, Bool.false_and]

end L23c
