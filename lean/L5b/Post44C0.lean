/- SPDX-License-Identifier: MIT
   Kernel checks of the stage of ML-DSA-44: the mask permutation and octets 0 to 3. -/
import L5b.Post44Defs

set_option autoImplicit false

namespace MLDSA.KS.L5b

set_option maxRecDepth 100000 in
theorem preOK44_true : preOK44 = true := by decide +kernel

set_option maxRecDepth 100000 in
theorem postOK_0 : postOK 0 post0 = true := by decide +kernel

set_option maxRecDepth 100000 in
theorem postOK_1 : postOK 1 post1 = true := by decide +kernel

set_option maxRecDepth 100000 in
theorem postOK_2 : postOK 2 post2 = true := by decide +kernel

set_option maxRecDepth 100000 in
theorem postOK_3 : postOK 3 post3 = true := by decide +kernel

end MLDSA.KS.L5b
