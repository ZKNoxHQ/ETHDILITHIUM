/- SPDX-License-Identifier: MIT
   Kernel check of the linear forms for positions 192 to 223. -/
import MLDSA.KS.Inv.NobleC5

namespace MLDSA.KS.Inv
open MLDSA MLDSA.KS

set_option maxRecDepth 100000 in
theorem chk6 : chkRange 192 32 = true := by decide +kernel

end MLDSA.KS.Inv
