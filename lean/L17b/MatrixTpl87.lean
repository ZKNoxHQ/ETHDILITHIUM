/- SPDX-License-Identifier: MIT
   L17b: the deployed bytes of the matrix kernel of the generic ML-DSA-87 verifier are the assembly of
   `matrixProg87` (`decide +kernel`). -/
import L17b.MatrixData87
import L17b.Image87
set_option autoImplicit false

namespace L17b
open MLDSA.KS MLDSA.KS.Evm

/-- **The kernel's bytes are the program** `matrixProg87`. -/
theorem matrix87_template : matrix87Code = assemble matrixProg87 := by decide +kernel

end L17b
