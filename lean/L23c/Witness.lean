/- SPDX-License-Identifier: MIT
   L23c: non-vacuity. `hintRun` holds for every frame; these instances show that both answers of the parser
   are reached on concrete frames (`L19f.envOf`, the pinned image, `ECode` by `ecode_envOf`): an all-zero hint
   section (accepted, four empty rows: ok ≠ 0 and the four masks are 0) and a section whose first count is 1
   and second 0 (rejected by HintBitUnpack: ok = 0). -/
import L23c.Hint
set_option autoImplicit false

namespace L23c.W
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Wire L19f L22a L23c
open MLDSA.KS.L5e MLDSA.HintRows
open MLDSA.KS.Hint (RowInc orRange)

def memA : Nat → Nat := mstore (fun _ => 0) 64 96

theorem memA_fp : wordAt memA 64 = 96 := by unfold memA; rw [rd_same]

/-- The all-zero calldata of 2420 bytes. -/
def EA : Env3 := envOf (fun _ => 0) 2420 0

/-- The section with counts 1, 0, 0, 0 (signature at calldata offset 0). -/
def ER : Env3 := envOf (fun i => if i = 2416 then 1 else 0) 2420 0

theorem accA : HintAcc44 (cdS EA.toEnv.cd (0 + 2304)) := by
  refine ⟨by simp [CountsOK44, cnt44, cdS, EA, envOf], fun t _ _ => rfl, fun i hi t h1 h2 => ?_⟩
  exfalso
  unfold rowA44 at h1
  rcases cases4 i hi with rfl | rfl | rfl | rfl <;> simp [dlt44, cnt44, cdS, EA, envOf] at h1 h2 <;> omega

theorem hint_accept_fires : ∃ (mem' : Nat → Nat) (buf' : List Nat) (ok : Nat),
    Run EA ⟨4425, (0 + 2336) :: 3500 :: [], memA, 0⟩ [] ⟨3500, 96 :: ok :: [], mem', 0⟩ buf' ∧ ok ≠ 0 ∧
    ∀ i, i < 4 → wordAt mem' (96 + 32 * i) = 0 := by
  obtain ⟨mem', buf', ok, r, _, _, h3, h4⟩ :=
    hint_spec EA (ecode_envOf _ _ _) 0 96 [] memA 0 [] (by decide) memA_fp (by decide) (by decide)
  refine ⟨mem', buf', ok, r, fun h => h3.mp h accA, fun i hi => ?_⟩
  rw [h4 accA i hi]
  unfold rowMask44
  rcases cases4 i hi with rfl | rfl | rfl | rfl <;> rfl

theorem hint_reject_fires : ∃ (mem' : Nat → Nat) (buf' : List Nat),
    Run ER ⟨4425, (0 + 2336) :: 3500 :: [], memA, 0⟩ [] ⟨3500, 96 :: 0 :: [], mem', 0⟩ buf' ∧
    hintsNoble .l44 (indices .l44 (sigAt ER 0)) (counts .l44 (sigAt ER 0)) = none := by
  have hn : ¬ HintAcc44 (cdS ER.toEnv.cd (0 + 2304)) := fun h => by
    have := h.1.1
    simp [cnt44, cdS, ER, envOf] at this
  obtain ⟨mem', buf', ok, r, _, _, h3, _⟩ :=
    hint_spec ER (ecode_envOf _ _ _) 0 96 [] memA 0 [] (by decide) memA_fp (by decide) (by decide)
  rw [h3.mpr hn] at r
  refine ⟨mem', buf', r, ?_⟩
  rw [show sigAt ER 0 = (List.range 2420).map fun i => ER.toEnv.cd (0 + i) from rfl, sig_indices, sig_counts]
  exact (hints44_noble _).2 hn

end L23c.W
