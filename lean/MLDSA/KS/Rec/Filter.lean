/- SPDX-License-Identifier: MIT
   The rejection test of the draw record (host of the slab verifiers,
   `filterDraws`): arithmetic.

   The host holds 32 candidate bytes in a word w and the bounds of the
   draws in a constant B whose bytes are all at least 128. One subtraction
   compares the 32 pairs: F = 0x80..80 and w and (B - w).

   flags_zero: F = 0 exactly when every byte of w is at most the byte of B
   at the same place.
   flags_first: otherwise the lowest set bit of F is bit 7 of a byte of w
   that exceeds its bound.
   low_mask, splice: the mask F xor (F - 1) covers this byte and the bytes
   below it, and the update of the window replaces exactly these bytes. -/
import MLDSA.KS.Hint.Kernel

namespace MLDSA.KS.Rec
open MLDSA MLDSA.KS MLDSA.KS.Evm
open MLDSA.KS.Hint (lb mod_succ pow256 tb_bit mod_pow_zero least_fail)

def H80 : Nat := 0x8080808080808080808080808080808080808080808080808080808080808080

/-- Lexicographic order of two numbers written with a low part below P. -/
theorem lex (P x y a b : Nat) (ha : a < P) (hb : b < P) : P * y + b < P * x + a ↔ y < x ∨ (y = x ∧ b < a) := by
  constructor
  · intro h
    by_cases h1 : y < x
    · exact Or.inl h1
    · by_cases h2 : y = x
      · subst h2; exact Or.inr ⟨rfl, by omega⟩
      · have h3 := Nat.mul_le_mul_left P (show x + 1 ≤ y by omega)
        rw [Nat.mul_add, Nat.mul_one] at h3
        omega
  · rintro (h | ⟨h, h'⟩)
    · have h3 := Nat.mul_le_mul_left P (show y + 1 ≤ x from h)
      rw [Nat.mul_add, Nat.mul_one] at h3
      omega
    · subst h; omega

/-- A difference modulo Q·R, reduced modulo Q. -/
theorem sub_mod (B w Q R : Nat) (hw : w < Q * R) : (B + (Q * R - w)) % Q = (B % Q + (Q - w % Q)) % Q := by
  have hQ : 0 < Q := by
    rcases Nat.eq_zero_or_pos Q with h | h
    · subst h; rw [Nat.zero_mul] at hw; omega
    · exact h
  have hw1 : w / Q < R := Nat.div_lt_of_lt_mul hw
  have dB := Nat.div_add_mod B Q
  have dw := Nat.div_add_mod w Q
  have hv := Nat.mod_lt w hQ
  have hR : Q * R = Q * (w / Q) + Q + Q * (R - w / Q - 1) := by
    rw [← Nat.mul_succ, ← Nat.mul_add]
    congr 1
    omega
  have e : B + (Q * R - w) = Q * (B / Q + (R - w / Q - 1)) + (B % Q + (Q - w % Q)) := by
    rw [Nat.mul_add]
    omega
  rw [e, Nat.mul_add_mod]

theorem low_byte (P a e : Nat) (hP : 0 < P) (he : e < P) : (P * a + e) % (P * 256) / P = a % 256 := by
  rw [Nat.mod_mul_right_div_self, Nat.mul_add_div hP, Nat.div_eq_of_lt he, Nat.add_zero]

/-- Borrow into byte n of B - w. -/
def brw (B w n : Nat) : Nat := if B % 256^n < w % 256^n then 1 else 0

theorem brw_le (B w n : Nat) : brw B w n ≤ 1 := by unfold brw; split <;> omega

theorem brw_zero (B w : Nat) : brw B w 0 = 0 := by
  unfold brw
  rw [Nat.pow_zero, Nat.mod_one, Nat.mod_one, if_neg (by omega)]

theorem lb_lt (x n : Nat) : lb x n < 256 := Nat.mod_lt _ (by decide)

/-- The borrow out of byte n. -/
theorem brw_succ (B w n : Nat) : brw B w (n + 1) = if lb B n < lb w n + brw B w n then 1 else 0 := by
  have hP : (0 : Nat) < 256^n := Nat.pow_pos (by decide)
  have l := lex (256^n) (lb w n) (lb B n) (w % 256^n) (B % 256^n) (Nat.mod_lt _ hP) (Nat.mod_lt _ hP)
  unfold brw
  rw [mod_succ B n, mod_succ w n, Nat.add_comm (B % 256^n), Nat.add_comm (w % 256^n)]
  show (if 256^n * lb B n + B % 256^n < 256^n * lb w n + w % 256^n then 1 else 0) = _
  by_cases h : B % 256^n < w % 256^n
  · rw [if_pos h]
    by_cases g : lb B n < lb w n + 1
    · rw [if_pos g, if_pos (l.mpr (by omega))]
    · rw [if_neg g, if_neg (fun c => by have := l.mp c; omega)]
  · rw [if_neg h, Nat.add_zero]
    by_cases g : lb B n < lb w n
    · rw [if_pos g, if_pos (l.mpr (Or.inl g))]
    · rw [if_neg g, if_neg (fun c => by have := l.mp c; omega)]

/-- Byte n of B - w. -/
theorem sub_byte (B w n : Nat) (hw : w < 2^256) (hn : n < 32) :
    lb (wsub B w) n = (lb B n + 256 - lb w n - brw B w n) % 256 := by
  have hP : (0 : Nat) < 256^n := Nat.pow_pos (by decide)
  have hW : (2 : Nat)^256 = 256^n * 256 * 256^(31 - n) := by
    rw [← Nat.pow_succ, ← Nat.pow_add, show n + 1 + (31 - n) = 32 by omega]
  have x1 := lb_lt w n
  have b0 := Nat.mod_lt B hP
  have w0 := Nat.mod_lt w hP
  have h1 : 256^n * (256 - lb w n) + 256^n * lb w n = 256^n * 256 := by
    rw [← Nat.mul_add]; congr 1; omega
  have h2 : 256^n * (255 - lb w n) + 256^n * lb w n + 256^n = 256^n * 256 := by
    rw [← Nat.mul_add, ← Nat.mul_succ]; congr 1; omega
  show (B + (W - w % W)) % W / 256^n % 256 = _
  rw [show W = 2^256 from rfl, Nat.mod_eq_of_lt hw, ← Nat.mod_mul_right_div_self, hW,
    Nat.mod_mod_of_dvd _ (Nat.dvd_mul_right _ _), sub_mod B w (256^n * 256) (256^(31 - n)) (by rw [← hW]; exact hw),
    ← Nat.pow_succ, mod_succ B n, mod_succ w n, Nat.pow_succ]
  show (B % 256^n + 256^n * lb B n + (256^n * 256 - (w % 256^n + 256^n * lb w n))) % (256^n * 256) / 256^n = _
  unfold brw
  by_cases h : B % 256^n < w % 256^n
  · rw [if_pos h]
    have e : B % 256^n + 256^n * lb B n + (256^n * 256 - (w % 256^n + 256^n * lb w n)) =
        256^n * (lb B n + (255 - lb w n)) + (256^n + B % 256^n - w % 256^n) := by
      rw [Nat.mul_add]; omega
    rw [e, low_byte _ _ _ hP (by omega)]
    omega
  · rw [if_neg h]
    have e : B % 256^n + 256^n * lb B n + (256^n * 256 - (w % 256^n + 256^n * lb w n)) =
        256^n * (lb B n + (256 - lb w n)) + (B % 256^n - w % 256^n) := by
      rw [Nat.mul_add]; omega
    rw [e, low_byte _ _ _ hP (by omega)]
    omega

theorem h80_bits : ∀ n, n < 32 → H80.testBit (8 * n + 7) = true := by decide

set_option maxRecDepth 100000 in
theorem h80_only : ∀ t, t < 256 → H80.testBit t = true → t % 8 = 7 := by decide +kernel

theorem h80_lt : H80 < 2^256 := by decide

/-- The flag of byte n is the borrow out of this byte. -/
theorem flag_byte (B w n : Nat) (hw : w < 2^256) (hn : n < 32) (hb : 128 ≤ lb B n) :
    ((H80 &&& (w &&& wsub B w)).testBit (8 * n + 7) = true) ↔ lb B n < lb w n + brw B w n := by
  have s := sub_byte B w n hw hn
  have x1 := lb_lt w n
  have y1 := lb_lt B n
  have b1 := brw_le B w n
  rw [Nat.testBit_and, Nat.testBit_and, h80_bits n hn, tb_bit w n 7 (by decide), tb_bit (wsub B w) n 7 (by decide)]
  show (true && (decide (lb w n / 2^7 % 2 = 1) && decide (lb (wsub B w) n / 2^7 % 2 = 1))) = true ↔ _
  rw [s, Bool.true_and, Bool.and_eq_true, decide_eq_true_eq, decide_eq_true_eq]
  omega

/-- Every set bit of the flag word is bit 7 of one of the 32 bytes. -/
theorem flag_pos (x t : Nat) (h : (H80 &&& x).testBit t = true) : ∃ n, n < 32 ∧ t = 8 * n + 7 := by
  rw [Nat.testBit_and, Bool.and_eq_true] at h
  have ht : t < 256 := by
    apply Classical.byContradiction
    intro c
    have := Nat.testBit_lt_two_pow (Nat.lt_of_lt_of_le h80_lt (Nat.pow_le_pow_right (by decide) (Nat.le_of_not_lt c)))
    rw [this] at h
    exact absurd h.1 (by decide)
  have := h80_only t ht h.1
  exact ⟨t / 8, by omega, by omega⟩

/-- No flag: every byte of w is at most the byte of B at the same place. -/
theorem flags_zero (B w : Nat) (hw : w < 2^256) (hb : ∀ n, n < 32 → 128 ≤ lb B n) :
    H80 &&& (w &&& wsub B w) = 0 ↔ ∀ n, n < 32 → lb w n ≤ lb B n := by
  constructor
  · intro h
    have nb : ∀ n, n ≤ 32 → brw B w n = 0 := by
      intro n
      induction n with
      | zero => intro _; exact brw_zero B w
      | succ n ih =>
        intro hn
        have f := flag_byte B w n hw (by omega) (hb n (by omega))
        rw [h, Nat.zero_testBit] at f
        rw [brw_succ, if_neg (fun c => absurd (f.mpr c) (by decide))]
    intro n hn
    have f := flag_byte B w n hw hn (hb n hn)
    rw [h, Nat.zero_testBit, nb n (by omega), Nat.add_zero] at f
    exact Nat.le_of_not_lt (fun c => absurd (f.mpr c) (by decide))
  · intro h
    have nb : ∀ n, n ≤ 32 → brw B w n = 0 := by
      intro n
      induction n with
      | zero => intro _; exact brw_zero B w
      | succ n ih =>
        intro hn
        have := h n (by omega)
        rw [brw_succ, ih (by omega), if_neg (by omega)]
    apply Nat.eq_of_testBit_eq
    intro t
    rw [Nat.zero_testBit]
    cases ht : (H80 &&& (w &&& wsub B w)).testBit t with
    | false => rfl
    | true =>
      obtain ⟨n, hn, e⟩ := flag_pos _ t ht
      subst e
      have f := (flag_byte B w n hw hn (hb n hn)).mp ht
      rw [nb n (by omega)] at f
      have := h n hn
      omega

/-- A flag: its lowest set bit is bit 7 of a byte of w above its bound. -/
theorem flags_first (B w : Nat) (hw : w < 2^256) (hb : ∀ n, n < 32 → 128 ≤ lb B n)
    (hF : H80 &&& (w &&& wsub B w) ≠ 0) :
    ∃ n, n < 32 ∧ (H80 &&& (w &&& wsub B w)).testBit (8 * n + 7) = true ∧
      (∀ t, t < 8 * n + 7 → (H80 &&& (w &&& wsub B w)).testBit t = false) ∧ lb B n < lb w n := by
  obtain ⟨t, ht⟩ := Nat.exists_testBit_of_ne_zero hF
  obtain ⟨n0, hn0, e⟩ := flag_pos _ t ht
  subst e
  obtain ⟨n, hn, hset, hmin⟩ := least_fail (fun n => (H80 &&& (w &&& wsub B w)).testBit (8 * n + 7) = false) (n0 + 1)
    (fun c => by rw [c n0 (by omega)] at ht; exact absurd ht (by decide))
  have hset' : (H80 &&& (w &&& wsub B w)).testBit (8 * n + 7) = true := by
    cases h : (H80 &&& (w &&& wsub B w)).testBit (8 * n + 7) with
    | true => rfl
    | false => exact absurd h hset
  have nb : ∀ m, m ≤ n → brw B w m = 0 := by
    intro m
    induction m with
    | zero => intro _; exact brw_zero B w
    | succ m ih =>
      intro hm
      have f := flag_byte B w m hw (by omega) (hb m (by omega))
      rw [hmin m (by omega)] at f
      rw [brw_succ, if_neg (fun c => absurd (f.mpr c) (by decide))]
  refine ⟨n, by omega, hset', ?_, ?_⟩
  · intro s hs
    cases h : (H80 &&& (w &&& wsub B w)).testBit s with
    | false => rfl
    | true =>
      obtain ⟨m, _, e⟩ := flag_pos _ s h
      subst e
      rw [hmin m (by omega)] at h
      exact absurd h (by decide)
  · have f := (flag_byte B w n hw (by omega) (hb n (by omega))).mp hset'
    rw [nb n (Nat.le_refl _), Nat.add_zero] at f
    exact f

/-- F xor (F - 1) for a word whose lowest set bit is bit t. -/
theorem low_mask (F t : Nat) (hF : F < 2^256) (h1 : F.testBit t = true) (h0 : ∀ s, s < t → F.testBit s = false) :
    wxor (wadd F (2^256 - 1 - 0)) F = 2^(t + 1) - 1 := by
  have hm : F % 2^t = 0 := (mod_pow_zero F t).mpr h0
  have hbit : F / 2^t % 2 = 1 := by
    rw [Nat.testBit_eq_decide_div_mod_eq] at h1
    exact of_decide_eq_true h1
  have dF := Nat.div_add_mod F (2^t)
  have d2 := Nat.div_add_mod (F / 2^t) 2
  have hp : (0 : Nat) < 2^t := Nat.pow_pos (by decide)
  have eF : F = 2^(t + 1) * (F / 2^t / 2) + 2^t := by
    rw [Nat.pow_succ, Nat.mul_assoc]
    have : 2^t * (F / 2^t) = 2^t * (2 * (F / 2^t / 2)) + 2^t := by
      rw [← Nat.mul_succ]; congr 1; omega
    omega
  have eM : wadd F (2^256 - 1 - 0) = 2^(t + 1) * (F / 2^t / 2) + (2^t - 1) := by
    show (F + (2^256 - 1 - 0)) % W = _
    rw [show W = 2^256 from rfl, show F + (2^256 - 1 - 0) = (F - 1) + 2^256 by omega, Nat.add_mod_right,
      Nat.mod_eq_of_lt (by omega)]
    omega
  rw [wxor]
  rw [eM]
  apply Nat.eq_of_testBit_eq
  intro j
  have lt1 : 2^t - 1 < 2^(t + 1) := by rw [Nat.pow_succ]; omega
  have lt2 : 2^t < 2^(t + 1) := by rw [Nat.pow_succ]; omega
  rw [Nat.testBit_xor, Nat.testBit_two_pow_mul_add _ lt1]
  conv => lhs; rhs; rw [eF, Nat.testBit_two_pow_mul_add _ lt2]
  rw [Nat.testBit_two_pow_sub_one]
  by_cases hj : j < t + 1
  · rw [if_pos hj, if_pos hj, Nat.testBit_two_pow_sub_one, Nat.testBit_two_pow, decide_eq_true hj]
    by_cases e : t = j
    · subst e; simp
    · rw [decide_eq_false e, decide_eq_true (show j < t by omega)]; rfl
  · rw [if_neg hj, if_neg hj, Nat.testBit_two_pow_sub_one, decide_eq_false hj, Bool.xor_self]

/-- The bits below s come from v, the others from w. -/
theorem splice (w v s : Nat) : wxor w (wand (wxor w v) (2^s - 1)) = 2^s * (w / 2^s) + v % 2^s := by
  rw [wxor, wand, wxor]
  apply Nat.eq_of_testBit_eq
  intro j
  rw [Nat.testBit_xor, Nat.testBit_and, Nat.testBit_xor, Nat.testBit_two_pow_sub_one,
    Nat.testBit_two_pow_mul_add _ (Nat.mod_lt _ (Nat.pow_pos (by decide)))]
  by_cases hj : j < s
  · rw [if_pos hj, decide_eq_true hj, Bool.and_true, Nat.testBit_mod_two_pow, decide_eq_true hj, Bool.true_and]
    cases w.testBit j <;> cases v.testBit j <;> rfl
  · rw [if_neg hj, decide_eq_false hj, Bool.and_false, Bool.xor_false, Nat.testBit_div_two_pow,
      show j - s + s = j by omega]

/-- The bytes of a spliced word. -/
theorem splice_lb (w v m n : Nat) :
    lb (2^(8 * m) * (w / 2^(8 * m)) + v % 2^(8 * m)) n = if n < m then lb v n else lb w n := by
  rw [pow256]
  have hQ : (0 : Nat) < 256^m := Nat.pow_pos (by decide)
  unfold lb
  by_cases h : n < m
  · rw [if_pos h]
    have dv : (256 : Nat)^(n + 1) ∣ 256^m := Nat.pow_dvd_pow 256 (by omega)
    rw [← Nat.mod_mul_right_div_self, ← Nat.pow_succ, ← Nat.mod_mod_of_dvd _ dv, Nat.mul_add_mod,
      Nat.mod_mod, Nat.mod_mod_of_dvd _ dv, Nat.pow_succ, Nat.mod_mul_right_div_self]
  · rw [if_neg h]
    have e : (256 : Nat)^n = 256^m * 256^(n - m) := by rw [← Nat.pow_add]; congr 1; omega
    rw [e, ← Nat.div_div_eq_div_mul, ← Nat.div_div_eq_div_mul, Nat.mul_add_div hQ,
      Nat.div_eq_of_lt (Nat.mod_lt _ hQ), Nat.add_zero]

end MLDSA.KS.Rec
