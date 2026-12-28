/- SPDX-License-Identifier: MIT
   L5j: the code regions of the host of DFQ44X2 (L5f/H44Code.lean, L5f/Rec44Code.lean) and the glue of the
   tail (L5b), read in the runtime image of the init code (`regOK`, checked by the kernel). -/
import L5j.Rt
import L5f.H44Paths
import L5f.Rec44Code
import L5b.Inv44Data

set_option autoImplicit false
set_option linter.deprecated false

namespace L5j
open MLDSA.KS.H44 (hA hK hL hH hI hJ hM hB hC hD hE hT hF hN hO hG hP hR hS hQ)
open MLDSA.KS.R44 (recA recT recB recC)

theorem rk_hA : regOK 33 hA = true := by decide +kernel
theorem rk_hK : regOK 85 hK = true := by decide +kernel
theorem rk_hL : regOK 185 hL = true := by decide +kernel
theorem rk_hH : regOK 283 hH = true := by decide +kernel
theorem rk_hI : regOK 514 hI = true := by decide +kernel
theorem rk_hJ : regOK 515 hJ = true := by decide +kernel
theorem rk_hM : regOK 593 hM = true := by decide +kernel
theorem rk_hB : regOK 672 hB = true := by decide +kernel
theorem rk_hC : regOK 832 hC = true := by decide +kernel
theorem rk_hD : regOK 833 hD = true := by decide +kernel
theorem rk_hE : regOK 21381 hE = true := by decide +kernel
theorem rk_hT : regOK 21784 hT = true := by decide +kernel
theorem rk_hF : regOK 21818 hF = true := by decide +kernel
theorem rk_hN : regOK 21885 hN = true := by decide +kernel
theorem rk_hO : regOK 22632 hO = true := by decide +kernel
theorem rk_hG : regOK 22668 hG = true := by decide +kernel
theorem rk_hP : regOK 22715 hP = true := by decide +kernel
theorem rk_hR : regOK 22197 hR = true := by decide +kernel
theorem rk_hS : regOK 23207 hS = true := by decide +kernel
theorem rk_hQ : regOK 23765 hQ = true := by decide +kernel
theorem rk_recA : regOK 22040 recA = true := by decide +kernel
theorem rk_recT : regOK 22179 recT = true := by decide +kernel
theorem rk_recB : regOK 22223 recB = true := by decide +kernel
theorem rk_recC : regOK 22799 recC = true := by decide +kernel
theorem rk_glue : regOK 13267 MLDSA.KS.L5b.glueB44 = true := by decide +kernel

end L5j
