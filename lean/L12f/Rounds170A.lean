/- SPDX-License-Identifier: MIT
   L12f: kernel checks of rounds 1 to 6 of the generic helper (see Tmpl170.lean). -/
import L12f.Tmpl170
set_option autoImplicit false
namespace L12f
theorem round170_1_ok : roundOK170 1 = true := by decide +kernel
theorem round170_2_ok : roundOK170 2 = true := by decide +kernel
theorem round170_3_ok : roundOK170 3 = true := by decide +kernel
theorem round170_4_ok : roundOK170 4 = true := by decide +kernel
theorem round170_5_ok : roundOK170 5 = true := by decide +kernel
theorem round170_6_ok : roundOK170 6 = true := by decide +kernel
end L12f
