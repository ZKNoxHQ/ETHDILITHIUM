/- SPDX-License-Identifier: MIT
   L16b: the decode + forward subroutine of DFS44G3 (s_dec, s_fwd) and the range guard of the host, on the
   bytecode, in the frame model with return data (Evm4 `Run`). -/
import L16b.DecSem
import L16b.Frame
import L5e.Window44
set_option autoImplicit false

namespace L16b
open MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Deep

theorem fwdIn_shape : fwdIn = (List.range 64).map (fun k => Arg.v (29 + xOrder.getD k 0)) ++
    Arg.v 28 :: (List.range 4).map (fun j => Arg.v (27 - j)) ++ (List.range 24).map (fun t => Arg.v (23 - t)) := by
  decide

theorem fwdOut_head : fwdOut = Arg.v 28 :: fwdOut.tail := by decide

theorem xOrder_lt : (List.range 64).all (fun k => decide (xOrder.getD k 0 < 64)) = true := by decide

/-- The values after the decoder, numbered as the forward kernel reads them: residents, the
    accumulators or-ed with the guard words, ret, the input words X at 29 + v. -/
def decEnv (ρ w X : Nat → Nat) (i : Nat) : Nat :=
  if i < 24 then ρ i else if i < 28 then ρ i ||| w (i - 24) else if i = 28 then ρ 28 else X (i - 29)

/-- The lifted fields of the response in memory (`LIFT` = q - gamma1 added to each 18-bit field). -/
def liftF (mem : Nat → Nat) (F : Nat) : Nat := LIFT + zfM mem F

/-- **s_dec + s_fwd on the bytecode.** In a frame running DFS44G3 (`Code44`), from the JUMPDEST s_dec at
    23302 with the host's stack (ret, ACC3..ACC0, the 24 residents with their values `residVals`) and a
    memory of bytes whose bytes 154..159 are zero (the response at 10912): the subroutine returns to ret
    with the stack `fwdOut` (ret popped) whose new entries are the integer reference `fwdModel X` of the
    forward kernel on the decoded input words `X = xw (liftF mem)` (output E_n at id `fwdE[n]`), the
    accumulators or-ed with guard words `w j` that all vanish under `guardWords` exactly when every
    field of the response is in range, and memory changed only in [160, 213). -/
theorem kernel_run (E : Env3) (C : Code44 E) (ρ mem : Nat → Nat) (R : List Nat) (rds : Nat) (buf : List Nat)
    (hres : ∀ i, i < 24 → ρ i = residVals.getD i 0) (hb : ∀ x, mem x < 256)
    (hz : ∀ x, 154 ≤ x → x < 160 → mem x = 0) (hret : E.toEnv.jd (ρ 28) = true) :
    ∃ (w : Nat → Nat) (mem' : Nat → Nat),
      ((∀ j, j < 4 → w j &&& guardWords.getD j 0 = 0) ↔ ∀ F, F < 256 → ¬ oor (zfM mem F)) ∧
      (∀ x, (x < 160 ∨ 213 ≤ x) → mem' x = mem x) ∧
      Run E ⟨23302, decIn.map (aval ρ) ++ R, mem, rds⟩ buf
        ⟨ρ 28, fwdOut.tail.map (fwdSel (decEnv ρ w (xw (liftF mem))) (xw (liftF mem))) ++ R, mem', rds⟩ buf := by
  obtain ⟨w, mem', hg, hm, hdec⟩ := dec_run E.toEnv.cd ρ mem R hb hz
  refine ⟨w, mem', hg, hm, ?_⟩
  let X := xw (liftF mem)
  let ρF := decEnv ρ w X
  have hX := List.all_eq_true.mp xOrder_lt
  have hstack : (List.range 64).map (fun k => xw (fun F => LIFT + zfM mem F) (xOrder.getD k 0)) ++
      ρ 28 :: (List.range 4).map (fun j => ρ (27 - j) ||| w (3 - j)) ++
      (List.range 24).map (fun t => ρ (23 - t)) ++ R = fwdIn.map (aval ρF) ++ R := by
    rw [fwdIn_shape]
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
  have hfwd := fwd_run E.toEnv.cd ρF mem' R X
    (fun i hi => by show decEnv ρ w X i = _; unfold decEnv; rw [if_pos hi]; exact hres i hi)
    (fun v hv => by show decEnv ρ w X (29 + v) = _; unfold decEnv; rw [if_neg (by omega), if_neg (by omega),
      if_neg (by omega), show 29 + v - 29 = v by omega])
  rw [fwdOut_head] at hfwd
  have h28 : fwdSel ρF X (Arg.v 28) = ρ 28 := by
    show (if 28 < 93 then ρF 28 else _) = _
    rw [if_pos (by omega)]
    show decEnv ρ w X 28 = _
    unfold decEnv; rw [if_neg (by omega), if_neg (by omega), if_pos rfl]
  simp only [List.map_cons, h28, List.cons_append] at hfwd
  have s := run_jumpdest E 23302 23303 rfl (decIn.map (aval ρ) ++ R) mem rds buf C.jd_dec
  replace s := run_trans s (run_segD E decProg dec_okD 23303 32630 (by rw [asmD_dec_len]) _ mem rds buf _ _ C.dec_at hdec)
  replace s := run_trans s (run_jumpdest E 32630 32631 rfl _ mem' rds buf C.jd_fwd)
  replace s := run_trans s (run_segD E fwdProg fwd_okD 32631 39896 (by rw [asmD_fwd_len]) _ mem' rds buf _ _ C.fwd_at hfwd)
  exact run_trans s (run_jump E 39896 (ρ 28) _ mem' rds buf C.jump_fwd hret)

/-! The range guard after the four responses and the reply of a wrong signature. -/

theorem asmD_ops' (P : List Op) : asmD (P.map .op) = (assemble P).map UInt8.toNat := by
  induction P with
  | nil => rfl
  | cons o P ih =>
    show encD (.op o) ++ asmD (P.map .op) = ((enc o) ++ assemble P).map UInt8.toNat
    rw [ih, List.map_append]
    rfl

theorem push_bytes : asmD [DOp.op (.push 2 23199)] = [0x61, 0x5a, 0x9f] := by decide

def G (j : Nat) : Nat := guardWords.getD j 0

/-- The word the guard computes from ACC0..ACC3. -/
def guardVal (a0 a1 a2 a3 : Nat) : Nat :=
  wor (wand (G 3) a3) (wor (wand (G 2) a2) (wor (wand (G 1) a1) (wand (G 0) a0)))

theorem guard_runP (cd : Nat → UInt8) (a0 a1 a2 a3 : Nat) (S : List Nat) (mem : Nat → Nat) :
    runP cd (guardProg.map .op) (.running ⟨a3 :: a2 :: a1 :: a0 :: S, mem⟩) =
      .running ⟨guardVal a0 a1 a2 a3 :: a3 :: a2 :: a1 :: a0 :: S, mem⟩ := by
  rfl

theorem or_zero_iff (a b : Nat) : a ||| b = 0 ↔ a = 0 ∧ b = 0 := by
  constructor
  · intro h
    constructor
    · apply Nat.eq_of_testBit_eq; intro i
      have := congrArg (fun x => x.testBit i) h
      simp only [Nat.testBit_or, Nat.zero_testBit, Bool.or_eq_false_iff] at this
      simp [this.1]
    · apply Nat.eq_of_testBit_eq; intro i
      have := congrArg (fun x => x.testBit i) h
      simp only [Nat.testBit_or, Nat.zero_testBit, Bool.or_eq_false_iff] at this
      simp [this.2]
  · rintro ⟨rfl, rfl⟩; rfl

theorem guardVal_zero (a0 a1 a2 a3 : Nat) :
    guardVal a0 a1 a2 a3 = 0 ↔ a0 &&& G 0 = 0 ∧ a1 &&& G 1 = 0 ∧ a2 &&& G 2 = 0 ∧ a3 &&& G 3 = 0 := by
  unfold guardVal wor wand
  simp only [or_zero_iff]
  rw [Nat.and_comm (G 3) a3, Nat.and_comm (G 2) a2, Nat.and_comm (G 1) a1, Nat.and_comm (G 0) a0]
  constructor
  · rintro ⟨h3, h2, h1, h0⟩; exact ⟨h0, h1, h2, h3⟩
  · rintro ⟨h0, h1, h2, h3⟩; exact ⟨h3, h2, h1, h0⟩

theorem guard_ok (E : Env3) (C : Code44 E) (a0 a1 a2 a3 : Nat) (S : List Nat) (mem : Nat → Nat) (rds : Nat)
    (buf : List Nat) (h : guardVal a0 a1 a2 a3 = 0) :
    Run E ⟨21062, a3 :: a2 :: a1 :: a0 :: S, mem, rds⟩ buf ⟨21192, a3 :: a2 :: a1 :: a0 :: S, mem, rds⟩ buf := by
  have hok : (guardProg.map DOp.op).all okD = true := by decide
  have s := run_segD E (guardProg.map .op) hok 21062 21188 (by rw [asmD_ops']; decide) _ mem rds buf _ _
    (by rw [asmD_ops']; exact C.guard_at) (guard_runP E.toEnv.cd a0 a1 a2 a3 S mem)
  have hp : runP E.toEnv.cd [DOp.op (.push 2 23199)] (.running ⟨guardVal a0 a1 a2 a3 :: a3 :: a2 :: a1 :: a0 :: S, mem⟩) =
      .running ⟨23199 :: guardVal a0 a1 a2 a3 :: a3 :: a2 :: a1 :: a0 :: S, mem⟩ := rfl
  replace s := run_trans s (run_segD E [DOp.op (.push 2 23199)] (by decide) 21188 21191 (by decide) _ mem rds buf _ _
    (by rw [push_bytes]; exact C.guard_push) hp)
  exact run_trans s (run_jumpi_no E 21191 21192 rfl 23199 _ _ mem rds buf C.guard_jumpi h)

/-- The reply of a rejected signature: the word at RET_FAIL (2304), returned as 32 bytes. -/
def failReply (mem : Nat → Nat) : List Nat := readMem (mstore mem 0 (wordAt mem 2304)) 0 32

theorem guard_reject (E : Env3) (C : Code44 E) (a0 a1 a2 a3 : Nat) (S : List Nat) (mem : Nat → Nat) (rds : Nat)
    (buf : List Nat) (h : guardVal a0 a1 a2 a3 ≠ 0) :
    RunEnd E ⟨21062, a3 :: a2 :: a1 :: a0 :: S, mem, rds⟩ buf (.ret (failReply mem)) := by
  have hok : (guardProg.map DOp.op).all okD = true := by decide
  have s := run_segD E (guardProg.map .op) hok 21062 21188 (by rw [asmD_ops']; decide) _ mem rds buf _ _
    (by rw [asmD_ops']; exact C.guard_at) (guard_runP E.toEnv.cd a0 a1 a2 a3 S mem)
  have hp : runP E.toEnv.cd [DOp.op (.push 2 23199)] (.running ⟨guardVal a0 a1 a2 a3 :: a3 :: a2 :: a1 :: a0 :: S, mem⟩) =
      .running ⟨23199 :: guardVal a0 a1 a2 a3 :: a3 :: a2 :: a1 :: a0 :: S, mem⟩ := rfl
  replace s := run_trans s (run_segD E [DOp.op (.push 2 23199)] (by decide) 21188 21191 (by decide) _ mem rds buf _ _
    (by rw [push_bytes]; exact C.guard_push) hp)
  replace s := run_trans s (run_jumpi_yes E 21191 23199 _ _ mem rds buf C.guard_jumpi h C.jdDiffers)
  replace s := run_trans s (run_jumpdest E 23199 23200 rfl _ mem rds buf C.diff_jd)
  have hd : runP E.toEnv.cd (diffProg.map .op) (.running ⟨a3 :: a2 :: a1 :: a0 :: S, mem⟩) =
      .running ⟨0 :: 32 :: a3 :: a2 :: a1 :: a0 :: S, mstore mem 0 (wordAt mem 2304)⟩ := rfl
  replace s := run_trans s (run_segD E (diffProg.map .op) (by decide) 23200 23209 (by rw [asmD_ops']; decide) _ mem rds buf _ _
    (by rw [asmD_ops']; exact C.diff_at) hd)
  exact run_end s (end_return E 23209 0 32 _ _ rds buf C.diff_ret)

/-- Accumulators of four responses: the guard passes exactly when every response passes. -/
theorem and_or_zero (x y g : Nat) : (x ||| y) &&& g = 0 ↔ x &&& g = 0 ∧ y &&& g = 0 := by
  rw [Nat.and_or_distrib_right, or_zero_iff]

theorem zfM_lt (mem : Nat → Nat) (F : Nat) : zfM mem F < 2^18 := MLDSA.KS.Dec.bitsVal_lt _ 18

/-- In range is the bound of ML-DSA-44 on a field of the response (`InR` of L5e/Window44.lean). -/
theorem not_oor_iff (f : Nat) (hf : f < 2^18) : ¬ oor f ↔ MLDSA.KS.L5e.InR f := by
  unfold oor beta MLDSA.KS.L5e.InR
  omega

/-- The accumulator j after the four responses r = 0..3 (initially 0, `kernel.py`). -/
def accAfter (w : Nat → Nat → Nat) (j : Nat) : Nat := (((0 ||| w 0 j) ||| w 1 j) ||| w 2 j) ||| w 3 j

/-- **The guard rejects exactly the out-of-range responses**: if the guard words w r j of response r
    vanish under the guard words exactly when its fields are in range (`kernel_run`), the guard of
    the accumulators is zero exactly when every field of every response satisfies the bound. -/
theorem guard_iff_range (w : Nat → Nat → Nat) (mems : Nat → Nat → Nat)
    (hw : ∀ r, r < 4 → ((∀ j, j < 4 → w r j &&& guardWords.getD j 0 = 0) ↔ ∀ F, F < 256 → ¬ oor (zfM (mems r) F))) :
    guardVal (accAfter w 0) (accAfter w 1) (accAfter w 2) (accAfter w 3) = 0 ↔
      ∀ r, r < 4 → ∀ F, F < 256 → MLDSA.KS.L5e.InR (zfM (mems r) F) := by
  have hacc : ∀ j, accAfter w j &&& G j = 0 ↔ ∀ r, r < 4 → w r j &&& G j = 0 := by
    intro j
    unfold accAfter
    simp only [and_or_zero, Nat.zero_and, true_and]
    constructor
    · rintro ⟨⟨⟨h0, h1⟩, h2⟩, h3⟩ r hr
      rcases (show r = 0 ∨ r = 1 ∨ r = 2 ∨ r = 3 by omega) with rfl | rfl | rfl | rfl <;> assumption
    · intro h
      exact ⟨⟨⟨h 0 (by omega), h 1 (by omega)⟩, h 2 (by omega)⟩, h 3 (by omega)⟩
  rw [guardVal_zero, hacc, hacc, hacc, hacc]
  constructor
  · rintro ⟨h0, h1, h2, h3⟩ r hr F hF
    rw [← not_oor_iff _ (zfM_lt _ _)]
    refine (hw r hr).mp ?_ F hF
    intro j hj
    rcases (show j = 0 ∨ j = 1 ∨ j = 2 ∨ j = 3 by omega) with rfl | rfl | rfl | rfl
    · exact h0 r hr
    · exact h1 r hr
    · exact h2 r hr
    · exact h3 r hr
  · intro h
    have hj : ∀ r, r < 4 → ∀ j, j < 4 → w r j &&& G j = 0 := fun r hr =>
      (hw r hr).mpr (fun F hF => (not_oor_iff _ (zfM_lt _ _)).mpr (h r hr F hF))
    exact ⟨fun r hr => hj r hr 0 (by omega), fun r hr => hj r hr 1 (by omega),
      fun r hr => hj r hr 2 (by omega), fun r hr => hj r hr 3 (by omega)⟩

end L16b
