/- SPDX-License-Identifier: MIT
   L16b: the forward kernel of DFS44G3 is its reference program (kernel check). -/
import L16b.Code
import L16b.Ref
set_option autoImplicit false

namespace L16b
open MLDSA.KS.Evm MLDSA.KS.Deep

theorem fwd_checked : Checked fwdProg fwdIn fwdN0 fwdRef fwdOut fwdN1 := by
  unfold Checked
  decide +kernel

theorem fwd_okD : fwdProg.all okD = true := by decide +kernel

end L16b
