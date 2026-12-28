/- SPDX-License-Identifier: MIT
   L16c: constants added to a word (lift, lane bias). -/
import L16c.Abs

set_option autoImplicit false
set_option linter.unusedSimpArgs false

namespace L16c
open MLDSA.KS

/-! A constant added to a word: the lift c (2^224 + 1) and the lane bias k (1 + 2^56 + 2^112 + 2^168). -/

def AbsV.lift (A : AbsV) (l : Int) : AbsV :=
  { A with dlo := ⟨A.dlo.x0 + l, A.dlo.x1, A.dlo.x2, A.dlo.x3⟩,
           dhi := ⟨A.dhi.x0 + l, A.dhi.x1 + 1, A.dhi.x2 + 1, A.dhi.x3 + 1⟩, ilo := A.ilo + l, ihi := A.ihi + l }

def AbsV.bias (A : AbsV) (k : Int) : AbsV :=
  { A with dlo := A.dlo.addc k, dhi := ⟨A.dhi.x0 + k, A.dhi.x1 + k + 1, A.dhi.x2 + k + 1, A.dhi.x3 + k + 1⟩,
           lam := false }

/-- Digits of a constant word C: the lanes cl, with C = Σ cl_t 2^(56 t) + top 2^224. -/
theorem rel_addc (A A' : AbsV) (U C : Nat) (m : L4) (h : Rel A U m) (cl : L4)
    (hcl : ∀ t, t < 4 → (dg t C : Int) = cl.get t)
    (hA : ∀ t, t < 4 → A'.lo.get t = A.lo.get t ∧ A'.hi.get t = A.hi.get t ∧
      A'.dlo.get t = A.dlo.get t + cl.get t ∧ A'.dhi.get t = A.dhi.get t + cl.get t + (if t = 0 then 0 else 1) ∧
      A'.llo.get t = A.llo.get t ∧ A'.lhi.get t = A.lhi.get t)
    (hlam : A'.lam = true → A.lam = true ∧ ∃ l : Int, (C : Int) = l * NP ∧ A'.ilo = A.ilo + l ∧ A'.ihi = A.ihi + l) :
    Rel A' (wadd C U) m := by
  obtain ⟨hU, V, Λ, hg, hl⟩ := h
  refine ⟨wadd_lt _ _, V + C, Λ, ?_, ?_⟩
  · intro h'
    obtain ⟨h1, l, hl1, hl2, hl3⟩ := hlam h'
    obtain ⟨a1, a2, a3, a4⟩ := hg h1
    refine ⟨?_, ?_, ?_, ?_⟩
    · rw [hl2, Int.add_mul]; omega
    · rw [hl3, Int.add_mul]; omega
    · rw [wadd_eqW]; simp only [Wd] at *; omega
    · rw [hl1]; simp only [NP] at *; omega
  · intro t ht
    obtain ⟨F, d, hd, hL⟩ := hl t ht
    obtain ⟨c, c0, c1, c2⟩ := dg_add C U t ht
    obtain ⟨e1, e2, e3, e4, e5, e6⟩ := hA t ht
    refine ⟨F, d + cl.get t + c, ?_, ?_⟩
    · rw [← wadd_eqW] at c2
      have hc := hcl t ht
      obtain ⟨a1, a2, a3, a4, a5, a6⟩ := hd
      rw [e1, e2, e3, e4]
      refine ⟨a1, a2, by clear a5 a6 c2; omega, by clear a5 a6 c2; split <;> omega, ?_, a6⟩
      have e : (dg t (wadd C U) : Int) * 8380417 - F - (d + cl.get t + c) * 8380417 =
          ((dg t (wadd C U) : Int) - dg t C - dg t U - c) * 8380417 + ((dg t U : Int) * 8380417 - F - d * 8380417) := by
        clear a5 a6 c2; rw [hc]; simp only [Int.sub_mul, Int.add_mul]; omega
      rw [e]; exact Int.dvd_add (Int.dvd_mul_of_dvd_left c2) a5
    · intro h'
      rw [e5, e6]
      exact hL (hlam h').1

theorem dg_word (a0 a1 a2 a3 e : Nat) (h0 : a0 < 72057594037927936) (h1 : a1 < 72057594037927936)
    (h2 : a2 < 72057594037927936) (h3 : a3 < 72057594037927936) :
    let U := a0 + 72057594037927936 * (a1 + 72057594037927936 * (a2 + 72057594037927936 * (a3 + 72057594037927936 * e)))
    dg 0 U = a0 ∧ dg 1 U = a1 ∧ dg 2 U = a2 ∧ dg 3 U = a3 := by
  intro U
  have q1 : U / 72057594037927936 = a1 + 72057594037927936 * (a2 + 72057594037927936 * (a3 + 72057594037927936 * e)) := by
    simp only [U]; rw [Nat.add_mul_div_left _ _ (by decide), Nat.div_eq_of_lt h0, Nat.zero_add]
  have q2 : U / 5192296858534827628530496329220096 = a2 + 72057594037927936 * (a3 + 72057594037927936 * e) := by
    rw [show (5192296858534827628530496329220096 : Nat) = 72057594037927936 * 72057594037927936 by decide,
      ← Nat.div_div_eq_div_mul, q1, Nat.add_mul_div_left _ _ (by decide), Nat.div_eq_of_lt h1, Nat.zero_add]
  have q3 : U / 374144419156711147060143317175368453031918731001856 = a3 + 72057594037927936 * e := by
    rw [show (374144419156711147060143317175368453031918731001856 : Nat) = 5192296858534827628530496329220096 * 72057594037927936 by decide,
      ← Nat.div_div_eq_div_mul, q2, Nat.add_mul_div_left _ _ (by decide), Nat.div_eq_of_lt h2, Nat.zero_add]
  refine ⟨?_, ?_, ?_, ?_⟩
  · rw [dg0]; simp only [U]; rw [Nat.add_mul_mod_self_left, Nat.mod_eq_of_lt h0]
  · rw [dg1, q1, Nat.add_mul_mod_self_left, Nat.mod_eq_of_lt h1]
  · rw [dg2, q2, Nat.add_mul_mod_self_left, Nat.mod_eq_of_lt h2]
  · rw [dg3, q3, Nat.add_mul_mod_self_left, Nat.mod_eq_of_lt h3]

theorem dg_lift (l : Nat) (hl : l < 4294967296) :
    (dg 0 (l * NP) : Int) = l ∧ (dg 1 (l * NP) : Int) = 0 ∧ (dg 2 (l * NP) : Int) = 0 ∧ (dg 3 (l * NP) : Int) = 0 := by
  have e : l * NP = l + 72057594037927936 * (0 + 72057594037927936 * (0 + 72057594037927936 * (0 + 72057594037927936 * l))) := by
    simp only [NP]; omega
  obtain ⟨d0, d1, d2, d3⟩ := dg_word l 0 0 0 l (by omega) (by decide) (by decide) (by decide)
  rw [e, d0, d1, d2, d3]; simp
theorem rel_lift (A : AbsV) (U : Nat) (m : L4) (l : Nat) (hl : l < 4294967296) (h : Rel A U m) :
    Rel (A.lift l) (wadd (l * NP) U) m := by
  obtain ⟨d0, d1, d2, d3⟩ := dg_lift l hl
  refine rel_addc A _ U _ m h ⟨l, 0, 0, 0⟩ ?_ ?_ ?_
  · intro t ht
    match t, ht with
    | 0, _ => exact d0
    | 1, _ => exact d1
    | 2, _ => exact d2
    | 3, _ => exact d3
  · intro t ht
    match t, ht with
    | 0, _ => simp [AbsV.lift, L4.get]
    | 1, _ => simp [AbsV.lift, L4.get]
    | 2, _ => simp [AbsV.lift, L4.get]
    | 3, _ => simp [AbsV.lift, L4.get]
  · intro h'
    exact ⟨h', l, Int.natCast_mul l NP, rfl, rfl⟩

def ONES : Nat := 374144419156711147060143317175368453031918731001856 + 5192296858534827628530496329220096 +
  72057594037927936 + 1

theorem dg_bias (k : Nat) (hk : k < 72057594037927936) :
    (dg 0 (k * ONES) : Int) = k ∧ (dg 1 (k * ONES) : Int) = k ∧ (dg 2 (k * ONES) : Int) = k ∧
      (dg 3 (k * ONES) : Int) = k := by
  have e : k * ONES = k + 72057594037927936 * (k + 72057594037927936 * (k + 72057594037927936 * (k + 72057594037927936 * 0))) := by
    simp only [ONES]; omega
  obtain ⟨d0, d1, d2, d3⟩ := dg_word k k k k 0 hk hk hk hk
  rw [e, d0, d1, d2, d3]; simp

theorem rel_bias (A : AbsV) (U : Nat) (m : L4) (k : Nat) (hk : k < 72057594037927936) (h : Rel A U m) :
    Rel (A.bias k) (wadd (k * ONES) U) m := by
  obtain ⟨d0, d1, d2, d3⟩ := dg_bias k hk
  refine rel_addc A _ U _ m h ⟨k, k, k, k⟩ ?_ ?_ ?_
  · intro t ht
    match t, ht with
    | 0, _ => exact d0
    | 1, _ => exact d1
    | 2, _ => exact d2
    | 3, _ => exact d3
  · intro t ht
    match t, ht with
    | 0, _ => simp [AbsV.bias, L4.get, L4.addc]
    | 1, _ => simp [AbsV.bias, L4.get, L4.addc]
    | 2, _ => simp [AbsV.bias, L4.get, L4.addc]
    | 3, _ => simp [AbsV.bias, L4.get, L4.addc]
  · intro h'
    simp [AbsV.bias] at h'

end L16c
