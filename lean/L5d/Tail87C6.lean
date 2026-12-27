/- SPDX-License-Identifier: MIT
   Kernel check of the 87 tail, output bytes 96..111. -/
import L5d.Tail87Bits

set_option autoImplicit false

namespace MLDSA.KS.L5d

set_option maxRecDepth 100000 in
theorem bytesOK87_6 : bytesOK87 96 16 = true := by decide +kernel

end MLDSA.KS.L5d
