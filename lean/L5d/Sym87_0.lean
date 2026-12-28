/- SPDX-License-Identifier: MIT
   Kernel check: chunk 0 of the symbolic run of the 87 transform against the table. -/
import L5d.SymData
import L5d.Inv87Data

set_option autoImplicit false

namespace MLDSA.KS.L5d


set_option maxRecDepth 100000 in
theorem run87_0 : srun symT ((trs87.drop (chunk * 0)).take chunk)
    (snap87.getD 0 ⟨[], []⟩, cert87.getD 0 []) = some (snap87.getD 1 ⟨[], []⟩, []) := by decide +kernel

end MLDSA.KS.L5d
