/- SPDX-License-Identifier: MIT
   L16d: small additions to the run infrastructure of Evm4 (MLDSA/KS/Evm4.lean).
   `run_imm2`: a PUSH2 whose operand is a parameter of the code (the size of the key contract and the offset
   of its directory, which differ between DFS44G3 and DFS44G3C). -/
import MLDSA.KS.Evm4

set_option autoImplicit false

namespace L16d
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4

theorem run_imm2 (E : Env3) (pc pc' : Nat) (hpc : pc + 3 = pc') (X : Nat) (hX : X < 2^16) (st : List Nat)
    (mem : Nat → Nat) (rds : Nat) (buf : List Nat)
    (hc : CodeAt E.toEnv.code pc ((assemble [Op.push 2 X]).map UInt8.toNat)) :
    Run E ⟨pc, st, mem, rds⟩ buf ⟨pc', X :: st, mem, rds⟩ buf := by
  subst hpc
  intro m
  have hP : ∀ op ∈ [Op.push 2 X], Plain3 op := by
    intro op ho
    simp only [List.mem_singleton] at ho
    subst ho
    exact Or.inl ⟨⟨by decide, by simpa using hX⟩, rfl⟩
  have hr : run1 E [Op.push 2 X] (.running ⟨st, mem⟩, m) = (.running ⟨X :: st, mem⟩, m) := rfl
  have := seg4_run E [Op.push 2 X] hP pc st mem rds m (X :: st) mem m buf hc hr
  have hl : (assemble [Op.push 2 X]).length = 3 := by simp [assemble, enc, be_length]
  rw [hl] at this
  exact ⟨m, _, this⟩

end L16d
