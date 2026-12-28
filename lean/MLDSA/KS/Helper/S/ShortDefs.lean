/- SPDX-License-Identifier: MIT
   L2b: the check of the first leg of an input of n < 136 bytes (n ≠ 48): from pc 0 in fresh memory,
   with the calldata of `cdCtx n`, the pieces `legShort n` reach the jump to 1026 in a state that
   `r0Check` relates to the padded block of the input (`σF n`), with the return label OUTPUT. -/
import MLDSA.KS.Helper.S.Out

namespace MLDSA.KS.Helper

def shortCheck (n : Nat) : Bool :=
  match pRunS (cdCtx n) sJds (legShort n) 0 ⟨[], memZ⟩ with
  | some (pc, s) => pc == 1026 && r0Check (σF n) OUTPUT s
  | none => false

end MLDSA.KS.Helper
