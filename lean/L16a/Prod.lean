/- SPDX-License-Identifier: MIT -/
import L16a.Phase
import L16a.SAlg

set_option autoImplicit false

/-!
# MULMOD by a Plantard multiplier word (`smath.Sum.element`)

x · c mod 2^224 + 1, c = plantWord a: lane t of the formal sum is s_t = Σ± x_i c_j (i + j = t plus,
i + j = t + 4 minus), with s_t q ≡ F_t = Σ± x_i b_j (mod 2^56) and F_t ≡ -2^56 σ_t (mod q),
σ_t = Σ± x_i a_j: the negacyclic product of x and a.
-/

namespace L16a

/-- The products with a plus sign in lane t (i + j = t). -/
def posP (f g : Nat → Int) : Nat → Int
  | 0 => f 0 * g 0
  | 1 => f 0 * g 1 + f 1 * g 0
  | 2 => f 0 * g 2 + f 1 * g 1 + f 2 * g 0
  | _ => f 0 * g 3 + f 1 * g 2 + f 2 * g 1 + f 3 * g 0

/-- The products with a minus sign in lane t (i + j = t + 4). -/
def negP (f g : Nat → Int) : Nat → Int
  | 0 => f 1 * g 3 + f 2 * g 2 + f 3 * g 1
  | 1 => f 2 * g 3 + f 3 * g 2
  | 2 => f 3 * g 3
  | _ => 0

/-- The negacyclic product on integer lanes. -/
def smulZ (f g : Nat → Int) (t : Nat) : Int := posP f g t - negP f g t

theorem t4 (t : Nat) (ht : t < 4) : t = 0 ∨ t = 1 ∨ t = 2 ∨ t = 3 := by omega

theorem smulI_Z (a b : Elt) (t : Nat) (ht : t < 4) : smulI a b t = smulZ (fun i => a i) (fun j => b j) t := by
  obtain ⟨h0, h1, h2, h3⟩ := smulI_eq a b
  rcases t4 t ht with rfl | rfl | rfl | rfl <;> simp only [smulZ, posP, negP] <;> omega

theorem smulZ_dvd (m : Int) (f g : Nat → Int) (hg : ∀ j, j < 4 → m ∣ g j) (t : Nat) (ht : t < 4) : m ∣ smulZ f g t := by
  have g0 := hg 0 (by omega); have g1 := hg 1 (by omega); have g2 := hg 2 (by omega); have g3 := hg 3 (by omega)
  have D : ∀ i j, j < 4 → m ∣ f i * g j := fun i j hj => Int.dvd_trans (hg j hj) (Int.dvd_mul_left _ _)
  rcases t4 t ht with rfl | rfl | rfl | rfl <;> simp only [smulZ, posP, negP] <;>
    repeat (first | apply Int.dvd_sub | apply Int.dvd_add | exact D _ _ (by omega) | exact Int.dvd_zero _)

theorem smulZ_lin (f g h : Nat → Int) (u v : Int) (t : Nat) (ht : t < 4) :
    smulZ f g t * u + smulZ f h t * v = smulZ f (fun j => g j * u + h j * v) t := by
  rcases t4 t ht with rfl | rfl | rfl | rfl <;> simp only [smulZ, posP, negP] <;> grind

theorem posP_mono (f f' g g' : Nat → Int) (hf : ∀ i, i < 4 → 0 ≤ f i ∧ f i ≤ f' i) (hg : ∀ j, j < 4 → 0 ≤ g j ∧ g j ≤ g' j)
    (t : Nat) : posP f g t ≤ posP f' g' t := by
  have M : ∀ i j, i < 4 → j < 4 → f i * g j ≤ f' i * g' j := fun i j hi hj =>
    Int.mul_le_mul (hf i hi).2 (hg j hj).2 (hg j hj).1 (Int.le_trans (hf i hi).1 (hf i hi).2)
  match t with
  | 0 => simp only [posP]; exact M 0 0 (by omega) (by omega)
  | 1 => simp only [posP]; have := M 0 1 (by omega) (by omega); have := M 1 0 (by omega) (by omega); omega
  | 2 => simp only [posP]; have := M 0 2 (by omega) (by omega); have := M 1 1 (by omega) (by omega)
         have := M 2 0 (by omega) (by omega); omega
  | _ + 3 => simp only [posP]; have := M 0 3 (by omega) (by omega); have := M 1 2 (by omega) (by omega)
             have := M 2 1 (by omega) (by omega); have := M 3 0 (by omega) (by omega); omega

theorem negP_mono (f f' g g' : Nat → Int) (hf : ∀ i, i < 4 → 0 ≤ f i ∧ f i ≤ f' i) (hg : ∀ j, j < 4 → 0 ≤ g j ∧ g j ≤ g' j)
    (t : Nat) : negP f g t ≤ negP f' g' t := by
  have M : ∀ i j, i < 4 → j < 4 → f i * g j ≤ f' i * g' j := fun i j hi hj =>
    Int.mul_le_mul (hf i hi).2 (hg j hj).2 (hg j hj).1 (Int.le_trans (hf i hi).1 (hf i hi).2)
  match t with
  | 0 => simp only [negP]; have := M 1 3 (by omega) (by omega); have := M 2 2 (by omega) (by omega)
         have := M 3 1 (by omega) (by omega); omega
  | 1 => simp only [negP]; have := M 2 3 (by omega) (by omega); have := M 3 2 (by omega) (by omega); omega
  | 2 => simp only [negP]; exact M 3 3 (by omega) (by omega)
  | _ + 3 => simp only [negP]; omega

theorem posP_nonneg (f g : Nat → Int) (hf : ∀ i, i < 4 → 0 ≤ f i) (hg : ∀ j, j < 4 → 0 ≤ g j) (t : Nat) :
    0 ≤ posP f g t := by
  have := posP_mono (fun _ => 0) f (fun _ => 0) g (fun i hi => ⟨Int.le_refl 0, hf i hi⟩)
    (fun j hj => ⟨Int.le_refl 0, hg j hj⟩) t
  have e : posP (fun _ => 0) (fun _ => 0) t = 0 := by
    match t with
    | 0 => rfl
    | 1 => rfl
    | 2 => rfl
    | _ + 3 => rfl
  omega

theorem negP_nonneg (f g : Nat → Int) (hf : ∀ i, i < 4 → 0 ≤ f i) (hg : ∀ j, j < 4 → 0 ≤ g j) (t : Nat) :
    0 ≤ negP f g t := by
  have := negP_mono (fun _ => 0) f (fun _ => 0) g (fun i hi => ⟨Int.le_refl 0, hf i hi⟩)
    (fun j hj => ⟨Int.le_refl 0, hg j hj⟩) t
  have e : negP (fun _ => 0) (fun _ => 0) t = 0 := by
    match t with
    | 0 => rfl
    | 1 => rfl
    | 2 => rfl
    | _ + 3 => rfl
  omega

/-- `Sum._carries`. -/
def carLo (llo lhi : Nat → Int) (t : Nat) : Int := if t = 0 then -lhi 3 - 2 else llo (t - 1) - 2
def carHi (llo lhi : Nat → Int) (t : Nat) : Int := if t = 0 then -llo 3 + 2 else lhi (t - 1) + 2

/-- `Sum.element(xhi, bl, xlo)`: the intervals of a MULMOD product of lanes in [xlo, xhi] by the
multiplier word of an element whose Plantard fractions are bl. -/
def prodA (xlo xhi : Int) (bl : Nat → Int) : Abs :=
  let llo : Nat → Int := fun t => -((3 - t : Nat) : Int) * xhi
  let lhi : Nat → Int := fun t => ((t + 1 : Nat) : Int) * xhi
  ⟨fun t => posP (fun _ => xlo) bl t - negP (fun _ => xhi) bl t, fun t => posP (fun _ => xhi) bl t - negP (fun _ => xlo) bl t,
   carLo llo lhi, carHi llo lhi, llo, lhi, 0, 1, true⟩

theorem plant_sF (w : Nat) : ((plantC w : Int) * (q : Int) - (plantB w : Int)) % (B : Int) = 0 := by
  unfold plantC
  have : plantB w < q := Nat.mod_lt _ (by decide)
  generalize plantB w = y at *
  rw [Int.natCast_emod, Int.natCast_mul, Bi, qi]; unfold QINV; omega

theorem plant_Fσ (w : Nat) : ((plantB w : Int) + (B : Int) * (w : Int)) % (q : Int) = 0 := by
  unfold plantB; rw [Bi, qi]; unfold q; rw [B_eq]; omega

theorem plantC_lt (w : Nat) : plantC w < B := Nat.mod_lt _ B_pos
theorem plantB_lt (w : Nat) : plantB w < q := Nat.mod_lt _ (by decide)

theorem word_prod (x c : Nat → Int) :
    (x 0 + x 1 * (B : Int) + x 2 * (B : Int) ^ 2 + x 3 * (B : Int) ^ 3) *
      (c 0 + c 1 * (B : Int) + c 2 * (B : Int) ^ 2 + c 3 * (B : Int) ^ 3) - sumB (smulZ x c) =
    ((B : Int) ^ 4 + 1) * (x 1 * c 3 + x 2 * c 2 + x 3 * c 1 + (x 2 * c 3 + x 3 * c 2) * (B : Int) + x 3 * c 3 * (B : Int) ^ 2) := by
  unfold sumB smulZ posP negP
  generalize (B : Int) = b
  grind

theorem NP_int : (NP : Int) = (B : Int) ^ 4 + 1 := by rw [NPi, Bi]; rfl

theorem word_int (x : Elt) : ((word x : Nat) : Int) = (x 0 : Int) + (x 1 : Int) * (B : Int) + (x 2 : Int) * (B : Int) ^ 2 +
    (x 3 : Int) * (B : Int) ^ 3 := by
  unfold word; simp only [Int.natCast_add, Int.natCast_mul, Int.natCast_pow]

/-- **MULMOD of a word by a Plantard multiplier word is a good deferred sum** with the intervals of
`Sum.element`, its S-value the negacyclic product. -/
theorem good_prod (x : Elt) (xlo xhi : Nat) (hx : ∀ i, i < 4 → xlo ≤ x i ∧ x i ≤ xhi) (hxhi : xhi < 2 ^ 38) (a : Elt) :
    Good (prodA xlo xhi (fun j => (plantB (a j) : Int))) (mulmod (word x) (plantWord a))
      (smulZ (fun i => (x i : Int)) (fun j => (a j : Int))) := by
  let c : Nat → Int := fun j => (plantC (a j) : Int)
  let bb : Nat → Int := fun j => (plantB (a j) : Int)
  let s := smulZ (fun i => (x i : Int)) c
  have hW : mulmod (word x) (plantWord a) < NP := Nat.mod_lt _ (by decide)
  have hr : ((mulmod (word x) (plantWord a) : Nat) - sumB s) % (NP : Int) = 0 := by
    unfold mulmod
    rw [Int.natCast_emod, Int.natCast_mul, word_int, plantWord, word_int]
    have e := word_prod (fun i => (x i : Int)) c
    rw [← NP_int, NPi] at e; rw [NPi]
    simp only [c] at e
    simp only [s, c]
    generalize (_ : Int) * (_ : Int) = P at e ⊢
    omega
  have hsb : ∀ t, t < 4 → -((3 - t : Nat) : Int) * ((xhi : Int) * (B : Int)) ≤ s t ∧
      s t ≤ ((t + 1 : Nat) : Int) * ((xhi : Int) * (B : Int)) := by
    intro t ht
    have hxx : ∀ i, i < 4 → 0 ≤ (x i : Int) ∧ (x i : Int) ≤ (xhi : Int) := fun i hi => ⟨Int.natCast_nonneg _, by
      have := (hx i hi).2; omega⟩
    have hcc : ∀ j, j < 4 → 0 ≤ c j ∧ c j ≤ (B : Int) := fun j _ => ⟨Int.natCast_nonneg _, by
      have := plantC_lt (a j); simp only [c]; omega⟩
    have p1 := posP_mono _ _ _ _ hxx hcc t
    have n1 := negP_mono _ _ _ _ hxx hcc t
    have p0 := posP_nonneg (fun i => (x i : Int)) c (fun i hi => (hxx i hi).1) (fun j hj => (hcc j hj).1) t
    have n0 := negP_nonneg (fun i => (x i : Int)) c (fun i hi => (hxx i hi).1) (fun j hj => (hcc j hj).1) t
    simp only [s, smulZ]
    rcases t4 t ht with rfl | rfl | rfl | rfl <;> simp only [posP, negP] at p1 n1 p0 n0 ⊢ <;>
      simp only [show ((3 - 0 : Nat) : Int) = 3 from rfl, show ((3 - 1 : Nat) : Int) = 2 from rfl,
        show ((3 - 2 : Nat) : Int) = 1 from rfl, show ((3 - 3 : Nat) : Int) = 0 from rfl,
        show ((0 + 1 : Nat) : Int) = 1 from rfl, show ((1 + 1 : Nat) : Int) = 2 from rfl,
        show ((2 + 1 : Nat) : Int) = 3 from rfl, show ((3 + 1 : Nat) : Int) = 4 from rfl] <;>
      constructor <;> omega
  obtain ⟨d, hdl, hd0, hdt⟩ := carries (mulmod (word x) (plantWord a)) hW s
    (fun t => -((3 - t : Nat) : Int) * (xhi : Int)) (fun t => ((t + 1 : Nat) : Int) * (xhi : Int))
    (fun t ht => by rw [Int.mul_assoc, Int.mul_assoc]; exact hsb t ht)
    (fun t ht => by
      rcases t4 t ht with rfl | rfl | rfl | rfl <;>
      simp only [show ((3 - 0 : Nat) : Int) = 3 from rfl, show ((3 - 1 : Nat) : Int) = 2 from rfl,
        show ((3 - 2 : Nat) : Int) = 1 from rfl, show ((3 - 3 : Nat) : Int) = 0 from rfl,
        show ((0 + 1 : Nat) : Int) = 1 from rfl, show ((1 + 1 : Nat) : Int) = 2 from rfl,
        show ((2 + 1 : Nat) : Int) = 3 from rfl, show ((3 + 1 : Nat) : Int) = 4 from rfl] <;> omega)
    hr
  refine ⟨(mulmod (word x) (plantWord a) : Int), s, smulZ (fun i => (x i : Int)) bb, d, ?_, ?_, ?_, ?_, ?_, ?_, ?_, ?_, ?_, ?_⟩
  · have : mulmod (word x) (plantWord a) < W256 := Nat.lt_trans hW (by decide)
    rw [Int.emod_eq_of_lt (Int.natCast_nonneg _) (by omega)]
  · simp only [prodA]; omega
  · simp only [prodA]; have := hW; rw [NPi]; unfold NP at this; omega
  · intro _; exact hr
  · intro t ht
    have e := smulZ_lin (fun i => (x i : Int)) c bb (q : Int) (-1) t ht
    have dv := smulZ_dvd (B : Int) (fun i => (x i : Int)) (fun j => c j * (q : Int) + bb j * (-1))
      (fun j _ => by
        have h := plant_sF (a j)
        show (B : Int) ∣ (plantC (a j) : Int) * (q : Int) + (plantB (a j) : Int) * (-1)
        rw [Int.mul_neg, Int.mul_one, ← Int.sub_eq_add_neg]; exact Int.dvd_of_emod_eq_zero h) t ht
    show (smulZ (fun i => (x i : Int)) c t * (q : Int) - smulZ (fun i => (x i : Int)) bb t) % (B : Int) = 0
    rw [Int.sub_eq_add_neg, ← Int.mul_neg_one (smulZ _ bb t), e]
    exact Int.emod_eq_zero_of_dvd dv
  · intro t ht; exact hdl t ht
  · intro t ht
    have e := smulZ_lin (fun i => (x i : Int)) bb (fun j => (a j : Int)) 1 (B : Int) t ht
    have dv := smulZ_dvd (q : Int) (fun i => (x i : Int)) (fun j => bb j * 1 + (a j : Int) * (B : Int))
      (fun j _ => Int.dvd_of_emod_eq_zero (by have := plant_Fσ (a j); simp only [bb]; rw [Int.mul_one, Int.mul_comm]; exact this)) t ht
    rw [Int.mul_one] at e
    rw [Int.mul_comm (B : Int), e]; exact Int.emod_eq_zero_of_dvd dv
  · intro t ht
    have hxx : ∀ i, i < 4 → 0 ≤ (xlo : Int) ∧ (xlo : Int) ≤ (x i : Int) := fun i hi => ⟨Int.natCast_nonneg _, by
      have := (hx i hi).1; omega⟩
    have hxx' : ∀ i, i < 4 → 0 ≤ (x i : Int) ∧ (x i : Int) ≤ (xhi : Int) := fun i hi => ⟨Int.natCast_nonneg _, by
      have := (hx i hi).2; omega⟩
    have hbb : ∀ j, j < 4 → 0 ≤ bb j ∧ bb j ≤ bb j := fun j _ => ⟨Int.natCast_nonneg _, Int.le_refl _⟩
    have a1 := posP_mono _ _ _ _ hxx hbb t
    have a2 := negP_mono _ _ _ _ hxx hbb t
    have a3 := posP_mono _ _ _ _ hxx' hbb t
    have a4 := negP_mono _ _ _ _ hxx' hbb t
    simp only [bb] at a1 a2 a3 a4 ⊢
    simp only [prodA, smulZ]; constructor <;> omega
  · intro t ht
    have : t = 0 ∨ (1 ≤ t ∧ t < 4) := by omega
    rcases this with rfl | h
    · simp only [prodA, carLo, carHi, if_pos]; exact hd0
    · simp only [prodA, carLo, carHi, if_neg (show t ≠ 0 by omega)]; exact hdt t h.1 h.2
  · intro t ht; simp only [prodA]; rw [Int.mul_assoc, Int.mul_assoc]; exact hsb t ht

end L16a
