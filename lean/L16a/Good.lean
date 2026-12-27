/- SPDX-License-Identifier: MIT -/
import L16a.Abs

set_option autoImplicit false

/-! # Abstract intervals of deferred sums and their soundness (ADD, SUB, constants) -/

namespace L16a

def sumB (s : Nat → Int) : Int := s 0 + s 1 * (B : Int) + s 2 * (B : Int) ^ 2 + s 3 * (B : Int) ^ 3

/-- The intervals of a deferred sum (`smath.Sum`): F in [lo, hi], carried units d in [dlo, dhi], formal
lane sums s in [llo B, lhi B], the integer in [ilo NP, ihi NP]; `rot`: the integer is congruent to
Σ s_t B^t modulo 2^224 + 1 (no lane bias added), so that it may be rotated. -/
structure Abs where
  lo : Nat → Int
  hi : Nat → Int
  dlo : Nat → Int
  dhi : Nat → Int
  llo : Nat → Int
  lhi : Nat → Int
  ilo : Int
  ihi : Int
  rot : Bool

structure Rep (A : Abs) (W : Nat) (σ : Nat → Int) (X : Int) (s F d : Nat → Int) : Prop where
  hW : (W : Int) = X % (W256 : Int)
  hilo : A.ilo * (NP : Int) ≤ X
  hihi : X ≤ A.ihi * (NP : Int)
  hrot : A.rot = true → (X - sumB s) % (NP : Int) = 0
  hsF : ∀ t, t < 4 → (s t * (q : Int) - F t) % (B : Int) = 0
  hlane : ∀ t, t < 4 → (laneI W t - s t - d t) % (B : Int) = 0
  hFσ : ∀ t, t < 4 → (F t + (B : Int) * σ t) % (q : Int) = 0
  hF : ∀ t, t < 4 → A.lo t ≤ F t ∧ F t ≤ A.hi t
  hd : ∀ t, t < 4 → A.dlo t ≤ d t ∧ d t ≤ A.dhi t
  hs : ∀ t, t < 4 → A.llo t * (B : Int) ≤ s t ∧ s t ≤ A.lhi t * (B : Int)

/-- W is a deferred sum with intervals A whose S-value (lanes mod q) is σ. -/
def Good (A : Abs) (W : Nat) (σ : Nat → Int) : Prop := ∃ X s F d, Rep A W σ X s F d

theorem Bi : (B : Int) = 72057594037927936 := rfl
theorem qi : (q : Int) = 8380417 := rfl
theorem NPi : (NP : Int) = 26959946667150639794667015087019630673637144422540572481103610249217 := rfl
theorem Wi : (W256 : Int) = 115792089237316195423570985008687907853269984665640564039457584007913129639936 := rfl

theorem B1n : B ^ 1 = 72057594037927936 := rfl
theorem B2n : B ^ 2 = 5192296858534827628530496329220096 := rfl
theorem B3n : B ^ 3 = 374144419156711147060143317175368453031918731001856 := rfl
theorem B0n : B ^ 0 = 1 := rfl
theorem ONESn : ONES = 374144419156711152252440175710196153620009098149889 := rfl
theorem NPn : NP = 26959946667150639794667015087019630673637144422540572481103610249217 := rfl

theorem sumB_add (s1 s2 : Nat → Int) : sumB (fun t => s1 t + s2 t) = sumB s1 + sumB s2 := by
  unfold sumB; simp only [Int.add_mul]; omega

theorem sumB_sub (s1 s2 : Nat → Int) : sumB (fun t => s1 t - s2 t) = sumB s1 - sumB s2 := by
  unfold sumB; simp only [Int.sub_mul]; omega

/-! ## ADD -/

def addA (A C : Abs) : Abs :=
  ⟨fun t => A.lo t + C.lo t, fun t => A.hi t + C.hi t, fun t => A.dlo t + C.dlo t, fun t => A.dhi t + C.dhi t + 1,
   fun t => A.llo t + C.llo t, fun t => A.lhi t + C.lhi t, A.ilo + C.ilo, A.ihi + C.ihi, A.rot && C.rot⟩

theorem add256_cast (W1 W2 : Nat) (X1 X2 : Int) (h1 : (W1 : Int) = X1 % (W256 : Int)) (h2 : (W2 : Int) = X2 % (W256 : Int)) :
    ((add256 W1 W2 : Nat) : Int) = (X1 + X2) % (W256 : Int) := by
  unfold add256; rw [Int.natCast_emod, Int.natCast_add, h1, h2, Wi]; omega

theorem good_add (A C : Abs) (W1 W2 : Nat) (σ1 σ2 : Nat → Int) (h1 : Good A W1 σ1) (h2 : Good C W2 σ2) :
    Good (addA A C) (add256 W1 W2) (fun t => σ1 t + σ2 t) := by
  obtain ⟨X1, s1, F1, d1, r1⟩ := h1
  obtain ⟨X2, s2, F2, d2, r2⟩ := h2
  let c : Nat → Int := fun t => if h : t < 4 then Classical.choose (lane_add W1 W2 t h) else 0
  have hc : ∀ t (h : t < 4), 0 ≤ c t ∧ c t ≤ 1 ∧
      (laneI ((W1 + W2) % W256) t - laneI W1 t - laneI W2 t - c t) % (B : Int) = 0 := by
    intro t h; simp only [c, dif_pos h]; exact Classical.choose_spec (lane_add W1 W2 t h)
  refine ⟨X1 + X2, fun t => s1 t + s2 t, fun t => F1 t + F2 t, fun t => d1 t + d2 t + c t, ?_, ?_, ?_, ?_, ?_, ?_, ?_, ?_, ?_, ?_⟩
  · exact add256_cast W1 W2 X1 X2 r1.hW r2.hW
  · have := r1.hilo; have := r2.hilo; simp only [addA]; rw [Int.add_mul]; omega
  · have := r1.hihi; have := r2.hihi; simp only [addA]; rw [Int.add_mul]; omega
  · intro h; simp only [addA, Bool.and_eq_true] at h
    have a := r1.hrot h.1; have b := r2.hrot h.2; rw [sumB_add]; rw [NPi] at *; omega
  · intro t ht; have a := r1.hsF t ht; have b := r2.hsF t ht; rw [Bi, qi] at *; omega
  · intro t ht; have a := r1.hlane t ht; have b := r2.hlane t ht; have e := (hc t ht).2.2
    unfold add256; rw [Bi] at *; omega
  · intro t ht; have a := r1.hFσ t ht; have b := r2.hFσ t ht; rw [Bi, qi] at *; omega
  · intro t ht; have a := r1.hF t ht; have b := r2.hF t ht; simp only [addA]; omega
  · intro t ht; have a := r1.hd t ht; have b := r2.hd t ht; have e := hc t ht; simp only [addA]; omega
  · intro t ht; have a := r1.hs t ht; have b := r2.hs t ht; simp only [addA]; rw [Int.add_mul, Int.add_mul]; omega

/-! ## SUB -/

def subA (A C : Abs) : Abs :=
  ⟨fun t => A.lo t - C.hi t, fun t => A.hi t - C.lo t, fun t => A.dlo t - C.dhi t - 1, fun t => A.dhi t - C.dlo t,
   fun t => A.llo t - C.lhi t, fun t => A.lhi t - C.llo t, A.ilo - C.ihi, A.ihi - C.ilo, A.rot && C.rot⟩

theorem sub256_cast (W1 W2 : Nat) (X1 X2 : Int) (h1 : (W1 : Int) = X1 % (W256 : Int)) (h2 : (W2 : Int) = X2 % (W256 : Int)) :
    ((sub256 W1 W2 : Nat) : Int) = (X1 - X2) % (W256 : Int) := by
  have hl : W2 % W256 < W256 := Nat.mod_lt _ (by decide)
  unfold sub256
  rw [Int.natCast_emod, Int.natCast_add, Int.natCast_sub (Nat.le_of_lt hl), Int.natCast_emod, h1, h2, Wi]; omega

theorem good_sub (A C : Abs) (W1 W2 : Nat) (σ1 σ2 : Nat → Int) (h1 : Good A W1 σ1) (h2 : Good C W2 σ2) :
    Good (subA A C) (sub256 W1 W2) (fun t => σ1 t - σ2 t) := by
  obtain ⟨X1, s1, F1, d1, r1⟩ := h1
  obtain ⟨X2, s2, F2, d2, r2⟩ := h2
  let c : Nat → Int := fun t => if h : t < 4 then Classical.choose (lane_sub W1 W2 t h) else 0
  have hc : ∀ t (h : t < 4), 0 ≤ c t ∧ c t ≤ 1 ∧
      (laneI (sub256 W1 W2) t - laneI W1 t + laneI W2 t + c t) % (B : Int) = 0 := by
    intro t h; simp only [c, dif_pos h]; exact Classical.choose_spec (lane_sub W1 W2 t h)
  refine ⟨X1 - X2, fun t => s1 t - s2 t, fun t => F1 t - F2 t, fun t => d1 t - d2 t - c t, ?_, ?_, ?_, ?_, ?_, ?_, ?_, ?_, ?_, ?_⟩
  · exact sub256_cast W1 W2 X1 X2 r1.hW r2.hW
  · have := r1.hilo; have := r2.hihi; simp only [subA]; rw [Int.sub_mul]; omega
  · have := r1.hihi; have := r2.hilo; simp only [subA]; rw [Int.sub_mul]; omega
  · intro h; simp only [subA, Bool.and_eq_true] at h
    have a := r1.hrot h.1; have b := r2.hrot h.2; rw [sumB_sub]; rw [NPi] at *; omega
  · intro t ht; have a := r1.hsF t ht; have b := r2.hsF t ht; rw [Bi, qi] at *; omega
  · intro t ht; have a := r1.hlane t ht; have b := r2.hlane t ht; have e := (hc t ht).2.2
    rw [Bi] at *; omega
  · intro t ht; have a := r1.hFσ t ht; have b := r2.hFσ t ht; rw [Bi, qi] at *; omega
  · intro t ht; have a := r1.hF t ht; have b := r2.hF t ht; simp only [subA]; omega
  · intro t ht; have a := r1.hd t ht; have b := r2.hd t ht; have e := hc t ht; simp only [subA]; omega
  · intro t ht; have a := r1.hs t ht; have b := r2.hs t ht; simp only [subA]; rw [Int.sub_mul, Int.sub_mul]; omega

/-! ## Constants: the lane bias K·ONES and the lift c·(2^224 + 1) -/

def kA (K : Int) : Abs := ⟨fun _ => 0, fun _ => 0, fun _ => K, fun _ => K, fun _ => 0, fun _ => 0, 0, 1, false⟩

theorem divB (a b : Nat) (ha : a < B) : (a + B * b) / B = b := by
  rw [Nat.add_mul_div_left _ _ B_pos, Nat.div_eq_of_lt ha, Nat.zero_add]

theorem modB (a b : Nat) (ha : a < B) : (a + B * b) % B = a := by
  rw [Nat.add_mul_mod_self_left, Nat.mod_eq_of_lt ha]

/-- The lanes of a word given by its lanes. -/
theorem lane_of (a0 a1 a2 a3 a4 : Nat) (h0 : a0 < B) (h1 : a1 < B) (h2 : a2 < B) (h3 : a3 < B) (t : Nat) (ht : t < 4) :
    laneI (a0 + B * (a1 + B * (a2 + B * (a3 + B * a4)))) t = ([a0, a1, a2, a3].getD t 0 : Nat) := by
  unfold laneI
  have : t = 0 ∨ t = 1 ∨ t = 2 ∨ t = 3 := by omega
  rcases this with rfl | rfl | rfl | rfl
  · rw [B0n, Nat.div_one, modB _ _ h0]; rfl
  · rw [B1n, ← B_eq, divB _ _ h0, modB _ _ h1]; rfl
  · rw [show B ^ 2 = B * B from Nat.pow_two B, ← Nat.div_div_eq_div_mul, divB _ _ h0, divB _ _ h1, modB _ _ h2]; rfl
  · rw [show B ^ 3 = B * B * B by rw [Nat.pow_succ, Nat.pow_two], ← Nat.div_div_eq_div_mul, ← Nat.div_div_eq_div_mul,
      divB _ _ h0, divB _ _ h1, divB _ _ h2, modB _ _ h3]; rfl

theorem lane_KONES (K t : Nat) (hK : K < B) (ht : t < 4) : laneI (K * ONES) t = K := by
  have e : K * ONES = K + B * (K + B * (K + B * (K + B * 0))) := by
    unfold ONES; simp only [Nat.mul_zero, Nat.add_zero, Nat.mul_add, Nat.mul_one, Nat.pow_succ, Nat.pow_zero, Nat.one_mul]
    simp only [Nat.add_assoc, Nat.mul_assoc]; simp only [Nat.mul_comm K]; simp only [Nat.mul_assoc]
  rw [e, lane_of _ _ _ _ _ hK hK hK hK t ht]
  have : t = 0 ∨ t = 1 ∨ t = 2 ∨ t = 3 := by omega
  rcases this with rfl | rfl | rfl | rfl <;> rfl

theorem good_constK (K : Nat) (hK : K < B) : Good (kA K) (K * ONES) (fun _ => 0) := by
  have hlt : K * ONES < NP := by unfold ONES NP; rw [B_eq] at *; omega
  refine ⟨(K * ONES : Nat), fun _ => 0, fun _ => 0, fun _ => (K : Int), ?_, ?_, ?_, ?_, ?_, ?_, ?_, ?_, ?_, ?_⟩
  · rw [Int.emod_eq_of_lt (Int.natCast_nonneg _) (by rw [Wi]; unfold NP at hlt; omega)]
  · simp only [kA]; omega
  · simp only [kA]; rw [NPi]; unfold NP at hlt; omega
  · intro h; simp [kA] at h
  · intro t _; simp
  · intro t ht; rw [lane_KONES K t hK ht]; simp
  · intro t _; simp
  · intro t _; simp [kA]
  · intro t _; simp [kA]
  · intro t _; simp [kA]

def npA (c : Int) : Abs :=
  ⟨fun _ => 0, fun _ => 0, fun t => if t = 0 then c else 0, fun t => if t = 0 then c else 0, fun _ => 0, fun _ => 0,
   c, c, true⟩

theorem lane_cNP (c t : Nat) (hc : c < 2 ^ 20) (ht : t < 4) : laneI (c * NP) t = if t = 0 then (c : Int) else 0 := by
  have hcB : c < B := by rw [B_eq]; omega
  have e : c * NP = c + B * (0 + B * (0 + B * (0 + B * c))) := by
    unfold NP; rw [show 2 ^ 224 = B * (B * (B * B)) by rw [B_eq]]
    simp only [Nat.zero_add, Nat.mul_add, Nat.mul_one]; rw [Nat.add_comm]; simp only [Nat.mul_comm c]; simp only [Nat.mul_assoc]
  rw [e, lane_of _ _ _ _ _ hcB B_pos B_pos B_pos t ht]
  have : t = 0 ∨ t = 1 ∨ t = 2 ∨ t = 3 := by omega
  rcases this with rfl | rfl | rfl | rfl <;> rfl

theorem good_constNP (c : Nat) (hc : c < 2 ^ 20) : Good (npA c) (c * NP) (fun _ => 0) := by
  have hlt : c * NP < W256 := by unfold NP W256; omega
  refine ⟨(c * NP : Nat), fun _ => 0, fun _ => 0, fun t => if t = 0 then (c : Int) else 0, ?_, ?_, ?_, ?_, ?_, ?_, ?_, ?_, ?_, ?_⟩
  · rw [Int.emod_eq_of_lt (Int.natCast_nonneg _) (by rw [Wi]; unfold W256 at hlt; omega)]
  · simp only [npA]; rw [Int.natCast_mul]; exact Int.le_refl _
  · simp only [npA]; rw [Int.natCast_mul]; exact Int.le_refl _
  · intro _; unfold sumB; simp only [Int.zero_mul, Int.add_zero, Int.sub_zero]; rw [Int.natCast_mul]
    exact Int.mul_emod_left _ _
  · intro t _; simp
  · intro t ht; rw [lane_cNP c t hc ht]; split <;> simp
  · intro t _; simp
  · intro t _; simp [npA]
  · intro t _; simp only [npA]; split <;> omega
  · intro t _; simp [npA]

end L16a
