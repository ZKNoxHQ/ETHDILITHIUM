/- SPDX-License-Identifier: MIT
   Kernel check of the hint mask permutation of the 87 tail (its first 53 instructions). -/
import L5d.Tail87Bits

set_option autoImplicit false

namespace MLDSA.KS.L5d
open MLDSA.KS.Bits

set_option maxRecDepth 100000 in
theorem preA87_eq : preA87 = .run ⟨preStk87, mem0A87⟩ := by rfl

set_option maxRecDepth 100000 in
theorem preOK87_true : preOK87 = true := by decide +kernel

end MLDSA.KS.L5d
