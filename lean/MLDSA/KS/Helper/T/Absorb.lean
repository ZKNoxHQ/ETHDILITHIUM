/- SPDX-License-Identifier: MIT
   L2c: the sponge state after k full blocks (`chainS`), and `absorb` as the last padded block XORed
   into it (`absorb_chain`). -/
import MLDSA.KS.Host.ShakeLink
import MLDSA.KS.Q.Tail

namespace MLDSA.KS.Helper
open MLDSA.KS MLDSA.KS.Host MLDSA.KS.Q

/-- The state after the first k full blocks of I. -/
def chainS (P : (Nat → Nat) → Nat → Nat) (I : List Nat) : Nat → Nat → Nat
  | 0 => fun _ => 0
  | k + 1 => P (xorBlock (chainS P I k) ((I.drop (136 * k)).take 136))

theorem absorbN_chain (P : (Nat → Nat) → Nat → Nat) (I : List Nat) :
    ∀ m k, absorbN P m (chainS P I k) (I.drop (136 * k)) = P (xorBlock (chainS P I (k + m)) (padBlock (I.drop (136 * (k + m)))))
  | 0, k => rfl
  | m + 1, k => by
    show absorbN P m (P (xorBlock (chainS P I k) ((I.drop (136 * k)).take 136))) ((I.drop (136 * k)).drop 136) = _
    rw [List.drop_drop, show 136 * k + 136 = 136 * (k + 1) by omega]
    rw [show k + (m + 1) = (k + 1) + m by omega]
    exact absorbN_chain P I m (k + 1)

theorem absorb_chain (P : (Nat → Nat) → Nat → Nat) (I : List Nat) :
    absorb P I = P (xorBlock (chainS P I (I.length / 136)) (padBlock (I.drop (136 * (I.length / 136))))) := by
  unfold absorb
  have := absorbN_chain P I (I.length / 136) 0
  simp only [Nat.mul_zero, List.drop_zero, Nat.zero_add] at this
  exact this

/-- A block of the input as calldata bytes. -/
theorem blk_getD (I : List Nat) (hI : ∀ v ∈ I, v < 256) (b j : Nat) :
    ((I.drop b).take 136).getD j 0 = if j < 136 then (cdOfL I (b + j)).toNat else 0 := by
  unfold cdOfL
  rw [List.getD_eq_getElem?_getD, List.getElem?_take]
  split
  · rw [List.getElem?_drop, ← List.getD_eq_getElem?_getD, UInt8.toNat_ofNat', Nat.mod_eq_of_lt]
    rw [List.getD_eq_getElem?_getD]
    cases h : I[b + j]? with
    | none => simp
    | some v => simpa using hI v (List.mem_of_getElem? h)
  · rfl

theorem drop_getD (I : List Nat) (hI : ∀ v ∈ I, v < 256) (b j : Nat) :
    (I.drop b).getD j 0 = (cdOfL I (b + j)).toNat := by
  unfold cdOfL
  rw [List.getD_eq_getElem?_getD, List.getElem?_drop, ← List.getD_eq_getElem?_getD, UInt8.toNat_ofNat', Nat.mod_eq_of_lt]
  rw [List.getD_eq_getElem?_getD]
  cases h : I[b + j]? with
  | none => simp
  | some v => simpa using hI v (List.mem_of_getElem? h)

end MLDSA.KS.Helper
