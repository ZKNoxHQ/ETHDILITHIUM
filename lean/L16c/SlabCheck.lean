/- SPDX-License-Identifier: MIT
   L16c: kernel checks of the key contract template: the residents, and each of the eight classes. -/
import L16c.SlabDef
set_option autoImplicit false

namespace L16c

theorem pre_ok : preOK = true := by decide +kernel
theorem cls0_ok : clsOK 0 = true := by decide +kernel
theorem cls1_ok : clsOK 1 = true := by decide +kernel
theorem cls2_ok : clsOK 2 = true := by decide +kernel
theorem cls3_ok : clsOK 3 = true := by decide +kernel
theorem cls4_ok : clsOK 4 = true := by decide +kernel
theorem cls5_ok : clsOK 5 = true := by decide +kernel
theorem cls6_ok : clsOK 6 = true := by decide +kernel
theorem cls7_ok : clsOK 7 = true := by decide +kernel

theorem cls_ok (c : Nat) (hc : c < 8) : clsOK c = true := by
  match c, hc with
  | 0, _ => exact cls0_ok
  | 1, _ => exact cls1_ok
  | 2, _ => exact cls2_ok
  | 3, _ => exact cls3_ok
  | 4, _ => exact cls4_ok
  | 5, _ => exact cls5_ok
  | 6, _ => exact cls6_ok
  | 7, _ => exact cls7_ok

end L16c
