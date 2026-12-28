/- SPDX-License-Identifier: MIT
   L15: the starts of the instructions of a runtime with immutables.

   A runtime returned by a constructor is a fixed image `code0` (N bytes) with some 32-byte windows (the
   operands of PUSH32 that hold the immutables) filled in. `wcheck` walks the starts of `code0` and tests
   a property `P` at each start below N; `wcheck_sound` proves that every start below N has the property.
   `start_transfer`: if no start of `code0` lies in a window, then the starts of the filled code are those
   of `code0`. `noExt_of_check`: then no start of the filled code holds EXTCODESIZE when no start of
   `code0` does (and the bytes past N are 0). -/
import L15.Start
set_option autoImplicit false
set_option relaxedAutoImplicit false
set_option linter.deprecated false

namespace L15
open MLDSA.KS.Deploy (opLen)

theorem opLen_pos (o : Nat) : 1 ≤ opLen o := by unfold opLen; split <;> omega

theorem reachable_le (code : Nat → Nat) (p t : Nat) (h : Reachable code p t) : p ≤ t := by
  induction h with
  | refl => exact Nat.le_refl _
  | step q _ ih => have := opLen_pos (code q); omega

theorem reachable_cases (code : Nat → Nat) (p t : Nat) (h : Reachable code p t) :
    t = p ∨ Reachable code (p + opLen (code p)) t := by
  induction h with
  | refl => exact Or.inl rfl
  | step q hq ih =>
    rcases ih with e | e
    · subst e; exact Or.inr .refl
    · exact Or.inr (.step q e)

/-- Walk the starts of `code0` from p (fuel f) and test P at each start below N. -/
def wcheck (code0 : Nat → Nat) (N : Nat) (P : Nat → Bool) : Nat → Nat → Bool
  | 0, p => decide (N ≤ p)
  | f + 1, p => if N ≤ p then true else P p && wcheck code0 N P f (p + opLen (code0 p))

theorem wcheck_sound (code0 : Nat → Nat) (N : Nat) (P : Nat → Bool) :
    ∀ f p, wcheck code0 N P f p = true → ∀ t, Reachable code0 p t → t < N → P t = true := by
  intro f
  induction f with
  | zero =>
    intro p h t ht htN
    simp only [wcheck, decide_eq_true_eq] at h
    have := reachable_le code0 p t ht
    omega
  | succ f ih =>
    intro p h t ht htN
    simp only [wcheck] at h
    by_cases hN : N ≤ p
    · have := reachable_le code0 p t ht; omega
    · rw [if_neg hN, Bool.and_eq_true] at h
      rcases reachable_cases code0 p t ht with e | e
      · subst e; exact h.1
      · exact ih _ h.2 t e htN

/-- The starts of a code that agrees with `code0` outside windows that hold no start of `code0`. -/
theorem start_transfer (code code0 : Nat → Nat) (win : Nat → Prop) (hw : ∀ t, Start code0 t → ¬ win t)
    (he : ∀ p, ¬ win p → code p = code0 p) : ∀ t, Start code t → Start code0 t := by
  intro t ht
  induction ht with
  | refl => exact .refl
  | step q _ ih =>
    rw [he q (hw q ih)]
    exact .step q ih

/-- **No EXTCODESIZE at a start of the filled code**, from the check of `code0`. -/
theorem noExt_of_check (code code0 : Nat → Nat) (N : Nat) (win : Nat → Bool)
    (hck : wcheck code0 N (fun p => !win p && code0 p != 0x3b) N 0 = true)
    (he : ∀ p, win p = false → code p = code0 p) (hwN : ∀ p, N ≤ p → win p = false)
    (hz : ∀ p, N ≤ p → code0 p = 0) : ∀ p, Start code p → code p ≠ 0x3b := by
  have S := wcheck_sound code0 N _ N 0 hck
  have hw : ∀ t, Start code0 t → ¬ (win t = true) := by
    intro t ht hwt
    by_cases htN : t < N
    · have := S t ht htN
      simp only [Bool.and_eq_true, Bool.not_eq_true', bne_iff_ne, ne_eq] at this
      rw [this.1] at hwt
      cases hwt
    · rw [hwN t (by omega)] at hwt; cases hwt
  intro p hp
  have hp0 := start_transfer code code0 (fun t => win t = true) hw (fun q hq => he q (by simpa using hq)) p hp
  have hwp : win p = false := by simpa using hw p hp0
  rw [he p hwp]
  by_cases hpN : p < N
  · have := S p hp0 hpN
    simp only [Bool.and_eq_true, Bool.not_eq_true', bne_iff_ne, ne_eq] at this
    exact this.2
  · rw [hz p (by omega)]; decide

end L15
