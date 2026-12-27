/- SPDX-License-Identifier: MIT
   Non-vacuity of the host hypotheses of `S44.slab_terminal` and
   `S87.slab_terminal`: for any terminal input, the input a key contract
   would get as a slice of the terminal output (one 136-byte record per
   quartet for 44; the two group outputs 8192 bytes apart, zero bytes after
   the records, for 87) satisfies them. `ForwardOutN` itself is met by the
   deployed forward kernel (`L5.forwardOutN_of_blocks`). -/
import L5.Phase44
import L5.Phase87

set_option autoImplicit false

namespace MLDSA.KS.L5W
open MLDSA MLDSA.KS MLDSA.KS.Evm

theorem termMem44_lt (cdT : Nat → UInt8) (a : Nat) : QT44.termMem cdT a < 256 :=
  mstoreAll_lt _ _ (fun _ => by decide) a

theorem termMem87_lt (cdT : Nat → UInt8) (a : Nat) : QT87.termMem cdT a < 256 :=
  mstoreAll_lt _ _ (fun _ => by decide) a

theorem toNat_ofNat_lt (v : Nat) (h : v < 256) : (UInt8.ofNat v).toNat = v := by
  rw [u8]; exact Nat.mod_eq_of_lt h

/-- Input of a 44 key contract for the quartets first .. first + nq - 1: the records of the terminal. -/
def slice44 (cdT : Nat → UInt8) (first nq : Nat) : Nat → UInt8 :=
  fun a => if a < 136*nq then UInt8.ofNat (QT44.termMem cdT (QT44.recA first + a)) else 0

theorem slice44_hw (cdT : Nat → UInt8) (first nq : Nat) :
    ∀ m, m < nq → ∀ off, off ≤ 96 →
      cdword (slice44 cdT first nq) (136*m + off) = wordN 32 (QT44.termMem cdT) (QT44.recA (first + m) + off) := by
  intro m hm off hoff
  unfold cdword
  rw [wordAt_eq]
  apply S87.wordN_congr'
  intro i hi
  have hlt : 136*m + off + i < 136*nq := by
    have : 136*m + 136 ≤ 136*nq := by omega
    omega
  simp only [slice44, if_pos hlt]
  rw [toNat_ofNat_lt _ (termMem44_lt _ _)]
  congr 1
  unfold QT44.recA; omega

/-- Input of an 87 key contract: the records of the two terminal calls, 8192 bytes apart, zero elsewhere. -/
def slice87 (cdT : Nat → Nat → UInt8) (first nq : Nat) : Nat → UInt8 :=
  fun a => if a / 8192 < 2 ∧ a % 8192 < 128*nq then
    UInt8.ofNat (QT87.termMem (cdT (a / 8192)) (128*first + a % 8192)) else 0

theorem slice87_hyps (cdT : Nat → Nat → UInt8) (first nq : Nat) (hnq : nq ≤ 63) :
    (∀ g, g < 2 → ∀ m, m < nq → ∀ off, off < 128 →
      (slice87 cdT first nq (8192*g + 128*m + off)).toNat = QT87.termMem (cdT g) (128*(first + m) + off)) ∧
    (∀ g, g < 2 → ∀ j, j < 7 → slice87 cdT first nq (8192*g + 128*nq + j) = 0) := by
  constructor
  · intro g hg m hm off hoff
    have hlt : 128*m + off < 128*nq := by
      have : 128*m + 128 ≤ 128*nq := by omega
      omega
    have e1 : (8192*g + 128*m + off) / 8192 = g := by omega
    have e2 : (8192*g + 128*m + off) % 8192 = 128*m + off := by omega
    simp only [slice87, e1, e2, hg, hlt, and_self, if_true]
    rw [toNat_ofNat_lt _ (termMem87_lt _ _)]
    congr 1; omega
  · intro g hg j hj
    have e2 : (8192*g + 128*nq + j) % 8192 = 128*nq + j := by omega
    simp only [slice87, e2]
    rw [if_neg (by omega)]

end MLDSA.KS.L5W
