/- SPDX-License-Identifier: MIT
   L23d: the fields read by `unpack` are the fields `fieldN 18 (fields .l44 sig)` of the base model, and the
   window test `good` is `zGoodNoble`. -/
import L23d.Unpack
import MLDSA.KS.Dec.Link
import L22a.Compose
set_option autoImplicit false

namespace L23d
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm3 L21c L22a

theorem sig_byte (E : Env3) (so idx : Nat) (h : idx < 2304) :
    (((sigAt E so).drop (Level.l44.ct)).take (zBytes .l44)).getD idx 0 = E.toEnv.cd (so + 32 + idx) := by
  have h1 : zBytes .l44 = 2304 := rfl
  have h2 : Level.l44.ct = 32 := rfl
  rw [h1, h2, List.getD_eq_getElem?_getD, List.getElem?_take, if_pos h, List.getElem?_drop]
  unfold sigAt
  rw [List.getElem?_map, List.getElem?_range (by omega)]
  simp only [Option.map_some, Option.getD_some]
  congr 1; omega

theorem fieldN_bit (x i n : Nat) : (fieldN 18 x n).testBit i = (decide (i < 18) && x.testBit (i + 18 * n)) := by
  unfold fieldN
  rw [Nat.testBit_mod_two_pow, Nat.testBit_div_two_pow]

/-- **The link**: field k of row j as read by `unpack` from `so + 31 + 576 j` is field `256 j + k` of `fields`. -/
theorem fieldAt_fields (E : Env3) (so j k : Nat) (hj : j < 4) (hk : k < 256) :
    fieldAt E.toEnv.cd (so + 31 + 576 * j) k = fieldN 18 (fields .l44 (sigAt E so)) (256 * j + k) := by
  apply Nat.eq_of_testBit_eq
  intro i
  rw [fieldN_bit]
  unfold fields
  rw [MLDSA.KS.Dec.little_testBit]
  unfold fieldAt
  by_cases hk' : k < 252
  · rw [if_pos hk']
    unfold Fw
    rw [bitsV_testBit]
    by_cases hi : i < 18
    · simp only [hi, decide_true, Bool.true_and]
      unfold rhoCd
      rw [sig_byte E so ((i + 18 * (256 * j + k)) / 8) (by omega)]
      rw [show so + 31 + 576 * j + 27 * (k / 12) + (8 + 18 * (k % 12) + i) / 8 =
          so + 32 + (i + 18 * (256 * j + k)) / 8 by omega,
        show (8 + 18 * (k % 12) + i) % 8 = (i + 18 * (256 * j + k)) % 8 by omega]
    · simp only [hi, decide_false, Bool.false_and]
  · rw [if_neg hk']
    unfold Ft
    rw [bitsV_testBit]
    by_cases hi : i < 18
    · simp only [hi, decide_true, Bool.true_and]
      unfold rhoCd
      rw [sig_byte E so ((i + 18 * (256 * j + k)) / 8) (by omega)]
      rw [show so + 31 + 576 * j + 566 + (16 + 18 * (k - 252) + i) / 8 =
          so + 32 + (i + 18 * (256 * j + k)) / 8 by omega,
        show (16 + 18 * (k - 252) + i) % 8 = (i + 18 * (256 * j + k)) % 8 by omega]
    · simp only [hi, decide_false, Bool.false_and]

/-- `good` (the contract's test) is `zGoodNoble .l44` on an 18-bit field. -/
theorem good_iff (f : Nat) (hf : f < 2 ^ 18) : good f ↔ zGoodNoble .l44 f = true := by
  rw [← zGood_eq .l44 f (by show f < 2 * 131072; omega)]
  unfold zGoodEvm good
  show _ ↔ decide (78 + 1 ≤ f ∧ f ≤ 2 * 131072 - (78 + 1)) = true
  rw [decide_eq_true_eq]
  try omega

end L23d
