/- SPDX-License-Identifier: MIT
   L17c: generic bit lemmas for the ML-DSA-44 phase tail.

   * `add_disj`: a sum of two words without common bits is their OR.
   * `testBit_pk`, `and_pk4`: the four 64-bit lanes of KS's `pk`.
   * `and_mask_field`: AND with a mask of w ones at bit s extracts that field.
   * `fld`: eight byte fields at the bit offsets 32, 160, 96, 224, 8, 136, 72, 200 (the cells of one octet of the
     phase tail, two per 64-bit lane: lane l holds coefficient ρ(l) at bit 32 and 4 + ρ(l) at bit 8);
     `testBit_fld` and the field-wise AND, XOR and ADD (`wand_fld`, `wxor_fld`, `wadd_fld`).
   * `testBit_packN6`: bit n of Noble's 6-bit packing is bit n % 6 of coefficient n / 6. -/
import MLDSA.KS.Inv.Swar
import MLDSA.KS.Mem
import MLDSA.Codec
set_option autoImplicit false

namespace L17c
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Inv

/-! ### Disjoint sums -/

theorem add_disj (a b : Nat) (h : a &&& b = 0) : a + b = a ||| b := by
  induction b using Nat.div2Induction generalizing a with
  | ind b ih =>
    rcases Nat.eq_zero_or_pos b with rfl | hb
    · simp
    · have h1 : (a / 2) &&& (b / 2) = 0 := by rw [← Nat.and_div_two, h]
      have h2 := ih hb (a / 2) h1
      have hm : ¬ (a % 2 = 1 ∧ b % 2 = 1) := by
        intro hc
        have := (Nat.and_mod_two_eq_one (a := a) (b := b)).mpr hc
        rw [h] at this; simp at this
      have eo : a ||| b = (a ||| b) % 2 + 2 * ((a ||| b) / 2) := (Nat.mod_add_div _ _).symm
      have e1 : (a ||| b) / 2 = a / 2 ||| b / 2 := by
        apply Nat.eq_of_testBit_eq; intro i
        rw [show (2 : Nat) = 2 ^ 1 from rfl, Nat.testBit_div_two_pow, Nat.testBit_or, Nat.testBit_or,
          Nat.testBit_div_two_pow, Nat.testBit_div_two_pow]
      have e2 := Nat.or_mod_two_eq_one (a := a) (b := b)
      generalize a ||| b = X at eo e1 e2
      generalize a / 2 ||| b / 2 = Y at e1 h2
      have hx2 : X % 2 = a % 2 + b % 2 := by
        rcases Nat.mod_two_eq_zero_or_one a with h | h <;> rcases Nat.mod_two_eq_zero_or_one b with h' | h' <;>
          rcases Nat.mod_two_eq_zero_or_one X with h'' | h'' <;> simp only [h, h', h''] at e2 hm ⊢ <;>
          simp at e2 hm
      omega

theorem disj_of_testBit (a b : Nat) (h : ∀ i, a.testBit i = true → b.testBit i = false) : a &&& b = 0 := by
  apply Nat.eq_of_testBit_eq; intro i
  rw [Nat.testBit_and, Nat.zero_testBit]
  cases ha : a.testBit i
  · rfl
  · rw [h i ha]; rfl

/-! ### Four 64-bit lanes -/


theorem testBit_pk (a0 a1 a2 a3 : Nat) (h0 : a0 < 2^64) (h1 : a1 < 2^64) (h2 : a2 < 2^64) (p : Nat) :
    (pk a0 a1 a2 a3).testBit p =
      if p < 64 then a0.testBit p else if p < 128 then a1.testBit (p - 64) else if p < 192 then a2.testBit (p - 128)
      else a3.testBit (p - 192) := by
  have e : pk a0 a1 a2 a3 = 2^64 * (2^64 * (2^64 * a3 + a2) + a1) + a0 := by unfold pk; omega
  rw [e, Nat.testBit_two_pow_mul_add _ h0]
  split
  · rfl
  · rw [Nat.testBit_two_pow_mul_add _ h1]
    split
    · rw [if_pos (by omega)]
    · rw [if_neg (by omega), Nat.testBit_two_pow_mul_add _ h2]
      split
      · rw [if_pos (by omega), show p - 64 - 64 = p - 128 by omega]
      · rw [if_neg (by omega), show p - 64 - 64 - 64 = p - 192 by omega]

theorem and_pk4 (a0 a1 a2 a3 m0 m1 m2 m3 : Nat) (h0 : a0 < 2^64) (h1 : a1 < 2^64) (h2 : a2 < 2^64)
    (g0 : m0 < 2^64) (g1 : m1 < 2^64) (g2 : m2 < 2^64) :
    wand (pk m0 m1 m2 m3) (pk a0 a1 a2 a3) = pk (a0 &&& m0) (a1 &&& m1) (a2 &&& m2) (a3 &&& m3) := by
  unfold wand pk
  have e (x0 x1 x2 x3 : Nat) : x0 + 2^64*x1 + 2^128*x2 + 2^192*x3 = x0 + 2^64*(x1 + 2^64*(x2 + 2^64*x3)) := by
    omega
  rw [e, e, e, Nat.and_comm, and_split _ _ _ _ h0 g0, and_split _ _ _ _ h1 g1, and_split _ _ _ _ h2 g2]

theorem and_mask_field (x s w : Nat) : x &&& ((2^w - 1) * 2^s) = (x / 2^s % 2^w) * 2^s := by
  apply Nat.eq_of_testBit_eq; intro i
  rw [Nat.testBit_and, Nat.testBit_mul_two_pow, Nat.testBit_mul_two_pow, Nat.testBit_two_pow_sub_one,
    Nat.testBit_mod_two_pow, Nat.testBit_div_two_pow]
  by_cases hs : s ≤ i
  · simp only [hs, decide_true, Bool.true_and, show i - s + s = i by omega]
    cases x.testBit i <;> simp
  · simp [hs]

/-! ### Eight byte fields -/

/-- The bit offset of field k (k < 8). -/
def offK (k : Nat) : Nat := [32, 160, 96, 224, 8, 136, 72, 200].getD k 0

/-- Eight fields at the offsets `offK`. -/
def fld (x : Nat → Nat) : Nat :=
  x 0 * 2^32 + x 1 * 2^160 + x 2 * 2^96 + x 3 * 2^224 + x 4 * 2^8 + x 5 * 2^136 + x 6 * 2^72 + x 7 * 2^200

/-- Bit r of a 64-bit lane holding a at bit 32 and b at bit 8. -/
def lbit (a b r : Nat) : Bool :=
  if 32 ≤ r then a.testBit (r - 32) else if 8 ≤ r then b.testBit (r - 8) else false

/-- Bit p of `fld x`. -/
def fbit (x : Nat → Nat) (p : Nat) : Bool :=
  if p < 64 then lbit (x 0) (x 4) p else if p < 128 then lbit (x 2) (x 6) (p - 64)
  else if p < 192 then lbit (x 1) (x 5) (p - 128) else lbit (x 3) (x 7) (p - 192)

/-- All eight fields are bytes. -/
def Byt (x : Nat → Nat) : Prop := ∀ k, k < 8 → x k < 256

theorem testBit_lane (a b : Nat) (hb : b < 256) (r : Nat) :
    (a * 2^32 + b * 2^8).testBit r = lbit a b r := by
  rw [show a * 2^32 + b * 2^8 = 2^32 * a + b * 2^8 by omega,
    Nat.testBit_two_pow_mul_add _ (by omega : b * 2^8 < 2^32)]
  unfold lbit
  by_cases h32 : r < 32
  · rw [if_pos h32, if_neg (by omega), Nat.testBit_mul_two_pow]
    by_cases h8 : 8 ≤ r
    · simp [h8]
    · simp [h8]
  · rw [if_neg h32, if_pos (by omega)]

theorem fld_pk (x : Nat → Nat) :
    fld x = pk (x 0 * 2^32 + x 4 * 2^8) (x 2 * 2^32 + x 6 * 2^8) (x 1 * 2^32 + x 5 * 2^8) (x 3 * 2^32 + x 7 * 2^8) := by
  unfold fld pk; omega

theorem fld_lt (x : Nat → Nat) (hx : Byt x) : fld x < 2^256 := by
  have := hx 0 (by decide); have := hx 1 (by decide); have := hx 2 (by decide); have := hx 3 (by decide)
  have := hx 4 (by decide); have := hx 5 (by decide); have := hx 6 (by decide); have := hx 7 (by decide)
  unfold fld; omega

theorem byt_and (x y : Nat → Nat) (hx : Byt x) : Byt (fun k => x k &&& y k) :=
  fun k hk => Nat.lt_of_le_of_lt Nat.and_le_left (hx k hk)

theorem byt_xor (x y : Nat → Nat) (hx : Byt x) (hy : Byt y) : Byt (fun k => x k ^^^ y k) :=
  fun k hk => Nat.xor_lt_two_pow (n := 8) (hx k hk) (hy k hk)


theorem xor_split (a m r s : Nat) (ha : a < 2^64) (hm : m < 2^64) :
    (a + 2^64 * r) ^^^ (m + 2^64 * s) = (a ^^^ m) + 2^64 * (r ^^^ s) := by
  apply Nat.eq_of_testBit_eq
  intro i
  have hx : a ^^^ m < 2^64 := Nat.xor_lt_two_pow ha hm
  rw [Nat.testBit_xor, Nat.add_comm a, Nat.add_comm m, Nat.add_comm (a ^^^ m),
    Nat.testBit_two_pow_mul_add _ ha, Nat.testBit_two_pow_mul_add _ hm,
    Nat.testBit_two_pow_mul_add _ hx, Nat.testBit_xor, Nat.testBit_xor]
  split <;> rfl

theorem xor_pk4 (a0 a1 a2 a3 m0 m1 m2 m3 : Nat) (h0 : a0 < 2^64) (h1 : a1 < 2^64) (h2 : a2 < 2^64)
    (g0 : m0 < 2^64) (g1 : m1 < 2^64) (g2 : m2 < 2^64) :
    wxor (pk a0 a1 a2 a3) (pk m0 m1 m2 m3) = pk (a0 ^^^ m0) (a1 ^^^ m1) (a2 ^^^ m2) (a3 ^^^ m3) := by
  unfold wxor pk
  have e (x0 x1 x2 x3 : Nat) : x0 + 2^64*x1 + 2^128*x2 + 2^192*x3 = x0 + 2^64*(x1 + 2^64*(x2 + 2^64*x3)) := by
    omega
  rw [e, e, e, xor_split _ _ _ _ h0 g0, xor_split _ _ _ _ h1 g1, xor_split _ _ _ _ h2 g2]

theorem lane_lt (a b : Nat) (ha : a < 256) (hb : b < 256) : a * 2^32 + b * 2^8 < 2^64 := by omega

theorem and_lane (a b c d : Nat) (hb : b < 256) (hd : d < 256) :
    (a * 2^32 + b * 2^8) &&& (c * 2^32 + d * 2^8) = (a &&& c) * 2^32 + (b &&& d) * 2^8 := by
  apply Nat.eq_of_testBit_eq; intro r
  rw [Nat.testBit_and, testBit_lane _ _ hb, testBit_lane _ _ hd,
    testBit_lane _ _ (Nat.lt_of_le_of_lt Nat.and_le_left hb)]
  unfold lbit
  by_cases h1 : 32 ≤ r
  · simp only [h1, if_true, Nat.testBit_and]
  · by_cases h2 : 8 ≤ r
    · simp only [h1, h2, if_true, if_false, Nat.testBit_and]
    · simp only [h1, h2, if_false, Bool.and_false]

theorem xor_lane (a b c d : Nat) (hb : b < 256) (hd : d < 256) :
    (a * 2^32 + b * 2^8) ^^^ (c * 2^32 + d * 2^8) = (a ^^^ c) * 2^32 + (b ^^^ d) * 2^8 := by
  apply Nat.eq_of_testBit_eq; intro r
  rw [Nat.testBit_xor, testBit_lane _ _ hb, testBit_lane _ _ hd,
    testBit_lane _ _ (Nat.xor_lt_two_pow (n := 8) hb hd)]
  unfold lbit
  by_cases h1 : 32 ≤ r
  · simp only [h1, if_true, Nat.testBit_xor]
  · by_cases h2 : 8 ≤ r
    · simp only [h1, h2, if_true, if_false, Nat.testBit_xor]
    · simp only [h1, h2, if_false, Bool.xor_false]

theorem wand_fld (x y : Nat → Nat) (hx : Byt x) (hy : Byt y) :
    wand (fld x) (fld y) = fld (fun k => x k &&& y k) := by
  have e : (fun k => x k &&& y k) = (fun k => y k &&& x k) := funext fun k => Nat.and_comm _ _
  rw [e, fld_pk x, fld_pk y, fld_pk]
  rw [and_pk4 _ _ _ _ _ _ _ _ (lane_lt _ _ (hy 0 (by decide)) (hy 4 (by decide)))
    (lane_lt _ _ (hy 2 (by decide)) (hy 6 (by decide))) (lane_lt _ _ (hy 1 (by decide)) (hy 5 (by decide)))
    (lane_lt _ _ (hx 0 (by decide)) (hx 4 (by decide))) (lane_lt _ _ (hx 2 (by decide)) (hx 6 (by decide)))
    (lane_lt _ _ (hx 1 (by decide)) (hx 5 (by decide))),
    and_lane _ _ _ _ (hy 4 (by decide)) (hx 4 (by decide)), and_lane _ _ _ _ (hy 6 (by decide)) (hx 6 (by decide)),
    and_lane _ _ _ _ (hy 5 (by decide)) (hx 5 (by decide)), and_lane _ _ _ _ (hy 7 (by decide)) (hx 7 (by decide))]

theorem wxor_fld (x y : Nat → Nat) (hx : Byt x) (hy : Byt y) :
    wxor (fld x) (fld y) = fld (fun k => x k ^^^ y k) := by
  rw [fld_pk, fld_pk, fld_pk]
  rw [xor_pk4 _ _ _ _ _ _ _ _ (lane_lt _ _ (hx 0 (by decide)) (hx 4 (by decide)))
    (lane_lt _ _ (hx 2 (by decide)) (hx 6 (by decide))) (lane_lt _ _ (hx 1 (by decide)) (hx 5 (by decide)))
    (lane_lt _ _ (hy 0 (by decide)) (hy 4 (by decide))) (lane_lt _ _ (hy 2 (by decide)) (hy 6 (by decide)))
    (lane_lt _ _ (hy 1 (by decide)) (hy 5 (by decide))),
    xor_lane _ _ _ _ (hx 4 (by decide)) (hy 4 (by decide)), xor_lane _ _ _ _ (hx 6 (by decide)) (hy 6 (by decide)),
    xor_lane _ _ _ _ (hx 5 (by decide)) (hy 5 (by decide)), xor_lane _ _ _ _ (hx 7 (by decide)) (hy 7 (by decide))]

theorem fld_add (x y : Nat → Nat) : fld x + fld y = fld (fun k => x k + y k) := by
  unfold fld; simp only [Nat.add_mul]; omega

theorem wadd_fld (x y : Nat → Nat) (h : Byt (fun k => x k + y k)) :
    wadd (fld x) (fld y) = fld (fun k => x k + y k) := by
  unfold wadd W
  rw [fld_add, Nat.mod_eq_of_lt (fld_lt _ h)]

/-! ### Noble's 6-bit packing -/

theorem testBit_packN6 : ∀ (xs : List Nat) (n : Nat), (∀ a ∈ xs, a < 64) →
    (packN 6 xs).testBit n = (xs.getD (n / 6) 0).testBit (n % 6)
  | [], n, _ => by simp [packN]
  | a :: xs, n, h => by
    have ha : a < 64 := h a (by simp)
    have ih := testBit_packN6 xs (n - 6) (fun b hb => h b (by simp [hb]))
    show (a % 2^6 + 2^6 * packN 6 xs).testBit n = _
    rw [Nat.add_comm, Nat.testBit_two_pow_mul_add _ (Nat.mod_lt _ (by decide))]
    split
    · rw [show n / 6 = 0 by omega, show n % 6 = n by omega, List.getD_cons_zero, Nat.mod_eq_of_lt ha]
    · rw [ih, show n / 6 = (n - 6) / 6 + 1 by omega, List.getD_cons_succ, show n % 6 = (n - 6) % 6 by omega]

end L17c
