/- SPDX-License-Identifier: MIT
   Kernel check of the linear forms for positions 224 to 255. -/
import MLDSA.KS.Inv.NobleC6

namespace MLDSA.KS.Inv
open MLDSA MLDSA.KS

set_option maxRecDepth 100000 in
theorem chk7 : chkRange 224 32 = true := by decide +kernel

end MLDSA.KS.Inv
