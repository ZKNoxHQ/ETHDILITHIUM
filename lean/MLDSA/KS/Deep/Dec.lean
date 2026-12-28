/- SPDX-License-Identifier: MIT
   The response decoder of the forward kernel of DFQ65G3 as one segment.

   deep_dec_run: from any stack T, the decoder (bytes [9, 4145) of the kernel) leaves the masked
   flags of the range check on top, then the 64 words `sval cd n` that the decoder of DFQ65G2 stores
   at 32(n + 1), in the order of `inOrder`, then the constants that the decoder of DFQ65G2 leaves on
   its stack (`decStk T`); memory is untouched. deep_dec_code: its instructions assemble to the
   bytes. -/
import MLDSA.KS.Deep.DecSeg
import MLDSA.KS.Deep.Body
import MLDSA.KS.Dec.Kernel

namespace MLDSA.KS.Deep
open MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Dec MLDSA.KS.Inv

set_option maxRecDepth 1000000 in
theorem deep_dec_run (cd : Nat → UInt8) (T : List Nat) (mem : Nat → Nat) :
    runP cd deepDecOps (.running ⟨T, mem⟩) =
      .running ⟨wand MASKF (accE cd) :: (inOrder.map (sval cd) ++ decStk T), mem⟩ := by
  unfold deepDecOps
  simp only [runP_append]
  rw [dd0, dd1, dd2, dd3, dd4, dd5, dd6, dd7, dd8, dd9, dd10, dd11, dd12, dd13, dd14, dd15, dd16, dd17, dd18, dd19, dd20, dd21, dd22, dd23, dd24, dd25, dd26, dd27, dd28, dd29, dd30, dd31, dd32, dd33, dd34, dd35, dd36, dd37, dd38, dd39, dd40, dd41, dd42, dd43, dd44, dd45, dd46, dd47, dd48, dd49, dd50, dd51, dd52, dd53, dd54, dd55, dd56, dd57, dd58, dd59, dd60, dd61, dd62, dd63, dd64, dd65]
  rfl

set_option maxRecDepth 1000000 in
theorem deep_dec_code : eqNL (asmD deepDecOps) deepDecB = true ∧ deepDecOps.all okD = true ∧
    deepDecB.length = 4136 := by decide +kernel

end MLDSA.KS.Deep
