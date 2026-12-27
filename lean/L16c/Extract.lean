/- SPDX-License-Identifier: MIT
   L16c: the extraction of inv.py on a word: E = FM_s & ((HI7 & (N + DELTA)) * (88 << 8 s)) holds, for each lane t,
   L16a's `extractLane N t` (= floor(88 (lane_t & ~127) / 2^56) of N + DELTA) at bit 56 (t + 1) + 8 s, and nothing
   else: the product of the four lanes by 88 has no carry into the fields (the remainders are multiples of 1024,
   the fields below 88). -/
import L16c.InvRun
import L16c.Arith
set_option autoImplicit false

namespace L16c
open MLDSA.KS MLDSA.KS.Evm

theorem and_hi7 (a : Nat) (ha : a < 2^56) : a &&& (2^56 - 2^7) = a / 2^7 * 2^7 := by
  apply Nat.eq_of_testBit_eq
  intro i
  rw [Nat.testBit_and, show (2^56 - 2^7 : Nat) = 2^7 * (2^49 - 1) + 0 by decide,
    show a / 2^7 * 2^7 = 2^7 * (a / 2^7) + 0 by omega,
    Nat.testBit_two_pow_mul_add _ (by decide : 0 < 2^7), Nat.testBit_two_pow_mul_add _ (by decide : 0 < 2^7)]
  split
  · simp
  · rw [Nat.testBit_two_pow_sub_one, Nat.testBit_div_two_pow, show i - 7 + 7 = i by omega]
    by_cases hi : i - 7 < 49
    · simp [hi]
    · simp only [hi, decide_false, Bool.and_false]
      exact (Nat.testBit_lt_two_pow (Nat.lt_of_lt_of_le ha (Nat.pow_le_pow_right (by decide) (by omega)))).symm

theorem and_hi7L (a : Nat) (ha : a < 72057594037927936) : a &&& 72057594037927808 = a / 128 * 128 :=
  and_hi7 a ha

theorem and_127 (a : Nat) : a &&& 127 = a % 128 := Nat.and_two_pow_sub_one_eq_mod a 7

theorem rv11_eq : rv 11 = 72057594037927808 + 72057594037927936 * (72057594037927808 + 72057594037927936 *
    (72057594037927808 + 72057594037927936 * (72057594037927808 + 72057594037927936 * 0))) := by decide

/-- The mask of the fields of slot 0, as digits. -/
def FM0d : Nat := 0 + 72057594037927936 * (127 + 72057594037927936 * (127 + 72057594037927936 *
    (127 + 72057594037927936 * 127)))

theorem rvFM_eq (s : Nat) (hs : s < 4) : rv (17 + s) = FM0d * 2 ^ (8 * s) := by
  match s, hs with
  | 0, _ => decide
  | 1, _ => decide
  | 2, _ => decide
  | 3, _ => decide

theorem and_mul_pow (a b k : Nat) : (a * 2 ^ k) &&& (b * 2 ^ k) = (a &&& b) * 2 ^ k := by
  rw [← Nat.shiftLeft_eq, ← Nat.shiftLeft_eq, ← Nat.shiftLeft_eq, Nat.shiftLeft_and_distrib]

/-- The product of the masked lanes by 88 2^(8 s): digits d_t = rem_t + f_(t−1) and f_3 on top. -/
theorem mul88 (L0 L1 L2 L3 k : Nat) (hk : k ≤ 24) :
    88 * 2 ^ k * (L0 + 72057594037927936 * (L1 + 72057594037927936 * (L2 + 72057594037927936 * (L3 + 72057594037927936 * 0)))) =
      (88 * L0 % 72057594037927936 + 72057594037927936 * (88 * L1 % 72057594037927936 + 88 * L0 / 72057594037927936 +
        72057594037927936 * (88 * L2 % 72057594037927936 + 88 * L1 / 72057594037927936 +
        72057594037927936 * (88 * L3 % 72057594037927936 + 88 * L2 / 72057594037927936 +
        72057594037927936 * (88 * L3 / 72057594037927936))))) * 2 ^ k := by
  have e0 := Nat.div_add_mod (88 * L0) 72057594037927936
  have e1 := Nat.div_add_mod (88 * L1) 72057594037927936
  have e2 := Nat.div_add_mod (88 * L2) 72057594037927936
  have e3 := Nat.div_add_mod (88 * L3) 72057594037927936
  generalize 88 * L0 / 72057594037927936 = f0 at e0 ⊢
  generalize 88 * L1 / 72057594037927936 = f1 at e1 ⊢
  generalize 88 * L2 / 72057594037927936 = f2 at e2 ⊢
  generalize 88 * L3 / 72057594037927936 = f3 at e3 ⊢
  generalize 88 * L0 % 72057594037927936 = r0 at e0 ⊢
  generalize 88 * L1 % 72057594037927936 = r1 at e1 ⊢
  generalize 88 * L2 % 72057594037927936 = r2 at e2 ⊢
  generalize 88 * L3 % 72057594037927936 = r3 at e3 ⊢
  generalize 2 ^ k = P
  rw [Nat.mul_comm 88 P, Nat.mul_assoc P 88]
  rw [Nat.mul_comm _ P]
  congr 1
  omega

theorem fr (L : Nat) (hL : L < 72057594037927936) (hm : L % 128 = 0) :
    88 * L % 72057594037927936 % 128 = 0 ∧ 88 * L % 72057594037927936 ≤ 72057594037927936 - 128 ∧
      88 * L / 72057594037927936 < 88 := by
  omega

theorem lane7 (x : Nat) (hx : x < 72057594037927936) : x / 128 * 128 < 72057594037927936 ∧ x / 128 * 128 % 128 = 0 := by
  omega

/-- The fields after the mask: digits (0, f0, f1, f2, f3) times 2^(8 s). -/
theorem fields (r0 r1 r2 r3 f0 f1 f2 f3 : Nat) (h0 : r0 % 128 = 0 ∧ r0 ≤ 72057594037927936 - 128 ∧ f0 < 88)
    (h1 : r1 % 128 = 0 ∧ r1 ≤ 72057594037927936 - 128 ∧ f1 < 88) (h2 : r2 % 128 = 0 ∧ r2 ≤ 72057594037927936 - 128 ∧ f2 < 88)
    (h3 : r3 % 128 = 0 ∧ r3 ≤ 72057594037927936 - 128 ∧ f3 < 88) :
    (r0 + 72057594037927936 * (r1 + f0 + 72057594037927936 * (r2 + f1 + 72057594037927936 * (r3 + f2 +
      72057594037927936 * f3)))) &&& FM0d =
      0 + 72057594037927936 * (f0 + 72057594037927936 * (f1 + 72057594037927936 * (f2 + 72057594037927936 * f3))) := by
  unfold FM0d
  rw [and_splitL _ _ _ _ (by omega) (by decide), and_splitL _ _ _ _ (by omega) (by decide),
    and_splitL _ _ _ _ (by omega) (by decide), and_splitL _ _ _ _ (by omega) (by decide),
    Nat.and_zero, and_127, and_127, and_127, and_127]
  omega

theorem digits_lt (r0 r1 r2 r3 f0 f1 f2 f3 : Nat) (h0 : r0 ≤ 72057594037927936 - 128 ∧ f0 < 88)
    (h1 : r1 ≤ 72057594037927936 - 128 ∧ f1 < 88) (h2 : r2 ≤ 72057594037927936 - 128 ∧ f2 < 88)
    (h3 : r3 ≤ 72057594037927936 - 128 ∧ f3 < 88) :
    r0 + 72057594037927936 * (r1 + f0 + 72057594037927936 * (r2 + f1 + 72057594037927936 * (r3 + f2 +
      72057594037927936 * f3))) < 2 ^ 231 := by
  have : (2 : Nat) ^ 231 = 3450873173395281893717377931138512726225554486085193277581262111899648 := by decide
  rw [this]
  omega

theorem extWord_digits (N s : Nat) (hs : s < 4) :
    extWord N s = (0 + 72057594037927936 * (88 * (dg 0 (wadd S16a.DELTA N) / 128 * 128) / 72057594037927936 +
      72057594037927936 * (88 * (dg 1 (wadd S16a.DELTA N) / 128 * 128) / 72057594037927936 +
      72057594037927936 * (88 * (dg 2 (wadd S16a.DELTA N) / 128 * 128) / 72057594037927936 +
      72057594037927936 * (88 * (dg 3 (wadd S16a.DELTA N) / 128 * 128) / 72057594037927936))))) * 2 ^ (8 * s) := by
  unfold extWord
  have hX : wadd S16a.DELTA N < Wd := by
    unfold wadd; exact Nat.lt_of_lt_of_le (Nat.mod_lt _ (by decide)) (by decide)
  generalize wadd S16a.DELTA N = X at hX ⊢
  have e := hUe_t X hX
  have b0 := dg_lt 0 X
  have b1 := dg_lt 1 X
  have b2 := dg_lt 2 X
  have b3 := dg_lt 3 X
  generalize dg 0 X = x0 at e b0 ⊢
  generalize dg 1 X = x1 at e b1 ⊢
  generalize dg 2 X = x2 at e b2 ⊢
  generalize dg 3 X = x3 at e b3 ⊢
  generalize X / 26959946667150639794667015087019630673637144422540572481103610249216 = x4 at e
  subst e
  rw [wand_eq, wand_eq, wmul_eq, Nat.and_comm (rv 11), rv11_eq,
    and_splitL _ _ _ _ b0 (by decide), and_splitL _ _ _ _ b1 (by decide),
    and_splitL _ _ _ _ b2 (by decide), and_splitL _ _ _ _ b3 (by decide), Nat.and_zero,
    and_hi7L _ b0, and_hi7L _ b1, and_hi7L _ b2, and_hi7L _ b3,
    mul88 _ _ _ _ (8 * s) (by omega)]
  obtain ⟨c0, m0⟩ := lane7 x0 b0
  obtain ⟨c1, m1⟩ := lane7 x1 b1
  obtain ⟨c2, m2⟩ := lane7 x2 b2
  obtain ⟨c3, m3⟩ := lane7 x3 b3
  generalize x0 / 128 * 128 = L0 at c0 m0 ⊢
  generalize x1 / 128 * 128 = L1 at c1 m1 ⊢
  generalize x2 / 128 * 128 = L2 at c2 m2 ⊢
  generalize x3 / 128 * 128 = L3 at c3 m3 ⊢
  obtain ⟨q0, r0b, f0b⟩ := fr L0 c0 m0
  obtain ⟨q1, r1b, f1b⟩ := fr L1 c1 m1
  obtain ⟨q2, r2b, f2b⟩ := fr L2 c2 m2
  obtain ⟨q3, r3b, f3b⟩ := fr L3 c3 m3
  generalize 88 * L0 / 72057594037927936 = f0 at f0b ⊢
  generalize 88 * L1 / 72057594037927936 = f1 at f1b ⊢
  generalize 88 * L2 / 72057594037927936 = f2 at f2b ⊢
  generalize 88 * L3 / 72057594037927936 = f3 at f3b ⊢
  generalize 88 * L0 % 72057594037927936 = r0 at q0 r0b ⊢
  generalize 88 * L1 % 72057594037927936 = r1 at q1 r1b ⊢
  generalize 88 * L2 % 72057594037927936 = r2 at q2 r2b ⊢
  generalize 88 * L3 % 72057594037927936 = r3 at q3 r3b ⊢
  have hlt := digits_lt r0 r1 r2 r3 f0 f1 f2 f3 ⟨r0b, f0b⟩ ⟨r1b, f1b⟩ ⟨r2b, f2b⟩ ⟨r3b, f3b⟩
  have hW : W = 2 ^ 256 := by unfold W; rfl
  rw [Nat.mod_eq_of_lt]
  · rw [rvFM_eq s hs, and_mul_pow, Nat.and_comm FM0d,
      fields r0 r1 r2 r3 f0 f1 f2 f3 ⟨q0, r0b, f0b⟩ ⟨q1, r1b, f1b⟩ ⟨q2, r2b, f2b⟩ ⟨q3, r3b, f3b⟩]
  · rw [hW]
    have hp : 2 ^ (8 * s) ≤ 2 ^ 24 := Nat.pow_le_pow_right (by decide) (by omega)
    calc _ < 2 ^ 231 * 2 ^ 24 := Nat.lt_of_lt_of_le (Nat.mul_lt_mul_of_pos_right hlt (Nat.two_pow_pos _))
            (Nat.mul_le_mul_left _ hp)
      _ ≤ 2 ^ 256 := by decide

theorem lane_dg (w t : Nat) (ht : t < 4) : S16a.lane w t = dg t w := by
  have hB : S16a.B = 72057594037927936 := by decide
  unfold S16a.lane
  rw [hB]
  match t, ht with
  | 0, _ => rw [dg0, Nat.pow_zero, Nat.div_one]
  | 1, _ => rw [dg1, Nat.pow_one]
  | 2, _ => rw [dg2, show (72057594037927936 : Nat) ^ 2 = 5192296858534827628530496329220096 by decide]
  | 3, _ => rw [dg3, show (72057594037927936 : Nat) ^ 3 = 374144419156711147060143317175368453031918731001856 by decide]

theorem extractLane_eq (N t : Nat) (ht : t < 4) :
    S16a.extractLane N t = 88 * (dg t (wadd S16a.DELTA N) / 128 * 128) / 72057594037927936 := by
  unfold S16a.extractLane
  rw [lane_dg _ t ht]
  have hw : (N + S16a.DELTA) % S16a.W256 = wadd S16a.DELTA N := by
    unfold wadd; rw [W_eq, Nat.add_comm]
  have hB : S16a.B = 72057594037927936 := by decide
  rw [hw, hB, show (2 : Nat) ^ 7 = 128 by decide, Nat.mul_comm _ 88]

/-- **The extraction word.** `extWord N s` (inv.py `extract` with slot s) holds `extractLane N t` of L16a at bit
    56 (t + 1) + 8 s for t = 0..3, and zeros elsewhere. -/
theorem extWord_lanes (N s : Nat) (hs : s < 4) :
    extWord N s = (0 + 72057594037927936 * (S16a.extractLane N 0 + 72057594037927936 * (S16a.extractLane N 1 +
      72057594037927936 * (S16a.extractLane N 2 + 72057594037927936 * S16a.extractLane N 3)))) * 2 ^ (8 * s) := by
  rw [extWord_digits N s hs, extractLane_eq N 0 (by decide), extractLane_eq N 1 (by decide),
    extractLane_eq N 2 (by decide), extractLane_eq N 3 (by decide)]

end L16c
