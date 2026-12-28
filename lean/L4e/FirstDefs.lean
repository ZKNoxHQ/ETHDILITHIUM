/- SPDX-License-Identifier: MIT
   L4e: the checks of the legs of the FIRST chain of the inlined helper (L2c's `Helper/T/FirstDefs.lean`): leg 0
   runs from pc 1130, leg k ≥ 1 from pc 13527 with the label BLOCKk; the calldata windows are behind the marker word. -/
import L4e.Frames

set_option autoImplicit false

namespace MLDSA.KS.Helper.G
open MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Host

def chkF (n : Nat) (ps : List PieceS) : Bool :=
  legCheck8 (relG 1600 312 (some n) 0) ps 1130 ⟨botW, memZ⟩ (σB false 1600 136 false) BLOCK1 768 frame1
def chkB (zero : Option Nat) (base : Nat) (ps : List PieceS) (L : Nat) (F : List Seg) (L' : Nat) (F' : List Seg) : Bool :=
  legCheck8 (relG 1600 312 zero base) ps 13527 (startK8 L F) (σB true 1920 136 false) L' 1088 F'
def chkLast (n base r : Nat) (ps : List PieceS) (L : Nat) (F : List Seg) : Bool :=
  legCheck8 (relG 1600 312 (some n) base) ps 13527 (startK8 L F) (σB true 1920 r true) OUTPUT 0 [(2048, none)]

end MLDSA.KS.Helper.G
