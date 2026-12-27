/- SPDX-License-Identifier: MIT
   Kernel check of the linear forms for positions 64 to 95. -/
import MLDSA.KS.Inv.NobleC1

namespace MLDSA.KS.Inv
open MLDSA MLDSA.KS

set_option maxRecDepth 100000 in
theorem chk2 : chkRange 64 32 = true := by decide +kernel

end MLDSA.KS.Inv
