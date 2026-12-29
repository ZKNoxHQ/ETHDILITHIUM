/- SPDX-License-Identifier: MIT
   L23a port (tools/l23a_port.py) of MLDSA/KS/Helper/U/ChecksT5.lean to the helper V20.
   L2d: kernel checks of the generic absorb loop of the helper (U/Defs.lean). -/
import L23a.H.U.Defs

set_option autoImplicit false

namespace MLDSA.KS.Helper.V

/-- The last block of r bytes, r = 85 to 101. -/
theorem chkTail85_ok : chkTail 85 = true := by decide +kernel
theorem chkTail86_ok : chkTail 86 = true := by decide +kernel
theorem chkTail87_ok : chkTail 87 = true := by decide +kernel
theorem chkTail88_ok : chkTail 88 = true := by decide +kernel
theorem chkTail89_ok : chkTail 89 = true := by decide +kernel
theorem chkTail90_ok : chkTail 90 = true := by decide +kernel
theorem chkTail91_ok : chkTail 91 = true := by decide +kernel
theorem chkTail92_ok : chkTail 92 = true := by decide +kernel
theorem chkTail93_ok : chkTail 93 = true := by decide +kernel
theorem chkTail94_ok : chkTail 94 = true := by decide +kernel
theorem chkTail95_ok : chkTail 95 = true := by decide +kernel
theorem chkTail96_ok : chkTail 96 = true := by decide +kernel
theorem chkTail97_ok : chkTail 97 = true := by decide +kernel
theorem chkTail98_ok : chkTail 98 = true := by decide +kernel
theorem chkTail99_ok : chkTail 99 = true := by decide +kernel
theorem chkTail100_ok : chkTail 100 = true := by decide +kernel
theorem chkTail101_ok : chkTail 101 = true := by decide +kernel

end MLDSA.KS.Helper.V
