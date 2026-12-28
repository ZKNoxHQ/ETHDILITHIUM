/- SPDX-License-Identifier: MIT
   L12d: kernel checks of the phase tail, output bytes 64..127 (16 bytes per theorem). -/
import L12d.TailBits65
set_option autoImplicit false

namespace L12d

set_option maxRecDepth 100000 in
theorem bytesOKP_4 : bytesOKP 64 16 = true := by decide +kernel

set_option maxRecDepth 100000 in
theorem bytesOKP_5 : bytesOKP 80 16 = true := by decide +kernel

set_option maxRecDepth 100000 in
theorem bytesOKP_6 : bytesOKP 96 16 = true := by decide +kernel

set_option maxRecDepth 100000 in
theorem bytesOKP_7 : bytesOKP 112 16 = true := by decide +kernel

end L12d
