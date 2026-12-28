/- SPDX-License-Identifier: MIT
   L17a: (as L12/MatrixTpl65.lean)
   the matrix kernel of the generic ML-DSA-44 verifier are the assembly of `matrixProg` (`decide +kernel`). -/
import L17a.MatrixData44
import L17a.Image44
set_option autoImplicit false

namespace L17a
open MLDSA.KS MLDSA.KS.Evm

/-- **The kernel's bytes are the program** `matrixProg`. -/
theorem matrix44_template : matrix44Code = assemble matrixProg := by decide +kernel

end L17a
