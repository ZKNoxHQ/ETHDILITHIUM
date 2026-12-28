/- SPDX-License-Identifier: MIT
   Kernel check: chunk 2 of the symbolic run of the 65 transform against the table. -/
import L5d.SymData
import MLDSA.KS.Inv.Run

set_option autoImplicit false

namespace MLDSA.KS.L5d
open MLDSA.KS.Inv

set_option maxRecDepth 100000 in
theorem run65_2 : srun symT (((preOps ++ colOpsAll).drop (chunk * 2)).take chunk)
    (snap65.getD 2 ⟨[], []⟩, cert65.getD 2 []) = some (snap65.getD 3 ⟨[], []⟩, []) := by decide +kernel

end MLDSA.KS.L5d
