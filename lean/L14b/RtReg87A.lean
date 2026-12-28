/- SPDX-License-Identifier: MIT
   L14b: the code regions of the host of DFQ87X2 (L5k/H87Code.lean), the glue of the tail and the inlined
   inverse kernel (L5d), read in the runtime image of the init code (`regOK`, checked by the kernel). -/
import L14b.Rt87
import L5k.H87Paths
import L5d.Call87

set_option autoImplicit false
set_option linter.deprecated false

namespace L14b
open MLDSA.KS.H87 (hA hB hC hD hE hF hS hT hU hO hL)

theorem rk_hA : regOK 33 hA = true := by decide +kernel
theorem rk_hB : regOK 672 hB = true := by decide +kernel
theorem rk_hC : regOK 832 hC = true := by decide +kernel
theorem rk_hD : regOK 833 hD = true := by decide +kernel
theorem rk_hE : regOK 21542 hE = true := by decide +kernel
theorem rk_hF : regOK 22087 hF = true := by decide +kernel
theorem rk_hS : regOK 22310 hS = true := by decide +kernel
theorem rk_hT : regOK 22453 hT = true := by decide +kernel
theorem rk_hU : regOK 22504 hU = true := by decide +kernel
theorem rk_hO : regOK 22977 hO = true := by decide +kernel
theorem rk_hL : regOK 23108 hL = true := by decide +kernel
theorem rk_glue : regOK 15507 MLDSA.KS.L5d.glueB87 = true := by decide +kernel
theorem rk_inv : regOK 16187 (0x5b :: (MLDSA.KS.L5d.inlB87 ++ [0x61, 0x08, 0x38, 0x51, 0x56])) = true := by
  decide +kernel

end L14b
