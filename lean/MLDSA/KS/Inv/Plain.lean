/- SPDX-License-Identifier: MIT -/
import MLDSA.KS.Evm

namespace MLDSA.KS.Inv
open MLDSA MLDSA.KS MLDSA.KS.Evm

def plainB : Op → Bool
  | .push w v => decide (w ≤ 32) && decide (v < 256 ^ w)
  | .dup k => decide (1 ≤ k) && decide (k ≤ 16)
  | .swap k => decide (1 ≤ k) && decide (k ≤ 16)
  | .other _ => false
  | _ => true

theorem plain_of (op : Op) (h : plainB op = true) : Plain op := by
  cases op <;> simp_all [plainB, Plain]

end MLDSA.KS.Inv
