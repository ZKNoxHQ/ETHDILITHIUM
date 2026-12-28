/- SPDX-License-Identifier: MIT
   Kernel checks of the hint and w1 stage, output bytes 0..63.
   Each theorem runs the abstract execution again: 8 bytes per theorem keep the
   kernel under about 4 GB. -/
import MLDSA.KS.Inv.TailBits

namespace MLDSA.KS.Inv

set_option maxRecDepth 100000 in
theorem bytesOK_0 : bytesOK 0 8 = true := by decide +kernel

set_option maxRecDepth 100000 in
theorem bytesOK_1 : bytesOK 8 8 = true := by decide +kernel

set_option maxRecDepth 100000 in
theorem bytesOK_2 : bytesOK 16 8 = true := by decide +kernel

set_option maxRecDepth 100000 in
theorem bytesOK_3 : bytesOK 24 8 = true := by decide +kernel

set_option maxRecDepth 100000 in
theorem bytesOK_4 : bytesOK 32 8 = true := by decide +kernel

set_option maxRecDepth 100000 in
theorem bytesOK_5 : bytesOK 40 8 = true := by decide +kernel

set_option maxRecDepth 100000 in
theorem bytesOK_6 : bytesOK 48 8 = true := by decide +kernel

set_option maxRecDepth 100000 in
theorem bytesOK_7 : bytesOK 56 8 = true := by decide +kernel

end MLDSA.KS.Inv
