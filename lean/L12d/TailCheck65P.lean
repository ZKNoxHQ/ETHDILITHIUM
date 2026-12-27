/- SPDX-License-Identifier: MIT
   L12d: kernel check of the hint mask permutation of the phase tail (its first 51 instructions). -/
import L12d.TailBits65
set_option autoImplicit false

namespace L12d
open MLDSA MLDSA.KS MLDSA.KS.Bits

def preStkP : List AW := match preP with | .run s => s.stack | _ => []

set_option maxRecDepth 100000 in
theorem preP_eq : preP = .run ⟨preStkP, mem0P⟩ := by rfl

set_option maxRecDepth 100000 in
theorem preOKP_true : preOKP = true := by decide +kernel

end L12d
