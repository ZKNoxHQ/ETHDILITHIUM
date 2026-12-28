/- SPDX-License-Identifier: MIT
   Kernel check: chunk 1 of the symbolic run of the 65 transform against the table. -/
import L5d.SymData
import MLDSA.KS.Inv.Run

set_option autoImplicit false

namespace MLDSA.KS.L5d
open MLDSA.KS.Inv

set_option maxRecDepth 100000 in
theorem run65_1 : srun symT (((preOps ++ colOpsAll).drop (chunk * 1)).take chunk)
    (snap65.getD 1 ⟨[], []⟩, cert65.getD 1 []) = some (snap65.getD 2 ⟨[], []⟩, []) := by decide +kernel

end MLDSA.KS.L5d
