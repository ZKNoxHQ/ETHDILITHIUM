/- SPDX-License-Identifier: MIT
   Kernel check of the linear forms for positions 128 to 159. -/
import MLDSA.KS.Inv.NobleC3

namespace MLDSA.KS.Inv
open MLDSA MLDSA.KS

set_option maxRecDepth 100000 in
theorem chk4 : chkRange 128 32 = true := by decide +kernel

end MLDSA.KS.Inv
