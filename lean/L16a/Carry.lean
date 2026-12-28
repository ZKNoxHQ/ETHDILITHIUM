/- SPDX-License-Identifier: MIT -/
import L16a.Good

set_option autoImplicit false

/-!
# Carries of a reduced integer (`smath.Sum._carries`)

A word W < 2^224 + 1 congruent to Σ s_t 2^(56 t) modulo 2^224 + 1 (MULMOD output) has lanes
s_t + d_t modulo 2^56, where d_0 = m (W = Σ s_t B^t + m (B^4 + 1)) and d_t = ⌊(Σ_(i<t) s_i B^i + m) / B^t⌋:
d_0 ∈ [-lhi_3 - 2, -llo_3 + 2], d_t ∈ [llo_(t-1) - 2, lhi_(t-1) + 2].
-/

namespace L16a

theorem carries (W : Nat) (hW : W < NP) (s : Nat → Int) (llo lhi : Nat → Int)
    (hs : ∀ t, t < 4 → llo t * (B : Int) ≤ s t ∧ s t ≤ lhi t * (B : Int))
    (hb : ∀ t, t < 4 → -(2 ^ 40) ≤ llo t ∧ lhi t ≤ 2 ^ 40)
    (hr : ((W : Int) - sumB s) % (NP : Int) = 0) :
    ∃ d : Nat → Int, (∀ t, t < 4 → (laneI W t - s t - d t) % (B : Int) = 0) ∧
      (-lhi 3 - 2 ≤ d 0 ∧ d 0 ≤ -llo 3 + 2) ∧
      (∀ t, 1 ≤ t → t < 4 → llo (t - 1) - 2 ≤ d t ∧ d t ≤ lhi (t - 1) + 2) := by
  obtain ⟨m, hm⟩ := Int.dvd_of_emod_eq_zero hr
  have h0 := hs 0 (by omega); have h1 := hs 1 (by omega); have h2 := hs 2 (by omega); have h3 := hs 3 (by omega)
  have b0 := hb 0 (by omega); have b1 := hb 1 (by omega); have b2 := hb 2 (by omega); have b3 := hb 3 (by omega)
  unfold sumB at hm
  rw [Bi] at h0 h1 h2 h3 hm
  rw [NPi] at hm
  have hW' : (W : Int) < 26959946667150639794667015087019630673637144422540572481103610249217 := by
    have := hW; unfold NP at this; omega
  have mb : -lhi 3 - 2 ≤ m ∧ m ≤ -llo 3 + 2 := by omega
  refine ⟨fun t => if t = 0 then m else if t = 1 then (s 0 + m) / 72057594037927936
    else if t = 2 then (s 0 + s 1 * 72057594037927936 + m) / 5192296858534827628530496329220096
    else (s 0 + s 1 * 72057594037927936 + s 2 * 5192296858534827628530496329220096 + m) /
      374144419156711147060143317175368453031918731001856, ?_, ?_, ?_⟩
  · intro t ht
    unfold laneI
    rw [Bi]
    have : t = 0 ∨ t = 1 ∨ t = 2 ∨ t = 3 := by omega
    rcases this with rfl | rfl | rfl | rfl
    · simp only [if_pos]; rw [B0n, B_eq]; omega
    · simp only [if_neg (show (1 : Nat) ≠ 0 by decide), if_pos]; rw [B1n, B_eq]; omega
    · simp only [if_neg (show (2 : Nat) ≠ 0 by decide), if_neg (show (2 : Nat) ≠ 1 by decide), if_pos]
      rw [B2n, B_eq]; omega
    · simp only [if_neg (show (3 : Nat) ≠ 0 by decide), if_neg (show (3 : Nat) ≠ 1 by decide),
        if_neg (show (3 : Nat) ≠ 2 by decide)]
      rw [B3n, B_eq]; omega
  · simp only [if_pos]; exact mb
  · intro t ht1 ht
    have : t = 1 ∨ t = 2 ∨ t = 3 := by omega
    rcases this with rfl | rfl | rfl
    · simp only [if_neg (show (1 : Nat) ≠ 0 by decide), if_pos]; rw [show (1 : Nat) - 1 = 0 from rfl]; omega
    · simp only [if_neg (show (2 : Nat) ≠ 0 by decide), if_neg (show (2 : Nat) ≠ 1 by decide), if_pos]; rw [show (2 : Nat) - 1 = 1 from rfl]; omega
    · simp only [if_neg (show (3 : Nat) ≠ 0 by decide), if_neg (show (3 : Nat) ≠ 1 by decide),
        if_neg (show (3 : Nat) ≠ 2 by decide)]; rw [show (3 : Nat) - 1 = 2 from rfl]; omega

end L16a
