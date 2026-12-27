/- SPDX-License-Identifier: MIT -/
import L16a.Pipeline

set_option autoImplicit false

/-!
# The extraction of the inverse kernel (`inv.extract`): the half-step index of Decompose from the
# product that is not reduced

N_v = MULMOD(y_v, UT k) is a good deferred sum whose S-value is invWord. After + DELTA, every lane has
G = F + d q in [-2^56/88 + 127 q, 0): the lane L satisfies L q = G + 2^56 r with r = σ mod q (r = q for
σ ≡ 0), and ⌊88 ⌊L / 128⌋ 128 / 2^56⌋ is the half-step index of r.
-/

namespace L16a

theorem floor_eq (x T : Nat) (h1 : T * 72057594037927936 ≤ x) (h2 : x < (T + 1) * 72057594037927936) :
    x / 72057594037927936 = T := by
  rw [Nat.div_eq_iff (by decide)]; constructor <;> omega

/-- One lane: `inv.extract` reads the half-step index of the residue. -/
theorem extract_core (L : Nat) (hL : L < B) (G σ : Int) (h1 : ((L : Int) * q - G) % (B : Int) = 0)
    (h2 : -(B : Int) ≤ 88 * (G - 127 * (q : Int))) (h3 : G < 0) (h4 : (G + (B : Int) * σ) % (q : Int) = 0) :
    L / 2 ^ 7 * 2 ^ 7 * 88 / B = halfStep (σ % (q : Int)).toNat := by
  obtain ⟨m, hm⟩ := Int.dvd_of_emod_eq_zero h1
  have hmσ : (m - σ) % (q : Int) = 0 := by
    apply binv_cancel
    have : (B : Int) * m - (B : Int) * σ = (L : Int) * q - (G + (B : Int) * σ) := by rw [← hm]; omega
    rw [this, Int.sub_emod, Int.mul_emod_left, h4]; rfl
  rw [Bi] at hm h2; rw [qi] at hm h2 hmσ
  rw [B_eq] at hL
  have hm1 : 1 ≤ m ∧ m ≤ 8380417 := by omega
  have hr : 0 ≤ σ % 8380417 ∧ σ % 8380417 < 8380417 := ⟨Int.emod_nonneg _ (by decide), Int.emod_lt_of_pos _ (by decide)⟩
  have hmr : (σ % 8380417 = 0 ∧ m = 8380417) ∨ (σ % 8380417 ≠ 0 ∧ m = σ % 8380417) := by omega
  have hL' : L - 127 ≤ L / 2 ^ 7 * 2 ^ 7 ∧ L / 2 ^ 7 * 2 ^ 7 ≤ L := by omega
  generalize L / 2 ^ 7 * 2 ^ 7 = L' at hL' ⊢
  unfold halfStep GAMMA2; rw [B_eq, show (q : Int) = 8380417 from rfl]; unfold q
  rcases hmr with ⟨h0, hm0⟩ | ⟨h0, hm0⟩
  · rw [h0]; simp only [Int.toNat_zero, if_pos]
    subst hm0
    apply floor_eq <;> omega
  · rw [if_neg (by omega)]
    rw [show (8380417 - 1) / 88 = 95232 from rfl]
    generalize hT : ((σ % 8380417).toNat - 1) / 95232 = T
    have hT1 : 95232 * T + 1 ≤ m ∧ m ≤ 95232 * T + 95232 := by omega
    have hT2 : T ≤ 87 := by omega
    apply floor_eq <;> omega

/-- The constant DELTA as a deferred sum (lanes δ_t + 2^56, no carry between them). -/
def deltaV : Nat → Int := fun t => [-8338443, -21513019, -35117322, -45522590].getD t 0

def deltaA : Abs := ⟨fun _ => 0, fun _ => 0, deltaV, deltaV, fun _ => 0, fun _ => 0, 0, 1, false⟩

theorem delta_lanes : ∀ t, t < 4 → laneI DELTA t = deltaV t + (B : Int) := by decide +kernel

theorem good_delta : Good deltaA DELTA (fun _ => 0) := by
  refine ⟨(DELTA : Int), fun _ => 0, fun _ => 0, deltaV, ?_, ?_, ?_, ?_, ?_, ?_, ?_, ?_, ?_, ?_⟩
  · rw [Int.emod_eq_of_lt (Int.natCast_nonneg _) (by unfold DELTA; rw [Wi]; omega)]
  · simp only [deltaA]; omega
  · simp only [deltaA]; rw [NPi]; unfold DELTA; omega
  · intro h; simp [deltaA] at h
  · intro t _; simp
  · intro t ht; rw [delta_lanes t ht, show deltaV t + (B : Int) - (fun _ => (0 : Int)) t - deltaV t = B by simp only []; omega]
    exact Int.emod_self
  · intro t _; simp
  · intro t _; simp [deltaA]
  · intro t _; simp only [deltaA]; omega
  · intro t _; simp [deltaA]

/-- The untwist element Y^-k. -/
def utEl (k : Nat) : Elt := rhoI (-((8 * k : Nat) : Int))

def extA (k : Nat) : Abs := addA (prodA ((0 : Nat) : Int) ((q - 1 : Nat) : Int) (fun j => (plantB (utEl k j) : Int))) deltaA

/-- The window of the extraction: G < 0 and 88 (G - 127 q) ≥ -2^56 on every lane. -/
def extB (A : Abs) : Bool :=
  (List.range 4).all fun t => decide (A.hi t + A.dhi t * (q : Int) < 0) &&
    decide (-(B : Int) ≤ 88 * (A.lo t + A.dlo t * (q : Int) - 127 * (q : Int)))

theorem ext_ok : ∀ k, k < 8 → extB (extA k) = true := by decide +kernel

theorem mulmod_ut (r : Elt) (k : Nat) : mulmod (B * word r) (UT k) = mulmod (word r) (plantWord (utEl k)) := by
  unfold mulmod UT utEl; rw [Nat.mul_comm B]
  exact mulmod_unit _ _ _ _ binv_inv

theorem smul_red (a b : Elt) (t : Nat) (ht : t < 4) :
    red (smulZ (fun u => (a u : Int)) (fun u => (b u : Int))) t = smul a b t := by
  unfold red smul; rw [smulI_Z a b t ht]

/-- **The extraction reads the half-step index of the coefficients of invWord**: lane t of word v. -/
theorem extract_spec (d : Nat → Elt) (hd : ∀ idx t, t < 4 → d idx t < q) (v t : Nat) (hv : v < 64) (ht : t < 4) :
    extractLane (invN (fun idx => B * word (d idx)) v) t = halfStep (invWord d v t) := by
  have hG := good_add _ _ _ _ _ _
    (good_prod (invPre d v) 0 (q - 1) (fun u _ => ⟨Nat.zero_le _, by have := ssum_lt 8 (fun n0 => smul (smul
      (d (n0 + 8 * (v % 8))) (invTw (v % 8) n0)) (rhoI (-((64 * n0 * (v / 8) : Nat) : Int)))) u; unfold invPre; omega⟩)
      (by decide) (utEl (v / 8))) good_delta
  obtain ⟨X, s, F, dd, r⟩ := hG
  have hw : ∀ t, t < 4 → (extA (v / 8)).hi t + (extA (v / 8)).dhi t * (q : Int) < 0 ∧
      -(B : Int) ≤ 88 * ((extA (v / 8)).lo t + (extA (v / 8)).dlo t * (q : Int) - 127 * (q : Int)) := by
    have := ext_ok (v / 8) (by omega)
    unfold extB at this
    simp only [Bool.and_eq_true, decide_eq_true_eq, List.all_eq_true, List.mem_range] at this
    exact this
  have e1 : invN (fun idx => B * word (d idx)) v = mulmod (word (invPre d v)) (plantWord (utEl (v / 8))) := by
    unfold invN; rw [invY_spec d hd v hv, mulmod_ut]
  unfold extractLane
  rw [e1]
  have ex := extract_core (lane ((mulmod (word (invPre d v)) (plantWord (utEl (v / 8))) + DELTA) % W256) t)
    (Nat.mod_lt _ B_pos) (F t + dd t * (q : Int)) (smulZ (fun u => (invPre d v u : Int)) (fun u => (utEl (v / 8) u : Int)) t + 0)
    ?_ ?_ ?_ ?_
  · rw [ex]; unfold invWord
    have := smul_red (invPre d v) (rhoI (-((8 * (v / 8) : Nat) : Int))) t ht
    unfold red at this; unfold utEl; rw [Int.add_zero, this]
  · have a := r.hlane t ht; have b := r.hsF t ht; unfold laneI add256 at a; unfold lane
    rw [Bi, qi] at *; omega
  · have a := (r.hF t ht).1; have b := (r.hd t ht).1; have c := (hw t ht).2
    simp only [extA] at c; rw [qi] at c ⊢; omega
  · have a := (r.hF t ht).2; have b := (r.hd t ht).2; have c := (hw t ht).1
    simp only [extA] at c; rw [qi] at c ⊢; omega
  · have a := r.hFσ t ht; rw [qi, Bi] at *; omega

end L16a
