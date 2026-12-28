/- SPDX-License-Identifier: MIT
   The inverse kernel up to the hint stage.

   inv_exec: the deployed bytes, run on calldata holding the 64 row windows,
   reach the tail (hint extraction and w1 packing) with the 62 words of the
   last three layers in memory and the two others on the stack.

   colWord_hint: every 64-bit digit of such a word, decoded with its hint bit
   as the tail must do (Phase.fromDigit), gives Noble's UseHint of the
   residue of the exact inverse weights applied to the octet values. -/
import MLDSA.KS.Inv.Run

namespace MLDSA.KS.Inv
open MLDSA MLDSA.KS MLDSA.KS.Evm

theorem invProg_split : invProg = (preOps ++ colOpsAll) ++ tailOps := by
  simp only [invProg, preOps, colOpsAll, List.append_assoc]

/-- Final stack before the tail, top first. -/
def tailStack (y : Nat → Nat → Nat) : List Nat :=
  [colWord (uu y) 2 3, colWord (uu y) 2 5, 0, W4 (uu y 1 0), W4 (uu y 1 4)]

theorem inv_exec (cd : Nat → UInt8) (y : Nat → Nat → Nat) (h : CdIn cd y) :
    exec invImage cd = run cd tailOps (.running ⟨tailStack y, memCols y (fun _ => 0)⟩) := by
  unfold exec
  obtain ⟨g, hg⟩ := decode_append invProg [] invImage.length inv_plain (by
    unfold invImage; exact assemble_length invProg)
  rw [List.append_nil] at hg
  have hd : decode g [] = [] := by cases g <;> rfl
  unfold invImage at hg ⊢
  rw [hg, hd, List.append_nil, invProg_split, run_append, cols_run cd y h (fun _ => 0)]
  rfl

/-! Bounds of the octet values: every slot minus its column offset is in [0, 8q]. -/

theorem octV_bound (R : Nat → Nat) (v : Nat → Int) (hv : ∀ k, 0 ≤ v k ∧ v k < 8380417) (c : Nat)
    (hc : c < 8) : 0 ≤ octV R v c - off c ∧ octV R v c - off c ≤ 8 * 8380417 := by
  have v0 := hv 0; have v1 := hv 1; have v2 := hv 2; have v3 := hv 3
  have v4 := hv 4; have v5 := hv 5; have v6 := hv 6; have v7 := hv 7
  have o0 : off 0 = 22 * 8380417 := rfl
  have o (k : Nat) (hk : k ≠ 0) : off k = 0 := by unfold off; rw [if_neg hk]
  rcases (show c = 0 ∨ c = 1 ∨ c = 2 ∨ c = 3 ∨ c = 4 ∨ c = 5 ∨ c = 6 ∨ c = 7 by omega) with
    rfl | rfl | rfl | rfl | rfl | rfl | rfl | rfl
  · simp only [octV, o0]; omega
  all_goals (rw [o _ (by decide)]; simp only [octV, res, qI]; omega)

theorem lane_canon (x : Nat → Nat → Nat) (hx : ∀ k l, x k l < 8380417) (l k : Nat) :
    0 ≤ laneIn x l k ∧ laneIn x l k < 8380417 := by
  unfold laneIn; have := hx k l; omega

theorem uu_bound (y : Nat → Nat → Nat) (hy : ∀ n l, y n l < 8380417) (j c l : Nat) (hj : j < 8)
    (hc : c < 8) : 0 ≤ uu y j c l - off c ∧ uu y j c l - off c ≤ 8 * 8380417 := by
  match j, hj with
  | 0, _ => exact octV_bound _ _ (lane_canon y hy l) c hc
  | 1, _ => exact octV_bound _ _ (lane_canon (x1 y) (fun k l => hy _ _) l) c hc
  | j + 2, _ => exact octV_bound _ _ (lane_canon (xb y (j + 2)) (fun k l => hy _ _) l) c hc

/-- The four lanes of column c entering the last layers, offsets removed. -/
def colVs (u : Nat → Nat → Nat → Int) (c : Nat) : List Phase.Octet :=
  [colV u c 0, colV u c 1, colV u c 2, colV u c 3]

set_option maxRecDepth 100000 in
set_option maxHeartbeats 4000000 in
theorem colWord_cast (u : Nat → Nat → Nat → Int) (c j : Nat) (hj : j < 8) :
    ((colWord u c j : Nat) : Int) =
      (Phase.factored (outOf j) (Phase.pack ((colVs u c).map fun v => Phase.operands (outOf j) v 0))
        + Phase.bias 4) % 2^256 := by
  unfold colWord W4
  rw [ipk_cast]
  unfold colLane colVs
  simp only [List.map, Phase.pack, Phase.bias, Phase.factored_eq, Phase.B]
  rcases (show j = 0 ∨ j = 1 ∨ j = 2 ∨ j = 3 ∨ j = 4 ∨ j = 5 ∨ j = 6 ∨ j = 7 by omega) with
    rfl | rfl | rfl | rfl | rfl | rfl | rfl | rfl <;>
  simp only [outOf, Phase.coeffs, Phase.dot] <;> omega

/-- Every digit of a word of the last layers, decoded with any hint bit,
    is UseHint of the residue of the exact inverse weights on the octet
    values. -/
theorem colWord_hint (p : Level) (y : Nat → Nat → Nat) (hy : ∀ n l, y n l < 8380417) (c j : Nat)
    (hc : c < 8) (hj : j < 8) (l : Nat) (hl : l < 4) (h : Bool) :
    Phase.fromDigit p (Phase.digit (colWord (uu y) c j : Int) l) h =
      hintNoble p (Phase.residue (Phase.dot (Phase.inverse (outOf j))
        (Phase.operands (outOf j) (colV (uu y) c l) 0))) h := by
  rw [colWord_cast _ _ _ hj]
  have hb (l : Nat) : Phase.Bounded (colV (uu y) c l) := by
    intro i
    have := uu_bound y hy i c l i.isLt hc
    unfold colV; simp only [q]; omega
  have hv : ∀ v ∈ colVs (uu y) c, Phase.Bounded v := by
    intro v hv
    simp only [colVs, List.mem_cons, List.mem_nil_iff, or_false] at hv
    rcases hv with rfl | rfl | rfl | rfl <;> exact hb _
  have e := Phase.octet0_eq p (outOf j) (colVs (uu y) c) h l (by simp [colVs]; omega) (by simp [colVs]) hv
  rw [e]
  rcases (show l = 0 ∨ l = 1 ∨ l = 2 ∨ l = 3 by omega) with rfl | rfl | rfl | rfl <;> rfl

end MLDSA.KS.Inv
