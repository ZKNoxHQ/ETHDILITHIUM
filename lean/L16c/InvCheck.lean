/- SPDX-License-Identifier: MIT
   L16c: kernel check of the inverse kernel against its expressions. -/
import L16c.InvE
set_option autoImplicit false

namespace L16c

theorem inv_ok : invOK = true := by decide +kernel

end L16c
