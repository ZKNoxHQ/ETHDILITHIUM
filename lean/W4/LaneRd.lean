/- SPDX-License-Identifier: MIT
   W4: `parseLane` (4754), the fields of one lane of the 4-way rate, taken into the polynomial of its record. The loops
   are those of `derive` (W4/DField.lean) with the reads of the rate in 64-bit fields and the state in the record. -/
import W4.DBlock

set_option autoImplicit false
set_option linter.deprecated false

namespace W4
open L6c MLDSA MLDSA.KS MLDSA.KS.Wire MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Host

theorem wor_comm (a b : Nat) : wor a b = wor b a := Nat.or_comm _ _
theorem wand_comm (a b : Nat) : wand a b = wand b a := Nat.and_comm _ _

/-- Word j of the rate at rp holds lane j of the state S in its field k. -/
def LaneAt (mem : Nat → Nat) (rp k : Nat) (S : Nat → Nat) : Prop :=
  ∀ j, j < 21 → wordAt mem (rp + 32 * j) / 2^(64 * k) % 2^64 = S j

/-- A group read in three words of the rate, as the group loop writes it. -/
def rdG (mem : Nat → Nat) (sh a b c : Nat) : Nat :=
  wor (wor (wand (wshr sh (wordAt mem a)) 0xffffffffffffffff)
    (wand (wshl 64 (wshr sh (wordAt mem b))) 0xffffffffffffffff0000000000000000)) (wshl 128 (wshr sh (wordAt mem c)))

theorem hi_mask_gen (v k n M x : Nat) (h : k + k ≤ n) (hM : M = (2^k - 1) * 2^k) (hx : x = v * 2^k % 2^n) :
    wand x M = 2^k * (v % 2^k) := by
  subst hM hx
  unfold wand
  apply Nat.eq_of_testBit_eq
  intro i
  rw [Nat.testBit_and, Nat.testBit_mod_two_pow, Nat.testBit_mul_two_pow, Nat.testBit_two_pow_mul,
    Nat.testBit_mod_two_pow, Nat.testBit_mul_two_pow, Nat.testBit_two_pow_sub_one]
  by_cases h1 : k ≤ i
  · by_cases h2 : i - k < k
    · rw [decide_eq_true h1, decide_eq_true h2, decide_eq_true (show i < n by omega)]
      simp only [Bool.true_and, Bool.and_true]
    · rw [decide_eq_false h2]
      simp only [Bool.and_false, Bool.false_and]
  · rw [decide_eq_false h1]
    simp only [Bool.and_false, Bool.false_and]

theorem hi_mask_eq : (0xffffffffffffffff0000000000000000 : Nat) = (2^64 - 1) * 2^64 := by decide +kernel

theorem hi_mask (v : Nat) : wand (wshl 64 v) 0xffffffffffffffff0000000000000000 = 2^64 * (v % 2^64) :=
  hi_mask_gen v 64 256 _ _ (by decide) hi_mask_eq (if_pos (by decide))

theorem hi_word (w : Nat) : wshl 128 w = 2^128 * (w % 2^128) := by
  unfold wshl W
  rw [if_pos (by decide), Nat.mul_comm, show (2^256 : Nat) = 2^128 * 2^128 by decide, Nat.mul_mod_mul_left]

theorem three_mod (N A B u v w : Nat) (hu : u < A) (hv : v < A) (hA : 0 < A) (hB : B = A * A) (hN : N = B * A) :
    (B * (w % B) + (A * v + u)) % N = u + A * v + B * (w % A) := by
  subst hB hN
  have h2 : w % (A * A) % A = w % A := Nat.mod_mod_of_dvd w (Nat.dvd_mul_right A A)
  rw [← h2]
  generalize w % (A * A) = w'
  have h1 := Nat.div_add_mod w' A
  have hw' := Nat.mod_lt w' hA
  have h3 : A * v + u < A * A := by
    calc A * v + u < A * v + A := by omega
      _ = A * (v + 1) := by rw [Nat.mul_add, Nat.mul_one]
      _ ≤ A * A := Nat.mul_le_mul_left _ hv
  have h4 : A * A * (w' % A) + (A * v + u) < A * A * A := by
    calc A * A * (w' % A) + (A * v + u) < A * A * (w' % A) + A * A := by omega
      _ = A * A * (w' % A + 1) := by rw [Nat.mul_add, Nat.mul_one]
      _ ≤ A * A * A := Nat.mul_le_mul_left _ hw'
  have h5 : A * A * w' = A * A * A * (w' / A) + A * A * (w' % A) := by
    rw [Nat.mul_assoc (A * A) A, ← Nat.mul_add, h1]
  rw [h5, Nat.add_assoc, Nat.mul_add_mod, Nat.mod_eq_of_lt h4]
  omega

theorem rdG_mod (mem : Nat → Nat) (k a b c x y z : Nat) (hk : k < 4)
    (ha : wordAt mem a / 2^(64 * k) % 2^64 = x) (hb : wordAt mem b / 2^(64 * k) % 2^64 = y)
    (hc : wordAt mem c / 2^(64 * k) % 2^64 = z) :
    rdG mem (64 * k) a b c % 2^192 = x + 2^64 * y + 2^128 * z := by
  have hs : ∀ v, wshr (64 * k) v = v / 2^(64 * k) := fun v => by unfold wshr; rw [if_pos (by omega)]
  unfold rdG
  rw [hs, hs, hs]
  generalize wordAt mem a / 2^(64 * k) = u at *
  generalize wordAt mem b / 2^(64 * k) = v at *
  generalize wordAt mem c / 2^(64 * k) = w at *
  subst ha hb hc
  have e1 : wand u 0xffffffffffffffff = u % 2^64 := land_low u 64
  rw [e1, hi_mask, hi_word]
  have hu := Nat.mod_lt u (show 0 < 2^64 by decide)
  have hv := Nat.mod_lt v (show 0 < 2^64 by decide)
  unfold wor
  rw [or_shift (u % 2^64) (v % 2^64) 64 hu]
  generalize u % 2^64 = u' at *
  generalize v % 2^64 = v' at *
  rw [or_shift _ (w % 2^128) 128 (by omega)]
  exact three_mod (2^192) (2^64) (2^128) u' v' w hu hv (by decide) (by decide) (by decide)

theorem cf_mod (G t : Nat) (ht : t < 8) : cf (G % 2^192) t = cf G t := by
  unfold cf
  apply Nat.eq_of_testBit_eq
  intro i
  rw [Nat.testBit_mod_two_pow, Nat.testBit_mod_two_pow, Nat.testBit_div_two_pow, Nat.testBit_div_two_pow,
    Nat.testBit_mod_two_pow]
  by_cases hi : i < 23
  · rw [decide_eq_true hi, decide_eq_true (show i + 24 * t < 192 by omega), Bool.true_and]
  · rw [decide_eq_false hi]; rfl

theorem rdG_restF (mem : Nat → Nat) (rp k g : Nat) (S : Nat → Nat) (hk : k < 4) (hg : g < 7) (h : LaneAt mem rp k S)
    (a b c : Nat) (ha : a = rp + 32 * (3 * g)) (hb : b = rp + 32 * (3 * g + 1)) (hc : c = rp + 32 * (3 * g + 2)) :
    ∀ t, t < 8 → cf (rdG mem (64 * k) a b c) t = cf (grp S g) t := by
  intro t ht
  subst ha hb hc
  rw [← cf_mod _ t ht, rdG_mod mem k _ _ _ _ _ _ hk (h _ (by omega)) (h _ (by omega)) (h _ (by omega))]
  rfl

theorem restF_congr (G H : Nat) (h : ∀ t, t < 8 → cf G t = cf H t) : restF G 0 8 = restF H 0 8 := by
  rw [restF_eq, restF_eq]
  exact List.map_congr_left (fun t ht => h t (List.mem_range.mp ht))

theorem laneAt_frame (mem mem' : Nat → Nat) (rp k : Nat) (S : Nat → Nat) (h : LaneAt mem rp k S)
    (hf : ∀ x, rp ≤ x → x < rp + 672 → mem' x = mem x) : LaneAt mem' rp k S := by
  intro j hj
  rw [← h j hj, Rec.wordAt_congr mem' mem _ (fun i hi => hf _ (by omega) (by omega))]

end W4
