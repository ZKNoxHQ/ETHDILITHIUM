/- SPDX-License-Identifier: MIT
   The words of the draw record of DFQ87X2: the masks pushed by the challenge stage (bytes
   [22504, 22941) of the runtime) and the two sign words, each spreading four bytes of signs over
   32 bytes.

   M3f: 0x03 in all 32 bytes; M4f: 0x04 in all 32 bytes (draws 0..31); M4c: 0x04 in the first 24
   bytes (draws 32..55, the draws 56..59 store their lane without the offset); M8f: 0x08 in all 32
   bytes; C3w: the multiplier of the fourth byte, whose product is shifted right by four bits. -/
import MLDSA.KS.Rec.Words

set_option autoImplicit false

namespace MLDSA.KS.H87
open MLDSA MLDSA.KS MLDSA.KS.Evm
open MLDSA.KS.Dec (bt)
open MLDSA.KS.Rec (C0 C1 C2 or_bt and_bt)

def M3f : Nat := 0x0303030303030303030303030303030303030303030303030303030303030303
def M4f : Nat := 0x0404040404040404040404040404040404040404040404040404040404040404
def M4c : Nat := 0x0404040404040404040404040404040404040404040404040000000000000000
def M8f : Nat := 0x0808080808080808080808080808080808080808080808080808080808080808
def C3w : Nat := 0x8040201008040201

theorem m3f_bt : ∀ k, k < 32 → bt k M3f = 3 := by decide
theorem m4f_bt : ∀ k, k < 32 → bt k M4f = 4 := by decide
theorem m4c_bt : ∀ k, k < 32 → bt k M4c = if k < 24 then 4 else 0 := by decide

set_option maxRecDepth 100000 in
theorem sp0 : ∀ b, b < 256 → ∀ k, k < 32 →
    bt k (wand (wmul b C0) M8f) = if k < 8 then 8 * (b / 2^k % 2) else 0 := by decide +kernel

set_option maxRecDepth 100000 in
theorem sp1 : ∀ b, b < 256 → ∀ k, k < 32 →
    bt k (wand (wmul b C1) M8f) = if 8 ≤ k ∧ k < 16 then 8 * (b / 2^(k - 8) % 2) else 0 := by decide +kernel

set_option maxRecDepth 100000 in
theorem sp2 : ∀ b, b < 256 → ∀ k, k < 32 →
    bt k (wand (wmul b C2) M8f) = if 16 ≤ k ∧ k < 24 then 8 * (b / 2^(k - 16) % 2) else 0 := by decide +kernel

set_option maxRecDepth 100000 in
theorem sp3 : ∀ b, b < 256 → ∀ k, k < 32 →
    bt k (wand (wshr 4 (wmul b C3w)) M8f) = if 24 ≤ k then 8 * (b / 2^(k - 24) % 2) else 0 := by decide +kernel

/-- Four bytes of sign bits spread over the 32 bytes of a word, as the stage computes it. -/
def SW87 (b0 b1 b2 b3 : Nat) : Nat :=
  wand (wor (wor (wmul b0 C0) (wmul b1 C1)) (wor (wmul b2 C2) (wshr 4 (wmul b3 C3w)))) M8f

theorem sign_word87 (b0 b1 b2 b3 : Nat) (h0 : b0 < 256) (h1 : b1 < 256) (h2 : b2 < 256) (h3 : b3 < 256)
    (k : Nat) (hk : k < 32) :
    bt k (SW87 b0 b1 b2 b3) =
      8 * ((if k < 8 then b0 else if k < 16 then b1 else if k < 24 then b2 else b3) / 2^(k % 8) % 2) := by
  have s0 := sp0 b0 h0 k hk
  have s1 := sp1 b1 h1 k hk
  have s2 := sp2 b2 h2 k hk
  have s3 := sp3 b3 h3 k hk
  have e : SW87 b0 b1 b2 b3 = wor (wor (wand (wmul b0 C0) M8f) (wand (wmul b1 C1) M8f))
      (wor (wand (wmul b2 C2) M8f) (wand (wshr 4 (wmul b3 C3w)) M8f)) := by
    unfold SW87
    rw [wand, wand, wand, wand, wand, wor, wor, wor, wor, wor, wor]
    rw [Nat.and_comm, Nat.and_or_distrib_left, Nat.and_or_distrib_left, Nat.and_or_distrib_left,
      Nat.and_comm M8f, Nat.and_comm M8f, Nat.and_comm M8f, Nat.and_comm M8f]
  rw [e, wor, wor, wor]
  rw [or_bt _ _ k hk, or_bt _ _ k hk, or_bt _ _ k hk, s0, s1, s2, s3]
  by_cases a : k < 8
  · rw [if_pos a, if_neg (by omega), if_neg (by omega), if_neg (by omega), if_pos a, Nat.or_zero, Nat.or_zero,
      Nat.or_zero, Nat.mod_eq_of_lt a]
  · by_cases b : k < 16
    · rw [if_neg a, if_pos ⟨by omega, b⟩, if_neg (by omega), if_neg (by omega), if_neg a, if_pos b, Nat.zero_or,
        Nat.or_zero, Nat.or_zero, show k % 8 = k - 8 by omega]
    · by_cases c : k < 24
      · rw [if_neg a, if_neg (by omega), if_pos ⟨by omega, c⟩, if_neg (by omega), if_neg a, if_neg b, if_pos c,
          Nat.zero_or, Nat.zero_or, Nat.or_zero, show k % 8 = k - 16 by omega]
      · rw [if_neg a, if_neg (by omega), if_neg (by omega), if_pos (by omega), if_neg a, if_neg b, if_neg c,
          Nat.zero_or, Nat.zero_or, Nat.zero_or, show k % 8 = k - 24 by omega]

end MLDSA.KS.H87
