/- SPDX-License-Identifier: MIT
   L16b: what the decoder computes (from the chained abstract run, DecMain.lean). -/
import L16b.DecMain
import L16b.CheckD
import L16b.FwdSem
set_option autoImplicit false

namespace L16b
open MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Bits MLDSA.KS.Deep

/-- The value number of output k of the decoder. -/
def outId (k : Nat) : Nat := match decOut.getD k (.k 0) with
  | .v i => i
  | .k _ => 0

/-- The accumulated guard entries of ACC j at the end of the run. -/
def accL (j : Nat) : List (Nat × Nat) := accList dst18 j

theorem decOut_shape : decOut = (List.range 64).map (fun k => Arg.v (outId k)) ++
    Arg.v 28 :: (List.range 4).map (fun j => Arg.v (outId (65 + j))) ++
    (List.range 24).map (fun t => Arg.v (23 - t)) := by decide

theorem fin_x : (List.range 64).all (fun k => decide (lookE dst18.env (outId k) = .pk (xSlots (xOrder.getD k 0))))
    = true := by decide

theorem fin_acc : (List.range 4).all (fun j => decide (lookE dst18.env (outId (68 - j)) = .acc j (accL j)) &&
    gmaskOK (guardWords.getD j 0) (accL j) && (accL j).all (fun e => decide (e.2 < 256))) = true := by decide

theorem fin_cover : (List.range 256).all (fun F => (List.range 4).any fun j => (accL j).any fun e => e.2 == F)
    = true := by decide

theorem fin_ids : (List.range 64).all (fun k => decide (outId k ≥ 29)) = true := by decide

theorem fin_mem : dst18.mem.map Prod.fst = [181, 174, 167, 160] := by decide


/-! Memory bytes as bit variables. -/

theorem byte_bv (mem : Nat → Nat) (a : Nat) (hb : mem a < 256) :
    bv (sigM mem) ((List.range 8).map fun t => BE.var (8 * a + t)) = mem a := by
  apply Nat.eq_of_testBit_eq
  intro i
  rw [bv_testBit]
  by_cases hi : i < 8
  · rw [List.getD_eq_getElem?_getD, List.getElem?_map, List.getElem?_range hi]
    show sigM mem (8 * a + i) = _
    unfold sigM
    rw [show (8 * a + i) / 8 = a by omega, show (8 * a + i) % 8 = i by omega]
  · rw [List.getD_eq_getElem?_getD, List.getElem?_eq_none (by simp; omega)]
    show false = _
    exact (testBit_of_lt _ _ (Nat.lt_of_lt_of_le hb (show 256 ≤ 2 ^ i from (show 256 = 2 ^ 8 from rfl) ▸ Nat.pow_le_pow_right (by omega) (by omega)))).symm

theorem am0_ag (mem : Nat → Nat) (hb : ∀ x, mem x < 256) (hz : ∀ x, 154 ≤ x → x < 160 → mem x = 0) (x : Nat) :
    (am0 x).length = 8 ∧ mem x = bv (sigM mem) (am0 x) := by
  unfold am0
  split
  · rename_i h
    exact ⟨by simp [zerosW], by rw [bv_zeros, hz x h.1 h.2]⟩
  · exact ⟨by simp, (byte_bv mem x (hb x)).symm⟩

/-- The decoder's entry state is represented by the initial abstract state. -/
theorem init_srep (ρ mem : Nat → Nat) (hb : ∀ x, mem x < 256) (hz : ∀ x, 154 ≤ x → x < 160 → mem x = 0) :
    SRep (sigM mem) (fun j => ρ (24 + j)) ⟨ρ, mem, decN0⟩ ast0 := by
  refine ⟨rfl, ?_, fun x => am0_ag mem hb hz x⟩
  intro i
  have g0 : ∀ f : Nat → Nat, GrdRep f 0 [] := fun f =>
    ⟨by intro e he; simp at he, by intro i h; simp at h, by intro e he; simp at he⟩
  show Rep _ _ _ (lookE env0 i)
  simp only [env0, lookE]
  split
  · rename_i h; subst h; exact ⟨0, by simp, g0 _⟩
  split
  · rename_i h; subst h; exact ⟨0, by simp, g0 _⟩
  split
  · rename_i h; subst h; exact ⟨0, by simp, g0 _⟩
  split
  · rename_i h; subst h; exact ⟨0, by simp, g0 _⟩
  trivial

theorem lookM_far (x : Nat) : ∀ (m : List (Nat × AW)), (∀ a ∈ m.map Prod.fst, ¬ (a ≤ x ∧ x < a + 32)) →
    lookM m x = am0 x := by
  intro m
  induction m with
  | nil => intro _; rfl
  | cons e r ih =>
    intro h
    obtain ⟨a, l⟩ := e
    show (if a ≤ x ∧ x < a + 32 then _ else lookM r x) = _
    rw [if_neg (h a (by simp))]
    exact ih (fun b hb => h b (by simp [hb]))

/-- Input word v of the forward kernel from the lifted fields g (the shape of L16a's `xword`). -/
def xw (g : Nat → Nat) (v : Nat) : Nat :=
  g v * 2 ^ shiftOf (v % 8) + g (v + 64) * 2 ^ (56 + shiftOf (v % 8)) +
    g (v + 128) * 2 ^ (112 + shiftOf (v % 8)) + g (v + 192) * 2 ^ (168 + shiftOf (v % 8))

theorem pk_xw (f : Nat → Nat) (v : Nat) : pkVal f (xSlots v) = xw (fun F => LIFT + f F) v := by
  simp only [xSlots, List.range_succ, List.range_zero, List.nil_append, List.map_append, List.map_cons,
    List.map_nil, List.cons_append, pkVal, sval, xw, Bool.false_eq_true, if_false]
  rw [show 64 * 0 + v = v by omega, show 64 * 1 + v = v + 64 by omega, show 64 * 2 + v = v + 128 by omega,
    show 64 * 3 + v = v + 192 by omega, show 56 * 0 + shiftOf (v % 8) = shiftOf (v % 8) by omega,
    show 56 * 1 = 56 by rfl, show 56 * 2 = 112 by rfl, show 56 * 3 = 168 by rfl]
  omega


theorem guard_iff (f : Nat → Nat) (w : Nat → Nat) (hw : ∀ j, j < 4 → GrdRep f (w j) (accL j)) :
    (∀ j, j < 4 → w j &&& guardWords.getD j 0 = 0) ↔ ∀ F, F < 256 → ¬ oor (f F) := by
  have hA := List.all_eq_true.mp fin_acc
  have hC := List.all_eq_true.mp fin_cover
  have hj : ∀ j, j < 4 → (w j &&& guardWords.getD j 0 = 0 ↔ ∀ e ∈ accL j, ¬ oor (f e.2)) := by
    intro j hj4
    have h := hA j (List.mem_range.mpr hj4)
    simp only [Bool.and_eq_true] at h
    exact grd_mask f (w j) _ (accL j) (hw j hj4) h.1.2
  constructor
  · intro h F hF
    have hc := hC F (List.mem_range.mpr hF)
    simp only [List.any_eq_true, List.mem_range, beq_iff_eq] at hc
    obtain ⟨j, hj4, e, he, rfl⟩ := hc
    exact (hj j hj4).mp (h j hj4) e he
  · intro h j hj4
    refine (hj j hj4).mpr ?_
    intro e he
    have h' := hA j (List.mem_range.mpr hj4)
    simp only [Bool.and_eq_true, List.all_eq_true, decide_eq_true_eq] at h'
    exact h e.2 (h'.2 e he)

/-- **The decoder segment** (`decProg`, the 1608 instructions after the JUMPDEST at 23302), on the stack of
    the host (ret, ACC3..ACC0, the 24 residents; `decIn`) and a memory of bytes whose six bytes 154..159 are
    zero: it leaves the 64 lifted input words of the forward kernel (`xw`, fields `zfM` of the response at
    10912 plus `LIFT` = q - gamma1, order `xOrder`), ret, the accumulators or-ed with guard words `w j`
    such that all `w j &&& guardWords[j]` vanish exactly when every field is in range, and the residents;
    memory changes only in [160, 213). -/
theorem dec_run (cd : Nat → UInt8) (ρ mem : Nat → Nat) (R : List Nat) (hb : ∀ x, mem x < 256)
    (hz : ∀ x, 154 ≤ x → x < 160 → mem x = 0) :
    ∃ (w : Nat → Nat) (mem' : Nat → Nat),
      ((∀ j, j < 4 → w j &&& guardWords.getD j 0 = 0) ↔ ∀ F, F < 256 → ¬ oor (zfM mem F)) ∧
      (∀ x, (x < 160 ∨ 213 ≤ x) → mem' x = mem x) ∧
      runP cd decProg (.running ⟨decIn.map (aval ρ) ++ R, mem⟩) =
        .running ⟨(List.range 64).map (fun k => xw (fun F => LIFT + zfM mem F) (xOrder.getD k 0)) ++
          ρ 28 :: (List.range 4).map (fun j => ρ (27 - j) ||| w (3 - j)) ++
          (List.range 24).map (fun t => ρ (23 - t)) ++ R, mem'⟩ := by
  have hS := dec_chain (sigM mem) (fun j => ρ (24 + j)) _ (init_srep ρ mem hb hz)
  have hf : fvS (sigM mem) = zfM mem := funext (fvS_sigM mem)
  have hrun := checked_run cd decProg decIn decN0 decRef decOut decN1 dec_checked ρ mem R
  generalize hc : evalL ⟨ρ, mem, decN0⟩ decP = c at hS
  have hc' : evalL ⟨ρ, mem, decN0⟩ (lowerAll decN0 decRef) = c := hc
  rw [hc'] at hrun
  obtain ⟨_, hR, hM⟩ := hS
  have hA := List.all_eq_true.mp fin_acc
  have hacc : ∀ j, ∃ w, j < 4 → c.ρ (outId (68 - j)) = ρ (24 + j) ||| w ∧ GrdRep (zfM mem) w (accL j) := by
    intro j
    by_cases hj4 : j < 4
    · have h := hA j (List.mem_range.mpr hj4)
      simp only [Bool.and_eq_true, decide_eq_true_eq] at h
      have r := hR (outId (68 - j))
      rw [h.1.1] at r
      obtain ⟨w, h1, h2⟩ := r
      exact ⟨w, fun _ => ⟨h1, hf ▸ h2⟩⟩
    · exact ⟨0, fun h => absurd h hj4⟩
  obtain ⟨w, hw⟩ := Classical.axiomOfChoice hacc
  refine ⟨w, c.mem, guard_iff _ w (fun j hj => (hw j hj).2), ?_, ?_⟩
  · intro x hx
    obtain ⟨_, e⟩ := hM x
    rw [e, lookM_far x dst18.mem (by rw [fin_mem]; simp; omega)]
    exact ((am0_ag mem hb hz x).2).symm
  · have hX := List.all_eq_true.mp fin_x
    have e1 : (List.range 64).map (aval c.ρ ∘ fun k => Arg.v (outId k)) =
        (List.range 64).map (fun k => xw (fun F => LIFT + zfM mem F) (xOrder.getD k 0)) := by
      apply List.map_congr_left
      intro k hk
      have h := of_decide_eq_true (hX k hk)
      have r := hR (outId k)
      rw [h] at r
      show c.ρ (outId k) = _
      rw [r.2, hf, pk_xw]
    have e2 : aval c.ρ (Arg.v 28) = ρ 28 := by
      show c.ρ 28 = ρ 28
      rw [← hc]; exact evalL_old decP _ 28 (by show 28 < 29; omega)
    have e3 : (List.range 4).map (aval c.ρ ∘ fun j => Arg.v (outId (65 + j))) =
        (List.range 4).map (fun j => ρ (27 - j) ||| w (3 - j)) := by
      apply List.map_congr_left
      intro j hj
      have hj4 := List.mem_range.mp hj
      show c.ρ (outId (65 + j)) = _
      have e := (hw (3 - j) (by omega)).1
      rw [show 68 - (3 - j) = 65 + j by omega, show 24 + (3 - j) = 27 - j by omega] at e
      exact e
    have e4 : (List.range 24).map (aval c.ρ ∘ fun t => Arg.v (23 - t)) = (List.range 24).map (fun t => ρ (23 - t)) := by
      apply List.map_congr_left
      intro t ht
      have ht' := List.mem_range.mp ht
      show c.ρ (23 - t) = ρ (23 - t)
      rw [← hc]; exact evalL_old decP _ _ (by show 23 - t < 29; omega)
    rw [hrun, decOut_shape]
    simp only [List.map_append, List.map_map, List.map_cons]
    rw [e1, e2, e3, e4]

end L16b
