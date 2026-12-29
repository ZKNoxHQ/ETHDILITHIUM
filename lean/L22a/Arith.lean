/- SPDX-License-Identifier: MIT
   L22a: word arithmetic for the offsets of mPrime (kept in a file with few imports: the same proofs blow up in
   memory under the imports of L22a/Front.lean). -/
import MLDSA.KS.Arith
set_option autoImplicit false

namespace L22a
open MLDSA.KS

theorem wand_mask (x : Nat) (hx : x < 2 ^ 256) :
    wand x 0xffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffe0 = x / 32 * 32 := by
  unfold wand
  have hm : (0xffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffe0 : Nat) = (2 ^ 251 - 1) <<< 5 := by
    decide
  have hx' : x / 32 * 32 = (x >>> 5) <<< 5 := by
    rw [Nat.shiftLeft_eq, Nat.shiftRight_eq_div_pow]
  rw [hm, hx']
  apply Nat.eq_of_testBit_eq
  intro i
  rw [Nat.testBit_and, Nat.testBit_shiftLeft, Nat.testBit_shiftLeft, Nat.testBit_shiftRight,
    Nat.testBit_two_pow_sub_one]
  by_cases h5 : 5 ≤ i
  · by_cases h256 : i < 256
    · simp [h5, show i - 5 < 251 by omega, show 5 + (i - 5) = i by omega]
    · have : x.testBit i = false := Nat.testBit_lt_two_pow (Nat.lt_of_lt_of_le hx (Nat.pow_le_pow_right (by decide) (by omega)))
      simp [h5, show ¬ (i - 5 < 251) by omega, show 5 + (i - 5) = i by omega, this]
  · simp [h5]

theorem wsub_s (a b : Nat) (h1 : b ≤ a) (h2 : a < 2 ^ 64) : wsub a b = a - b := by
  unfold wsub W
  have hb : b % 2 ^ 256 = b := Nat.mod_eq_of_lt (by omega)
  rw [hb, show a + (2 ^ 256 - b) = (a - b) + 2 ^ 256 by omega, Nat.add_mod_right, Nat.mod_eq_of_lt (by omega)]

theorem wadd_s (a b : Nat) (h : a + b < 2 ^ 64) : wadd a b = a + b := by
  unfold wadd W; exact Nat.mod_eq_of_lt (by omega)

/-- The byte that `mstore(0x5d21, shl(248, |ctx|))` (masked) leaves at 0x5d21, for every |ctx| < 256. -/
theorem wbyte_tab : ∀ c, c < 256 →
    wand (wand (wshl 248 c) 0xff00000000000000000000000000000000000000000000000000000000000000)
      0xff00000000000000000000000000000000000000000000000000000000000000 / 256 ^ 31 % 256 = c := by
  decide +kernel

end L22a
