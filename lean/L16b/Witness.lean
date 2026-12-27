/- SPDX-License-Identifier: MIT
   L16b: non-vacuity witnesses of the hypotheses and Props introduced by L16b. -/
import L16b.Final
set_option autoImplicit false

namespace L16b
open MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Deep

/-- The hypotheses of `kernel_spec` / `kernel_run` hold together: the frame `env44W`, the residents of the
    host, the zero memory. -/
theorem kernel_hyps_witness : ∃ (E : Env3) (ρ mem : Nat → Nat), Code44 E ∧
    (∀ i, i < 24 → ρ i = residVals.getD i 0) ∧ (∀ x, mem x < 256) ∧
    (∀ x, 154 ≤ x → x < 160 → mem x = 0) ∧ E.toEnv.jd (ρ 28) = true :=
  ⟨env44W, fun i => residVals.getD i 0, fun _ => 0, code44_witness, fun _ _ => rfl, fun _ => show 0 < 256 by decide,
    fun _ _ _ => rfl, rfl⟩

/-- `kernel_spec` applied to the witness: its conclusion is reached. -/
theorem kernel_spec_witness : ∃ (w mem' : Nat → Nat),
    ((∀ j, j < 4 → w j &&& guardWords.getD j 0 = 0) ↔
      ∀ F, F < 256 → MLDSA.KS.L5e.InR (zfM (fun _ => 0) F)) ∧
    Run env44W ⟨23302, decIn.map (aval fun i => residVals.getD i 0) ++ [], fun _ => 0, 0⟩ []
      ⟨residVals.getD 28 0, fwdOut.tail.map (outVal (fun i => residVals.getD i 0) w (fun _ => 0)) ++ [],
        mem', 0⟩ [] := by
  obtain ⟨w, mem', hg, _, hr⟩ := kernel_spec env44W code44_witness (fun i => residVals.getD i 0) (fun _ => 0)
    [] 0 [] (fun _ _ => rfl) (fun _ => show 0 < 256 by decide) (fun _ _ _ => rfl) rfl
  exact ⟨w, mem', hg, hr⟩

/-- The abstract-state relation `SRep` is inhabited (the decoder's entry state). -/
theorem srep_witness : SRep (sigM fun _ => 0) (fun j => residVals.getD (24 + j) 0)
    ⟨fun i => residVals.getD i 0, fun _ => 0, decN0⟩ ast0 :=
  init_srep _ _ (fun _ => show 0 < 256 by decide) (fun _ _ _ => rfl)

/-- `GrdRep` and `Sep` are inhabited. -/
theorem grdRep_witness : GrdRep (fun _ => 0) 0 [] ∧ Sep [] :=
  ⟨⟨by intro e he; simp at he, by intro i h; simp at h, by intro e he; simp at he⟩, by intro e he; simp at he⟩

/-- `Agree` is reflexive. -/
theorem agree_witness (c : CS) : Agree c c := ⟨rfl, fun _ _ _ => rfl⟩

/-- `ERep` is inhabited (the forward kernel's entry state). -/
theorem erep_witness (X : Nat → Nat) : ERep X ⟨fwdEnv X, fun _ => 0, fwdN0⟩ rEnv0 := by
  intro i hi
  have hl := of_decide_eq_true (List.all_eq_true.mp rEnv0_look i (List.mem_range.mpr hi))
  show fwdEnv X i = (look 93 rEnv0 i).eval X
  rw [hl]
  unfold fwdEnv exI
  split
  · rfl
  · split <;> rfl

/-- `Checked` is inhabited (by the forward kernel). -/
theorem checked_witness : Checked fwdProg fwdIn fwdN0 fwdRef fwdOut fwdN1 := fwd_checked

end L16b
