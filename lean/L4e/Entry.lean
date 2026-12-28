/- SPDX-License-Identifier: MIT
   L4e: the raw route of the helper inlined in DFQ65G2/G3 before and after the rounds (L2's `Helper/Entry.lean`).
   Before: from the JUMPDEST at 870 with the stack [800, address] and fresh memory, the register prefix, the jump
   to RAW (1472) and the packing of the 25 calldata lanes, to the packed state of round 0 at 2156. After: from
   13527 through RAW_RETURN, the unpacking into memory [0, 800), to the RETURN at 13871. -/
import L4e.Round
import L4e.PathOps
import MLDSA.KS.Helper.Entry

set_option autoImplicit false

namespace MLDSA.KS.Helper.G
open MLDSA.KS MLDSA.KS.Evm

def entryOK : Bool := stepCheck Craw rawJds entryPieces 870 2156 ⟨botW, mem0⟩ (inState 0).stack memRaw

/-- The state after the rounds (lanes in the order G, C, E, A, D, F, B). -/
def finState : SState := ⟨stateK atomF 0 (rotK 24) [0, 4, 1, 2, 3, 5, 6] ++ lowStack, memRaw ++ [(3584, none)]⟩

def exitOK : Bool :=
  match pRun C1 rawJds exitPieces 13527 finState with
  | some (pc, ⟨a :: b :: _, m⟩) => pc == exitRet && a.val? == some 0 && b.val? == some 800 && leS 8192 m outMem
  | _ => false

end MLDSA.KS.Helper.G
