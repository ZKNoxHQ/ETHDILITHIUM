/- SPDX-License-Identifier: MIT
   The response decoder of DFQ87X2 as one segment.

   It is the decoder of the 65 kernel (Dec/Data.lean, Dec/Run.lean) with the constants of the range
   check of ML-DSA-87: A87 and B87 in place of C2 and C3 (they stay on the stack and are read by
   every block), AL87 and BL87 in the last block. The blocks 0 to 20 are the 65 blocks, whose
   theorems blk0 ... blk20 are stated for any A and B; only the constants and the last block are new.

   dec87_run: from the fifteen constants to the mask of the range check, the decoder stores the 64
   words `sval cd n` of the 65 decoder (they do not depend on the range constants) and leaves the
   masked flags `wand MASKF (accE87 cd)`. dec87_code: its instructions assemble to dec87B. -/
import L5g.Dec87Data
import MLDSA.KS.Dec.Run

set_option autoImplicit false

namespace MLDSA.KS.L5g
open MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Dec
open MLDSA.KS.Inv (eqNL eqNL_eq)

theorem consts87_run (E : Env3) (T : List Nat) (mem : Nat → Nat) :
    run1 E dec87C (.running ⟨T, mem⟩, 0) =
      (.running ⟨C15 :: C14 :: C13 :: C12 :: C11 :: C10 :: C9 :: C8 :: C7 :: C6 :: C5 :: C4 :: B87 :: A87 :: C1 :: T,
        mem⟩, 0) := rfl

def chkL87 (y : Nat) : Nat := wand (wsub BL87 (wadd AL87 y)) (wadd AL87 y)

theorem blk87_21 (E : Env3) (acc K lm c13 c12 c11 : Nat) (T : List Nat) (mem : Nat → Nat) :
    run1 E dec87P21 (.running ⟨acc :: K :: lm :: c13 :: c12 :: c11 :: T, mem⟩, 2048) =
      (.running ⟨wor (chkL87 (yLast c11 (cdword E.toEnv.cd 634))) acc :: K :: lm :: c13 :: c12 :: c11 :: T,
        mstore mem 2048 (wsub K (yLast c11 (cdword E.toEnv.cd 634)))⟩, 2080) :=
  run1_resolved E dec87P21 dec87Q21 2048 2080 _ _ (by decide) rfl

/-- The flags of blocks 0 to b, with the 87 constants. -/
def accF87 (cd : Nat → UInt8) : Nat → Nat
  | 0 => chk A87 B87 (Yw cd 0)
  | b+1 => wor (chk A87 B87 (Yw cd (b+1))) (accF87 cd b)

def accE87 (cd : Nat → UInt8) : Nat := wor (chkL87 (yL cd)) (accF87 cd 20)

set_option maxRecDepth 100000 in
theorem dec87_run (E : Env3) (T : List Nat) (mem : Nat → Nat) :
    run1 E dec87Ops (.running ⟨T, mem⟩, 0) =
      (.running ⟨wand MASKF (accE87 E.toEnv.cd) :: KB :: C14 :: C13 :: C12 :: C11 :: C10 :: C9 :: C8 :: C7 :: C6 ::
        C5 :: C4 :: B87 :: A87 :: C1 :: T, mstoreAll mem (decStores E.toEnv.cd)⟩, 2080) := by
  unfold dec87Ops
  simp only [run1_append]
  rw [consts87_run, blk0, blk1, blk2, blk3, blk4, blk5, blk6, blk7, blk8, blk9, blk10, blk11, blk12, blk13, blk14,
    blk15, blk16, blk17, blk18, blk19, blk20, blk87_21, tail_run]
  rfl

set_option maxRecDepth 1000000 in
theorem dec87_code : eqNL ((assemble dec87Ops).map UInt8.toNat) dec87B = true ∧ seg3OK dec87Ops = true ∧
    dec87B.length = 3807 := by decide +kernel

end MLDSA.KS.L5g
