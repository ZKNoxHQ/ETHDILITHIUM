/- SPDX-License-Identifier: MIT
   Kernel check of the 87 tail, output bytes 48..63. -/
import L5d.Tail87Bits

set_option autoImplicit false

namespace MLDSA.KS.L5d

set_option maxRecDepth 100000 in
theorem bytesOK87_3 : bytesOK87 48 16 = true := by decide +kernel

end MLDSA.KS.L5d
