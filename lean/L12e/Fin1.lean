/- SPDX-License-Identifier: MIT
   L12e: final checks on the abstract state st3 after the NTT body of the generic ML-DSA-65 forward kernel
   (kernel-checked): returned bytes [1540, 2310). -/
import L12e.St3

set_option autoImplicit false

namespace L12e

set_option maxRecDepth 1000000 in
theorem bytes_ok4 : bytesOKr st3 4 = true := by decide +kernel

set_option maxRecDepth 1000000 in
theorem bytes_ok5 : bytesOKr st3 5 = true := by decide +kernel
end L12e
