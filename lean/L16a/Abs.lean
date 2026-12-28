/- SPDX-License-Identifier: MIT -/
import L16a.Lanes

set_option autoImplicit false

/-!
# The interval discipline of the unreduced sums (`smath.Sum`), proved

`Good A W σ`: the word W (a deferred sum of MULMOD products, possibly lifted, biased, rotated, wrapped
modulo 2^256) holds, lane by lane, an integer congruent to `s t + d t` modulo 2^56, where `s t` is the
formal lane sum (sum of products of input lanes and multiplier lanes) with s t · q ≡ F t (mod 2^56),
F t ≡ -2^56 σ t (mod q) is the same sum with the Plantard fractions b, and d t are the carried units
and biases. `A : Abs` holds the intervals (Python's `lo, hi, dlo, dhi, llo, lhi, ilo, ihi`). When the
window of a lane holds, the phase returns σ t mod q (`good_phase`).
-/

namespace L16a

theorem q_eq : q = 8380417 := rfl

/-- 2^56 is invertible modulo q (2^56 · 8044825 = 1 + 69172063151054847 q). -/
theorem binv_cancel (k σ : Int) (h : ((B : Int) * k - (B : Int) * σ) % (q : Int) = 0) : (k - σ) % (q : Int) = 0 := by
  obtain ⟨m, hm⟩ := Int.dvd_of_emod_eq_zero h
  have e : k - σ = (q : Int) * (8044825 * m - 69172063151054847 * (k - σ)) := by
    rw [Int.mul_sub, ← Int.mul_assoc, Int.mul_comm (q : Int) 8044825, Int.mul_assoc, ← hm]
    rw [B_eq, q_eq]; omega
  rw [e]; exact Int.mul_emod_right _ _

theorem pres_core (u : Nat) (hu : u < 72057594037927936) (G k : Int)
    (hk : (u : Int) * 8380417 - G = 72057594037927936 * k)
    (h2 : 0 ≤ G - ((u % 8388608 : Nat) : Int) * 8380417) (h3 : G - ((u % 8388608 : Nat) : Int) * 8380417 < 72057594037927936) :
    ((u / 8388608 * 8388608 * 8380417 / 72057594037927936 : Nat) : Int) = k := by
  omega

theorem pres_lt_q_core (u : Nat) (hu : u < 72057594037927936) :
    u / 8388608 * 8388608 * 8380417 / 72057594037927936 < 8380417 := by omega

theorem pres_lt_q (u : Nat) (hu : u < B) : pres u < q := pres_lt_q_core u hu

/-- **Plantard's reduction on one lane**: if u q ≡ G (mod 2^56), G - (u mod 2^23) q lies in [0, 2^56)
and G ≡ -2^56 σ (mod q), the residue `pres u` is σ mod q. -/
theorem pres_eq (u : Nat) (hu : u < B) (G σ : Int) (h1 : ((u : Int) * q - G) % (B : Int) = 0)
    (h2 : 0 ≤ G - ((u % 2 ^ 23 : Nat) : Int) * q) (h3 : G - ((u % 2 ^ 23 : Nat) : Int) * q < B)
    (h4 : (G + (B : Int) * σ) % (q : Int) = 0) : (pres u : Int) = σ % (q : Int) := by
  obtain ⟨k, hk⟩ := Int.dvd_of_emod_eq_zero h1
  have hp : (pres u : Int) = k := pres_core u hu G k hk h2 h3
  have hm : (k - σ) % (q : Int) = 0 := by
    apply binv_cancel
    have : (B : Int) * k - (B : Int) * σ = (u : Int) * q - (G + (B : Int) * σ) := by rw [← hk]; omega
    rw [this, Int.sub_emod, Int.mul_emod_left, h4]; rfl
  have hk0 : 0 ≤ k ∧ k < 8380417 := by
    rw [← hp]; constructor
    · exact Int.natCast_nonneg _
    · have := pres_lt_q u hu; rw [q_eq] at this; omega
  rw [hp]
  show k = σ % 8380417
  have : (k - σ) % 8380417 = 0 := hm
  omega

end L16a
