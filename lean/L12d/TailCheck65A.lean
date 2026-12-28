/- SPDX-License-Identifier: MIT
   L12d: kernel checks of the phase tail, output bytes 0..63 (16 bytes per theorem). -/
import L12d.TailBits65
set_option autoImplicit false

namespace L12d

set_option maxRecDepth 100000 in
theorem bytesOKP_0 : bytesOKP 0 16 = true := by decide +kernel

set_option maxRecDepth 100000 in
theorem bytesOKP_1 : bytesOKP 16 16 = true := by decide +kernel

set_option maxRecDepth 100000 in
theorem bytesOKP_2 : bytesOKP 32 16 = true := by decide +kernel

set_option maxRecDepth 100000 in
theorem bytesOKP_3 : bytesOKP 48 16 = true := by decide +kernel

end L12d
