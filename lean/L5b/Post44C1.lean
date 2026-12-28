/- SPDX-License-Identifier: MIT
   Kernel checks of the stage of ML-DSA-44: the mask permutation and octets 4 to 7. -/
import L5b.Post44Defs

set_option autoImplicit false

namespace MLDSA.KS.L5b

set_option maxRecDepth 100000 in
theorem postOK_4 : postOK 4 post4 = true := by decide +kernel

set_option maxRecDepth 100000 in
theorem postOK_5 : postOK 5 post5 = true := by decide +kernel

set_option maxRecDepth 100000 in
theorem postOK_6 : postOK 6 post6 = true := by decide +kernel

set_option maxRecDepth 100000 in
theorem postOK_7 : postOK 7 post7 = true := by decide +kernel

end MLDSA.KS.L5b
