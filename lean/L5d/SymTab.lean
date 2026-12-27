/- SPDX-License-Identifier: MIT
   Kernel check: the table of the 65 transform refers to earlier nodes only. -/
import L5d.SymData

set_option autoImplicit false

namespace MLDSA.KS.L5d

set_option maxRecDepth 100000 in
theorem symT_ok : tabOk symT = true := by decide +kernel

end MLDSA.KS.L5d
