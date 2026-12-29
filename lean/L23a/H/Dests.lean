/- SPDX-License-Identifier: MIT
   L23a port (tools/l23a_port.py) of MLDSA/KS/Helper/Dests.lean to the helper V20.
   The two jump destinations of the 800-byte path are JUMPDEST instructions of the image: decoding
   from pc 0 (an opcode 0x60..0x7f is followed by its immediate) reaches them, and their byte is 0x5b.
   So the hypothesis `HelperCall.jd` holds for the jump-destination analysis of the EVM. -/
import L23a.H.Round

set_option autoImplicit false

namespace MLDSA.KS.Helper.V

/-- Decoding from `pc` reaches the instruction start `t` (fuel: number of instructions). -/
def reaches : Nat → Nat → Nat → Bool
  | 0, _, _ => false
  | f + 1, pc, t =>
    if pc = t then true
    else if t < pc then false
    else
      let o := helperByte pc
      reaches f (pc + (if 0x60 ≤ o ∧ o ≤ 0x7f then o - 0x5f + 1 else 1)) t

theorem rawJds_valid : ∀ d ∈ rawJds, reaches helperLen 0 d = true ∧ helperByte d = 0x5b := by decide +kernel

end MLDSA.KS.Helper.V
