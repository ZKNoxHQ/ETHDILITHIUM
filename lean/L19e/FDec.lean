/- SPDX-License-Identifier: MIT
   L19e: the deep response decoder of DFQ44G3 as one segment (the form of L18a/Dec87.lean for 44).

   d44_dec_run: from any stack T, the decoder (bytes [9, 4555) of the kernel) leaves the masked flags
   of the 44 range check on top (`wand MASK44 (accE44 cd)`, L5e), then the 64 words `sval44 cd n` that the
   decoder of DFQ44X2 stores at 32(n + 1), in the order of `Deep.inOrder`, then the constants that the
   decoder of DFQ44X2 leaves on its stack (`dec44Stk T`); memory is untouched. d44_dec_code: its
   instructions assemble to the bytes. -/
import L19e.FDecSeg
import MLDSA.KS.Deep.Body
import L5e.Run44

set_option autoImplicit false

namespace L19e
open MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Dec MLDSA.KS.Deep MLDSA.KS.Inv
open MLDSA.KS.L5e (accE44 dec44Stk sval44 MASK44)

set_option maxRecDepth 1000000 in
theorem d44_dec_run (cd : Nat → UInt8) (T : List Nat) (mem : Nat → Nat) :
    runP cd d44DecOps (.running ⟨T, mem⟩) =
      .running ⟨wand MASK44 (accE44 cd) :: (inOrder.map (sval44 cd) ++ dec44Stk T), mem⟩ := by
  unfold d44DecOps
  simp only [runP_append]
  rw [d44_0, d44_1, d44_2, d44_3, d44_4, d44_5, d44_6, d44_7, d44_8, d44_9, d44_10, d44_11, d44_12, d44_13, d44_14, d44_15, d44_16, d44_17, d44_18, d44_19, d44_20, d44_21, d44_22, d44_23, d44_24, d44_25, d44_26, d44_27, d44_28, d44_29, d44_30, d44_31, d44_32, d44_33, d44_34, d44_35, d44_36, d44_37, d44_38, d44_39, d44_40, d44_41, d44_42, d44_43, d44_44, d44_45, d44_46, d44_47, d44_48, d44_49, d44_50, d44_51, d44_52, d44_53, d44_54, d44_55, d44_56, d44_57, d44_58, d44_59, d44_60, d44_61, d44_62, d44_63, d44_64, d44_65, d44_66]
  rfl

set_option maxRecDepth 1000000 in
theorem d44_dec_code : eqNL (asmD d44DecOps) d44DecB = true ∧ d44DecOps.all okD = true ∧
    d44DecB.length = 4546 := by decide +kernel

end L19e
