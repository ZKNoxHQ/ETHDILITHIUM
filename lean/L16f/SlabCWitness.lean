/- SPDX-License-Identifier: MIT
   L16f: non-vacuity of the hypotheses of `slabC_exec_jd` / `acvpC_exec`: a frame whose code is the root contract
   of the ACVP key (acvpCodeC, then tr) and whose `jd` is the EVM's JUMPDEST analysis of that code (`JdOK`); in it
   the 33 destinations hold (`slabC_jd`) and the contract returns its 8192 bytes (`acvpC_exec_fires`). -/
import L16f.SlabCAcvp
set_option autoImplicit false

namespace L16f
open MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Deep MLDSA.KS.Deploy L16c

def codeW (i : Nat) : Nat := (acvpCodeC ++ acvpTrC).getD i 0

def envW : Env3 :=
  ⟨⟨codeW, isJD codeW, fun _ => 0, 0, fun _ _ => none⟩, 0, 0, 0, fun _ => 0, fun _ => 0, fun _ _ => 0⟩

theorem codeW_at : CodeAt envW.toEnv.code 0 acvpCodeC := by
  intro i hi
  show codeW (0 + i) = _
  unfold codeW
  rw [Nat.zero_add, List.getD_eq_getElem?_getD, List.getD_eq_getElem?_getD, List.getElem?_append_left hi]

theorem jdW : JdOK envW := fun _ h => h

theorem slabCJD_witness : ∀ t ∈ slabCJD, envW.toEnv.jd t = true := by
  have hc := codeW_at
  rw [← acvpC_code] at hc
  exact slabC_jd envW acvpC hc jdW

/-- `acvpC_exec` fires in that frame. -/
theorem acvpC_exec_fires : ∃ (out : List Nat) (msz' : Nat),
    Reach3 envW (.run ⟨0, [], fun _ => 0, 0⟩, 0) (.ret out, msz') ∧ out.length = 8192 := by
  obtain ⟨out, msz', h1, h2, -⟩ := acvpC_exec envW codeW_at jdW (fun _ => 0) 0 0
  exact ⟨out, msz', h1, h2⟩

end L16f
