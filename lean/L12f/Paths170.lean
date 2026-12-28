/- SPDX-License-Identifier: MIT
   L12f: kernel checks of the entry (BODY and round 0), the finish, ABSORB and SQUEEZE of the generic helper
   (see Tmpl170.lean). -/
import L12f.Tmpl170
set_option autoImplicit false
namespace L12f
theorem entry170_ok : entry170OK = true := by decide +kernel
theorem finish170_ok : finish170OK = true := by decide +kernel
theorem absorb170_ok : absorb170OK = true := by decide +kernel
theorem squeeze170_ok : squeeze170OK = true := by decide +kernel
end L12f
