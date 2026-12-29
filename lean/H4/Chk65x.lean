/- SPDX-License-Identifier: MIT
   helper65x: the segments of Segs.lean on its code. -/
import H4.Segs
import H4.Img65x
set_option autoImplicit false

namespace MLDSA.KS.H4.X65x

theorem ka_ok : segOK B J (s65a 104 22036 680 (natsV K)) = true := by decide +kernel
theorem kb_ok : segOK B J (s65b 681 22036 2065 (natsV K)) = true := by decide +kernel
theorem kc_ok : segOK B J (s65c 2066 3842 (natsV K)) = true := by decide +kernel

end MLDSA.KS.H4.X65x
