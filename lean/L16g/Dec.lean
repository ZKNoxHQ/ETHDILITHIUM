/- SPDX-License-Identifier: MIT
   L16g: L16b's `kernel_spec` (s_dec + s_fwd of DFS44G3) with one more conclusion: the memory after the
   subroutine holds bytes (every value < 256) when it did before. The proof is L16b's; the bytes come from
   the determinism of `runP` and from the stores of the abstract trace (`evalL_mem_lt`). -/
import L16b.Final
import MLDSA.KS.Mem

set_option autoImplicit false

namespace L16g
open MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Deep
open L16b (Arg aval CS PI evalL evalPI decIn decOut fwdOut fwdIn residVals guardWords zfM liftF decEnv xw LIFT
  outVal fwdSel fwdModel xOrder Code44)

theorem evalPI_mem_lt (c : CS) (p : PI) (h : ∀ x, c.mem x < 256) : ∀ x, (evalPI c p).mem x < 256 := by
  cases p with
  | st a v => exact fun x => MLDSA.KS.Evm.mstore_lt _ _ _ _ (h x)
  | bin o a b => exact h
  | mm a b n => exact h
  | ld a => exact h

theorem evalL_mem_lt (l : List PI) : ∀ (c : CS), (∀ x, c.mem x < 256) → ∀ x, (evalL c l).mem x < 256 := by
  induction l with
  | nil => intro c h; exact h
  | cons p l ih => intro c h; exact ih (evalPI c p) (evalPI_mem_lt c p h)

theorem running_inj {s s' : State} (h : (Result.running s : Result) = .running s') : s = s' := by
  cases h; rfl

/-- `L16b.dec_run` with the bytes of the memory after the decoder. -/
theorem dec_run_b (cd : Nat → UInt8) (ρ mem : Nat → Nat) (R : List Nat) (hb : ∀ x, mem x < 256)
    (hz : ∀ x, 154 ≤ x → x < 160 → mem x = 0) :
    ∃ (w : Nat → Nat) (mem' : Nat → Nat),
      ((∀ j, j < 4 → w j &&& guardWords.getD j 0 = 0) ↔ ∀ F, F < 256 → ¬ L16b.oor (zfM mem F)) ∧
      (∀ x, (x < 160 ∨ 213 ≤ x) → mem' x = mem x) ∧ (∀ x, mem' x < 256) ∧
      runP cd L16b.decProg (.running ⟨decIn.map (aval ρ) ++ R, mem⟩) =
        .running ⟨(List.range 64).map (fun k => xw (fun F => LIFT + zfM mem F) (xOrder.getD k 0)) ++
          ρ 28 :: (List.range 4).map (fun j => ρ (27 - j) ||| w (3 - j)) ++
          (List.range 24).map (fun t => ρ (23 - t)) ++ R, mem'⟩ := by
  obtain ⟨w, mem', hg, hm, hr⟩ := L16b.dec_run cd ρ mem R hb hz
  refine ⟨w, mem', hg, hm, ?_, hr⟩
  have hrun := L16b.checked_run cd L16b.decProg decIn L16b.decN0 L16b.decRef decOut L16b.decN1 L16b.dec_checked ρ mem R
  rw [hrun] at hr
  have e := congrArg State.mem (running_inj hr)
  simp only at e
  rw [← e]
  exact evalL_mem_lt _ _ hb

/-- `L16b.kernel_run` with the bytes of the memory after the subroutine. -/
theorem kernel_run_b (E : Env3) (C : Code44 E) (ρ mem : Nat → Nat) (R : List Nat) (rds : Nat) (buf : List Nat)
    (hres : ∀ i, i < 24 → ρ i = residVals.getD i 0) (hb : ∀ x, mem x < 256)
    (hz : ∀ x, 154 ≤ x → x < 160 → mem x = 0) (hret : E.toEnv.jd (ρ 28) = true) :
    ∃ (w : Nat → Nat) (mem' : Nat → Nat),
      ((∀ j, j < 4 → w j &&& guardWords.getD j 0 = 0) ↔ ∀ F, F < 256 → ¬ L16b.oor (zfM mem F)) ∧
      (∀ x, (x < 160 ∨ 213 ≤ x) → mem' x = mem x) ∧ (∀ x, mem' x < 256) ∧
      Run E ⟨23302, decIn.map (aval ρ) ++ R, mem, rds⟩ buf
        ⟨ρ 28, fwdOut.tail.map (fwdSel (decEnv ρ w (xw (liftF mem))) (xw (liftF mem))) ++ R, mem', rds⟩ buf := by
  obtain ⟨w, mem', hg, hm, hmb, hdec⟩ := dec_run_b E.toEnv.cd ρ mem R hb hz
  refine ⟨w, mem', hg, hm, hmb, ?_⟩
  let X := xw (liftF mem)
  let ρF := decEnv ρ w X
  have hX := List.all_eq_true.mp L16b.xOrder_lt
  have hstack : (List.range 64).map (fun k => xw (fun F => LIFT + zfM mem F) (xOrder.getD k 0)) ++
      ρ 28 :: (List.range 4).map (fun j => ρ (27 - j) ||| w (3 - j)) ++
      (List.range 24).map (fun t => ρ (23 - t)) ++ R = fwdIn.map (aval ρF) ++ R := by
    rw [L16b.fwdIn_shape]
    simp only [List.map_append, List.map_cons, List.map_map]
    have e1 : (List.range 64).map (aval ρF ∘ fun k => Arg.v (29 + xOrder.getD k 0)) =
        (List.range 64).map (fun k => xw (fun F => LIFT + zfM mem F) (xOrder.getD k 0)) := by
      apply List.map_congr_left
      intro k hk
      have h := of_decide_eq_true (hX k hk)
      show decEnv ρ w X (29 + xOrder.getD k 0) = _
      unfold decEnv
      rw [if_neg (by omega), if_neg (by omega), if_neg (by omega), show 29 + xOrder.getD k 0 - 29 = xOrder.getD k 0 by omega]
      rfl
    have e2 : aval ρF (Arg.v 28) = ρ 28 := by
      show decEnv ρ w X 28 = _
      unfold decEnv; rw [if_neg (by omega), if_neg (by omega), if_pos rfl]
    have e3 : (List.range 4).map (aval ρF ∘ fun j => Arg.v (27 - j)) = (List.range 4).map (fun j => ρ (27 - j) ||| w (3 - j)) := by
      apply List.map_congr_left
      intro j hj
      have := List.mem_range.mp hj
      show decEnv ρ w X (27 - j) = _
      unfold decEnv; rw [if_neg (by omega), if_pos (by omega), show 27 - j - 24 = 3 - j by omega]
    have e4 : (List.range 24).map (aval ρF ∘ fun t => Arg.v (23 - t)) = (List.range 24).map (fun t => ρ (23 - t)) := by
      apply List.map_congr_left
      intro t ht
      have := List.mem_range.mp ht
      show decEnv ρ w X (23 - t) = _
      unfold decEnv; rw [if_pos (by omega)]
    rw [e1, e2, e3, e4]
  rw [hstack] at hdec
  have hfwd := L16b.fwd_run E.toEnv.cd ρF mem' R X
    (fun i hi => by show decEnv ρ w X i = _; unfold decEnv; rw [if_pos hi]; exact hres i hi)
    (fun v hv => by show decEnv ρ w X (29 + v) = _; unfold decEnv; rw [if_neg (by omega), if_neg (by omega),
      if_neg (by omega), show 29 + v - 29 = v by omega])
  rw [L16b.fwdOut_head] at hfwd
  have h28 : fwdSel ρF X (Arg.v 28) = ρ 28 := by
    show (if 28 < 93 then ρF 28 else _) = _
    rw [if_pos (by omega)]
    show decEnv ρ w X 28 = _
    unfold decEnv; rw [if_neg (by omega), if_neg (by omega), if_pos rfl]
  simp only [List.map_cons, h28, List.cons_append] at hfwd
  have s := run_jumpdest E 23302 23303 rfl (decIn.map (aval ρ) ++ R) mem rds buf C.jd_dec
  replace s := run_trans s (L16b.run_segD E L16b.decProg L16b.dec_okD 23303 32630 (by rw [L16b.asmD_dec_len]) _ mem rds buf _ _
    C.dec_at hdec)
  replace s := run_trans s (run_jumpdest E 32630 32631 rfl _ mem' rds buf C.jd_fwd)
  replace s := run_trans s (L16b.run_segD E L16b.fwdProg L16b.fwd_okD 32631 39896 (by rw [L16b.asmD_fwd_len]) _ mem' rds buf _ _
    C.fwd_at hfwd)
  exact run_trans s (run_jump E 39896 (ρ 28) _ mem' rds buf C.jump_fwd hret)

/-- **`L16b.kernel_spec` with bytes**: the outputs are L16a's `fwdE (xword (liftF mem))`, and the memory after
    the subroutine holds bytes. -/
theorem kernel_spec_b (E : Env3) (C : Code44 E) (ρ mem : Nat → Nat) (R : List Nat) (rds : Nat) (buf : List Nat)
    (hres : ∀ i, i < 24 → ρ i = residVals.getD i 0) (hb : ∀ x, mem x < 256)
    (hz : ∀ x, 154 ≤ x → x < 160 → mem x = 0) (hret : E.toEnv.jd (ρ 28) = true) :
    ∃ (w : Nat → Nat) (mem' : Nat → Nat),
      ((∀ j, j < 4 → w j &&& guardWords.getD j 0 = 0) ↔ ∀ F, F < 256 → MLDSA.KS.L5e.InR (zfM mem F)) ∧
      (∀ x, (x < 160 ∨ 213 ≤ x) → mem' x = mem x) ∧ (∀ x, mem' x < 256) ∧
      Run E ⟨23302, decIn.map (aval ρ) ++ R, mem, rds⟩ buf
        ⟨ρ 28, fwdOut.tail.map (outVal ρ w mem) ++ R, mem', rds⟩ buf := by
  obtain ⟨w, mem', hg, hm, hmb, hr⟩ := kernel_run_b E C ρ mem R rds buf hres hb hz hret
  refine ⟨w, mem', ?_, hm, hmb, ?_⟩
  · rw [hg]
    exact ⟨fun h F hF => (L16b.not_oor_iff _ (L16b.zfM_lt _ _)).mp (h F hF),
      fun h F hF => (L16b.not_oor_iff _ (L16b.zfM_lt _ _)).mpr (h F hF)⟩
  · have e : fwdOut.tail.map (fwdSel (decEnv ρ w (xw (liftF mem))) (xw (liftF mem))) =
        fwdOut.tail.map (outVal ρ w mem) := by
      apply List.map_congr_left
      intro a ha
      have ha' : a ∈ fwdOut := List.mem_of_mem_tail ha
      have hk := List.all_eq_true.mp L16b.fwdOut_new a ha'
      cases a with
      | k c => simp at hk
      | v i =>
        show (if i < 93 then _ else _) = (if i < 93 then _ else _)
        rw [L16b.xw_eq]
        split
        · rfl
        · rename_i h93
          simp only [Bool.or_eq_true, decide_eq_true_eq, Bool.and_eq_true, beq_iff_eq] at hk
          rcases hk with hk | ⟨hk1, hk2⟩
          · exact absurd hk h93
          · have := L16b.fwdModel_eq (L16b.S16a.xword (liftF mem)) _ hk1
            rw [hk2] at this
            exact this
    rw [← e]
    exact hr

end L16g
