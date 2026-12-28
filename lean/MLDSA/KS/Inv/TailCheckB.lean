/- SPDX-License-Identifier: MIT
   Kernel checks of the hint and w1 stage, output bytes 64..127.
   Each theorem runs the abstract execution again: 8 bytes per theorem keep the
   kernel under about 4 GB. -/
import MLDSA.KS.Inv.TailCheckA

namespace MLDSA.KS.Inv

set_option maxRecDepth 100000 in
theorem bytesOK_8 : bytesOK 64 8 = true := by decide +kernel

set_option maxRecDepth 100000 in
theorem bytesOK_9 : bytesOK 72 8 = true := by decide +kernel

set_option maxRecDepth 100000 in
theorem bytesOK_10 : bytesOK 80 8 = true := by decide +kernel

set_option maxRecDepth 100000 in
theorem bytesOK_11 : bytesOK 88 8 = true := by decide +kernel

set_option maxRecDepth 100000 in
theorem bytesOK_12 : bytesOK 96 8 = true := by decide +kernel

set_option maxRecDepth 100000 in
theorem bytesOK_13 : bytesOK 104 8 = true := by decide +kernel

set_option maxRecDepth 100000 in
theorem bytesOK_14 : bytesOK 112 8 = true := by decide +kernel

set_option maxRecDepth 100000 in
theorem bytesOK_15 : bytesOK 120 8 = true := by decide +kernel

end MLDSA.KS.Inv
