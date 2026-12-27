/- SPDX-License-Identifier: MIT
   L14c: the extra code regions of the host of DFQ87X2 (L14c/H87XCode.lean: the dispatcher's ABI checks,
   the sponge, the refill of the challenge), read in the runtime image of the init code (`regOK`, checked
   by the kernel), as L14b/RtReg87A.lean for L5k's regions. -/
import L14b.RtCode87
import L14c.H87XCode

set_option autoImplicit false
set_option linter.deprecated false

namespace L14c
open L14b (regOK)
open MLDSA.KS.H87 (hK hV hH hI hJ hM hN hR hP hG hW hQ)

theorem rk_hK : regOK 85 hK = true := by decide +kernel
theorem rk_hV : regOK 185 hV = true := by decide +kernel
theorem rk_hH : regOK 283 hH = true := by decide +kernel
theorem rk_hI : regOK 514 hI = true := by decide +kernel
theorem rk_hJ : regOK 515 hJ = true := by decide +kernel
theorem rk_hM : regOK 593 hM = true := by decide +kernel
theorem rk_hN : regOK 22155 hN = true := by decide +kernel
theorem rk_hR : regOK 22478 hR = true := by decide +kernel
theorem rk_hP : regOK 22941 hP = true := by decide +kernel
theorem rk_hG : regOK 23024 hG = true := by decide +kernel
theorem rk_hW : regOK 23516 hW = true := by decide +kernel
theorem rk_hQ : regOK 24074 hQ = true := by decide +kernel
theorem jdx_rt : MLDSA.KS.H87.hostJDX.all (L14b.rtJDs.contains ·) = true := by decide +kernel

end L14c
