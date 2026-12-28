/- SPDX-License-Identifier: MIT
   L12f: kernel checks of rounds 19 to 23 of the generic helper (see Tmpl170.lean). -/
import L12f.Tmpl170
set_option autoImplicit false
namespace L12f
theorem round170_19_ok : roundOK170 19 = true := by decide +kernel
theorem round170_20_ok : roundOK170 20 = true := by decide +kernel
theorem round170_21_ok : roundOK170 21 = true := by decide +kernel
theorem round170_22_ok : roundOK170 22 = true := by decide +kernel
theorem round170_23_ok : roundOK170 23 = true := by decide +kernel
end L12f
