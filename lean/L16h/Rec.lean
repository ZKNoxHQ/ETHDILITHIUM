/- SPDX-License-Identifier: MIT
   L16h: the bytes of the record words of the challenge stage (L16d `recW`): byte k of `recW w` is the slot
   `sidx` of byte k of w. -/
import L16h.Slots
import L16d.Stage

set_option autoImplicit false

namespace L16h
open MLDSA MLDSA.KS MLDSA.KS.Evm
open MLDSA.KS.Dec (bt)
open L16d.H (recW)

theorem bt_testBit (k x t : Nat) (hk : k < 32) :
    (bt k x).testBit t = (decide (t < 8) && x.testBit (8 * (31 - k) + t)) := by
  unfold bt
  rw [if_pos hk, show (256 : Nat) = 2 ^ 8 from rfl, ← Nat.pow_mul, Nat.testBit_mod_two_pow, Nat.testBit_div_two_pow,
    Nat.add_comm t]

theorem fc_bit : ∀ p, p < 256 → (0xfcfcfcfcfcfcfcfcfcfcfcfcfcfcfcfcfcfcfcfcfcfcfcfcfcfcfcfcfcfcfcfc : Nat).testBit p = decide (2 ≤ p % 8) := by
  decide +kernel
theorem k3_bit : ∀ p, p < 256 → (0x303030303030303030303030303030303030303030303030303030303030303 : Nat).testBit p = decide (p % 8 < 2) := by
  decide +kernel

theorem sidx_byte : ∀ b, b < 256 → 4 * (b % 64) + 3 - b / 64 = ((b * 2 ^ 2 % 2 ^ 8 &&& 0xfc) ||| (b / 2 ^ 6 &&& 3)) ^^^ 3 := by
  decide +kernel

theorem t252 : ∀ t, t < 8 → Nat.testBit 252 t = decide (2 ≤ t) := by decide
theorem t3 : ∀ t, t < 8 → Nat.testBit 3 t = decide (t < 2) := by decide

theorem bt_recW (w k : Nat) (hk : k < 32) : bt k (recW w) = sidx (bt k w) := by
  unfold sidx
  have hb : bt k w < 256 := by unfold bt; rw [if_pos hk]; exact Nat.mod_lt _ (by decide)
  rw [sidx_byte _ hb]
  apply Nat.eq_of_testBit_eq
  intro t
  rw [bt_testBit _ _ _ hk]
  simp only [Nat.testBit_xor, Nat.testBit_or, Nat.testBit_and, Nat.testBit_mod_two_pow, Nat.testBit_div_two_pow,
    Nat.testBit_mul_two_pow, bt_testBit _ _ _ hk]
  unfold recW wxor wor wand wshl wshr W
  simp only [Nat.testBit_xor, Nat.testBit_or, Nat.testBit_and, Nat.testBit_mod_two_pow, Nat.testBit_div_two_pow,
    Nat.testBit_mul_two_pow, if_pos (show 2 < 256 by decide), if_pos (show 6 < 256 by decide)]
  generalize hm : 8 * (31 - k) = m at *
  have hm8 : m % 8 = 0 := by omega
  have hm2 : m + 8 ≤ 256 := by omega
  by_cases ht : t < 8
  · have hp : m + t < 256 := by omega
    rw [fc_bit _ hp, k3_bit _ hp]
    have e1 : (m + t) % 8 = t := by omega
    rw [e1]
    rw [t252 t ht, t3 t ht]
    have : t = 0 ∨ t = 1 ∨ t = 2 ∨ t = 3 ∨ t = 4 ∨ t = 5 ∨ t = 6 ∨ t = 7 := by omega
    rcases this with rfl | rfl | rfl | rfl | rfl | rfl | rfl | rfl <;>
    simp (config := { decide := true }) [hp,
      show m + 1 + 6 = m + 7 by omega, show m + 2 - 2 = m + 0 by omega, show m + 3 - 2 = m + 1 by omega,
      show m + 4 - 2 = m + 2 by omega, show m + 5 - 2 = m + 3 by omega, show m + 6 - 2 = m + 4 by omega,
      show m + 7 - 2 = m + 5 by omega, show 2 ≤ m + 2 by omega, show 2 ≤ m + 3 by omega, show 2 ≤ m + 4 by omega,
      show 2 ≤ m + 5 by omega, show 2 ≤ m + 6 by omega, show 2 ≤ m + 7 by omega]
  · have h1 : Nat.testBit 252 t = false := Nat.testBit_lt_two_pow (show 252 < 2 ^ t from
      Nat.lt_of_lt_of_le (by decide : 252 < 2 ^ 8) (Nat.pow_le_pow_right (by decide) (by omega)))
    have h2 : Nat.testBit 3 t = false := Nat.testBit_lt_two_pow (show 3 < 2 ^ t from
      Nat.lt_of_lt_of_le (by decide : 3 < 2 ^ 8) (Nat.pow_le_pow_right (by decide) (by omega)))
    simp [ht, h1, h2]

end L16h
