/- SPDX-License-Identifier: MIT
   The four words of the draw record (host of DFQ65X2): arithmetic.

   idx_word: the index word (M3 xor w) + M4 on its bytes; no byte
   overflows, so the addition acts byte by byte.
   sign_word, sign_word2: the sign words. One byte of sign bits times a
   constant spreads its eight bits over eight bytes, bit 3 of each
   (spr0, spr1, spr2, closed by `decide`); the last draw takes bit 200 of
   the word of signs.
   sgn_bit: the bits of the little-endian number of the first eight bytes. -/
import MLDSA.KS.Rec.Loop

namespace MLDSA.KS.Rec
open MLDSA MLDSA.KS MLDSA.KS.Evm
open MLDSA.KS.Dec (bt)
open MLDSA.KS.Hint (lb mod_succ pow256 tb_bit)

def M3a : Nat := 0x0303030303030303030303030303030303030303030303030000000000000000
def M4a : Nat := 0x0404040404040404040404040404040404040404040404040000000000000000
def M3b : Nat := 0x0303030303030303030303030303030303030303030303030300000000000000
def M4b : Nat := 0x0404040404040404040404040404040404040404040000000000000000000000
def M8 : Nat := 0x0808080808080808080808080808080808080808080808080000000000000000
def C0 : Nat := 0x0804020100804020100000000000000000000000000000000000000000000000
def C1 : Nat := 0x080402010080402010000000000000000000000000000000
def C2 : Nat := 0x08040201008040201000000000000000
def C3 : Nat := 0x0800000000000000

/-! Bytes of sums, xors, ands and ors. -/

theorem add_low (a b : Nat) (h : ∀ n, n < 32 → lb a n + lb b n < 256) :
    ∀ n, n ≤ 32 → (a + b) % 256^n = a % 256^n + b % 256^n ∧ (a + b) / 256^n = a / 256^n + b / 256^n := by
  intro n
  induction n with
  | zero => intro _; simp [Nat.mod_one]
  | succ n ih =>
    intro hn
    obtain ⟨im, id⟩ := ih (by omega)
    have hl := h n (by omega)
    unfold lb at hl
    have hP1 : (0 : Nat) < 256^(n + 1) := Nat.pow_pos (by decide)
    have hm : (a + b) % 256^(n + 1) = a % 256^(n + 1) + b % 256^(n + 1) := by
      rw [mod_succ (a + b) n, mod_succ a n, mod_succ b n, im, id, Nat.add_mod, Nat.mod_eq_of_lt hl, Nat.mul_add]
      omega
    refine ⟨hm, ?_⟩
    have da := Nat.div_add_mod a (256^(n + 1))
    have db := Nat.div_add_mod b (256^(n + 1))
    have hlt : a % 256^(n + 1) + b % 256^(n + 1) < 256^(n + 1) := by rw [← hm]; exact Nat.mod_lt _ hP1
    have e : a + b = 256^(n + 1) * (a / 256^(n + 1) + b / 256^(n + 1)) + (a % 256^(n + 1) + b % 256^(n + 1)) := by
      rw [Nat.mul_add]; omega
    calc (a + b) / 256^(n + 1)
        = (256^(n + 1) * (a / 256^(n + 1) + b / 256^(n + 1)) + (a % 256^(n + 1) + b % 256^(n + 1))) / 256^(n + 1) := by
          rw [← e]
      _ = a / 256^(n + 1) + b / 256^(n + 1) := by
          rw [Nat.mul_add_div hP1, Nat.div_eq_of_lt hlt, Nat.add_zero]

/-- An addition without carry between bytes. -/
theorem add_bytes (a b : Nat) (ha : a < 2^256) (hb : b < 2^256) (h : ∀ n, n < 32 → lb a n + lb b n < 256) :
    wadd a b = a + b ∧ ∀ n, n < 32 → lb (a + b) n = lb a n + lb b n := by
  constructor
  · have := (add_low a b h 32 (Nat.le_refl _)).1
    show (a + b) % W = _
    rw [show W = 256^32 by decide, this, Nat.mod_eq_of_lt (by rw [show (256 : Nat)^32 = 2^256 by decide]; exact ha),
      Nat.mod_eq_of_lt (by rw [show (256 : Nat)^32 = 2^256 by decide]; exact hb)]
  · intro n hn
    have hl := h n hn
    unfold lb at hl ⊢
    rw [(add_low a b h n (by omega)).2, Nat.add_mod, Nat.mod_eq_of_lt hl]

theorem xor_lb (a b n : Nat) : lb (a ^^^ b) n = lb a n ^^^ lb b n := by
  unfold lb
  rw [← pow256, Nat.xor_div_two_pow, show (256 : Nat) = 2^8 from rfl, Nat.xor_mod_two_pow]

theorem and_lb (a b n : Nat) : lb (a &&& b) n = lb a n &&& lb b n := by
  unfold lb
  rw [← pow256, Nat.and_div_two_pow, show (256 : Nat) = 2^8 from rfl, Nat.and_mod_two_pow]

theorem or_lb (a b n : Nat) : lb (a ||| b) n = lb a n ||| lb b n := by
  unfold lb
  rw [← pow256, Nat.or_div_two_pow, show (256 : Nat) = 2^8 from rfl, Nat.or_mod_two_pow]

theorem xor_bt (a b k : Nat) (hk : k < 32) : bt k (a ^^^ b) = bt k a ^^^ bt k b := by
  rw [bt_lb _ k hk, bt_lb _ k hk, bt_lb _ k hk, xor_lb]

theorem and_bt (a b k : Nat) (hk : k < 32) : bt k (a &&& b) = bt k a &&& bt k b := by
  rw [bt_lb _ k hk, bt_lb _ k hk, bt_lb _ k hk, and_lb]

theorem or_bt (a b k : Nat) (hk : k < 32) : bt k (a ||| b) = bt k a ||| bt k b := by
  rw [bt_lb _ k hk, bt_lb _ k hk, bt_lb _ k hk, or_lb]

/-- The index word of a batch of draws. -/
theorem idx_word (M3 M4 w : Nat) (hw : w < 2^256) (hM3 : M3 < 2^256) (hM4 : M4 < 2^256)
    (h : ∀ k, k < 32 → (bt k M3 ^^^ bt k w) + bt k M4 < 256) :
    ∀ k, k < 32 → bt k (wadd (wxor M3 w) M4) = (bt k M3 ^^^ bt k w) + bt k M4 := by
  have hx : wxor M3 w < 2^256 := Nat.xor_lt_two_pow hM3 hw
  have hb : ∀ n, n < 32 → lb (wxor M3 w) n + lb M4 n < 256 := by
    intro n hn
    have := h (31 - n) (by omega)
    rw [bt_lb _ _ (by omega), bt_lb _ _ (by omega), bt_lb _ _ (by omega), show 31 - (31 - n) = n by omega] at this
    show lb (M3 ^^^ w) n + lb M4 n < 256
    rw [xor_lb]
    exact this
  obtain ⟨e1, e2⟩ := add_bytes (wxor M3 w) M4 hx hM4 hb
  intro k hk
  rw [e1, bt_lb _ k hk, e2 _ (by omega), bt_lb M3 k hk, bt_lb w k hk, bt_lb M4 k hk]
  show lb (M3 ^^^ w) (31 - k) + _ = _
  rw [xor_lb]

theorem m3a_bt : ∀ k, k < 32 → bt k M3a = if k < 24 then 3 else 0 := by decide
theorem m4a_bt : ∀ k, k < 32 → bt k M4a = if k < 24 then 4 else 0 := by decide
theorem m3b_bt : ∀ k, k < 32 → bt k M3b = if k < 25 then 3 else 0 := by decide
theorem m4b_bt : ∀ k, k < 32 → bt k M4b = if k < 21 then 4 else 0 := by decide

set_option maxRecDepth 100000 in
theorem xor3_le : ∀ x, x ≤ 251 → 3 ^^^ x ≤ 251 := by decide +kernel

/-! The sign words. -/

set_option maxRecDepth 100000 in
theorem spr0 : ∀ b, b < 256 → ∀ k, k < 32 →
    bt k (wand (wmul b C0) M8) = if k < 8 then 8 * (b / 2^k % 2) else 0 := by decide +kernel

set_option maxRecDepth 100000 in
theorem spr1 : ∀ b, b < 256 → ∀ k, k < 32 →
    bt k (wand (wmul b C1) M8) = if 8 ≤ k ∧ k < 16 then 8 * (b / 2^(k - 8) % 2) else 0 := by decide +kernel

set_option maxRecDepth 100000 in
theorem spr2 : ∀ b, b < 256 → ∀ k, k < 32 →
    bt k (wand (wmul b C2) M8) = if 16 ≤ k ∧ k < 24 then 8 * (b / 2^(k - 16) % 2) else 0 := by decide +kernel

/-- Three bytes of sign bits spread over 24 bytes. -/
theorem sign_word (b0 b1 b2 : Nat) (h0 : b0 < 256) (h1 : b1 < 256) (h2 : b2 < 256) (k : Nat) (hk : k < 24) :
    bt k (wand (wor (wor (wmul b0 C0) (wmul b1 C1)) (wmul b2 C2)) M8) =
      8 * ((if k < 8 then b0 else if k < 16 then b1 else b2) / 2^(k % 8) % 2) := by
  have s0 := spr0 b0 h0 k (by omega)
  have s1 := spr1 b1 h1 k (by omega)
  have s2 := spr2 b2 h2 k (by omega)
  have e : wand (wor (wor (wmul b0 C0) (wmul b1 C1)) (wmul b2 C2)) M8 =
      wor (wor (wand (wmul b0 C0) M8) (wand (wmul b1 C1) M8)) (wand (wmul b2 C2) M8) := by
    rw [wand, wand, wand, wand, wor, wor, wor, wor]
    rw [Nat.and_comm, Nat.and_or_distrib_left, Nat.and_or_distrib_left, Nat.and_comm M8, Nat.and_comm M8, Nat.and_comm M8]
  rw [e, wor, wor]
  rw [or_bt _ _ k (by omega), or_bt _ _ k (by omega), s0, s1, s2]
  by_cases a : k < 8
  · rw [if_pos a, if_neg (by omega), if_neg (by omega), if_pos a, Nat.or_zero, Nat.or_zero, Nat.mod_eq_of_lt a]
  · by_cases b : k < 16
    · rw [if_neg a, if_pos ⟨by omega, b⟩, if_neg (by omega), if_neg a, if_pos b, Nat.zero_or, Nat.or_zero,
        show k % 8 = k - 8 by omega]
    · rw [if_neg a, if_neg (by omega), if_pos ⟨by omega, by omega⟩, if_neg a, if_neg b, Nat.zero_or, Nat.zero_or,
        show k % 8 = k - 16 by omega]

theorem c3_bt : ∀ e, e < 2 → ∀ k, k < 32 → bt k (2^59 * e) = if k = 24 then 8 * e else 0 := by decide

/-- Bit 200 of the word of signs, placed in byte 24. -/
theorem last_sign (sw k : Nat) (hk : k < 32) :
    bt k (wand (wshr 141 sw) C3) = if k = 24 then 8 * (bt 6 sw % 2) else 0 := by
  have e : wand (wshr 141 sw) C3 = 2^59 * (bt 6 sw % 2) := by
    show (if 141 < 256 then sw / 2^141 else 0) &&& C3 = _
    rw [if_pos (by decide), show C3 = 2^59 by decide]
    apply Nat.eq_of_testBit_eq
    intro j
    rw [Nat.testBit_and, Nat.testBit_two_pow, Nat.testBit_div_two_pow]
    have hb := tb_bit sw 25 0 (by decide)
    rw [show 8 * 25 + 0 = 200 from rfl, Nat.pow_zero, Nat.div_one] at hb
    have e6 : bt 6 sw = sw / 256^25 % 256 := rfl
    by_cases hj : 59 = j
    · subst hj
      rw [decide_eq_true rfl, Bool.and_true, show 59 + 141 = 200 from rfl, hb, e6]
      rcases Nat.mod_two_eq_zero_or_one (sw / 256^25 % 256) with z | z
      · rw [z, decide_eq_false (by omega), Nat.mul_zero, Nat.zero_testBit]
      · rw [z, decide_eq_true rfl, Nat.mul_one, Nat.testBit_two_pow_self]
    · rw [decide_eq_false hj, Bool.and_false]
      rcases Nat.mod_two_eq_zero_or_one (bt 6 sw) with z | z
      · rw [z, Nat.mul_zero, Nat.zero_testBit]
      · rw [z, Nat.mul_one, Nat.testBit_two_pow, decide_eq_false hj]
  rw [e]
  exact c3_bt _ (Nat.mod_lt _ (by decide)) k hk

/-- The second sign word: three bytes spread, and the sign of the last draw. -/
theorem sign_word2 (b3 b4 b5 sw : Nat) (h3 : b3 < 256) (h4 : b4 < 256) (h5 : b5 < 256) (k : Nat) (hk : k < 25) :
    bt k (wor (wand (wor (wor (wmul b3 C0) (wmul b4 C1)) (wmul b5 C2)) M8) (wand (wshr 141 sw) C3)) =
      if k < 24 then 8 * ((if k < 8 then b3 else if k < 16 then b4 else b5) / 2^(k % 8) % 2)
      else 8 * (bt 6 sw % 2) := by
  rw [wor.eq_1 (wand (wor (wor (wmul b3 C0) (wmul b4 C1)) (wmul b5 C2)) M8) (wand (wshr 141 sw) C3)]
  rw [or_bt _ _ k (by omega), last_sign sw k (by omega)]
  by_cases h : k < 24
  · rw [sign_word b3 b4 b5 h3 h4 h5 k h, if_pos h,
      show (if k = 24 then 8 * (bt 6 sw % 2) else 0) = 0 from if_neg (by omega), Nat.or_zero]
  · have e : k = 24 := by omega
    subst e
    have z : bt 24 (wand (wor (wor (wmul b3 C0) (wmul b4 C1)) (wmul b5 C2)) M8) = 0 := by
      rw [wand.eq_1 (wor (wor (wmul b3 C0) (wmul b4 C1)) (wmul b5 C2)) M8]
      rw [and_bt _ _ 24 (by decide), show bt 24 M8 = 0 by decide, Nat.and_zero]
    rw [z, if_pos rfl, if_neg (by decide), Nat.zero_or]

/-- The number written by eight bytes, the first byte lowest. -/
def sgn8 (t : Nat → Nat) : Nat :=
  t 0 + 256 * t 1 + 256^2 * t 2 + 256^3 * t 3 + 256^4 * t 4 + 256^5 * t 5 + 256^6 * t 6 + 256^7 * t 7

/-- Bit 8a + j of the sign number is bit j of byte a. -/
theorem sgn_bit (t : Nat → Nat) (ht : ∀ a, a < 8 → t a < 256) (a j : Nat) (ha : a < 8) (hj : j < 8) :
    sgn8 t / 2^(8 * a + j) % 2 = t a / 2^j % 2 := by
  have h0 := ht 0 (by decide); have h1 := ht 1 (by decide); have h2 := ht 2 (by decide); have h3 := ht 3 (by decide)
  have h4 := ht 4 (by decide); have h5 := ht 5 (by decide); have h6 := ht 6 (by decide); have h7 := ht 7 (by decide)
  have hd : sgn8 t / 256^a % 256 = t a := by
    unfold sgn8
    have cs : a = 0 ∨ a = 1 ∨ a = 2 ∨ a = 3 ∨ a = 4 ∨ a = 5 ∨ a = 6 ∨ a = 7 := by omega
    rcases cs with rfl | rfl | rfl | rfl | rfl | rfl | rfl | rfl <;> omega
  have tb := tb_bit (sgn8 t) a j hj
  rw [Nat.testBit_eq_decide_div_mod_eq, hd] at tb
  have := Nat.mod_two_eq_zero_or_one (sgn8 t / 2^(8 * a + j))
  have := Nat.mod_two_eq_zero_or_one (t a / 2^j)
  by_cases c : t a / 2^j % 2 = 1
  · rw [decide_eq_true c] at tb
    rw [c]; exact of_decide_eq_true tb
  · rw [decide_eq_false c] at tb
    have := of_decide_eq_false tb
    omega

end MLDSA.KS.Rec
