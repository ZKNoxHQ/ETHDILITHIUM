-- SPDX-License-Identifier: MIT
import Std.Tactic.BVDecide

namespace HintDelta

-- All operands are unrestricted. This also covers arbitrary prefix bytes,
-- inter-byte borrows and wraparound in the EVM SUB and ADD instructions.
theorem orderMask (x y u : BitVec 256) :
    (~~~(x ^^^ (y ^^^ (x-y-u)))) &&& (u-1) =
    ((x ^^^ y) ^^^ (y-x+(u-1))) &&& (u-1) := by
  bv_decide (config := { timeout := 120 })

#print axioms orderMask
end HintDelta
