/- SPDX-License-Identifier: MIT
   L16b: kernel check of the bridge, and the forward kernel's outputs as L16a's `fwdE`. -/
import L16b.Bridge
import L16b.Main
set_option autoImplicit false

namespace L16b
open MLDSA.KS MLDSA.KS.Evm

theorem bridgeOK_true : bridgeOK = true := by decide +kernel

theorem rEnv0_look : (List.range 93).all (fun i => decide (look 93 rEnv0 i = exI i)) = true := by decide

theorem resid2 : residVals.getD 2 0 = 2 ^ 224 + 1 := by decide

/-- **The integer reference is L16a's word-level forward kernel**: output E_n of `fwdRef` on the input
    words X is `fwdE X n` of L16a/Spec.lean (here `S16a.fwdE`, a verbatim copy). -/
theorem fwdModel_eq (X : Nat → Nat) (n : Nat) (hn : n < 64) : fwdModel X (fwdE.getD n 0) = S16a.fwdE X n := by
  have hb := bridgeOK_true
  unfold bridgeOK at hb
  have hinit : ERep X ⟨fwdEnv X, fun _ => 0, fwdN0⟩ rEnv0 := by
    intro i hi
    have hl := of_decide_eq_true (List.all_eq_true.mp rEnv0_look i (List.mem_range.mpr hi))
    show fwdEnv X i = (look 93 rEnv0 i).eval X
    rw [hl]
    unfold fwdEnv exI
    split
    · rfl
    · split
      · rfl
      · rfl
  have h2 : (⟨fwdEnv X, fun _ => 0, fwdN0⟩ : CS).ρ 2 = 2 ^ 224 + 1 := by
    show fwdEnv X 2 = _
    unfold fwdEnv; rw [if_pos (by omega)]; exact resid2
  split at hb
  · rename_i n' env hr
    have hs := rRun_sound X (lowerAll fwdN0 fwdRef) _ rEnv0 n' env hinit h2 (by show 3 ≤ 93; omega) hr
    have hk := List.all_eq_true.mp hb n (List.mem_range.mpr hn)
    simp only [Bool.and_eq_true, decide_eq_true_eq] at hk
    have e1 := hs.2 (fwdE.getD n 0) (by rw [← hs.1]; exact hk.1)
    unfold fwdModel
    rw [e1, ← hs.1, eqC_sound X _ _ hk.2, fwdEE_eval]
  · cases hb

/-- The input words of the decoder are L16a's `xword` of the lifted fields. -/
theorem xw_eq (g : Nat → Nat) : xw g = S16a.xword g := by
  funext v
  unfold xw S16a.xword shiftOf S16a.SHIFT
  rfl

/-- The lifted fields are below `A_IN` (the hypothesis of L16a's `fwdE_spec`). -/
theorem liftF_le (mem : Nat → Nat) (F : Nat) : liftF mem F ≤ S16a.A_IN := by
  have := zfM_lt mem F
  unfold liftF LIFT S16a.A_IN S16a.q S16a.GAMMA1
  omega

end L16b
