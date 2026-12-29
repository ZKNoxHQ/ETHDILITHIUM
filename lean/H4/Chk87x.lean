/- SPDX-License-Identifier: MIT
   helper87x: the segments of Segs.lean on its code. -/
import H4.Segs
import H4.Img87x
set_option autoImplicit false

namespace MLDSA.KS.H4.X87x

theorem ka_ok : segOK B J (s87a 3619 16974 5888 (natsV K)) = true := by decide +kernel
theorem ks_ok : segOK B J (s87s 5889 7463 960 (natsV K)) = true := by decide +kernel
theorem kb_ok : segOK B J (s87b 8968 16974 10930 (natsV K)) = true := by decide +kernel
theorem kc_ok : segOK B J (s87c 10931 16974 14573 (natsV K)) = true := by decide +kernel
theorem kd_ok : segOK B J (s87d 14574 16973 (natsV K)) = true := by decide +kernel
theorem ke_ok : segOK B J (s87e 16974 1713 (natsV K)) = true := by decide +kernel
theorem kf_ok : segOK B J (s87s 1714 3287 136 (natsV K)) = true := by decide +kernel
theorem kg_ok : segOK B J (s87f 3289 3597 (natsV K)) = true := by decide +kernel
theorem kh_ok : segOK B J (s87g 8) = true := by decide +kernel

end MLDSA.KS.H4.X87x
