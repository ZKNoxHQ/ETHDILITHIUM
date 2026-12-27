/- SPDX-License-Identifier: MIT
   L12f: kernel checks of rounds 7 to 12 of the generic helper (see Tmpl170.lean). -/
import L12f.Tmpl170
set_option autoImplicit false
namespace L12f
theorem round170_7_ok : roundOK170 7 = true := by decide +kernel
theorem round170_8_ok : roundOK170 8 = true := by decide +kernel
theorem round170_9_ok : roundOK170 9 = true := by decide +kernel
theorem round170_10_ok : roundOK170 10 = true := by decide +kernel
theorem round170_11_ok : roundOK170 11 = true := by decide +kernel
theorem round170_12_ok : roundOK170 12 = true := by decide +kernel
end L12f
