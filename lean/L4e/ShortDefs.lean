/- SPDX-License-Identifier: MIT
   L4e: the check of the first leg of a marked input of n < 136 bytes (n ≠ 48) (L2b's `Helper/S/ShortDefs.lean`):
   from pc 1130 with the two words `botW` on the stack, in fresh memory, with the calldata of `cdCtxG n` (the input
   behind the marker word), the pieces `legShort n` reach the jump to 2156 in a state that `r0Check` relates to
   the padded block of the input (`σF n`), with the return label OUTPUT. -/
import L4e.Out

set_option autoImplicit false

namespace MLDSA.KS.Helper.G

def shortCheck (n : Nat) : Bool :=
  match pRunS (cdCtxG n) sJds (legShort n) 1130 ⟨botW, memZ⟩ with
  | some (pc, s) => pc == 2156 && r0Check (σF n) OUTPUT s
  | none => false

end MLDSA.KS.Helper.G
