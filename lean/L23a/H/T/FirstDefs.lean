/- SPDX-License-Identifier: MIT
   L23a port (tools/l23a_port.py) of MLDSA/KS/Helper/T/FirstDefs.lean to the helper V20.
   L2c: the checks of the legs of the FIRST chain (inputs of 832 and 1088 bytes). Leg 0 runs from pc 0
   (calldata window from byte 0); leg k ≥ 1 runs from pc 12370 with the label BLOCKk and reads the window
   from byte 136 k - 40, so that the block it absorbs starts at atom 1920 (`σB true 1920`). Each leg
   leaves in memory [288, 544) the template of the next one (T/Frames.lean). -/
import L23a.H.T.Frames

set_option autoImplicit false

namespace MLDSA.KS.Helper.V

def chkF (n : Nat) (ps : List PieceS) : Bool :=
  legCheck8 (relCtx 1600 312 (some n) 0) ps 0 ⟨[], memZ⟩ (σB false 1600 136 false) BLOCK1 768 frame1
def chkB (zero : Option Nat) (base : Nat) (ps : List PieceS) (L : Nat) (F : List Seg) (L' : Nat) (F' : List Seg) : Bool :=
  legCheck8 (relCtx 1600 312 zero base) ps 12370 (startK8 L F) (σB true 1920 136 false) L' 1088 F'
def chkLast (n base r : Nat) (ps : List PieceS) (L : Nat) (F : List Seg) : Bool :=
  legCheck8 (relCtx 1600 312 (some n) base) ps 12370 (startK8 L F) (σB true 1920 r true) OUTPUT 0 [(2048, none)]

end MLDSA.KS.Helper.V
