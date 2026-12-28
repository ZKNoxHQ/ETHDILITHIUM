/- SPDX-License-Identifier: MIT
   The words of the draw record of DFQ44X2: the masks pushed by the challenge stage
   (bytes [22223, 22632) of the runtime) and the sign words of the draws 24, ..., 38.

   M3f: 0x03 in all 32 bytes; M4c: 0x04 in the first 11 bytes (draws 24..34 are shifted by 4 in
   the record); M8b: 0x08 in the first 16 bytes. -/
import MLDSA.KS.Rec.Words

set_option autoImplicit false

namespace MLDSA.KS.R44
open MLDSA MLDSA.KS MLDSA.KS.Evm
open MLDSA.KS.Dec (bt)
open MLDSA.KS.Rec (C0 C1 M8 or_bt and_bt)

def M3f : Nat := 0x0303030303030303030303030303030303030303030303030303030303030303
def M4c : Nat := 0x0404040404040404040404000000000000000000000000000000000000000000
def M8b : Nat := 0x0808080808080808080808080808080800000000000000000000000000000000

theorem m3f_bt : ∀ k, k < 32 → bt k M3f = 3 := by decide
theorem m4c_bt : ∀ k, k < 32 → bt k M4c = if k < 11 then 4 else 0 := by decide

set_option maxRecDepth 100000 in
theorem spr0b : ∀ b, b < 256 → ∀ k, k < 32 →
    bt k (wand (wmul b C0) M8b) = if k < 8 then 8 * (b / 2^k % 2) else 0 := by decide +kernel

set_option maxRecDepth 100000 in
theorem spr1b : ∀ b, b < 256 → ∀ k, k < 32 →
    bt k (wand (wmul b C1) M8b) = if 8 ≤ k ∧ k < 16 then 8 * (b / 2^(k - 8) % 2) else 0 := by decide +kernel

/-- Two bytes of sign bits spread over 16 bytes. -/
theorem sign_word44 (b3 b4 : Nat) (h3 : b3 < 256) (h4 : b4 < 256) (k : Nat) (hk : k < 16) :
    bt k (wand (wor (wmul b3 C0) (wmul b4 C1)) M8b) = 8 * ((if k < 8 then b3 else b4) / 2^(k % 8) % 2) := by
  have s0 := spr0b b3 h3 k (by omega)
  have s1 := spr1b b4 h4 k (by omega)
  have e : wand (wor (wmul b3 C0) (wmul b4 C1)) M8b = wor (wand (wmul b3 C0) M8b) (wand (wmul b4 C1) M8b) := by
    rw [wand, wand, wand, wor, wor]
    rw [Nat.and_comm, Nat.and_or_distrib_left, Nat.and_comm M8b, Nat.and_comm M8b]
  rw [e, wor, or_bt _ _ k (by omega), s0, s1]
  by_cases a : k < 8
  · rw [if_pos a, if_neg (by omega), if_pos a, Nat.or_zero, Nat.mod_eq_of_lt a]
  · rw [if_neg a, if_pos ⟨by omega, hk⟩, if_neg a, Nat.zero_or, show k % 8 = k - 8 by omega]

end MLDSA.KS.R44
