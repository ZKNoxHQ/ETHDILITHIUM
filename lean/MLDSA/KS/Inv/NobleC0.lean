/- SPDX-License-Identifier: MIT
   Kernel check of the linear forms for positions 0 to 31. -/
import MLDSA.KS.Inv.NobleS

namespace MLDSA.KS.Inv
open MLDSA MLDSA.KS

set_option maxRecDepth 100000 in
theorem chk0 : chkRange 0 32 = true := by decide +kernel

end MLDSA.KS.Inv
