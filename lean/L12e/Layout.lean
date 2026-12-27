/- SPDX-License-Identifier: MIT
   L12e: the layout of the 3080 bytes returned by the generic forward kernel, read as the matrix kernel reads them.

   `fwdOut_word`: the 32-byte word at offset 48 n + 24 o of `fwdOut y` (n < 64, o < 2) holds, in its low 192 bits,
   y (4 n + o) + y (4 n + 2 + o) · 2^64: the lane layout of L12b's `MatrixIn65.zw` (Z j (4 n + o) +
   Z j (4 n + 2 + o) · 2^64), for coefficients below 2^64. -/
import L12e.Run

set_option autoImplicit false

namespace L12e
open MLDSA MLDSA.KS MLDSA.KS.Evm

theorem win8 (f : Nat → Nat) (a Y : Nat) (h : ∀ j, j < 8 → f (a + j) = Y / 256 ^ (7 - j) % 256) :
    wordN 8 f a = Y % 2^64 := by
  rw [wordN_congr 8 f (mstore (fun _ => 0) a (Y * 256 ^ 24)) a (fun j hj => by
    rw [h j hj]
    show _ = (if a ≤ a + j ∧ a + j < a + 32 then _ else _)
    rw [if_pos (by omega), show a + 31 - (a + j) = 24 + (7 - j) by omega, Nat.pow_add,
      Nat.mul_comm (256 ^ 24) (256 ^ (7 - j)), Nat.mul_div_mul_right _ _ (Nat.pow_pos (by decide))])]
  rw [wordN_mstore_in 8 _ a _ a (Nat.le_refl _) (by omega), show a + 32 - a - 8 = 24 by omega,
    Nat.mul_div_cancel _ (Nat.pow_pos (by decide))]

theorem fwdOut_getD (y : Nat → Nat) (i : Nat) (hi : i < 3080) :
    (fwdOut y).getD i 0 = match slotOf i with
      | some k => y k / 256 ^ (outPos k + 7 - i) % 256
      | none => 0 := by
  unfold fwdOut
  rw [List.getD_eq_getElem?_getD, List.getElem?_map, List.getElem?_range hi]
  rfl

/-- Bytes [a, a + 8) of `fwdOut y` are coefficient k. -/
theorem win_coef (y : Nat → Nat) (k a : Nat) (ha : a + 8 ≤ 3080) (hk : ∀ j, j < 8 → slotOf (a + j) = some k)
    (hp : outPos k = a) : wordN 8 (fun x => (fwdOut y).getD x 0) a = y k % 2^64 := by
  apply win8
  intro j hj
  show (fwdOut y).getD (a + j) 0 = _
  rw [fwdOut_getD y (a + j) (by omega), hk j hj]
  simp only []
  rw [hp, show a + 7 - (a + j) = 7 - j by omega]

/-- Bytes [a, a + 8) of `fwdOut y` are zero. -/
theorem win_zero (y : Nat → Nat) (a : Nat) (ha : a + 8 ≤ 3080) (hk : ∀ j, j < 8 → slotOf (a + j) = none) :
    wordN 8 (fun x => (fwdOut y).getD x 0) a = 0 := by
  have := win8 (fun x => (fwdOut y).getD x 0) a 0 (fun j hj => by
    show (fwdOut y).getD (a + j) 0 = _
    rw [fwdOut_getD y (a + j) (by omega), hk j hj]; simp)
  simpa using this

theorem slotOf_c0 (n j : Nat) (hj : j < 8) : slotOf (48 * n + 24 + j) = some (4 * n) := by
  unfold slotOf
  rw [if_neg (by omega), if_pos (by omega)]; congr 1; omega

theorem slotOf_c1 (n j : Nat) (hj : j < 8) : slotOf (48 * n + 48 + j) = some (4 * n + 1) := by
  unfold slotOf
  rw [if_neg (by omega), if_neg (by omega), if_neg (by omega), if_pos (by omega)]; congr 1; omega

theorem slotOf_c2 (n j : Nat) (hj : j < 8) : slotOf (48 * n + 16 + j) = some (4 * n + 2) := by
  unfold slotOf
  rw [if_pos (by omega)]; congr 1; omega

theorem slotOf_c3 (n j : Nat) (hj : j < 8) : slotOf (48 * n + 40 + j) = some (4 * n + 3) := by
  unfold slotOf
  rw [if_neg (by omega), if_neg (by omega), if_pos (by omega)]; congr 1; omega

theorem slotOf_z0 (n j : Nat) (hj : j < 8) : slotOf (48 * n + 8 + j) = none := by
  unfold slotOf
  rw [if_neg (by omega), if_neg (by omega), if_neg (by omega), if_neg (by omega)]

theorem slotOf_z1 (n j : Nat) (hj : j < 8) : slotOf (48 * n + 32 + j) = none := by
  unfold slotOf
  rw [if_neg (by omega), if_neg (by omega), if_neg (by omega), if_neg (by omega)]

theorem outPos_0 (n : Nat) : outPos (4 * n) = 48 * n + 24 := by
  unfold outPos; rw [show 4 * n / 4 = n by omega, show 4 * n % 4 = 0 by omega]; rfl
theorem outPos_1 (n : Nat) : outPos (4 * n + 1) = 48 * n + 48 := by
  unfold outPos; rw [show (4 * n + 1) / 4 = n by omega, show (4 * n + 1) % 4 = 1 by omega]; rfl
theorem outPos_2 (n : Nat) : outPos (4 * n + 2) = 48 * n + 16 := by
  unfold outPos; rw [show (4 * n + 2) / 4 = n by omega, show (4 * n + 2) % 4 = 2 by omega]; rfl
theorem outPos_3 (n : Nat) : outPos (4 * n + 3) = 48 * n + 40 := by
  unfold outPos; rw [show (4 * n + 3) / 4 = n by omega, show (4 * n + 3) % 4 = 3 by omega]; rfl

/-- **The matrix kernel's view of the returned bytes.** -/
theorem fwdOut_word (y : Nat → Nat) (hy : ∀ k, k < 256 → y k < 2^64) (n o : Nat) (hn : n < 64) (ho : o < 2) :
    wordN 32 (fun x => (fwdOut y).getD x 0) (48 * n + 24 * o) % 2^192 = y (4 * n + o) + y (4 * n + 2 + o) * 2^64 := by
  let f := fun x => (fwdOut y).getD x 0
  have s1 := wordN_add 8 24 f (48 * n + 24 * o)
  have s2 := wordN_add 8 16 f (48 * n + 24 * o + 8)
  have s3 := wordN_add 8 8 f (48 * n + 24 * o + 8 + 8)
  have hA := hy (4 * n + o) (by omega)
  have hB := hy (4 * n + 2 + o) (by omega)
  -- the three 8-byte windows of the low 192 bits
  have w1 : wordN 8 f (48 * n + 24 * o + 8) = 0 := by
    apply win_zero y _ (by omega)
    intro j hj
    rcases (show o = 0 ∨ o = 1 by omega) with rfl | rfl
    · rw [show 48 * n + 24 * 0 + 8 + j = 48 * n + 8 + j by omega]; exact slotOf_z0 n j hj
    · rw [show 48 * n + 24 * 1 + 8 + j = 48 * n + 32 + j by omega]; exact slotOf_z1 n j hj
  have w2 : wordN 8 f (48 * n + 24 * o + 8 + 8) = y (4 * n + 2 + o) := by
    rw [← Nat.mod_eq_of_lt hB]
    rcases (show o = 0 ∨ o = 1 by omega) with rfl | rfl
    · apply win_coef y _ _ (by omega) (fun j hj => by
        rw [show 48 * n + 24 * 0 + 8 + 8 + j = 48 * n + 16 + j by omega]; exact slotOf_c2 n j hj)
      rw [outPos_2]
    · apply win_coef y _ _ (by omega) (fun j hj => by
        rw [show 48 * n + 24 * 1 + 8 + 8 + j = 48 * n + 40 + j by omega, show 4 * n + 2 + 1 = 4 * n + 3 by omega]
        exact slotOf_c3 n j hj)
      rw [show 4 * n + 2 + 1 = 4 * n + 3 by omega, outPos_3]
  have w3 : wordN 8 f (48 * n + 24 * o + 8 + 8 + 8) = y (4 * n + o) := by
    rw [← Nat.mod_eq_of_lt hA]
    rcases (show o = 0 ∨ o = 1 by omega) with rfl | rfl
    · apply win_coef y _ _ (by omega) (fun j hj => by
        rw [show 48 * n + 24 * 0 + 8 + 8 + 8 + j = 48 * n + 24 + j by omega, show 4 * n + 0 = 4 * n by omega]
        exact slotOf_c0 n j hj)
      rw [show 4 * n + 0 = 4 * n by omega, outPos_0]
    · apply win_coef y _ _ (by omega) (fun j hj => by
        rw [show 48 * n + 24 * 1 + 8 + 8 + 8 + j = 48 * n + 48 + j by omega]; exact slotOf_c1 n j hj)
      rw [outPos_1]
  have h24 : wordN 24 f (48 * n + 24 * o + 8) = y (4 * n + 2 + o) * 2^64 + y (4 * n + o) := by
    rw [show (24 : Nat) = 8 + 16 from rfl, s2, w1, show (16 : Nat) = 8 + 8 from rfl, s3, w2, w3]
    simp
  rw [show (32 : Nat) = 8 + 24 from rfl, s1, h24]
  have hlt : y (4 * n + 2 + o) * 2^64 + y (4 * n + o) < 2^192 := by
    have : y (4 * n + 2 + o) * 2^64 ≤ (2^64 - 1) * 2^64 := Nat.mul_le_mul_right _ (by omega)
    omega
  rw [show (256 : Nat) ^ 24 = 2^192 by decide, Nat.mul_add_mod_of_lt hlt]
  omega

end L12e
