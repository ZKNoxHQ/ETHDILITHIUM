/- SPDX-License-Identifier: MIT
   The instructions of the draw-record path of DFQ44X2 against the bytes of the runtime. -/
import L5e.Draw44Data
import L5c.Raw44

set_option autoImplicit false

namespace MLDSA.KS.L5e
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm3
open MLDSA.KS.Inv (eqNL)

/-- The instructions of draws a, a + 1, ..., a + n - 1. -/
def seg44d : Nat → Nat → List Op
  | _, 0 => []
  | a, n + 1 => its44 a ++ seg44d (a + 1) n

/-- The instructions of the path: runtime [11438, 12191). -/
def drawSeg44 : List Op := draw44Head ++ (seg44d 0 24 ++ (draw44Mid ++ (seg44d 24 11 ++ seg44d 35 4)))

def draw44B : List Nat := (L5c.kern44B.drop 40).take 753

set_option maxRecDepth 1000000 in
theorem draw44_bytes : eqNL ((assemble drawSeg44).map UInt8.toNat) draw44B = true := by decide +kernel

set_option maxRecDepth 1000000 in
theorem draw44_plain : seg3OK drawSeg44 = true := by decide +kernel

set_option maxRecDepth 1000000 in
theorem draw44_len : (assemble drawSeg44).length = 753 := by decide +kernel

end MLDSA.KS.L5e
