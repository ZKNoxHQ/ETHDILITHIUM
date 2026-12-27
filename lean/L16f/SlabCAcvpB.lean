/- SPDX-License-Identifier: MIT
   L16f: the ACVP compact key contract bytes, chunks 4..7 (atoms 53..109) against the template with `acvpC`. -/
import L16f.SlabCT
import L16f.SlabCK
import L16c.SlabAcvp
set_option autoImplicit false

namespace L16f
open MLDSA.KS.Deep L16c

theorem acvp_ch4 : asmD (((slabCAtoms.drop 53).take 13).flatten.map (TI.inst acvpC)) = acvpCB4 := by decide +kernel
theorem acvp_ch5 : asmD (((slabCAtoms.drop 66).take 13).flatten.map (TI.inst acvpC)) = acvpCB5 := by decide +kernel
theorem acvp_ch6 : asmD (((slabCAtoms.drop 79).take 13).flatten.map (TI.inst acvpC)) = acvpCB6 := by decide +kernel
theorem acvp_ch7 : asmD (((slabCAtoms.drop 92).take 18).flatten.map (TI.inst acvpC)) = acvpCB7 := by decide +kernel

end L16f
