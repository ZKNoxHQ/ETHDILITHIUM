/- SPDX-License-Identifier: MIT
   Kernel check of the linear forms for positions 160 to 191. -/
import MLDSA.KS.Inv.NobleC4

namespace MLDSA.KS.Inv
open MLDSA MLDSA.KS

set_option maxRecDepth 100000 in
theorem chk5 : chkRange 160 32 = true := by decide +kernel

end MLDSA.KS.Inv
