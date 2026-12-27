/- SPDX-License-Identifier: MIT
   Kernel facts used by the soundness of the stage checks of ML-DSA-44. -/
import L5b.Post44Defs

set_option autoImplicit false

namespace MLDSA.KS.L5b
open MLDSA MLDSA.KS MLDSA.KS.Bits MLDSA.KS.Inv

def preStk44 : List AW := match preA44 with | .run s => s.stack | _ => []

set_option maxRecDepth 100000 in
theorem preA44_eq : preA44 = .run ⟨preStk44, amem0⟩ := by rfl

set_option maxRecDepth 100000 in
theorem pat7_bit : ∀ i, i < 7 → ∀ a, a < 128 → (pat7 i).testBit a = a.testBit i := by decide +kernel

set_option maxRecDepth 100000 in
theorem expTT44_bit : ∀ u, u < 6 → ∀ a, a < 128 → (expTT44 u).testBit a = (fold44 a).testBit u := by
  decide +kernel

end MLDSA.KS.L5b
