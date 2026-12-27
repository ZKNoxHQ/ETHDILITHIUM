/- SPDX-License-Identifier: MIT
   The instructions of the draw-record path of DFQ87X2 against the bytes of the runtime. -/
import L5g.Draw87Data
import L5g.Fwd87Data

set_option autoImplicit false

namespace MLDSA.KS.L5g
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm3
open MLDSA.KS.Inv (eqNL)

/-- The instructions of draws a, a + 1, ..., a + n - 1. -/
def seg87d : Nat → Nat → List Op
  | _, 0 => []
  | a, n + 1 => its87 a ++ seg87d (a + 1) n

/-- The instructions of the path: runtime [11042, 12174). -/
def drawSeg87 : List Op := draw87Head ++ (seg87d 0 32 ++ (draw87Mid ++ seg87d 32 28))

def draw87B : List Nat := (kern87B.drop 40).take 1132

set_option maxRecDepth 1000000 in
theorem draw87_bytes : eqNL ((assemble drawSeg87).map UInt8.toNat) draw87B = true := by decide +kernel

set_option maxRecDepth 1000000 in
theorem draw87_plain : seg3OK drawSeg87 = true := by decide +kernel

set_option maxRecDepth 1000000 in
theorem draw87_len : (assemble drawSeg87).length = 1132 := by decide +kernel

end MLDSA.KS.L5g
