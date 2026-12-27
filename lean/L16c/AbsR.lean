/- SPDX-License-Identifier: MIT
   L16c: a product by Z^j (MULMOD by 2^(56 j) modulo 2^224 + 1) of a deferred sum. -/
import L16c.AbsC

set_option autoImplicit false
set_option linter.unusedSimpArgs false

namespace L16c
open MLDSA.KS

/-- The lanes of x moved up by j, those that wrap negated, with the interval [lo, hi]: the low end. -/
def mvLo (j : Nat) (lo hi : L4) : L4 :=
  match j with
  | 1 => ⟨-hi.x3, lo.x0, lo.x1, lo.x2⟩
  | 2 => ⟨-hi.x2, -hi.x3, lo.x0, lo.x1⟩
  | _ => ⟨-hi.x1, -hi.x2, -hi.x3, lo.x0⟩

def mvHi (j : Nat) (lo hi : L4) : L4 := mvLo j hi lo

/-- Carries of a reduced integer from the intervals of its lane sums. -/
def carLo (llo lhi : L4) : L4 := ⟨-lhi.x3 - 2, llo.x0 - 2, llo.x1 - 2, llo.x2 - 2⟩
def carHi (llo lhi : L4) : L4 := ⟨-llo.x3 + 2, lhi.x0 + 2, lhi.x1 + 2, lhi.x2 + 2⟩

def AbsV.rot (A : AbsV) (j : Nat) : AbsV :=
  let llo := mvLo j A.llo A.lhi
  let lhi := mvHi j A.llo A.lhi
  ⟨mvLo j A.lo A.hi, mvHi j A.lo A.hi, carLo llo lhi, carHi llo lhi, llo, lhi, 0, 1, true⟩

/-- The checks of a rotation. -/
def rotOK (A : AbsV) : Bool :=
  A.lam && decide (0 ≤ A.ilo) && decide (A.ihi * (NP : Int) < (Wd : Int)) &&
    [A.llo.x0, A.llo.x1, A.llo.x2, A.llo.x3, A.lhi.x0, A.lhi.x1, A.lhi.x2, A.lhi.x3].all
      (fun x => decide (-1099511627776 ≤ x ∧ x ≤ 1099511627776))

/-- One lane of the result: the source lane (L, F, m) of the input, negated when it wraps. -/
theorem lane_rot (neg : Bool) (lo hi llo lhi : Int) (D : Nat) (L F m e dlo dhi : Int)
    (hF : lo ≤ F ∧ F ≤ hi) (hm : (8380417 : Int) ∣ F + 72057594037927936 * m) (hL : LamOK llo lhi L F)
    (hred : (72057594037927936 : Int) ∣ (D : Int) - (if neg then -L else L) - e) (he : dlo ≤ e ∧ e ≤ dhi) :
    DigOK (if neg then -hi else lo) (if neg then -lo else hi) dlo dhi D (if neg then -F else F) e
        (if neg then -m else m) ∧
      LamOK (if neg then -lhi else llo) (if neg then -llo else lhi) (if neg then -L else L) (if neg then -F else F) := by
  obtain ⟨l1, l2, l3⟩ := hL
  cases neg with
  | false =>
    simp only [Bool.false_eq_true, if_false] at hred ⊢
    refine ⟨⟨hF.1, hF.2, he.1, he.2, ?_, hm⟩, ⟨l1, l2, l3⟩⟩
    have e1 : (D : Int) * 8380417 - F - e * 8380417 = ((D : Int) - L - e) * 8380417 + (L * 8380417 - F) := by
      clear l3 hred hm; simp only [Int.sub_mul]; omega
    rw [e1]; exact Int.dvd_add (Int.dvd_mul_of_dvd_left hred) l3
  | true =>
    simp only [if_true] at hred ⊢
    refine ⟨⟨by omega, by omega, he.1, he.2, ?_, ?_⟩, ⟨by clear l3 hred hm; omega, by clear l3 hred hm; omega, ?_⟩⟩
    · have e1 : (D : Int) * 8380417 - -F - e * 8380417 = ((D : Int) - -L - e) * 8380417 - (L * 8380417 - F) := by
        clear l3 hred hm; simp only [Int.sub_mul]; omega
      rw [e1]; exact Int.dvd_sub (Int.dvd_mul_of_dvd_left hred) l3
    · have e1 : -F + 72057594037927936 * -m = -(F + 72057594037927936 * m) := by
        clear l3 hred hm; simp only [Int.mul_neg]; omega
      rw [e1]; exact Int.dvd_neg.mpr hm
    · have e1 : -L * 8380417 - -F = -(L * 8380417 - F) := by
        clear l3 hred hm; simp only [Int.neg_mul]; omega
      rw [e1]; exact Int.dvd_neg.mpr l3

theorem wmulmod_eq (a b : Nat) : wmulmod a b NP = a * b % NP := rfl

/-- B^j lsum Λ ≡ lsum (Z^j Λ) modulo 2^224 + 1. -/
theorem rot_cong (j : Nat) (hj : 1 ≤ j ∧ j ≤ 3) (Λ : L4) :
    (NP : Int) ∣ (2 ^ (56 * j) : Int) * lsum Λ - lsum (rotL j Λ) := by
  obtain ⟨a, b, c, d⟩ := Λ
  match j, hj with
  | 1, _ => exact ⟨d, by simp only [lsum, rotL, NP]; omega⟩
  | 2, _ => exact ⟨c + 72057594037927936 * d, by simp only [lsum, rotL, NP]; omega⟩
  | 3, _ => exact ⟨b + 72057594037927936 * c + 5192296858534827628530496329220096 * d, by simp only [lsum, rotL, NP]; omega⟩

/-- 2^(56 j). -/
def Zc : Nat → Nat
  | 1 => 72057594037927936
  | 2 => 5192296858534827628530496329220096
  | _ => 374144419156711147060143317175368453031918731001856

theorem Zc_eq (j : Nat) (hj : 1 ≤ j ∧ j ≤ 3) : (Zc j : Int) = 2 ^ (56 * j) := by
  match j, hj with
  | 1, _ => rfl
  | 2, _ => rfl
  | 3, _ => rfl

def srcL (j t : Nat) : Nat := (t + 4 - j) % 4

theorem rotL_get (j t : Nat) (hj : 1 ≤ j ∧ j ≤ 3) (ht : t < 4) (x : L4) :
    (rotL j x).get t = if decide (t < j) then -x.get (srcL j t) else x.get (srcL j t) := by
  match j, hj, t, ht with
  | 1, _, 0, _ => rfl | 1, _, 1, _ => rfl | 1, _, 2, _ => rfl | 1, _, 3, _ => rfl
  | 2, _, 0, _ => rfl | 2, _, 1, _ => rfl | 2, _, 2, _ => rfl | 2, _, 3, _ => rfl
  | 3, _, 0, _ => rfl | 3, _, 1, _ => rfl | 3, _, 2, _ => rfl | 3, _, 3, _ => rfl

theorem mvLo_get (j t : Nat) (hj : 1 ≤ j ∧ j ≤ 3) (ht : t < 4) (lo hi : L4) :
    (mvLo j lo hi).get t = if decide (t < j) then -hi.get (srcL j t) else lo.get (srcL j t) := by
  match j, hj, t, ht with
  | 1, _, 0, _ => rfl | 1, _, 1, _ => rfl | 1, _, 2, _ => rfl | 1, _, 3, _ => rfl
  | 2, _, 0, _ => rfl | 2, _, 1, _ => rfl | 2, _, 2, _ => rfl | 2, _, 3, _ => rfl
  | 3, _, 0, _ => rfl | 3, _, 1, _ => rfl | 3, _, 2, _ => rfl | 3, _, 3, _ => rfl

theorem mvHi_get (j t : Nat) (hj : 1 ≤ j ∧ j ≤ 3) (ht : t < 4) (lo hi : L4) :
    (mvHi j lo hi).get t = if decide (t < j) then -lo.get (srcL j t) else hi.get (srcL j t) :=
  mvLo_get j t hj ht hi lo

theorem srcL_lt (j t : Nat) : srcL j t < 4 := Nat.mod_lt _ (by decide)

theorem lane_rot' (neg : Bool) (lo hi llo lhi : Int) (D : Nat) (L F m e dlo dhi : Int)
    (hF : lo ≤ F ∧ F ≤ hi) (hm : (8380417 : Int) ∣ F + 72057594037927936 * m) (hL : LamOK llo lhi L F)
    (hred : (72057594037927936 : Int) ∣ (D : Int) - (if neg then -L else L) - e) (he : dlo ≤ e ∧ e ≤ dhi) :
    ∃ F' : Int, DigOK (if neg then -hi else lo) (if neg then -lo else hi) dlo dhi D F' e (if neg then -m else m) ∧
      LamOK (if neg then -lhi else llo) (if neg then -llo else lhi) (if neg then -L else L) F' :=
  ⟨_, lane_rot neg lo hi llo lhi D L F m e dlo dhi hF hm hL hred he⟩

theorem dg_red4 (U : Nat) (hU : U < NP) (L lo hi : L4) (hc : (NP : Int) ∣ lsum L - U)
    (hb : ∀ t, t < 4 → -1099511627776 ≤ lo.get t ∧ hi.get t ≤ 1099511627776)
    (hL : ∀ t, t < 4 → lo.get t * 72057594037927936 ≤ L.get t ∧ L.get t ≤ hi.get t * 72057594037927936) :
    ∀ t, t < 4 → ∃ e : Int, (carLo lo hi).get t ≤ e ∧ e ≤ (carHi lo hi).get t ∧
      (72057594037927936 : Int) ∣ (dg t U : Int) - L.get t - e := by
  obtain ⟨e0, e1, e2, e3, r0, r1, r2, r3, x0, x1, x2, x3⟩ := dg_red U hU L.x0 L.x1 L.x2 L.x3 hc lo.x0 hi.x0 lo.x1 hi.x1
    lo.x2 hi.x2 lo.x3 hi.x3
    ⟨(hb 0 (by decide)).1, (hb 0 (by decide)).2, (hb 1 (by decide)).1, (hb 1 (by decide)).2,
      (hb 2 (by decide)).1, (hb 2 (by decide)).2, (hb 3 (by decide)).1, (hb 3 (by decide)).2⟩
    (hL 0 (by decide)) (hL 1 (by decide)) (hL 2 (by decide)) (hL 3 (by decide))
  intro t ht
  match t, ht with
  | 0, _ => exact ⟨e0, r0.1, r0.2, x0⟩
  | 1, _ => exact ⟨e1, r1.1, r1.2, x1⟩
  | 2, _ => exact ⟨e2, r2.1, r2.2, x2⟩
  | 3, _ => exact ⟨e3, r3.1, r3.2, x3⟩

theorem dvd_sub_mod (a n : Nat) : (n : Int) ∣ (a : Int) - ((a % n : Nat) : Int) := by
  rw [Int.natCast_emod, Int.emod_def]; exact ⟨(a : Int) / n, by omega⟩

theorem rel_rot (A : AbsV) (U : Nat) (m : L4) (j : Nat) (hj : 1 ≤ j ∧ j ≤ 3) (hok : rotOK A = true)
    (h : Rel A U m) : Rel (A.rot j) (wmulmod (Zc j) U NP) (rotL j m) := by
  simp only [rotOK, Bool.and_eq_true, decide_eq_true_eq, List.all_cons, List.all_nil, Bool.and_true] at hok
  obtain ⟨⟨⟨hlam, hilo⟩, hihi⟩, ⟨b0, b1, b2, b3, b4, b5, b6, b7⟩⟩ := hok
  obtain ⟨hU, V, Λ, hg, hl⟩ := h
  obtain ⟨g1, g2, g3, g4⟩ := hg hlam
  have hVU : V = U := by
    have : (0 : Int) ≤ V := Int.le_trans (Int.mul_nonneg hilo (by decide)) g1
    simp only [Wd, NP] at *; omega
  subst hVU
  rw [wmulmod_eq]
  have hR : Zc j * U % NP < NP := Nat.mod_lt _ (by decide)
  have hc : (NP : Int) ∣ lsum (rotL j Λ) - ((Zc j * U % NP : Nat) : Int) := by
    have e1 : lsum (rotL j Λ) - ((Zc j * U % NP : Nat) : Int) =
        -((2 ^ (56 * j) : Int) * lsum Λ - lsum (rotL j Λ)) + (2 ^ (56 * j) : Int) * (lsum Λ - U) +
          ((Zc j : Int) * U - ((Zc j * U % NP : Nat) : Int)) := by
      rw [Zc_eq j hj]; simp only [Int.mul_sub]; omega
    rw [e1]
    refine Int.dvd_add (Int.dvd_add (Int.dvd_neg.mpr (rot_cong j hj Λ)) (Int.dvd_mul_of_dvd_right ?_)) ?_
    · have : lsum Λ - (U : Int) = -((U : Int) - lsum Λ) := by omega
      rw [this]; exact Int.dvd_neg.mpr g4
    · rw [← Int.natCast_mul]; exact dvd_sub_mod _ _
  have red := dg_red4 _ hR (rotL j Λ) (mvLo j A.llo A.lhi) (mvHi j A.llo A.lhi) hc ?_ ?_
  · refine ⟨Nat.lt_trans hR (by decide), ((Zc j * U % NP : Nat) : Int), rotL j Λ,
      fun _ => ⟨by simp only [AbsV.rot, Int.zero_mul]; exact Int.natCast_nonneg _, ?_, ⟨0, by omega⟩, ?_⟩, ?_⟩
    · simp only [AbsV.rot, Int.one_mul]; exact Int.le_of_lt (Int.ofNat_lt.mpr hR)
    · have : lsum (rotL j Λ) - ((Zc j * U % NP : Nat) : Int) = -(((Zc j * U % NP : Nat) : Int) - lsum (rotL j Λ)) := by
        omega
      rw [← Int.dvd_neg, ← this]; exact hc
    intro t ht
    obtain ⟨F, d, hd, hL⟩ := hl (srcL j t) (srcL_lt j t)
    obtain ⟨e, he1, he2, he3⟩ := red t ht
    obtain ⟨a1, a2, _, _, _, a6⟩ := hd
    have hL' := hL hlam
    rw [rotL_get j t hj ht] at he3
    obtain ⟨F', h1, h2⟩ := lane_rot' (decide (t < j)) _ _ _ _ _ _ _ _ e _ _ ⟨a1, a2⟩ a6 hL' he3 ⟨he1, he2⟩
    refine ⟨F', e, ?_, fun _ => ?_⟩
    · simp only [AbsV.rot, mvLo_get j t hj ht, mvHi_get j t hj ht, rotL_get j t hj ht]
      by_cases hlt : t < j <;> simp [hlt] at h1 ⊢ <;> exact h1
    · simp only [AbsV.rot, mvLo_get j t hj ht, mvHi_get j t hj ht, rotL_get j t hj ht]
      by_cases hlt : t < j <;> simp [hlt] at h2 ⊢ <;> exact h2
  · intro t ht
    have hs := srcL_lt j t
    rw [mvLo_get j t hj ht, mvHi_get j t hj ht]
    match srcL j t, hs with
    | 0, _ => by_cases hlt : t < j <;> simp [hlt, L4.get] <;> omega
    | 1, _ => by_cases hlt : t < j <;> simp [hlt, L4.get] <;> omega
    | 2, _ => by_cases hlt : t < j <;> simp [hlt, L4.get] <;> omega
    | 3, _ => by_cases hlt : t < j <;> simp [hlt, L4.get] <;> omega
  · intro t ht
    obtain ⟨F, d, _, hL⟩ := hl (srcL j t) (srcL_lt j t)
    obtain ⟨l1, l2, _⟩ := hL hlam
    rw [mvLo_get j t hj ht, mvHi_get j t hj ht, rotL_get j t hj ht]
    by_cases hlt : t < j <;> simp [hlt] <;> omega

end L16c
