/- SPDX-License-Identifier: MIT
   L2c: the check of the 48-byte path. From pc 0 in fresh memory with the calldata of 48 bytes, the
   pieces `leg48` reach the jump to 1070 (inside round 0) in a state that, under the change of
   valuation `σ48`, is the state `mid0w` of round 0 at 1070: the lanes of the padded block of the
   input (`σF 48`), memory [288, 544) zero, the return label OUTPUT. -/
import MLDSA.KS.Helper.T.Mid
import MLDSA.KS.Helper.T.LegOps2
import MLDSA.KS.Helper.S.Out

namespace MLDSA.KS.Helper
open MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4

/-- The lanes of the padded block (atoms 0 to 1599), memory [288, 544) zero (lanes 25 to 56), the
    label OUTPUT (lanes 57 to 60). -/
def σ48 (α : Nat) : Option (Nat × Bool) :=
  if α < 1600 then σF 48 α
  else if α < 3648 then some (0, false)
  else if α < 3904 then some (0, (OUTPUT / 2 ^ (64 * (60 - α / 64)) % 2 ^ 64).testBit (α % 64))
  else none

def check48 : Bool :=
  match pRunS (cdCtx 48) sJds leg48 0 ⟨[], memZ⟩ with
  | some (pc, s) => pc == 1070 && revalSt σ48 s mid0w
  | none => false

theorem check48_ok : check48 = true := by decide +kernel

end MLDSA.KS.Helper
