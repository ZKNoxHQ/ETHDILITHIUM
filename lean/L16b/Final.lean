/- SPDX-License-Identifier: MIT
   L16b: the decode + forward subroutine of DFS44G3 against L16a's word-level spec. -/
import L16b.BridgeCheck
set_option autoImplicit false

namespace L16b
open MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Deep

theorem fwdOut_new : fwdOut.all (fun a => match a with
    | .v i => decide (i < 93) || (decide (fwdE.idxOf i < 64) && fwdE.getD (fwdE.idxOf i) 0 == i)
    | .k _ => false) = true := by decide

/-- An entry of the stack after the subroutine: the values below 93 after the decoder (`decEnv`), the
    outputs E_n as L16a's `fwdE` on the words `xword (liftF mem)`. -/
def outVal (ρ w : Nat → Nat) (mem : Nat → Nat) : Arg → Nat
  | .v i => if i < 93 then decEnv ρ w (S16a.xword (liftF mem)) i
      else S16a.fwdE (S16a.xword (liftF mem)) (fwdE.idxOf i)
  | .k c => c

/-- **s_dec + s_fwd of DFS44G3 on the bytecode, against L16a's spec.** As `kernel_run`; the outputs of the
    forward kernel are `S16a.fwdE (S16a.xword (liftF mem)) n` (L16a/Spec.lean `fwdE`, `xword`), the fields
    `liftF mem F = q - gamma1 + zfM mem F` all ≤ `A_IN` (`liftF_le`). -/
theorem kernel_spec (E : Env3) (C : Code44 E) (ρ mem : Nat → Nat) (R : List Nat) (rds : Nat) (buf : List Nat)
    (hres : ∀ i, i < 24 → ρ i = residVals.getD i 0) (hb : ∀ x, mem x < 256)
    (hz : ∀ x, 154 ≤ x → x < 160 → mem x = 0) (hret : E.toEnv.jd (ρ 28) = true) :
    ∃ (w : Nat → Nat) (mem' : Nat → Nat),
      ((∀ j, j < 4 → w j &&& guardWords.getD j 0 = 0) ↔ ∀ F, F < 256 → MLDSA.KS.L5e.InR (zfM mem F)) ∧
      (∀ x, (x < 160 ∨ 213 ≤ x) → mem' x = mem x) ∧
      Run E ⟨23302, decIn.map (aval ρ) ++ R, mem, rds⟩ buf
        ⟨ρ 28, fwdOut.tail.map (outVal ρ w mem) ++ R, mem', rds⟩ buf := by
  obtain ⟨w, mem', hg, hm, hr⟩ := kernel_run E C ρ mem R rds buf hres hb hz hret
  refine ⟨w, mem', ?_, hm, ?_⟩
  · rw [hg]
    exact ⟨fun h F hF => (not_oor_iff _ (zfM_lt _ _)).mp (h F hF),
      fun h F hF => (not_oor_iff _ (zfM_lt _ _)).mpr (h F hF)⟩
  · have e : fwdOut.tail.map (fwdSel (decEnv ρ w (xw (liftF mem))) (xw (liftF mem))) = fwdOut.tail.map (outVal ρ w mem) := by
      apply List.map_congr_left
      intro a ha
      have ha' : a ∈ fwdOut := List.mem_of_mem_tail ha
      have hk := List.all_eq_true.mp fwdOut_new a ha'
      cases a with
      | k c => simp at hk
      | v i =>
        show (if i < 93 then _ else _) = (if i < 93 then _ else _)
        rw [xw_eq]
        split
        · rfl
        · rename_i h93
          simp only [Bool.or_eq_true, decide_eq_true_eq, Bool.and_eq_true, beq_iff_eq] at hk
          rcases hk with hk | ⟨hk1, hk2⟩
          · exact absurd hk h93
          · have := fwdModel_eq (S16a.xword (liftF mem)) _ hk1
            rw [hk2] at this
            exact this
    rw [← e]
    exact hr

/-- An entry of the stack after s_fwd entered directly (the challenge path of `kernel.py`, ret = s_rc). -/
def fwdVal (ρ X : Nat → Nat) : Arg → Nat
  | .v i => if i < 93 then ρ i else S16a.fwdE X (fwdE.idxOf i)
  | .k c => c

/-- **s_fwd entered at its JUMPDEST (32630)**, as the challenge stage does: on the stack `fwdIn` with the
    residents of the host and any 64 words X at ids 29 + v, the kernel returns to ret leaving `fwdOut`
    whose outputs are L16a's `fwdE X n`, memory unchanged. -/
theorem fwd_entry (E : Env3) (C : Code44 E) (ρ mem : Nat → Nat) (R : List Nat) (rds : Nat) (buf : List Nat)
    (X : Nat → Nat) (hres : ∀ i, i < 24 → ρ i = residVals.getD i 0) (hX : ∀ v, v < 64 → ρ (29 + v) = X v)
    (hret : E.toEnv.jd (ρ 28) = true) :
    Run E ⟨32630, fwdIn.map (aval ρ) ++ R, mem, rds⟩ buf ⟨ρ 28, fwdOut.tail.map (fwdVal ρ X) ++ R, mem, rds⟩ buf := by
  have hfwd := fwd_run E.toEnv.cd ρ mem R X hres hX
  rw [fwdOut_head] at hfwd
  have h28 : fwdSel ρ X (Arg.v 28) = ρ 28 := by
    show (if 28 < 93 then ρ 28 else _) = _
    rw [if_pos (by omega)]
  have e : fwdOut.tail.map (fwdSel ρ X) = fwdOut.tail.map (fwdVal ρ X) := by
    apply List.map_congr_left
    intro a ha
    have hk := List.all_eq_true.mp fwdOut_new a (List.mem_of_mem_tail ha)
    cases a with
    | k c => simp at hk
    | v i =>
      show (if i < 93 then _ else _) = (if i < 93 then _ else _)
      split
      · rfl
      · rename_i h93
        simp only [Bool.or_eq_true, decide_eq_true_eq, Bool.and_eq_true, beq_iff_eq] at hk
        rcases hk with hk | ⟨hk1, hk2⟩
        · exact absurd hk h93
        · have := fwdModel_eq X _ hk1
          rw [hk2] at this
          exact this
  simp only [List.map_cons, h28, List.cons_append, e] at hfwd
  have s := run_jumpdest E 32630 32631 rfl (fwdIn.map (aval ρ) ++ R) mem rds buf C.jd_fwd
  replace s := run_trans s (run_segD E fwdProg fwd_okD 32631 39896 (by rw [asmD_fwd_len]) _ mem rds buf _ _ C.fwd_at hfwd)
  exact run_trans s (run_jump E 39896 (ρ 28) _ mem rds buf C.jump_fwd hret)

end L16b
