/- SPDX-License-Identifier: MIT
   L23a port (tools/l23a_port.py) of MLDSA/KS/Helper/U/ChecksT1.lean to the helper V20.
   L2d: kernel checks of the generic absorb loop of the helper (U/Defs.lean). -/
import L23a.H.U.Defs

set_option autoImplicit false

namespace MLDSA.KS.Helper.V

/-- The last block of r bytes, r = 17 to 33. -/
theorem chkTail17_ok : chkTail 17 = true := by decide +kernel
theorem chkTail18_ok : chkTail 18 = true := by decide +kernel
theorem chkTail19_ok : chkTail 19 = true := by decide +kernel
theorem chkTail20_ok : chkTail 20 = true := by decide +kernel
theorem chkTail21_ok : chkTail 21 = true := by decide +kernel
theorem chkTail22_ok : chkTail 22 = true := by decide +kernel
theorem chkTail23_ok : chkTail 23 = true := by decide +kernel
theorem chkTail24_ok : chkTail 24 = true := by decide +kernel
theorem chkTail25_ok : chkTail 25 = true := by decide +kernel
theorem chkTail26_ok : chkTail 26 = true := by decide +kernel
theorem chkTail27_ok : chkTail 27 = true := by decide +kernel
theorem chkTail28_ok : chkTail 28 = true := by decide +kernel
theorem chkTail29_ok : chkTail 29 = true := by decide +kernel
theorem chkTail30_ok : chkTail 30 = true := by decide +kernel
theorem chkTail31_ok : chkTail 31 = true := by decide +kernel
theorem chkTail32_ok : chkTail 32 = true := by decide +kernel
theorem chkTail33_ok : chkTail 33 = true := by decide +kernel

end MLDSA.KS.Helper.V
