/- SPDX-License-Identifier: MIT
   Kernel check of the linear forms for positions 32 to 63. -/
import MLDSA.KS.Inv.NobleC0

namespace MLDSA.KS.Inv
open MLDSA MLDSA.KS

set_option maxRecDepth 100000 in
theorem chk1 : chkRange 32 32 = true := by decide +kernel

end MLDSA.KS.Inv
