/- SPDX-License-Identifier: MIT
   Kernel check of the hint mask permutation (first 46 instructions of the tail). -/
import MLDSA.KS.Inv.TailCheckB

namespace MLDSA.KS.Inv
open MLDSA MLDSA.KS MLDSA.KS.Bits

def preStk : List AW := match preA with | .run s => s.stack | _ => []

set_option maxRecDepth 100000 in
theorem preA_eq : preA = .run ⟨preStk, mem0A⟩ := by rfl

set_option maxRecDepth 100000 in
theorem preOK_true : preOK = true := by decide +kernel

set_option maxRecDepth 100000 in
theorem pat6_bit : ∀ i, i < 6 → ∀ a, a < 64 → (pat6 i).testBit a = a.testBit i := by decide +kernel


set_option maxRecDepth 100000 in
theorem expTT_bit : ∀ tt, tt < 4 → ∀ a, a < 64 →
    (expTT tt).testBit a = (correctCell 16 (a % 32) (a.testBit 5)).testBit tt := by decide +kernel

set_option maxRecDepth 100000 in
theorem pi_psi : ∀ k, k < 256 → piOf (psiOf k) = k := by decide +kernel
set_option maxRecDepth 100000 in
theorem psi_lt : ∀ k, k < 256 → psiOf k < 256 := by decide +kernel
set_option maxRecDepth 100000 in
theorem pi_lt : ∀ i, i < 256 → piOf i < 256 := by decide +kernel


end MLDSA.KS.Inv
