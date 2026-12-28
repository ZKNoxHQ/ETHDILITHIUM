/- SPDX-License-Identifier: MIT
   The ML-DSA-44 stage against Noble: the folded byte of coefficient k is
   hintNoble .l44 of Noble's scaled inverse coefficient k (colWord_hint at
   level 44, resid_eq), and the 192 bytes [0, 192) the stage writes are
   Noble's w1 encoding emitLE 192 (packN 6 ...) of the row. -/
import L5b.Stage44
import L5b.Trans44
import MLDSA.KS.Inv.Row

set_option autoImplicit false

namespace MLDSA.KS.L5b
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Inv

/-! The cell of the 44 kernel is the cell of Phase.fromDigit .l44. -/

theorem digit_lane (W l : Nat) : (Phase.digit (W : Int) l).toNat = W / 2 ^ (64 * l) % 2 ^ 64 := by
  have hd : ∀ (W l : Nat), Phase.digit (W : Int) l = ((W / 2 ^ (64 * l) % 2 ^ 64 : Nat) : Int) := by
    intro W l
    induction l generalizing W with
    | zero =>
      simp only [Phase.digit, Phase.B, Nat.mul_zero, Nat.pow_zero, Nat.div_one]
      rfl
    | succ l ih =>
      simp only [Phase.digit, Phase.B]
      have e : (W : Int) / 18446744073709551616 = ((W / 2 ^ 64 : Nat) : Int) := by
        rw [Int.natCast_ediv]; rfl
      rw [e, ih, Nat.div_div_eq_div_mul, ← Nat.pow_add]
      congr 4
      omega
  rw [hd, Int.toNat_natCast]

theorem cell44 (W l : Nat) (h : Bool) : Phase.fromDigit .l44 (Phase.digit (W : Int) l) h = correctCell 44 (qL W l) h := by
  unfold Phase.fromDigit qL
  simp only [Level.m, if_true]
  rw [digit_lane, show (4294967296 : Nat) = 2 ^ 32 by decide, Nat.pow_add, ← Nat.div_div_eq_div_mul,
    show (2 : Nat) ^ 64 = 2 ^ 32 * 2 ^ 32 by decide, Nat.mod_mul_right_div_self, Nat.mul_comm 88]

theorem fold_cell (cell : Nat) (h : Bool) : fold44 (((if h then 1 else 0) ^^^ cell) + 1) = correctCell 44 cell h := by
  have e : (if h then 1 else 0) ^^^ cell = cell ^^^ h.toNat := by cases h <;> simp [Nat.xor_comm]
  rw [e]
  unfold fold44 correctCell
  simp only [if_true]

/-! Positions. -/

theorem kOf_slot : ∀ c, c < 8 → kOf (slotT c / 8) = c := by decide

theorem byteOf_div (k : Nat) : byteOf k / 8 = rho (k % 4) := by
  unfold byteOf; have := slotT_lt (k / 4 % 8); omega

theorem byteOf_mod (k : Nat) : byteOf k % 8 = slotT (k / 4 % 8) / 8 := by
  unfold byteOf; have := slotT_lt (k / 4 % 8); omega

theorem slotT_mul : ∀ c, slotT c = 8 * (slotT c / 8) := by
  intro c; unfold slotT
  match c with
  | 0 => decide | 1 => decide | 2 => decide | 3 => decide | 4 => decide | 5 => decide | 6 => decide | 7 => decide
  | _ + 8 => simp

theorem hpos_eq (k : Nat) : 8 * byteOf k + phaseT (k / 32) = hpos k := by
  unfold byteOf hpos
  have := slotT_mul (k / 4 % 8)
  rw [show k / 32 = k / 32 by rfl]
  omega

/-- Noble's w1 coefficients of a row at level 44. -/
def w1Coeffs44 (y : Nat → Nat → Nat) (mask : Nat) : List Nat :=
  (List.range 256).map fun k => hintNoble .l44 (invScaled (vOf y) k) (mask.testBit k)

def w1Bytes44 (y : Nat → Nat → Nat) (mask : Nat) : List Nat :=
  (emitLE 192 (packN 6 (w1Coeffs44 y mask))).map UInt8.toNat

/-- The folded byte of coefficient k from the memory left by the transform. -/
theorem coeff44 (y : Nat → Nat → Nat) (hy : ∀ n l, y n l < 8380417) (M0 : Nat → Nat)
    (hM0 : ∀ c j, c < 8 → j < 8 → wordAt M0 (slotAddr j c) = colWord (uu y) c j)
    (Hm mask : Nat) (hH : ∀ c, c < 256 → Hm.testBit (hpos c) = mask.testBit c) (k : Nat) (hk : k < 256) :
    fold44 (xB M0 Hm (k / 32) (byteOf k)) = hintNoble .l44 (invScaled (vOf y) k) (mask.testBit k) := by
  have hl : k % 4 < 4 := Nat.mod_lt _ (by decide)
  have hrl := rho_lt' (k % 4) hl
  have hw := colWord_hint .l44 y hy (k % 32 / 4) (k / 32) (by omega) (by omega) (rho (k % 4)) hrl
    (mask.testBit k)
  rw [resid_eq y _ _ _ (by omega) (by omega) hrl, rho_rho _ hl,
    show 32 * (k / 32) + 4 * (k % 32 / 4) + k % 4 = k by omega] at hw
  rw [← hw, cell44, ← fold_cell]
  unfold xB hB vB octW
  rw [hpos_eq, hH k hk, byteOf_div, byteOf_mod, kOf_slot _ (by omega),
    show k / 4 % 8 = k % 32 / 4 by omega]
  have e := hM0 (k % 32 / 4) (k / 32) (by omega) (by omega)
  unfold slotAddr at e
  rw [e]

/-! Bits of packN 6. -/

theorem packN6_testBit : ∀ (a : List Nat) (i : Nat),
    (packN 6 a).testBit i = (decide (i < 6 * a.length) && (a.getD (i / 6) 0 % 64).testBit (i % 6))
  | [], i => by simp [packN]
  | x :: rest, i => by
    have e : packN 6 (x :: rest) = 2 ^ 6 * packN 6 rest + x % 2 ^ 6 := by
      simp only [packN, List.foldr_cons]; omega
    rw [e, Nat.testBit_two_pow_mul_add _ (Nat.mod_lt _ (by decide))]
    by_cases hi : i < 6
    · rw [if_pos hi]
      simp [hi, show i < 6 * (rest.length + 1) by omega, Nat.div_eq_of_lt hi, Nat.mod_eq_of_lt hi]
    · rw [if_neg hi, packN6_testBit rest (i - 6)]
      rw [show i / 6 = (i - 6) / 6 + 1 by omega, List.getD_cons_succ, show (i - 6) % 6 = i % 6 by omega]
      simp only [List.length_cons]
      by_cases h2 : i - 6 < 6 * rest.length
      · simp [h2, show i < 6 * (rest.length + 1) by omega]
      · simp [h2, show ¬ i < 6 * (rest.length + 1) by omega]

theorem fold44_lt : ∀ x, x < 128 → fold44 x < 64 := by decide

/-- The stage's 192 bytes are Noble's w1 encoding. -/
theorem stage_noble (y : Nat → Nat → Nat) (hy : ∀ n l, y n l < 8380417) (M0 : Nat → Nat)
    (hM0 : ∀ c j, c < 8 → j < 8 → wordAt M0 (slotAddr j c) = colWord (uu y) c j)
    (Hm mask : Nat) (hH : ∀ c, c < 256 → Hm.testBit (hpos c) = mask.testBit c) (Mf : Nat → Nat)
    (hb : ∀ a, Mf a < 256)
    (hbits : ∀ t, t < 8 → ∀ d, d < 24 → ∀ j, j < 8 → (Mf (24 * t + d)).testBit j = s44Bit M0 Hm t d j) :
    (List.range 192).map Mf = w1Bytes44 y mask := by
  unfold w1Bytes44 emitLE
  rw [List.map_map]
  apply List.map_congr_left
  intro b hb'
  rw [List.mem_range] at hb'
  simp only [Function.comp, u8]
  apply Nat.eq_of_testBit_eq
  intro j
  by_cases hj : j < 8
  · rw [show b = 24 * (b / 24) + b % 24 by omega, hbits _ (by omega) _ (by omega) _ hj]
    rw [show (256 : Nat) = 2 ^ 8 by rfl, Nat.testBit_mod_two_pow, Nat.shiftRight_eq_div_pow, Nat.testBit_div_two_pow, packN6_testBit]
    have hlen : (w1Coeffs44 y mask).length = 256 := by simp [w1Coeffs44]
    rw [hlen]
    have hk : (j + 8 * (24 * (b / 24) + b % 24)) / 6 = 32 * (b / 24) + (8 * (b % 24) + j) / 6 := by omega
    have hk2 : (j + 8 * (24 * (b / 24) + b % 24)) % 6 = (8 * (b % 24) + j) % 6 := by omega
    rw [hk, hk2]
    have hk256 : 32 * (b / 24) + (8 * (b % 24) + j) / 6 < 256 := by omega
    simp only [hj, decide_true, Bool.true_and, show j + 8 * (24 * (b / 24) + b % 24) < 6 * 256 by omega]
    unfold s44Bit
    have e := coeff44 y hy M0 hM0 Hm mask hH _ hk256
    rw [show (32 * (b / 24) + (8 * (b % 24) + j) / 6) / 32 = b / 24 by omega] at e
    simp only [w1Coeffs44, List.getD_eq_getElem?_getD, List.getElem?_map, List.getElem?_range hk256,
      Option.map_some, Option.getD_some]
    rw [← e, Nat.mod_eq_of_lt (fold44_lt _ (by have := xB_lt M0 Hm (b / 24) (byteOf (32 * (b / 24) + (8 * (b % 24) + j) / 6)); omega))]
  · rw [Nat.testBit_lt_two_pow (lt_two_pow_of _ 8 j (hb b) (by omega)),
      Nat.testBit_lt_two_pow (lt_two_pow_of _ 8 j (Nat.mod_lt _ (by decide)) (by omega))]

end MLDSA.KS.L5b
