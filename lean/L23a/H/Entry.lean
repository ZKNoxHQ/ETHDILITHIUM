/- SPDX-License-Identifier: MIT
   L23a port (tools/l23a_port.py) of MLDSA/KS/Helper/Entry.lean to the helper V20.
   The 800-byte path before the rounds: from pc 0 in a fresh frame whose calldata holds 25 lanes,
   one per 32-byte word, to the packed state of round 0 at pc 1000. -/
import L23a.H.Round
import L23a.H.PathOps

set_option autoImplicit false

namespace MLDSA.KS.Helper.V
open MLDSA.KS MLDSA.KS.Evm

/-- Calldata word 32 l: lane l in its low 64 bits. -/
def laneW (l : Nat) : Word := [(192, c0), (64, some (.lin (2 ^ (64 * l + 63)) false))]

def Craw : SCtx := ⟨fun a => if a % 32 = 0 ∧ a < 800 then some (laneW (a / 32)) else none, some 800⟩

def mem0 : List Seg := [(2816, c0)]

def entryOK : Bool := stepCheck Craw rawJds entryPieces 0 1000 ⟨[], mem0⟩ (inState 0).stack memRaw

end MLDSA.KS.Helper.V

namespace MLDSA.KS.Helper.V
open MLDSA.KS MLDSA.KS.Evm

/-- Memory [0, 800) after the path: lane l in the low 64 bits of word 32 l. -/
def outMem : List Seg := (List.range 25).flatMap laneW

def C1 : SCtx := ⟨fun _ => none, some 800⟩

/-- The state after the rounds (lanes in the order G, C, E, A, D, F, B). -/
def finState : SState := ⟨stateK atomF 0 (rotK 24) [0, 4, 1, 2, 3, 5, 6] ++ lowStack, memRaw ++ [(3584, none)]⟩

def exitOK : Bool :=
  match pRun C1 rawJds exitPieces 12370 finState with
  | some (pc, ⟨a :: b :: _, m⟩) => pc == 12714 && a.val? == some 0 && b.val? == some 800 && leS 8192 m outMem
  | _ => false

end MLDSA.KS.Helper.V
