/- SPDX-License-Identifier: MIT
   L16b: the response decoder of DFS44G3 is its reference program (kernel check). -/
import L16b.Code
import L16b.Ref
set_option autoImplicit false

namespace L16b
open MLDSA.KS.Evm MLDSA.KS.Deep

theorem dec_checked : Checked decProg decIn decN0 decRef decOut decN1 := by
  unfold Checked
  decide +kernel

theorem dec_okD : decProg.all okD = true := by decide +kernel

end L16b
