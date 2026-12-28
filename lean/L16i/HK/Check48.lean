/- SPDX-License-Identifier: MIT
   L16i port (tools/l16i_hk.py) of L4e/Check48.lean to the helper of DFS44G3 at 1135 (pcs +5).
   L4e: the check of the 48-byte path (L2c's `Helper/T/Check48.lean`): from pc 1135 with `botW` and fresh memory,
   with the calldata of 48 bytes behind the marker, the pieces `leg48` reach the jump to 2205 (inside round 0) in a
   state that, under the change of valuation `σ48`, is the state `mid0w` of round 0 at 2205. -/
import L16i.HK.Mid
import L16i.HK.LegOps2
import L16i.HK.Out
import MLDSA.KS.Helper.T.Check48

set_option autoImplicit false

namespace MLDSA.KS.Helper.GS
open MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Host

/-- The lanes of the padded block (atoms 0 to 1599), memory [288, 544) zero (lanes 25 to 56), the
    label OUTPUT (lanes 57 to 60). -/
def σ48 (α : Nat) : Option (Nat × Bool) :=
  if α < 1600 then σF 48 α
  else if α < 3648 then some (0, false)
  else if α < 3904 then some (0, (OUTPUT / 2 ^ (64 * (60 - α / 64)) % 2 ^ 64).testBit (α % 64))
  else none

def check48 : Bool :=
  match pRunS (cdCtxG 48) sJds leg48 1135 ⟨botW, memZ⟩ with
  | some (pc, s) => pc == 2205 && revalSt σ48 s mid0w
  | none => false

theorem check48_ok : check48 = true := by decide +kernel

end MLDSA.KS.Helper.GS
