/- SPDX-License-Identifier: MIT
   L23a port (tools/l23a_port.py) of MLDSA/KS/Helper/S/Dests.lean to the helper V20.
   L2b: the jump destinations `sJds` of the sponge path are JUMPDEST instructions of the image. Instead of
   one decoding from pc 0 per destination (as `rawJds_valid`), one pass checks them in increasing order
   (`chainOK`), and `reaches_trans` composes the segments. -/
import L23a.H.Dests
import L23a.H.S.Out

set_option autoImplicit false

namespace MLDSA.KS.Helper.V

theorem reaches_le : ∀ f pc t, reaches f pc t = true → pc ≤ t
  | 0, _, _, h => by simp [reaches] at h
  | f + 1, pc, t, h => by
    unfold reaches at h
    split at h
    · omega
    · split at h
      · simp at h
      · have := reaches_le f _ t h; omega

theorem reaches_mono : ∀ f g pc t, f ≤ g → reaches f pc t = true → reaches g pc t = true
  | 0, _, _, _, _, h => by simp [reaches] at h
  | f + 1, 0, _, _, hg, _ => by omega
  | f + 1, g + 1, pc, t, hg, h => by
    unfold reaches at h ⊢
    split
    · rfl
    · next hne =>
      rw [if_neg hne] at h
      split at h
      · simp at h
      · next hlt => rw [if_neg hlt]; exact reaches_mono f g _ t (by omega) h

theorem reaches_trans : ∀ f g pc a t, reaches f pc a = true → reaches g a t = true → reaches (f + g) pc t = true
  | 0, _, _, _, _, h, _ => by simp [reaches] at h
  | f + 1, g, pc, a, t, h1, h2 => by
    unfold reaches at h1
    split at h1
    · subst pc; exact reaches_mono g _ _ _ (by omega) h2
    · split at h1
      · simp at h1
      · have ih := reaches_trans f g _ a t h1 h2
        have hat := reaches_le g a t h2
        rw [show f + 1 + g = (f + g) + 1 by omega]
        unfold reaches
        split
        · rfl
        · rw [if_neg (by omega)]
          exact ih

/-- Decoding from `pc` reaches each of `ds` in order (fuel `d - pc + 1` for each step), and each is a JUMPDEST. -/
def chainOK : Nat → List Nat → Bool
  | _, [] => true
  | pc, d :: ds => reaches (d - pc + 1) pc d && helperByte d == 0x5b && chainOK d ds

theorem chainOK_sound : ∀ ds pc, chainOK pc ds = true → ∀ d ∈ ds, ∃ f, f ≤ d - pc + ds.length ∧ reaches f pc d = true ∧ helperByte d = 0x5b
  | [], _, _, _, h => by simp at h
  | d :: ds, pc, h, x, hx => by
    simp only [chainOK, Bool.and_eq_true, beq_iff_eq] at h
    obtain ⟨⟨h1, h2⟩, h3⟩ := h
    have hle := reaches_le _ _ _ h1
    rcases List.mem_cons.1 hx with rfl | hx
    · exact ⟨_, by simp only [List.length_cons]; omega, h1, h2⟩
    · obtain ⟨f, hf, r, b⟩ := chainOK_sound ds d h3 x hx
      have hdx := reaches_le _ _ _ r
      exact ⟨_, by simp only [List.length_cons] at hf ⊢; omega, reaches_trans _ _ _ _ _ h1 r, b⟩

theorem sJds_chain : chainOK 0 sJds = true := by decide +kernel

theorem sJds_le : ∀ d ∈ sJds, d ≤ 17004 := by decide

/-- The jump destinations of the sponge path are JUMPDEST instructions of the image (one decoding pass). -/
theorem sJds_valid : ∀ d ∈ sJds, reaches helperLen 0 d = true ∧ helperByte d = 0x5b := by
  intro d hd
  have hb := sJds_le d hd
  obtain ⟨f, hf, r, b⟩ := chainOK_sound _ 0 sJds_chain d hd
  exact ⟨reaches_mono f _ 0 d (by have : sJds.length = 31 := rfl; unfold helperLen; omega) r, b⟩

end MLDSA.KS.Helper.V
