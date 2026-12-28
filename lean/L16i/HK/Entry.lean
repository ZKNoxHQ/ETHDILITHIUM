/- SPDX-License-Identifier: MIT
   L16i port (tools/l16i_hk.py) of L4e/Entry.lean to the helper of DFS44G3 at 1135 (pcs +5).
   L4e: the raw route of the helper inlined in DFQ65G2/G3 before and after the rounds (L2's `Helper/Entry.lean`).
   Before: from the JUMPDEST at 861 with the stack [800, address] and fresh memory, the register prefix, the jump
   to RAW (1477) and the packing of the 25 calldata lanes, to the packed state of round 0 at 2161. After: from
   13532 through RAW_RETURN, the unpacking into memory [0, 800), to the RETURN at 13876. -/
import L16i.HK.Round
import L16i.HK.PathOps
import MLDSA.KS.Helper.Entry

set_option autoImplicit false

namespace MLDSA.KS.Helper.GS
open MLDSA.KS MLDSA.KS.Evm

def entryOK : Bool := stepCheck Craw rawJds entryPieces 861 2161 ⟨botW, mem0⟩ (inState 0).stack memRaw

/-- The state after the rounds (lanes in the order G, C, E, A, D, F, B). -/
def finState : SState := ⟨stateK atomF 0 (rotK 24) [0, 4, 1, 2, 3, 5, 6] ++ lowStack, memRaw ++ [(3584, none)]⟩

def exitOK : Bool :=
  match pRun C1 rawJds exitPieces 13532 finState with
  | some (pc, ⟨a :: b :: _, m⟩) => pc == exitRet && a.val? == some 0 && b.val? == some 800 && leS 8192 m outMem
  | _ => false

end MLDSA.KS.Helper.GS
