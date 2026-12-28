/- SPDX-License-Identifier: MIT -/
import L16a.Carry

set_option autoImplicit false

/-!
# The phase of a deferred sum whose windows hold (`smath.bias`, `need`, `top`)

If every lane has F + d q in [(2^23 - 1) q, 2^56) — the low end exact, the top below one lane —
the phase `((W & HI) q) & LOU` is 2^56 times the word of the residues σ_t mod q.
-/

namespace L16a

/-- The window of a lane: lo + (dlo - 2^23 + 1) q ≥ 0 and hi + dhi q < 2^56. -/
def Window (A : Abs) : Prop :=
  ∀ t, t < 4 → 0 ≤ A.lo t + (A.dlo t - 2 ^ 23 + 1) * (q : Int) ∧ A.hi t + A.dhi t * (q : Int) < (B : Int)

/-- The reduced lanes of σ. -/
def red (σ : Nat → Int) : Elt := fun t => (σ t % (q : Int)).toNat

theorem pres_lane (A : Abs) (W : Nat) (σ : Nat → Int) (hG : Good A W σ) (hw : Window A) (t : Nat) (ht : t < 4) :
    pres (W / B ^ t % B) = red σ t := by
  obtain ⟨X, s, F, d, r⟩ := hG
  have e := pres_eq (W / B ^ t % B) (Nat.mod_lt _ B_pos) (F t + d t * (q : Int)) (σ t) ?_ ?_ ?_ ?_
  · unfold red; rw [← e, Int.toNat_natCast]
  · have a := r.hlane t ht; have b := r.hsF t ht; unfold laneI at a; rw [Bi, qi] at *; omega
  · have a := (r.hF t ht).1; have b := (r.hd t ht).1; have c := (hw t ht).1
    have : W / B ^ t % B % 2 ^ 23 < 2 ^ 23 := Nat.mod_lt _ (by decide)
    rw [qi] at *; omega
  · have a := (r.hF t ht).2; have b := (r.hd t ht).2; have c := (hw t ht).2
    rw [qi, Bi] at *; omega
  · have a := r.hFσ t ht; rw [qi, Bi] at *; omega

/-- **Phase lemma**: a good deferred sum whose windows hold phases to B times the word of its residues. -/
theorem good_phase (A : Abs) (W : Nat) (σ : Nat → Int) (hG : Good A W σ) (hw : Window A) :
    phaseU W = B * word (red σ) := by
  rw [phaseU_eq]
  have p0 := pres_lane A W σ hG hw 0 (by omega)
  have p1 := pres_lane A W σ hG hw 1 (by omega)
  have p2 := pres_lane A W σ hG hw 2 (by omega)
  have p3 := pres_lane A W σ hG hw 3 (by omega)
  rw [Nat.pow_zero, Nat.div_one] at p0; rw [Nat.pow_one] at p1
  rw [p0, p1, p2, p3]; unfold word
  generalize red σ 0 = a0; generalize red σ 1 = a1; generalize red σ 2 = a2; generalize red σ 3 = a3
  generalize B = b
  grind

end L16a
