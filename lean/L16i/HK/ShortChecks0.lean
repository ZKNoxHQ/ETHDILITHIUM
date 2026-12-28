/- SPDX-License-Identifier: MIT
   L16i port (tools/l16i_hk.py) of L4e/ShortChecks0.lean to the helper of DFS44G3 at 1135 (pcs +5).
   L4e: kernel checks of the first leg of marked inputs of fewer than 136 bytes (see L4e/ShortDefs.lean). -/
import L16i.HK.ShortDefs

set_option autoImplicit false

namespace MLDSA.KS.Helper.GS
theorem short0_ok : shortCheck 0 = true := by decide +kernel
theorem short5_ok : shortCheck 5 = true := by decide +kernel
theorem short10_ok : shortCheck 10 = true := by decide +kernel
theorem short15_ok : shortCheck 15 = true := by decide +kernel
theorem short20_ok : shortCheck 20 = true := by decide +kernel
theorem short25_ok : shortCheck 25 = true := by decide +kernel
theorem short30_ok : shortCheck 30 = true := by decide +kernel
theorem short35_ok : shortCheck 35 = true := by decide +kernel
theorem short40_ok : shortCheck 40 = true := by decide +kernel
theorem short45_ok : shortCheck 45 = true := by decide +kernel
theorem short50_ok : shortCheck 50 = true := by decide +kernel
theorem short55_ok : shortCheck 55 = true := by decide +kernel
theorem short60_ok : shortCheck 60 = true := by decide +kernel
theorem short65_ok : shortCheck 65 = true := by decide +kernel
theorem short70_ok : shortCheck 70 = true := by decide +kernel
theorem short75_ok : shortCheck 75 = true := by decide +kernel
theorem short80_ok : shortCheck 80 = true := by decide +kernel
theorem short85_ok : shortCheck 85 = true := by decide +kernel
theorem short90_ok : shortCheck 90 = true := by decide +kernel
theorem short95_ok : shortCheck 95 = true := by decide +kernel
theorem short100_ok : shortCheck 100 = true := by decide +kernel
theorem short105_ok : shortCheck 105 = true := by decide +kernel
theorem short110_ok : shortCheck 110 = true := by decide +kernel
theorem short115_ok : shortCheck 115 = true := by decide +kernel
theorem short120_ok : shortCheck 120 = true := by decide +kernel
theorem short125_ok : shortCheck 125 = true := by decide +kernel
theorem short130_ok : shortCheck 130 = true := by decide +kernel
theorem short135_ok : shortCheck 135 = true := by decide +kernel
theorem out_ok : outCheck = true := by decide +kernel
end MLDSA.KS.Helper.GS
