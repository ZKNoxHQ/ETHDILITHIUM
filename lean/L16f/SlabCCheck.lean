/- SPDX-License-Identifier: MIT
   L16f: kernel checks of the compact key contract template: residents, end, addresses of the paths, and the
   eight classes along their paths. -/
import L16f.SlabCDef
set_option autoImplicit false

namespace L16f

theorem preC_ok : preOKC = true := by decide +kernel
theorem endC_ok : endOKC = true := by decide +kernel
theorem layC_all : (List.range 8).all layOKC = true := by decide +kernel
theorem clsC0_ok : clsOKC 0 = true := by decide +kernel
theorem clsC1_ok : clsOKC 1 = true := by decide +kernel
theorem clsC2_ok : clsOKC 2 = true := by decide +kernel
theorem clsC3_ok : clsOKC 3 = true := by decide +kernel
theorem clsC4_ok : clsOKC 4 = true := by decide +kernel
theorem clsC5_ok : clsOKC 5 = true := by decide +kernel
theorem clsC6_ok : clsOKC 6 = true := by decide +kernel
theorem clsC7_ok : clsOKC 7 = true := by decide +kernel

theorem clsC_ok (c : Nat) (hc : c < 8) : clsOKC c = true := by
  match c, hc with
  | 0, _ => exact clsC0_ok
  | 1, _ => exact clsC1_ok
  | 2, _ => exact clsC2_ok
  | 3, _ => exact clsC3_ok
  | 4, _ => exact clsC4_ok
  | 5, _ => exact clsC5_ok
  | 6, _ => exact clsC6_ok
  | 7, _ => exact clsC7_ok

theorem layC_ok (c : Nat) (hc : c < 8) : layOKC c = true :=
  List.all_eq_true.mp layC_all c (List.mem_range.mpr hc)

end L16f
