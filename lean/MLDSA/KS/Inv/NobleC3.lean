/- SPDX-License-Identifier: MIT
   Kernel check of the linear forms for positions 96 to 127. -/
import MLDSA.KS.Inv.NobleC2

namespace MLDSA.KS.Inv
open MLDSA MLDSA.KS

set_option maxRecDepth 100000 in
theorem chk3 : chkRange 96 32 = true := by decide +kernel

end MLDSA.KS.Inv
