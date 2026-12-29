/- SPDX-License-Identifier: MIT
   L23c: the mask of the fast paths of the row helper of `_parseHintCalldata44`.

   The helper loads x = cdword cd j (the row is its low n bytes), pads it (`padW x n`: the bytes above the
   row are copies of the low byte, the last index), and ORs the one-hot words of bytes lo..31 (lo = 15, 8
   or 0 by the size of the row: `ohs`, Trees.lean).
   `bt_padW`: byte k of the padded word. `ohs_padW`: the OR over bytes lo..31 of the padded word is the
   OR over the n bytes of the row. `ohs_cdword`: on a calldata word, `ohs` is `orRange` of the
   key-specific hint decoder (MLDSA/KS/Hint/Rows.lean). -/
import L23c.Order
import L23c.Trees
import MLDSA.KS.Dec.Draw
import L8Swar
set_option autoImplicit false

namespace L23c
open MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Hint
open MLDSA.KS.Dec (bt bt_lt cdword_bt)

theorem wshl_one (s : Nat) (hs : s < 256) : wshl s 1 = 2 ^ s := by
  show (if s < 256 then (1 * 2^s) % 2^256 else 0) = _
  rw [if_pos hs, Nat.one_mul, Nat.mod_eq_of_lt (Nat.pow_lt_pow_right (by decide) hs)]

theorem ohs_bit (v b : Nat) : ∀ c lo, (ohs v lo c).testBit b = true ↔ ∃ k, lo ≤ k ∧ k < lo + c ∧ bt k v = b := by
  intro c
  induction c with
  | zero => intro lo; simp [ohs]; intro k h1 h2; omega
  | succ c ih =>
    intro lo
    simp only [ohs, wor, Nat.testBit_or, Bool.or_eq_true, wshl_one _ (bt_lt lo v), Nat.testBit_two_pow, ih,
      decide_eq_true_eq]
    constructor
    · rintro (h | ⟨k, h1, h2, h3⟩)
      · exact ⟨lo, Nat.le_refl _, by omega, h⟩
      · exact ⟨k, by omega, by omega, h3⟩
    · rintro ⟨k, h1, h2, h3⟩
      by_cases e : k = lo
      · subst e; exact Or.inl h3
      · exact Or.inr ⟨k, by omega, by omega, h3⟩

theorem ohs_lt (v : Nat) : ∀ c lo, ohs v lo c < 2 ^ 256 := by
  intro c
  induction c with
  | zero => intro lo; exact Nat.two_pow_pos 256
  | succ c ih =>
    intro lo
    simp only [ohs, wor, wshl_one _ (bt_lt lo v)]
    exact Nat.or_lt_two_pow (Nat.pow_lt_pow_right (by decide) (bt_lt lo v)) (ih _)

/-- Bit b of byte k (from the most significant one) of v. -/
theorem testBit_bt (v k b : Nat) (hk : k < 32) :
    (bt k v).testBit b = (decide (b < 8) && v.testBit (8 * (31 - k) + b)) := by
  show (if k < 32 then v / 256 ^ (31 - k) % 256 else 0).testBit b = _
  rw [if_pos hk, show (256 : Nat) = 2 ^ 8 from rfl, ← Nat.pow_mul, Nat.testBit_mod_two_pow,
    ← Nat.shiftRight_eq_div_pow, Nat.testBit_shiftRight, Nat.mul_comm 8 (31 - k)]

theorem bt_ext (v w k k' : Nat) (hk : k < 32) (hk' : k' < 32)
    (h : ∀ b, b < 8 → v.testBit (8 * (31 - k) + b) = w.testBit (8 * (31 - k') + b)) : bt k v = bt k' w := by
  apply Nat.eq_of_testBit_eq
  intro b
  rw [testBit_bt _ _ _ hk, testBit_bt _ _ _ hk']
  by_cases hb : b < 8
  · rw [h b hb]
  · simp [hb]

theorem ones_lit : (0x101010101010101010101010101010101010101010101010101010101010101 : Nat) = L8.ones 32 := by
  decide

/-- Bit p of the padded word. -/
theorem padW_bit (x n p : Nat) (hn : n ≤ 32) (hp : p < 256) :
    (padW x n).testBit p = if p < 8 * n then x.testBit p else x.testBit (p % 8) := by
  have h3 : wshl 3 n = 8 * n := by
    show (if 3 < 256 then (n * 2^3) % 2^256 else 0) = _; rw [if_pos (by decide)]; omega
  have hb : x &&& 255 < 256 := by
    rw [show (255 : Nat) = 2 ^ 8 - 1 from rfl, Nat.and_two_pow_sub_one_eq_mod]; exact Nat.mod_lt _ (by decide)
  have hR : wmul (wand 255 x) 0x101010101010101010101010101010101010101010101010101010101010101 =
      (x &&& 255) * L8.ones 32 := by
    show ((255 &&& x) * 0x101010101010101010101010101010101010101010101010101010101010101) % 2^256 = _
    rw [ones_lit, Nat.and_comm]
    apply Nat.mod_eq_of_lt
    have h1 := L8.ones_succ_mul 32
    have := Nat.mul_le_mul_right (L8.ones 32) (Nat.le_of_lt_succ hb)
    calc (x &&& 255) * L8.ones 32 ≤ 255 * L8.ones 32 := this
      _ < 256 ^ 32 := by omega
      _ = 2 ^ 256 := by decide
  unfold padW
  rw [hR]
  simp only [wor, wand, Nat.testBit_or, Nat.testBit_and, lowmask_bit n _ hn]
  rw [h3]
  have hsh : (wshl (8 * n) ((x &&& 255) * L8.ones 32)).testBit p =
      (decide (8 * n ≤ p) && ((x &&& 255) * L8.ones 32).testBit (p - 8 * n)) := by
    by_cases h : 8 * n < 256
    · show (if 8 * n < 256 then _ else 0).testBit p = _
      rw [if_pos h, show W = 2 ^ 256 from rfl, Nat.testBit_mod_two_pow, ← Nat.shiftLeft_eq, Nat.testBit_shiftLeft]
      simp [hp]
    · show (if 8 * n < 256 then _ else 0).testBit p = _
      rw [if_neg h, Nat.zero_testBit]
      rw [decide_eq_false (by omega), Bool.false_and]
  rw [hsh, L8.testBit_mul_ones _ _ _ hb, Nat.testBit_and]
  have h255 : (255 : Nat).testBit ((p - 8 * n) % 8) = true := by
    have : (p - 8 * n) % 8 < 8 := Nat.mod_lt _ (by decide)
    generalize (p - 8 * n) % 8 = r at this
    rcases r with _ | _ | _ | _ | _ | _ | _ | _ | r <;> first | rfl | omega
  rw [h255, Bool.and_true]
  by_cases h : p < 8 * n
  · rw [if_pos h, decide_eq_true h, Bool.and_true, decide_eq_false (by omega), Bool.false_and, Bool.or_false]
  · rw [if_neg h, decide_eq_false h, Bool.and_false, Bool.false_or, decide_eq_true (by omega),
      decide_eq_true (by omega), Bool.true_and, Bool.true_and,
      show (p - 8 * n) % 8 = p % 8 by omega]

/-- Byte k of the padded word: a byte of the row, or a copy of the low byte. -/
theorem bt_padW (x n k : Nat) (hn : n ≤ 32) (hk : k < 32) :
    bt k (padW x n) = if 32 - n ≤ k then bt k x else bt 31 x := by
  by_cases h : 32 - n ≤ k
  · rw [if_pos h]
    apply bt_ext _ _ _ _ hk hk
    intro b hb
    rw [padW_bit _ _ _ hn (by omega), if_pos (by omega)]
  · rw [if_neg h]
    apply bt_ext _ _ _ _ hk (by decide)
    intro b hb
    rw [padW_bit _ _ _ hn (by omega), if_neg (by omega), show (8 * (31 - k) + b) % 8 = b by omega,
      show 8 * (31 - 31) + b = b by omega]

/-- The OR over bytes lo..31 of the padded word is the OR over the row. -/
theorem ohs_padW (x n lo : Nat) (h1 : 1 ≤ n) (hn : n ≤ 32) (hlo : lo ≤ 32 - n) :
    ohs (padW x n) lo (32 - lo) = ohs x (32 - n) n := by
  apply Nat.eq_of_testBit_eq
  intro b
  apply Bool.eq_iff_iff.mpr
  rw [ohs_bit, ohs_bit]
  constructor
  · rintro ⟨k, k1, k2, k3⟩
    rw [bt_padW _ _ _ hn (by omega)] at k3
    by_cases h : 32 - n ≤ k
    · rw [if_pos h] at k3; exact ⟨k, h, by omega, k3⟩
    · rw [if_neg h] at k3; exact ⟨31, by omega, by omega, k3⟩
  · rintro ⟨k, k1, k2, k3⟩
    refine ⟨k, by omega, by omega, ?_⟩
    rw [bt_padW _ _ _ hn (by omega), if_pos k1]; exact k3

/-- `ohs` of a calldata word is `orRange` of its bytes. -/
theorem ohs_cdword (cd : Nat → UInt8) (off : Nat) : ∀ c lo, lo + c ≤ 32 →
    ohs (cdword cd off) lo c = orRange cd (off + lo) c := by
  intro c
  induction c with
  | zero => intro lo _; rfl
  | succ c ih =>
    intro lo h
    simp only [ohs, orRange, wor]
    rw [cdword_bt cd off lo (by omega), wshl_one _ (UInt8.toNat_lt _), ih (lo + 1) (by omega), Nat.add_assoc]

/-- The mask of a fast path. -/
theorem fast_mask (cd : Nat → UInt8) (j n lo : Nat) (h1 : 1 ≤ n) (hn : n ≤ 32) (hlo : lo ≤ 32 - n) :
    ohs (padW (cdword cd j) n) lo (32 - lo) = orRange cd (j + 32 - n) n := by
  rw [ohs_padW _ _ _ h1 hn hlo, ohs_cdword cd j n (32 - n) (by omega), show j + (32 - n) = j + 32 - n by omega]

end L23c
