/- SPDX-License-Identifier: MIT
   The deep response decoder of DFQ87G3 as one segment.

   d87_dec_run: from any stack T, the decoder (bytes [9, 4145) of the kernel) leaves the masked flags
   of the 87 range check on top (`wand MASKF (accE87 cd)`, L5g), then the 64 words `sval cd n` that the
   decoder of DFQ87X2 stores at 32(n + 1), in the order of `Deep.inOrder`, then the constants that the
   decoder of DFQ87X2 leaves on its stack (`decStk87 T`); memory is untouched. d87_dec_code: its
   instructions assemble to the bytes. -/
import L18a.DecSeg
import MLDSA.KS.Deep.Body
import L5g.Resp87

set_option autoImplicit false

namespace MLDSA.KS.L18a
open MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Dec MLDSA.KS.Deep MLDSA.KS.Inv
open MLDSA.KS.L5g (accE87 decStk87)

set_option maxRecDepth 1000000 in
theorem d87_dec_run (cd : Nat → UInt8) (T : List Nat) (mem : Nat → Nat) :
    runP cd d87DecOps (.running ⟨T, mem⟩) =
      .running ⟨wand MASKF (accE87 cd) :: (inOrder.map (sval cd) ++ decStk87 T), mem⟩ := by
  unfold d87DecOps
  simp only [runP_append]
  rw [d87_0, d87_1, d87_2, d87_3, d87_4, d87_5, d87_6, d87_7, d87_8, d87_9, d87_10, d87_11, d87_12, d87_13, d87_14, d87_15, d87_16, d87_17, d87_18, d87_19, d87_20, d87_21, d87_22, d87_23, d87_24, d87_25, d87_26, d87_27, d87_28, d87_29, d87_30, d87_31, d87_32, d87_33, d87_34, d87_35, d87_36, d87_37, d87_38, d87_39, d87_40, d87_41, d87_42, d87_43, d87_44, d87_45, d87_46, d87_47, d87_48, d87_49, d87_50, d87_51, d87_52, d87_53, d87_54, d87_55, d87_56, d87_57, d87_58, d87_59, d87_60, d87_61, d87_62, d87_63, d87_64, d87_65]
  rfl

set_option maxRecDepth 1000000 in
theorem d87_dec_code : eqNL (asmD d87DecOps) d87DecB = true ∧ d87DecOps.all okD = true ∧
    d87DecB.length = 4136 := by decide +kernel

end MLDSA.KS.L18a
