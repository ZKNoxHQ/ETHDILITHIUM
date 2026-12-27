import Standards.Fips204
import Standards.Pseudocode.Lemmas

/-! Algorithms 41 to 48 of FIPS 204 in closed form, without Mathlib. -/
namespace Standards.Fips204

/-- Algorithm 43 computes the formula of 2.3, and its result is a byte. -/
theorem BitRev8_eq : ∀ m : Fin 256, BitRev8 m < 256 ∧ BitRev8 m =
    let r (i : Nat) := (m.val.testBit i).toNat
    r 7 + 2 * r 6 + 4 * r 5 + 8 * r 4 + 16 * r 3 + 32 * r 2 + 64 * r 1 + 128 * r 0 := by decide +kernel

/-- Appendix B, laid out as printed. -/
def appendixB : List Nat := [
        0, 4808194, 3765607, 3761513, 5178923, 5496691, 5234739, 5178987,
  7778734, 3542485, 2682288, 2129892, 3764867, 7375178,  557458, 7159240,
  5010068, 4317364, 2663378, 6705802, 4855975, 7946292,  676590, 7044481,
  5152541, 1714295, 2453983, 1460718, 7737789, 4795319, 2815639, 2283733,
  3602218, 3182878, 2740543, 4793971, 5269599, 2101410, 3704823, 1159875,
   394148,  928749, 1095468, 4874037, 2071829, 4361428, 3241972, 2156050,
  3415069, 1759347, 7562881, 4805951, 3756790, 6444618, 6663429, 4430364,
  5483103, 3192354,  556856, 3870317, 2917338, 1853806, 3345963, 1858416,
  3073009, 1277625, 5744944, 3852015, 4183372, 5157610, 5258977, 8106357,
  2508980, 2028118, 1937570, 4564692, 2811291, 5396636, 7270901, 4158088,
  1528066,  482649, 1148858, 5418153, 7814814,  169688, 2462444, 5046034,
  4213992, 4892034, 1987814, 5183169, 1736313,  235407, 5130263, 3258457,
  5801164, 1787943, 5989328, 6125690, 3482206, 4197502, 7080401, 6018354,
  7062739, 2461387, 3035980,  621164, 3901472, 7153756, 2925816, 3374250,
  1356448, 5604662, 2683270, 5601629, 4912752, 2312838, 7727142, 7921254,
   348812, 8052569, 1011223, 6026202, 4561790, 6458164, 6143691, 1744507,
     1753, 6444997, 5720892, 6924527, 2660408, 6600190, 8321269, 2772600,
  1182243,   87208,  636927, 4415111, 4423672, 6084020, 5095502, 4663471,
  8352605,  822541, 1009365, 5926272, 6400920, 1596822, 4423473, 4620952,
  6695264, 4969849, 2678278, 4611469, 4829411,  635956, 8129971, 5925040,
  4234153, 6607829, 2192938, 6653329, 2387513, 4768667, 8111961, 5199961,
  3747250, 2296099, 1239911, 4541938, 3195676, 2642980, 1254190, 8368000,
  2998219,  141835, 8291116, 2513018, 7025525,  613238, 7070156, 6161950,
  7921677, 6458423, 4040196, 4908348, 2039144, 6500539, 7561656, 6201452,
  6757063, 2105286, 6006015, 6346610,  586241, 7200804,  527981, 5637006,
  6903432, 1994046, 2491325, 6987258,  507927, 7192532, 7655613, 6545891,
  5346675, 8041997, 2647994, 3009748, 5767564, 4148469,  749577, 4357667,
  3980599, 2569011, 6764887, 1723229, 1665318, 2028038, 1163598, 5011144,
  3994671, 8368538, 7009900, 3020393, 3363542,  214880,  545376, 7609976,
  3105558, 7277073,  508145, 7826699,  860144, 3430436,  140244, 6866265,
  6195333, 3123762, 2358373, 6187330, 5365997, 6663603, 2926054, 7987710,
  8077412, 3531229, 4405932, 4606686, 1900052, 7598542, 1054478, 7648983]

/-- The printed array has the values of 7.5 from entry 1 on. -/
theorem zetas_eq : appendixB.tail = zetas.toList.tail.map (·.val) := by decide +kernel

/-- Entry `x`, and 0 beyond the end. -/
def entry (f : Vector (Z q) 256) (x : Nat) : Z q := f[x]?.getD 0

theorem entry_eq (f : Vector (Z q) 256) (x : Nat) (h : x < 256) : entry f x = f[x] := by simp [entry, h]

theorem entry_set (f : Vector (Z q) 256) (j v h x) : entry (f.set j v h) x = if x = j then v else entry f x := by
  simp only [entry, Vector.getElem?_set]; grind

/-- The entries `x` and `x + len` in block `b` of `2 ⋅ len` entries are replaced by `lo b` and `hi b` of them. -/
def layer (len : Nat) (lo hi : Nat → Z q → Z q → Z q) (f : Vector (Z q) 256) : Vector (Z q) 256 :=
  .ofFn fun x => if x % (2 * len) < len then lo (x / (2 * len)) (entry f x) (entry f (x + len))
    else hi (x / (2 * len)) (entry f (x - len)) (entry f x)

/-- The loop at step 11 of Algorithms 41 and 42, for any butterfly `(lo, hi)`. -/
theorem foldl_within {len start : Nat} (pos : 0 < len) (lo hi : Z q → Z q → Z q) (g : Vector (Z q) 256)
    (step : Vector (Z q) 256 → {j // start ≤ j ∧ j ≤ start + len - 1} → _)
    (hstep : ∀ g j x, entry (step g j) x = if x = j.val then lo (entry g j) (entry g (j + len))
      else if x = j + len then hi (entry g j) (entry g (j + len)) else entry g x) (x : Nat) :
    entry ((between start (start + len - 1)).foldl step g) x =
      if start ≤ x ∧ x < start + len then lo (entry g x) (entry g (x + len))
      else if start + len ≤ x ∧ x < start + 2 * len then hi (entry g (x - len)) (entry g x) else entry g x := by
  have := foldl_between (s := g) (fun j g' => ∀ x, entry g' x =
      if start ≤ x ∧ x < j then lo (entry g x) (entry g (x + len))
      else if start + len ≤ x ∧ x < j + len then hi (entry g (x - len)) (entry g x) else entry g x) step
    (by omega) (by grind) (fun j hj g' h x => by simp only [hstep, h]; grind) x
  grind

/-- The loop at step 8, for any counter `m`. -/
theorem foldl_starts {ι : Type} {len} (hl : len ∈ [1, 2, 4, 8, 16, 32, 64, 128]) (lo hi : ι → Z q → Z q → Z q)
    (next : ι → ι) (m : Nat → ι) (hm : ∀ b < 128 / len, m (b + 1) = next (m b))
    (f : Vector (Z q) 256) (step : Vector (Z q) 256 × ι → {start // start ∈ _} → Vector (Z q) 256)
    (hstep : ∀ s start x, entry (step s start) x =
      if start.val ≤ x ∧ x < start + len then lo (next s.2) (entry s.1 x) (entry s.1 (x + len))
      else if start + len ≤ x ∧ x < start + 2 * len then hi (next s.2) (entry s.1 (x - len)) (entry s.1 x)
      else entry s.1 x) :
    (loop 0 (· < 256) (· + 2 * len) (256 - ·) (2 * len ∣ ·) (starts_end hl)).attach.foldl
      (fun s start => (step s start, next s.2)) (f, m 0) =
      (layer len (lo <| m <| · + 1) (hi <| m <| · + 1) f, m (128 / len)) := by
  have cases : len = 1 ∨ len = 2 ∨ len = 4 ∨ len = 8 ∨ len = 16 ∨ len = 32 ∨ len = 64 ∨ len = 128 := by simpa using hl
  have pos : 0 < 2 * len := by omega
  obtain ⟨e, ⟨b, rfl⟩, he, hb, h₁, h₂⟩ := foldl_loop (x := (f, m 0)) (f := fun s start => (step s start, next s.2))
    (fun start s => start ≤ 256 ∧ s.2 = m (start / (2 * len)) ∧ ∀ x < 256, entry s.1 x =
      if x < start then entry (layer len (lo <| m <| · + 1) (hi <| m <| · + 1) f) x else entry f x) (by simp) (by
    rintro ⟨start, hs⟩ ⟨g, _⟩ ⟨-, rfl, hg⟩
    have fits := butterfly_lt hl (loop_cond hs :) (Nat.le_refl _)
    obtain ⟨b, rfl⟩ := (loop_cond hs).1
    have div : 2 * len * b / (2 * len) = b := Nat.mul_div_cancel_left _ pos
    have next := hm b (by rcases cases with h | h | h | h | h | h | h | h <;> subst h <;> omega)
    dsimp only at *
    refine ⟨by omega, by rw [Nat.add_div_right _ pos, div, next], fun x hx => ?_⟩
    simp only [div, hstep, ← next]
    clear cases hm hstep div next
    by_cases hb : 2 * len * b ≤ x ∧ x < 2 * len * b + 2 * len
    · obtain ⟨r, rfl⟩ := Nat.exists_eq_add_of_le hb.1
      have hr : r < 2 * len := by omega
      rw [entry_eq (layer ..) _ hx, layer, Vector.getElem_ofFn]
      simp only [Nat.mul_add_div pos, Nat.mul_add_mod, Nat.div_eq_of_lt hr, Nat.mod_eq_of_lt hr]
      generalize 2 * len * b = start at *
      grind
    · grind)
  obtain rfl : b = 128 / len := by rcases cases with h | h | h | h | h | h | h | h <;> subst h <;> omega
  refine Prod.ext (Vector.ext fun x hx => ?_) (by rw [h₁, Nat.mul_div_cancel_left _ pos])
  rw [← entry_eq, ← entry_eq, h₂ x hx]; grind

/-- `zetas[m]`. -/
def zeta (m : Nat) : Z q := zetas[Fin.ofNat 256 m]

/-- One pass of the loop at step 6 of Algorithm 41. In block `b < 128 / len`, `m` is between 1 and 255. -/
def forward (f : Vector (Z q) 256) (len : Nat) :=
  layer len (fun b x y => x + zeta (128 / len + b) * y) (fun b x y => x - zeta (128 / len + b) * y) f

/-- One pass of the loop at step 6 of Algorithm 42. -/
def backward (f : Vector (Z q) 256) (len : Nat) :=
  layer len (fun _ x y => x + y) (fun b x y => -zeta (256 / len - (b + 1)) * (x - y)) f

theorem NTT_eq (f : Rq) : NTT f = [128, 64, 32, 16, 8, 4, 2, 1].foldl forward f := by
  simp only [NTT, List.forIn'_pure_yield_eq_foldl, List.forIn_pure_yield_eq_foldl, bind_pure_comp, map_pure, Id.run_pure]
  refine (?_ : ∀ F : Rq × Fin 256 → {len : Nat // len ∈ _} → Rq × Fin 256,
    (∀ s len, s.2 = .ofNat 256 (128 / len.val - 1) → F s len = (forward s.1 len, .ofNat 256 (256 / len.val - 1))) →
    (List.foldl F (f, 0) (List.attach _)).1 = _) _ fun s len hs => ?_
  · intro F hF
    obtain ⟨e, h₁, h₂, h₃⟩ := foldl_loop (x := (f, (0 : Fin 256))) (f := F) (fun len s => s.1 =
      ([128, 64, 32, 16, 8, 4, 2, 1].filter (· > len)).foldl forward f ∧ (0 < len → s.2 = .ofNat 256 (128 / len - 1)))
      ⟨rfl, fun _ => rfl⟩ (by
      rintro ⟨len, hl⟩ s ⟨h₁, h₂⟩
      have : len = 1 ∨ len = 2 ∨ len = 4 ∨ len = 8 ∨ len = 16 ∨ len = 32 ∨ len = 64 ∨ len = 128 := by
        have := loop_cond hl; simp at this; omega
      rw [hF s ⟨len, hl⟩ (h₂ (show 0 < len by omega)), h₁]
      rcases this with rfl | rfl | rfl | rfl | rfl | rfl | rfl | rfl <;> simp)
    obtain rfl : e = 0 := by simpa using h₂
    simp [h₃.1]
  · obtain ⟨len, hl⟩ := len
    have hl : len ∈ [1, 2, 4, 8, 16, 32, 64, 128] := by have := loop_cond hl; simp at this ⊢; omega
    have pos : 0 < len ∧ 0 < 128 / len := by simp at hl; rcases hl with h | h | h | h | h | h | h | h <;> simp [h]
    rw [hs]
    refine (foldl_starts (ι := Fin 256) hl (fun m x y => x + zetas[m] * y) (fun m x y => x - zetas[m] * y)
      (· + 1) (fun b => .ofNat 256 (128 / len - 1 + b)) (fun b _ => by ext; simp [Fin.val_add]; omega) s.1 _
      fun s start => foldl_within pos.1 (fun x y => x + zetas[s.2 + 1] * y) (fun x y => x - zetas[s.2 + 1] * y)
        _ _ fun g j x => ?_).trans (Prod.ext ?_ (by
          simp at hl; rcases hl with rfl | rfl | rfl | rfl | rfl | rfl | rfl | rfl <;> simp))
    · simp only [← entry_eq, entry_set]; grind
    · simp only [forward, zeta, show ∀ b, 128 / len - 1 + (b + 1) = 128 / len + b by omega]

theorem NTTinv_eq (f : Tq) :
    NTTinv f = ([1, 2, 4, 8, 16, 32, 64, 128].foldl backward f).map ((8347681 : Z q) * ·) := by
  simp only [NTTinv, List.forIn'_pure_yield_eq_foldl, List.forIn_pure_yield_eq_foldl, bind_pure_comp, map_pure,
    Id.run_pure]
  refine congrArg _ ((?_ : ∀ F : Rq × Fin 256 → {len : Nat // len ∈ _} → Rq × Fin 256,
    (∀ s len, s.2 = .ofNat 256 (256 / len.val) → F s len = (backward s.1 len, .ofNat 256 (128 / len.val))) →
    (List.foldl F (f, 256 mod 256) (List.attach _)).1 = _) _ fun s len hs => ?_)
  · intro F hF
    obtain ⟨e, h₁, h₂, h₃⟩ := foldl_loop (x := (f, 256 mod 256)) (f := F) (fun len s => s =
      (([1, 2, 4, 8, 16, 32, 64, 128].filter (· < len)).foldl backward f, .ofNat 256 (256 / len))) rfl (by
      rintro ⟨len, hl⟩ _ rfl
      rw [hF _ _ rfl]
      have : len = 1 ∨ len = 2 ∨ len = 4 ∨ len = 8 ∨ len = 16 ∨ len = 32 ∨ len = 64 ∨ len = 128 := by
        have := loop_cond hl; simp at this; omega
      rcases this with rfl | rfl | rfl | rfl | rfl | rfl | rfl | rfl <;> simp)
    obtain rfl : e = 256 := by simp at h₁; omega
    simp [h₃]
  · obtain ⟨len, hl⟩ := len
    have hl : len ∈ [1, 2, 4, 8, 16, 32, 64, 128] := by have := loop_cond hl; simp at this ⊢; omega
    have cases : len = 1 ∨ len = 2 ∨ len = 4 ∨ len = 8 ∨ len = 16 ∨ len = 32 ∨ len = 64 ∨ len = 128 := by simpa using hl
    rw [hs]
    refine (foldl_starts (ι := Fin 256) hl (fun _ x y => x + y) (fun m x y => -zetas[m] * (x - y))
      (· - 1) (fun b => .ofNat 256 (256 / len - b)) (fun b _ => ?_) s.1 _
      fun s start => foldl_within (by omega) (fun x y => x + y) (fun x y => -zetas[s.2 - 1] * (x - y))
        _ _ fun g j x => ?_).trans (Prod.ext rfl (by
          rcases cases with rfl | rfl | rfl | rfl | rfl | rfl | rfl | rfl <;> simp))
    · ext; simp only [Fin.val_sub, Fin.val_ofNat, Fin.val_one]
      rcases cases with rfl | rfl | rfl | rfl | rfl | rfl | rfl | rfl <;> omega
    · have : 0 < len := by omega
      simp only [← entry_eq, entry_set]; grind

/-! ## Arithmetic under NTT -/

@[simp] theorem getElem_AddNTT (a b : Tq) (i : Nat) (h : i < 256) : (AddNTT a b)[i] = a[i] + b[i] := by
  simp [AddNTT]

@[simp] theorem getElem_MultiplyNTT (a b : Tq) (i : Nat) (h : i < 256) : (MultiplyNTT a b)[i] = a[i] * b[i] := by
  simp [MultiplyNTT]

@[simp] theorem getElem_AddVectorNTT {ℓ} (v w : Vector Tq ℓ) (i : Nat) (h : i < ℓ) :
    (AddVectorNTT v w)[i] = AddNTT v[i] w[i] := by simp [AddVectorNTT]

@[simp] theorem getElem_ScalarVectorNTT {ℓ} (c : Tq) (v : Vector Tq ℓ) (i : Nat) (h : i < ℓ) :
    (ScalarVectorNTT c v)[i] = MultiplyNTT c v[i] := by simp [ScalarVectorNTT]

/-- Algorithms 44 and 46 are the addition of vectors. -/
theorem AddNTT_eq (a b : Tq) : AddNTT a b = a + b := by ext1; simp
theorem AddVectorNTT_eq {ℓ} (v w : Vector Tq ℓ) : AddVectorNTT v w = v + w := by ext1; simp [AddNTT_eq]

theorem getElem_MatrixVectorNTT {k ℓ} (M : Vector (Vector Tq ℓ) k) (v : Vector Tq ℓ) (i : Nat) (h : i < k) :
    (MatrixVectorNTT M v)[i] = (List.finRange ℓ).foldl (fun w j => w + MultiplyNTT M[i][j] v[j]) 0 := by
  simp only [MatrixVectorNTT, List.forIn_pure_yield_eq_foldl, bind_pure_comp, map_pure, AddNTT_eq]
  have row (t : Fin k) (l : List (Fin ℓ)) (w : Vector Tq k) (i : Nat) (h : i < k) :
      (l.foldl (fun (w : Vector Tq k) j => w.set t (w[t] + MultiplyNTT M[t][j] v[j])) w)[i] =
        if i = t then l.foldl (fun w j => w + MultiplyNTT M[t][j] v[j]) w[t] else w[i] := by
    induction l generalizing w with
    | nil => split <;> simp [*]
    | cons j l ih => rw [List.foldl_cons, ih]; split <;> simp [Vector.getElem_set, *]; omega
  refine foldl_finRange (fun t (w : Vector Tq k) => ∀ i (h : i < k), w[i] = if i < t then
    (List.finRange ℓ).foldl (fun w j => w + MultiplyNTT M[i][j] v[j]) 0 else 0) (by simp) (fun t w ih i h => ?_) i h
    |>.trans (by simp [h])
  rw [row]; split
  next e => subst e; simp [ih]
  next e => rw [ih]; grind

end Standards.Fips204
