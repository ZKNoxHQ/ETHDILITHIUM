/- SPDX-License-Identifier: MIT
   L12 (split off from Matrix65.lean by L12b, to keep each module under 3.5 GB): the deployed bytes of the
   matrix kernel of the generic ML-DSA-65 verifier are the assembly of `matrixProg` (`decide +kernel`). -/
import L12.MatrixData65
import L12.Image65
set_option autoImplicit false

namespace L12
open MLDSA.KS MLDSA.KS.Evm

/-- **The kernel's bytes are the program** `matrixProg`. -/
theorem matrix65_template : matrix65Code = assemble matrixProg := by decide +kernel

end L12
