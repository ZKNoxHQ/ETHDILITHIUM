/- SPDX-License-Identifier: MIT -/
import L16a.Prod

set_option autoImplicit false

/-!
# MULMOD by Z^j = 2^(56 j) (`Sum.rot`)

A good sum whose integer is congruent to its lane sums (no bias), nonnegative and below 2^256 (so the
word is the integer), times 2^(56 j) modulo 2^224 + 1: the lanes move up by j and change sign as they wrap.
-/

namespace L16a

/-- Lane t of f Z^j (negacyclic shift). -/
def rotF (f : Nat → Int) (j t : Nat) : Int := if j ≤ t then f (t - j) else -f (t + 4 - j)

def rotA (A : Abs) (j : Nat) : Abs :=
  let llo : Nat → Int := fun t => if j ≤ t then A.llo (t - j) else -A.lhi (t + 4 - j)
  let lhi : Nat → Int := fun t => if j ≤ t then A.lhi (t - j) else -A.llo (t + 4 - j)
  ⟨fun t => if j ≤ t then A.lo (t - j) else -A.hi (t + 4 - j), fun t => if j ≤ t then A.hi (t - j) else -A.lo (t + 4 - j),
   carLo llo lhi, carHi llo lhi, llo, lhi, 0, 1, true⟩

theorem rot_ident (s : Nat → Int) (j : Nat) (hj : 1 ≤ j ∧ j ≤ 3) :
    ∃ E : Int, sumB s * (B : Int) ^ j - sumB (rotF s j) = (NP : Int) * E := by
  rw [NP_int]
  have : j = 1 ∨ j = 2 ∨ j = 3 := by omega
  rcases this with rfl | rfl | rfl
  · refine ⟨s 3, ?_⟩; unfold sumB rotF; simp (config := {decide := true}) only [if_true, if_false]
    generalize (B : Int) = b; grind
  · refine ⟨s 2 + s 3 * (B : Int), ?_⟩; unfold sumB rotF; simp (config := {decide := true}) only [if_true, if_false]
    generalize (B : Int) = b; grind
  · refine ⟨s 1 + s 2 * (B : Int) + s 3 * (B : Int) ^ 2, ?_⟩; unfold sumB rotF
    simp (config := {decide := true}) only [if_true, if_false]
    generalize (B : Int) = b; grind

theorem rotF_cases (f : Nat → Int) (j t : Nat) (ht : t < 4) (hj : j ≤ 3) :
    (j ≤ t ∧ t - j < 4 ∧ rotF f j t = f (t - j)) ∨ (¬ j ≤ t ∧ t + 4 - j < 4 ∧ rotF f j t = -f (t + 4 - j)) := by
  unfold rotF; by_cases h : j ≤ t
  · left; exact ⟨h, by omega, if_pos h⟩
  · right; exact ⟨h, by omega, if_neg h⟩

/-- **Rotation lemma** (`Sum.rot`). -/
theorem good_rot (A : Abs) (W : Nat) (σ : Nat → Int) (j : Nat) (hj : 1 ≤ j ∧ j ≤ 3) (hG : Good A W σ)
    (hrot : A.rot = true) (hilo : 0 ≤ A.ilo) (hihi : A.ihi * (NP : Int) < (W256 : Int))
    (hb : ∀ t, t < 4 → -(2 ^ 40) ≤ A.llo t ∧ A.lhi t ≤ 2 ^ 40) :
    Good (rotA A j) (mulmod W (Zr j)) (rotF σ j) := by
  obtain ⟨X, s, F, d, r⟩ := hG
  have hX : (W : Int) = X := by
    have := r.hW; have := r.hilo; have := r.hihi
    rw [Wi] at *; rw [NPi] at *; omega
  have hW : mulmod W (Zr j) < NP := Nat.mod_lt _ (by decide)
  have hr : ((mulmod W (Zr j) : Nat) - sumB (rotF s j)) % (NP : Int) = 0 := by
    obtain ⟨E, hE⟩ := rot_ident s j hj
    have h0 := r.hrot hrot
    rw [← hX] at h0
    unfold mulmod Zr
    rw [Int.natCast_emod, Int.natCast_mul, Int.natCast_pow]
    rw [NPi] at *
    have : j = 1 ∨ j = 2 ∨ j = 3 := by omega
    rcases this with rfl | rfl | rfl
    · rw [show (B : Int) ^ 1 = 72057594037927936 from rfl] at hE ⊢; omega
    · rw [show (B : Int) ^ 2 = 5192296858534827628530496329220096 from rfl] at hE ⊢; omega
    · rw [show (B : Int) ^ 3 = 374144419156711147060143317175368453031918731001856 from rfl] at hE ⊢; omega
  have hs' : ∀ t, t < 4 → (rotA A j).llo t * (B : Int) ≤ rotF s j t ∧ rotF s j t ≤ (rotA A j).lhi t * (B : Int) := by
    intro t ht
    simp only [rotA, rotF]
    split
    · exact r.hs (t - j) (by omega)
    · have := r.hs (t + 4 - j) (by omega); rw [Int.neg_mul, Int.neg_mul]; omega
  have hb' : ∀ t, t < 4 → -(2 ^ 40) ≤ (rotA A j).llo t ∧ (rotA A j).lhi t ≤ 2 ^ 40 := by
    intro t ht
    simp only [rotA]
    split
    · exact hb (t - j) (by omega)
    · have := hb (t + 4 - j) (by omega); omega
  obtain ⟨d', hdl, hd0, hdt⟩ := carries (mulmod W (Zr j)) hW (rotF s j) (rotA A j).llo (rotA A j).lhi hs' hb' hr
  refine ⟨(mulmod W (Zr j) : Int), rotF s j, rotF F j, d', ?_, ?_, ?_, ?_, ?_, ?_, ?_, ?_, ?_, ?_⟩
  · have : mulmod W (Zr j) < W256 := Nat.lt_trans hW (by decide)
    rw [Int.emod_eq_of_lt (Int.natCast_nonneg _) (by omega)]
  · simp only [rotA]; omega
  · simp only [rotA]; have := hW; rw [NPi]; unfold NP at this; omega
  · intro _; exact hr
  · intro t ht
    unfold rotF; split
    · exact r.hsF (t - j) (by omega)
    · have := r.hsF (t + 4 - j) (by omega); rw [Bi, qi] at *; omega
  · intro t ht; exact hdl t ht
  · intro t ht
    unfold rotF; split
    · exact r.hFσ (t - j) (by omega)
    · have := r.hFσ (t + 4 - j) (by omega); rw [Bi, qi] at *; omega
  · intro t ht
    simp only [rotA, rotF]; split
    · exact r.hF (t - j) (by omega)
    · have := r.hF (t + 4 - j) (by omega); omega
  · intro t ht
    have : t = 0 ∨ (1 ≤ t ∧ t < 4) := by omega
    show carLo (rotA A j).llo (rotA A j).lhi t ≤ d' t ∧ d' t ≤ carHi (rotA A j).llo (rotA A j).lhi t
    unfold carLo carHi
    rcases this with rfl | h
    · rw [if_pos rfl, if_pos rfl]; exact hd0
    · rw [if_neg (show t ≠ 0 by omega), if_neg (show t ≠ 0 by omega)]; exact hdt t h.1 h.2
  · exact hs'

end L16a
