/- SPDX-License-Identifier: MIT
   Non-vacuity of the one Prop structure of L5d (RowInv, the state of the
   tail glue before a kernel call): a memory that satisfies it. -/
import L5d.Glue87
import L5.Phase87

set_option autoImplicit false

namespace MLDSA.KS.L5d
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Inv MLDSA.KS.Q

theorem wordAt_zero (a : Nat) : wordAt (fun _ => 0) a = 0 := by
  rw [wordAt_eq]; exact S87.wordN_zero 32 _ a (fun _ _ => rfl)

theorem rowInv_nonvacuous :
    RowInv (mstore (fun _ => 0) 2104 15759) (mstore (fun _ => 0) 2104 15759) (fun _ _ _ => 0) 0
      (mstore (fun _ => 0) 2104 15759) := by
  refine ⟨mstore_bytes _ (fun _ => by decide) _ _, ?_, fun _ _ _ _ => rfl, fun k hk => absurd hk (by omega), ?_, ?_⟩
  · intro c hc m _
    have := retA_lt c hc
    rw [wordAt_mstore_ne _ _ _ _ (by omega), wordAt_zero]; rfl
  · rw [wordAt_mstore_ne _ _ _ _ (by omega), wordAt_mstore_ne _ _ _ _ (by omega), wordAt_zero, wordAt_zero]
  · rw [wordAt_mstore_same]

end MLDSA.KS.L5d
