/- SPDX-License-Identifier: MIT
   Reading back aligned words from a sequence of stores. -/
import MLDSA.KS.Mem

namespace MLDSA.KS.Inv
open MLDSA MLDSA.KS MLDSA.KS.Evm

theorem wordAt_mstore_same (m : Nat → Nat) (a v : Nat) : wordAt (mstore m a v) a = v % 2^256 := by
  rw [wordAt_eq, wordN_mstore_in 32 m a v a (Nat.le_refl _) (Nat.le_refl _)]
  rw [show a + 32 - a - 32 = 0 by omega, Nat.pow_zero, Nat.div_one]

theorem wordAt_mstore_aligned (m : Nat → Nat) (a v b : Nat) (h : a % 32 = b % 32) :
    wordAt (mstore m a v) b = if a = b then v % 2^256 else wordAt m b := by
  split
  · subst_vars; exact wordAt_mstore_same m _ v
  · rw [wordAt_eq, wordAt_eq]
    apply wordN_congr
    intro i _
    unfold mstore
    rw [if_neg (by omega)]

/-- Value read back at b after the stores L, starting from d. -/
def lastVal (L : List (Nat × Nat)) (b d : Nat) : Nat :=
  L.foldl (fun acc p => if p.1 = b then p.2 % 2^256 else acc) d

theorem read_aligned (m : Nat → Nat) (L : List (Nat × Nat)) (b : Nat)
    (h : ∀ p ∈ L, p.1 % 32 = b % 32) :
    wordAt (mstoreAll m L) b = lastVal L b (wordAt m b) := by
  induction L generalizing m with
  | nil => simp only [mstoreAll, lastVal, List.foldl]
  | cons p L ih =>
    have e1 := ih (mstore m p.1 p.2) (fun r hr => h r (List.mem_cons_of_mem _ hr))
    have e2 := wordAt_mstore_aligned m p.1 p.2 b (h p List.mem_cons_self)
    have e3 : lastVal (p :: L) b (wordAt m b) =
        lastVal L b (if p.1 = b then p.2 % 2^256 else wordAt m b) := rfl
    rw [e3, ← e2]
    exact e1

end MLDSA.KS.Inv
