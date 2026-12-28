/- SPDX-License-Identifier: MIT
   L5j: the code regions of the forward kernel of DFQ44X2 (L5c: dispatch, kern44A, the NTT body, kern44B)
   and of the inlined inverse kernel of the tail (L5b, `invCode44 3328`), read in the runtime image of the
   init code (`regOK`, checked by the kernel). -/
import L5j.RtRegA
import L5c.Raw44
import L5b.Call44

set_option autoImplicit false
set_option linter.deprecated false

namespace L5j
open MLDSA.KS

theorem rk_dHead : regOK 33 [0x30, 0x14, 0x61, 0x03, 0xdd, 0x57] = true := by decide +kernel
theorem rk_sel : regOK 989 L5c.sel44 = true := by decide +kernel
theorem rk_kernA : regOK 1009 L5c.kern44A = true := by decide +kernel
theorem rk_body : regOK 5227 MLDSA.KS.Fwd.bodyB = true := by decide +kernel
theorem rk_kernB : regOK 11398 L5c.kern44B = true := by decide +kernel
theorem rk_inv : regOK 13636 (0x5b :: (MLDSA.KS.L5b.inlB44 ++ [0x9f, 0x56])) = true := by decide +kernel

end L5j
