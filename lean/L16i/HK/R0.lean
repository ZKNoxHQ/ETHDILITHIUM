/- SPDX-License-Identifier: MIT
   L16i port (tools/l16i_hk.py) of L4e/R0.lean to the helper of DFS44G3 at 1135 (pcs +5).
   L4e: entering the rounds on the sponge path (L2b's `Helper/S/R0.lean`), with the two words `botW` below the
   constants. The lemmas on labels, frames and blocks of 64 bits are L2b's. -/
import L16i.HK.ChainS
import L16i.HK.ProgS
import MLDSA.KS.Helper.S.R0

set_option autoImplicit false

namespace MLDSA.KS.Helper.GS
open MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Host

/-- The check before the rounds. -/
def r0Check (σ : Nat → Option (Nat × Bool)) (L : Nat) (s : SState) : Bool :=
  match s.stack with
  | w0 :: w1 :: w2 :: w3 :: w4 :: w5 :: w6 :: lbl :: cs =>
    revalWs σ [w0, w1, w2, w3, w4, w5, w6] (stateK atomF 0 (rotK 0) ordIn) && lbl.val? == some L &&
      wordsLe cs (cvals.reverse.map constW ++ botW) && leS 8192 s.mem memLo
  | _ => false

/-- The state after the rounds, with the label as a constant. -/
def finStateL (L : Nat) : SState :=
  ⟨stateK atomF 0 (rotK 24) [0, 4, 1, 2, 3, 5, 6] ++ constW L :: (cvals.reverse.map constW ++ botW), memS⟩

/-- **Before the rounds.** -/
theorem r0_entry (ρ : Nat → Bool) (σ : Nat → Option (Nat × Bool)) (S : Nat → Nat) (hS : ∀ i, i < 25 → S i < 2 ^ 64)
    (hσ : ∀ α p, σ α = some p → α < 1600 ∧ ρA S α = (par ρ p.1 ^^ p.2)) (L : Nat) (hL : L < 2 ^ 256)
    (st : List Nat) (mem : Nat → Nat) (s : SState) (hs : StOK ρ st mem s) (h : r0Check σ L s = true) :
    StOK (ρA (extL (a0Of S) (gOf L mem))) st mem (inStateS 0) := by
  obtain ⟨S', M⟩ := s
  obtain ⟨hst, hmem⟩ := hs
  simp only at hst hmem
  unfold r0Check at h
  simp only at h
  split at h
  · next _ w0 w1 w2 w3 w4 w5 w6 lbl cs =>
    simp only [Bool.and_eq_true, beq_iff_eq] at h
    obtain ⟨⟨⟨h1, h2⟩, h3⟩, h4⟩ := h
    obtain ⟨x0, s0, rfl, k0, g0⟩ := wordsOK_cons ρ st _ _ hst
    obtain ⟨x1, s1, rfl, k1, g1⟩ := wordsOK_cons ρ s0 _ _ g0
    obtain ⟨x2, s2, rfl, k2, g2⟩ := wordsOK_cons ρ s1 _ _ g1
    obtain ⟨x3, s3, rfl, k3, g3⟩ := wordsOK_cons ρ s2 _ _ g2
    obtain ⟨x4, s4, rfl, k4, g4⟩ := wordsOK_cons ρ s3 _ _ g3
    obtain ⟨x5, s5, rfl, k5, g5⟩ := wordsOK_cons ρ s4 _ _ g4
    obtain ⟨x6, s6, rfl, k6, g6⟩ := wordsOK_cons ρ s5 _ _ g5
    obtain ⟨xl, xs, rfl, kl, gl⟩ := wordsOK_cons ρ s6 _ _ g6
    have hσ' : ∀ α p, σ α = some p → ρA (extL (a0Of S) (gOf L mem)) α = (par ρ p.1 ^^ p.2) := by
      intro α p hp
      obtain ⟨hα, e⟩ := hσ α p hp
      rw [← e]
      unfold ρA
      rw [extL_lo _ _ _ (by omega)]
      exact congrArg (fun v => Nat.testBit v (α % 64)) (lanes_a0 S hS _ (by omega))
    have w7 := revalWs_ok ρ _ σ hσ' [x0, x1, x2, x3, x4, x5, x6] [w0, w1, w2, w3, w4, w5, w6] _
      ⟨k0, k1, k2, k3, k4, k5, k6, trivial⟩ h1
    have hxl : xl = L := val_eq ρ xl L lbl kl h2
    subst hxl
    have wl : WordOK (ρA (extL (a0Of S) (gOf xl mem))) xl labelW := label_ok _ xl hL (fun i hi => gOf_label xl mem _ i hi)
    have wc := words_free ρ (ρA (extL (a0Of S) (gOf xl mem))) xs _ (by decide) (wordsLe_ok ρ xs cs _ gl h3)
    refine ⟨wordsOK_append _ [x0, x1, x2, x3, x4, x5, x6] (xl :: xs) _ lowStackS w7 ⟨wl, wc⟩, hmem.1, ?_⟩
    refine (segsOK_append _ _ memLo frameS 0).2 ⟨segs_free ρ _ _ memLo 0 memLo_free (leS_ok ρ _ 8192 M memLo 0 h4 hmem.2), ?_⟩
    exact frame_ok _ mem hmem.1 (fun c hc => gOf_frame xl mem _ c hc)
  · cases h

end MLDSA.KS.Helper.GS
