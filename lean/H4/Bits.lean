/- SPDX-License-Identifier: MIT
   Lanes and their bits: the sources of Exp.lean are the lanes of the sponge blocks and of the hint. -/
import H4.Segs
import H4.HintStates
import X4.RoundDef
set_option autoImplicit false

namespace MLDSA.KS.H4
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Host

/-- Two lanes with the same 64 bits. -/
theorem lane_ext (a b : Nat) (ha : a < 2^64) (hb : b < 2^64) (h : ∀ z, z < 64 → a.testBit z = b.testBit z) : a = b := by
  apply Nat.eq_of_testBit_eq
  intro z
  by_cases hz : z < 64
  · exact h z hz
  · rw [Nat.testBit_lt_two_pow (Nat.lt_of_lt_of_le ha (Nat.pow_le_pow_right (by decide) (by omega))),
      Nat.testBit_lt_two_pow (Nat.lt_of_lt_of_le hb (Nat.pow_le_pow_right (by decide) (by omega)))]

/-- n bits as a number. -/
def bitsN (f : Nat → Bool) : Nat → Nat
  | 0 => 0
  | n + 1 => bitsN f n + (if f n then 2^n else 0)

theorem bitsN_lt (f : Nat → Bool) (n : Nat) : bitsN f n < 2^n := by
  induction n with
  | zero => exact Nat.one_pos
  | succ n ih => unfold bitsN; rw [Nat.pow_succ]; split <;> omega

theorem bitsN_testBit (f : Nat → Bool) (n z : Nat) (hz : z < n) : (bitsN f n).testBit z = f z := by
  induction n with
  | zero => omega
  | succ n ih =>
    unfold bitsN
    have hl := bitsN_lt f n
    by_cases e : z = n
    · subst e
      cases hf : f z
      · simp only [Bool.false_eq_true, if_false, Nat.add_zero]
        exact Nat.testBit_lt_two_pow hl
      · simp only [if_true]
        rw [Nat.add_comm, Nat.testBit_two_pow_add_eq, Nat.testBit_lt_two_pow hl]; rfl
    · rw [← ih (by omega)]
      cases hf : f n
      · simp
      · simp only [if_true]
        rw [Nat.add_comm, Nat.testBit_two_pow_add_gt (by omega)]

theorem wordN_testBit (f : Nat → Nat) (o : Nat) (hf : ∀ x, f x < 256) : ∀ (n q : Nat), q < 8 * n →
    (wordN n f o).testBit q = (f (o + n - 1 - q / 8)).testBit (q % 8) := by
  intro n
  induction n with
  | zero => intro q h; omega
  | succ n ih =>
    intro q h
    rw [wordN_succ, show wordN n f o * 256 = 2^8 * wordN n f o by omega, Nat.testBit_two_pow_mul_add _ (hf _)]
    by_cases hq : q < 8
    · rw [if_pos hq, show q / 8 = 0 by omega, show q % 8 = q by omega]; rfl
    · rw [if_neg hq, ih (q - 8) (by omega), show o + (n + 1) - 1 - q / 8 = o + n - 1 - (q - 8) / 8 by omega,
        show (q - 8) % 8 = q % 8 by omega]

theorem le64_testBit (f : Nat → Nat) (hf : ∀ x, f x < 256) (a z : Nat) (hz : z < 64) :
    (le64 f a).testBit z = (f (a + z / 8)).testBit (z % 8) := by
  unfold le64
  rw [wordN_testBit _ 0 (fun x => hf _) 8 z (by omega)]
  show (f (a + 7 - (0 + 8 - 1 - z / 8))).testBit _ = _
  rw [show a + 7 - (0 + 8 - 1 - z / 8) = a + z / 8 by omega]

theorem getD_lt (B : List Nat) (hB : ∀ v ∈ B, v < 256) (x : Nat) : B.getD x 0 < 256 := by
  rw [List.getD_eq_getElem?_getD]
  cases h : B[x]? with
  | none => decide
  | some v => exact hB v (List.mem_of_getElem? h)

theorem laneOf_testBit (B : List Nat) (hB : ∀ v ∈ B, v < 256) (i z : Nat) (hz : z < 64) :
    (laneOf B i).testBit z = (B.getD (8 * i + z / 8) 0).testBit (z % 8) :=
  le64_testBit _ (getD_lt B hB) _ z hz

theorem laneOf_lt (B : List Nat) (hB : ∀ v ∈ B, v < 256) (i : Nat) : laneOf B i < 2^64 := le64_lt _ _ (getD_lt B hB)

theorem xorS_append (cd : Nat → UInt8) (m0 : Nat → Nat) (a b : List Nat) :
    xorS cd m0 (a ++ b) = Bool.xor (xorS cd m0 a) (xorS cd m0 b) := by
  induction a with
  | nil => simp [xorS]
  | cons s a ih => simp only [List.cons_append, xorS, ih, Bool.xor_assoc]

theorem xorS_one (cd : Nat → UInt8) (m0 : Nat → Nat) (s : Nat) : xorS cd m0 [s] = srcV cd m0 s := by
  simp [xorS]

end MLDSA.KS.H4
