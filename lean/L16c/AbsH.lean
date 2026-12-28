/- SPDX-License-Identifier: MIT
   L16c: the phase of a deferred sum (AND HIGH, MUL q, AND LOU) when the window of the abstract value
   holds: the residues one lane up. -/
import L16c.AbsP

set_option autoImplicit false
set_option linter.unusedSimpArgs false

namespace L16c
open MLDSA.KS

/-- The window of the phase on every lane: 0 ≤ F + (d − τ) q < 2^56 for τ < 2^23. -/
def phaseOK (A : AbsV) : Bool :=
  [0, 1, 2, 3].all fun t =>
    decide (0 ≤ A.lo.get t + (A.dlo.get t - 8388607) * 8380417) &&
      decide (A.hi.get t + A.dhi.get t * 8380417 < 72057594037927936)

/-- The phase. -/
def phase (U : Nat) : Nat := wand LOU (wmul 8380417 (wand HIGH U))

def phL (U : Nat) : L4 := ⟨(phl 0 U : Int), (phl 1 U : Int), (phl 2 U : Int), (phl 3 U : Int)⟩

theorem phL_get (U t : Nat) (ht : t < 4) : (phL U).get t = (phl t U : Int) := by
  match t, ht with
  | 0, _ => rfl
  | 1, _ => rfl
  | 2, _ => rfl
  | 3, _ => rfl

theorem phaseOK_get (A : AbsV) (h : phaseOK A = true) (t : Nat) (ht : t < 4) :
    0 ≤ A.lo.get t + (A.dlo.get t - 8388607) * 8380417 ∧
      A.hi.get t + A.dhi.get t * 8380417 < 72057594037927936 := by
  simp only [phaseOK, List.all_cons, List.all_nil, Bool.and_true, Bool.and_eq_true, decide_eq_true_eq] at h
  match t, ht with
  | 0, _ => exact h.1
  | 1, _ => exact h.2.1
  | 2, _ => exact h.2.2.1
  | 3, _ => exact h.2.2.2

theorem rel_phase (A : AbsV) (U : Nat) (m : L4) (hok : phaseOK A = true) (h : Rel A U m) :
    RelR (phase U) m := by
  obtain ⟨hU, _, _, _, hl⟩ := h
  have lane : ∀ t, t < 4 → (phl t U : Int) = m.get t % 8380417 := by
    intro t ht
    obtain ⟨F, d, ⟨a1, a2, a3, a4, a5, a6⟩, _⟩ := hl t ht
    have w := phaseOK_get A hok t ht
    exact phase_core (dg t U) (dg_lt t U) F d (m.get t) a5 a6 (by
      have : (A.dlo.get t - 8388607) * 8380417 ≤ (d - 8388607) * 8380417 :=
        Int.mul_le_mul_of_nonneg_right (by omega) (by decide)
      omega) (by
      have : d * 8380417 ≤ A.dhi.get t * 8380417 := Int.mul_le_mul_of_nonneg_right a4 (by decide)
      omega)
  refine ⟨phL U, ⟨fun t ht => ?_, ?_⟩, fun t ht => ?_⟩
  · rw [phL_get U t ht, lane t ht]
    exact ⟨Int.emod_nonneg _ (by decide), by have := Int.emod_lt_of_pos (m.get t) (show (0 : Int) < 8380417 by decide); omega⟩
  · rw [phase, phase_word U hU]
    simp only [lsum, phL]
    generalize phl 0 U = a0; generalize phl 1 U = a1; generalize phl 2 U = a2; generalize phl 3 U = a3
    omega
  · rw [phL_get U t ht, lane t ht, Int.emod_def]
    exact ⟨-(m.get t / 8380417), by rw [Int.mul_neg]; omega⟩

end L16c
