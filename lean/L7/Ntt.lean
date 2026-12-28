/- SPDX-License-Identifier: MIT -/
import L7.Ball

/-!
# L7.5: NTT and NTT⁻¹ (Algorithms 41 and 42)

ZKNOX computes in `Array Int` with `% q` after each operation; Anthropic in `Vector (Fin q) 256`.
`Rel w f`: the array `w` holds the 256 residues of `f`. Each layer of butterflies is described entry by
entry on both sides (Anthropic: `forward`, `backward` of its `Lemmas/NTT.lean`).
-/

namespace L7

open Standards Standards.Fips204

/-- The ZKNOX array holds the residues of the Anthropic vector. -/
def Rel (w : Array Int) (f : Vector (Z q) 256) : Prop :=
  w.size = 256 ∧ ∀ (x : Nat) (hx : x < 256), w.getD x 0 = ((f[x]).val : Int)

theorem getD_set (w : Array Int) (i x : Nat) (v : Int) :
    (w.setIfInBounds i v).getD x 0 = if x = i ∧ i < w.size then v else w.getD x 0 := by
  simp only [Array.getD_eq_getD_getElem?, Array.getElem?_setIfInBounds]
  by_cases h1 : i = x
  · subst h1
    by_cases h2 : i < w.size
    · simp [h2]
    · simp [h2]
  · simp [h1, Ne.symm h1]

/-- A loop of butterflies on the pairs (start + o, start + o + len), o < n. -/
theorem butterflies (step : Array Int → Nat → Array Int) (len start : Nat) (lo hi : Int → Int → Int)
    (hstep : ∀ w j, w.size = 256 → j + len < 256 → (step w j).size = 256 ∧ ∀ x,
      (step w j).getD x 0 = if x = j then lo (w.getD j 0) (w.getD (j + len) 0)
        else if x = j + len then hi (w.getD j 0) (w.getD (j + len) 0) else w.getD x 0)
    (w : Array Int) (hw : w.size = 256) (hs : start + 2 * len ≤ 256) :
    ∀ n ≤ len, ((List.range n).foldl (fun w o => step w (start + o)) w).size = 256 ∧
      ∀ x, ((List.range n).foldl (fun w o => step w (start + o)) w).getD x 0 =
        if start ≤ x ∧ x < start + n then lo (w.getD x 0) (w.getD (x + len) 0)
        else if start + len ≤ x ∧ x < start + len + n then hi (w.getD (x - len) 0) (w.getD x 0)
        else w.getD x 0
  | 0, _ => ⟨hw, fun x => by simp only [List.range_zero, List.foldl_nil]; split <;> (try split) <;> omega⟩
  | n + 1, hn => by
    obtain ⟨ih1, ih2⟩ := butterflies step len start lo hi hstep w hw hs n (by omega)
    rw [List.range_succ, List.foldl_append, List.foldl_cons, List.foldl_nil]
    obtain ⟨h1, h2⟩ := hstep _ (start + n) ih1 (by omega)
    refine ⟨h1, fun x => ?_⟩
    rw [h2, ih2, ih2]
    have e1 : ¬(start ≤ start + n + len ∧ start + n + len < start + n) := by omega
    have e2 : ¬(start + len ≤ start + n ∧ start + n < start + len + n) := by omega
    have e3 : ¬(start ≤ start + n ∧ start + n < start + n) := by omega
    have e4 : ¬(start + len ≤ start + n + len ∧ start + n + len < start + len + n) := by omega
    rw [if_neg e1, if_neg e4, if_neg e3, if_neg e2]
    by_cases hx1 : x = start + n
    · subst hx1; rw [if_pos rfl, if_pos (by omega)]
    · rw [if_neg hx1]
      by_cases hx2 : x = start + n + len
      · subst hx2; rw [if_pos rfl, if_neg (by omega), if_pos (by omega), show start + n + len - len = start + n by omega]
      · rw [if_neg hx2, ih2 x]
        repeat' split
        all_goals first | rfl | omega

/-- Table of Appendix B: the twiddle factors of the two transcriptions. -/
theorem zetas_eq : ∀ k : Fin 256, MLDSA.FIPS204.zetas k.val = (Fips204.zetas[k]).val := by decide +kernel

/-- The lengths of Algorithms 41 and 42. -/
def Lens (len : Nat) : Prop := len = 1 ∨ len = 2 ∨ len = 4 ∨ len = 8 ∨ len = 16 ∨ len = 32 ∨ len = 64 ∨ len = 128

/-! ### Algorithm 41 -/

/-- Lines 12 to 14 of Algorithm 41 in ZKNOX, for the butterfly at `j`. -/
def fstep (z : Int) (len : Nat) (w : Array Int) (j : Nat) : Array Int :=
  let t := (z * w.getD (j + len) 0) % (MLDSA.q : Int)
  let w := w.setIfInBounds (j + len) ((w.getD j 0 - t) % (MLDSA.q : Int))
  w.setIfInBounds j ((w.getD j 0 + t) % (MLDSA.q : Int))

def flo (z a b : Int) : Int := (a + (z * b) % (MLDSA.q : Int)) % (MLDSA.q : Int)
def fhi (z a b : Int) : Int := (a - (z * b) % (MLDSA.q : Int)) % (MLDSA.q : Int)

theorem fstep_spec (z : Int) (len : Nat) (hlen : 0 < len) (w : Array Int) (j : Nat) (hw : w.size = 256)
    (hj : j + len < 256) : (fstep z len w j).size = 256 ∧ ∀ x,
      (fstep z len w j).getD x 0 = if x = j then flo z (w.getD j 0) (w.getD (j + len) 0)
        else if x = j + len then fhi z (w.getD j 0) (w.getD (j + len) 0) else w.getD x 0 := by
  unfold fstep
  refine ⟨by simp [hw], fun x => ?_⟩
  simp only [getD_set, Array.size_setIfInBounds, hw]
  have hl0 : len ≠ 0 := by omega
  by_cases h1 : x = j
  · subst h1; simp [flo, hl0]; omega
  · by_cases h2 : x = j + len
    · subst h2; simp [fhi, hl0]; omega
    · simp [h1, h2]

theorem nttFor_eq (z : Int) (len start : Nat) (w : Array Int) :
    MLDSA.FIPS204.nttFor z len start w = (List.range len).foldl (fun w o => fstep z len w (start + o)) w := rfl

theorem lens_pos {len : Nat} (hl : Lens len) : 0 < len := by unfold Lens at hl; omega

section arith
variable {len : Nat} (hl : Lens len)
include hl

theorem ar1 {x start : Nat} (hx : start + 2 * len ≤ x) :
    (x - start) / (2 * len) = (x - (start + 2 * len)) / (2 * len) + 1 := by
  unfold Lens at hl; rcases hl with h | h | h | h | h | h | h | h <;> subst h <;> omega
theorem ar2 {x start : Nat} (hx : start + 2 * len ≤ x) :
    (x - start) % (2 * len) = (x - (start + 2 * len)) % (2 * len) := by
  unfold Lens at hl; rcases hl with h | h | h | h | h | h | h | h <;> subst h <;> omega
theorem ar3 {x s n : Nat} (hx : s ≤ x ∧ x < s + 2 * len * n) (hlo : (x - s) % (2 * len) < len) :
    x + len < s + 2 * len * n := by
  unfold Lens at hl; rcases hl with h | h | h | h | h | h | h | h <;> subst h <;> omega
theorem ar4 {x s : Nat} (hx : s ≤ x) (hhi : ¬(x - s) % (2 * len) < len) : s + len ≤ x := by
  unfold Lens at hl; rcases hl with h | h | h | h | h | h | h | h <;> subst h <;> omega
theorem ar5 {x start : Nat} (hx : start ≤ x ∧ x < start + 2 * len) : (x - start) / (2 * len) = 0 := by
  unfold Lens at hl; rcases hl with h | h | h | h | h | h | h | h <;> subst h <;> omega
theorem ar6 {x start : Nat} (hx : start ≤ x ∧ x < start + len) : (x - start) % (2 * len) < len := by
  unfold Lens at hl; rcases hl with h | h | h | h | h | h | h | h <;> subst h <;> omega
theorem ar7 {x start : Nat} (hx : start + len ≤ x ∧ x < start + 2 * len) : ¬(x - start) % (2 * len) < len := by
  unfold Lens at hl; rcases hl with h | h | h | h | h | h | h | h <;> subst h <;> omega
end arith

/-- The loop on `start` of Algorithm 41 in ZKNOX, entry by entry. -/
theorem nttWhile_spec (len : Nat) (hl : Lens len) : ∀ (n start m : Nat) (w : Array Int), w.size = 256 →
    start + 2 * len * n ≤ 256 →
    (MLDSA.FIPS204.nttWhile len n start (m, w)).1 = m + n ∧
    (MLDSA.FIPS204.nttWhile len n start (m, w)).2.size = 256 ∧
    ∀ x, (MLDSA.FIPS204.nttWhile len n start (m, w)).2.getD x 0 =
      if start ≤ x ∧ x < start + 2 * len * n then
        (if (x - start) % (2 * len) < len
          then flo (MLDSA.FIPS204.zetas (m + 1 + (x - start) / (2 * len))) (w.getD x 0) (w.getD (x + len) 0)
          else fhi (MLDSA.FIPS204.zetas (m + 1 + (x - start) / (2 * len))) (w.getD (x - len) 0) (w.getD x 0))
      else w.getD x 0
  | 0, start, m, w, hw, _ => ⟨rfl, hw, fun x => by simp only [MLDSA.FIPS204.nttWhile]; rw [if_neg (by omega)]⟩
  | n + 1, start, m, w, hw, hs => by
    have hpos := lens_pos hl
    have hb := butterflies (fstep (MLDSA.FIPS204.zetas (m + 1)) len) len start
      (flo (MLDSA.FIPS204.zetas (m + 1))) (fhi (MLDSA.FIPS204.zetas (m + 1)))
      (fun w j hw hj => fstep_spec _ len hpos w j hw hj) w hw (by rw [Nat.mul_succ] at hs; omega) len (Nat.le_refl _)
    rw [← nttFor_eq] at hb
    obtain ⟨hb1, hb2⟩ := hb
    have ih := nttWhile_spec len hl n (start + 2 * len) (m + 1) _ hb1 (by rw [Nat.mul_succ] at hs; omega)
    simp only [MLDSA.FIPS204.nttWhile]
    refine ⟨by rw [ih.1]; omega, ih.2.1, fun x => ?_⟩
    rw [ih.2.2 x]
    have hs' : start + 2 * len * (n + 1) = start + 2 * len + 2 * len * n := by rw [Nat.mul_succ]; omega
    rw [hs']
    by_cases hx : start + 2 * len ≤ x ∧ x < start + 2 * len + 2 * len * n
    · have hx' : start ≤ x ∧ x < start + 2 * len + 2 * len * n := by omega
      rw [if_pos hx, if_pos hx']
      rw [ar1 hl hx.1, ar2 hl hx.1, show m + 1 + ((x - (start + 2 * len)) / (2 * len) + 1) =
        m + 1 + 1 + (x - (start + 2 * len)) / (2 * len) by omega]
      by_cases hlo : (x - (start + 2 * len)) % (2 * len) < len
      · rw [if_pos hlo, if_pos hlo]
        have : x + len < start + 2 * len + 2 * len * n := ar3 hl (by omega) hlo
        rw [hb2 x, hb2 (x + len)]
        rw [if_neg (show ¬(start ≤ x ∧ x < start + len) by omega),
          if_neg (show ¬(start + len ≤ x ∧ x < start + len + len) by omega),
          if_neg (show ¬(start ≤ x + len ∧ x + len < start + len) by omega),
          if_neg (show ¬(start + len ≤ x + len ∧ x + len < start + len + len) by omega)]
      · rw [if_neg hlo, if_neg hlo]
        have : start + 2 * len ≤ x - len := by have := ar4 hl hx.1 hlo; omega
        rw [hb2 x, hb2 (x - len)]
        rw [if_neg (show ¬(start ≤ x ∧ x < start + len) by omega),
          if_neg (show ¬(start + len ≤ x ∧ x < start + len + len) by omega),
          if_neg (show ¬(start ≤ x - len ∧ x - len < start + len) by omega),
          if_neg (show ¬(start + len ≤ x - len ∧ x - len < start + len + len) by omega)]
    · rw [if_neg hx, hb2 x]
      by_cases hx0 : start ≤ x ∧ x < start + 2 * len
      · rw [if_pos (show start ≤ x ∧ x < start + 2 * len + 2 * len * n by omega)]
        rw [ar5 hl hx0, Nat.add_zero]
        by_cases hlo : start ≤ x ∧ x < start + len
        · rw [if_pos hlo, if_pos (ar6 hl hlo)]
        · rw [if_neg hlo, if_pos (show start + len ≤ x ∧ x < start + len + len by omega),
            if_neg (ar7 hl (by omega))]
      · rw [if_neg (show ¬(start ≤ x ∧ x < start + len) by omega),
          if_neg (show ¬(start + len ≤ x ∧ x < start + len + len) by omega),
          if_neg (show ¬(start ≤ x ∧ x < start + 2 * len + 2 * len * n) by omega)]

theorem fin_flo (a b z : Z q) : flo (z.val : Int) (a.val : Int) (b.val : Int) = ((a + z * b).val : Int) := by
  unfold flo
  rw [Fin.val_add, Fin.val_mul]
  have ha := a.isLt; have hb := b.isLt; have hz := z.isLt
  have e : ((z.val : Int) * (b.val : Int)) = ((z.val * b.val : Nat) : Int) := by push_cast; rfl
  rw [e]
  generalize z.val * b.val = P
  show ((a.val : Int) + (P : Int) % 8380417) % 8380417 = (((a.val + P % 8380417) % 8380417 : Nat) : Int)
  omega

theorem fin_fhi (a b z : Z q) : fhi (z.val : Int) (a.val : Int) (b.val : Int) = ((a - z * b).val : Int) := by
  unfold fhi
  rw [Fin.sub_def, Fin.val_mul]
  have ha := a.isLt; have hb := b.isLt; have hz := z.isLt
  have e : ((z.val : Int) * (b.val : Int)) = ((z.val * b.val : Nat) : Int) := by push_cast; rfl
  rw [e]
  generalize z.val * b.val = P
  show ((a.val : Int) - (P : Int) % 8380417) % 8380417 = (((8380417 - P % 8380417 + a.val) % 8380417 : Nat) : Int)
  omega

theorem zeta_eq (k : Nat) (hk : k < 256) : (MLDSA.FIPS204.zetas k : Nat) = (zeta k).val := by
  have := zetas_eq ⟨k, hk⟩
  rw [this, zeta]
  congr 2
  exact Fin.ext (Nat.mod_eq_of_lt hk).symm

theorem lens_div (len : Nat) (hl : Lens len) : 2 * len * (128 / len) = 256 ∧ 0 < 128 / len ∧
    128 / len - 1 + 128 / len = 256 / len - 1 ∧ 128 / len + 255 / (2 * len) < 256 := by
  unfold Lens at hl; rcases hl with h | h | h | h | h | h | h | h <;> subst h <;> decide

/-- **One layer of Algorithm 41**: ZKNOX's loop on `start` is Anthropic's `forward`. -/
theorem layer_fwd (len : Nat) (hl : Lens len) (w : Array Int) (f : Vector (Z q) 256) (hR : Rel w f) :
    (MLDSA.FIPS204.nttWhile len (128 / len) 0 (128 / len - 1, w)).1 = 256 / len - 1 ∧
      Rel (MLDSA.FIPS204.nttWhile len (128 / len) 0 (128 / len - 1, w)).2 (forward f len) := by
  have ⟨d1, d2, d3, d4⟩ := lens_div len hl
  have hpos := lens_pos hl
  obtain ⟨h1, h2, h3⟩ := nttWhile_spec len hl (128 / len) 0 (128 / len - 1) w hR.1 (by omega)
  refine ⟨by rw [h1]; omega, h2, fun x hx => ?_⟩
  rw [h3, if_pos (by omega), forward, layer, Vector.getElem_ofFn, Nat.sub_zero]
  have hb : x / (2 * len) ≤ 255 / (2 * len) := Nat.div_le_div_right (by omega)
  have hk : 128 / len - 1 + 1 + x / (2 * len) = 128 / len + x / (2 * len) := by omega
  rw [hk]
  split
  · next hlo =>
    have hxl : x + len < 256 := by
      unfold Lens at hl; rcases hl with h | h | h | h | h | h | h | h <;> subst h <;> omega
    rw [hR.2 x hx, hR.2 (x + len) hxl, entry_eq _ _ hx, entry_eq _ _ hxl, zeta_eq _ (by omega), fin_flo]
  · next hhi =>
    have hxl : len ≤ x := by
      unfold Lens at hl; rcases hl with h | h | h | h | h | h | h | h <;> subst h <;> omega
    rw [hR.2 x hx, hR.2 (x - len) (by omega), entry_eq _ _ hx, entry_eq _ _ (by omega), zeta_eq _ (by omega),
      fin_fhi]

/-- Successive lengths of the outer loop: each layer leaves the counter `m` where the next one starts. -/
def Chain : List Nat → Nat → Prop
  | [], _ => True
  | len :: L, m => Lens len ∧ m = 128 / len - 1 ∧ Chain L (256 / len - 1)

theorem layers_fwd : ∀ (L : List Nat) (m : Nat) (w : Array Int) (f : Vector (Z q) 256), Chain L m → Rel w f →
    Rel (L.foldl (fun state len => MLDSA.FIPS204.nttWhile len (128 / len) 0 state) (m, w)).2 (L.foldl forward f)
  | [], _, _, _, _, hR => hR
  | len :: L, m, w, f, ⟨hl, hm, hc⟩, hR => by
    subst hm
    have h := layer_fwd len hl w f hR
    rw [List.foldl_cons, List.foldl_cons]
    rw [← h.1] at hc
    exact layers_fwd L _ _ _ hc h.2

theorem coeff_poly (g : Nat → Int) (x : Nat) (hx : x < 256) : MLDSA.FIPS204.coeff (MLDSA.FIPS204.poly g) x = g x :=
  MLDSA.FIPS204.coeff_poly_lt g x hx

theorem getD_poly (g : Nat → Int) (x : Nat) (hx : x < 256) : (MLDSA.FIPS204.poly g).getD x 0 = g x := by
  have := MLDSA.FIPS204.coeff_poly_lt g x hx
  unfold MLDSA.FIPS204.coeff at this
  exact this

theorem getD_scale (a : Array Int) (x : Nat) (hx : x < 256) :
    (MLDSA.FIPS204.poly fun j => 8347681 * MLDSA.FIPS204.coeff a j % (MLDSA.q : Int)).getD x 0 =
      8347681 * a.getD x 0 % (MLDSA.q : Int) := by
  rw [getD_poly _ x hx]
  rfl

theorem poly_size (g : Nat → Int) : (MLDSA.FIPS204.poly g).size = 256 := MLDSA.FIPS204.poly_size g

/-- **Algorithm 41 of the two transcriptions**: on an input whose residues are those of `f`, ZKNOX's NTT
holds the residues of Anthropic's NTT. -/
theorem ntt_eq (w : Array Int) (f : Rq)
    (h : ∀ (x : Nat) (hx : x < 256), MLDSA.FIPS204.coeff w x % (MLDSA.q : Int) = ((f[x]).val : Int)) :
    Rel (MLDSA.FIPS204.NTT w) (Fips204.NTT f) := by
  rw [NTT_eq]
  unfold MLDSA.FIPS204.NTT
  have h0 : Rel (MLDSA.FIPS204.poly fun j => MLDSA.FIPS204.coeff w j % (MLDSA.q : Int)) f :=
    by
      refine ⟨poly_size _, ?_⟩
      intro x hx
      have h1 := coeff_poly (fun j => MLDSA.FIPS204.coeff w j % (MLDSA.q : Int)) x hx
      have h2 := h x hx
      unfold MLDSA.FIPS204.coeff at h1 h2 ⊢
      rw [h1]
      exact h2
  exact layers_fwd _ 0 _ f (by simp [Chain, Lens]) h0

/-! ### Algorithm 42 -/

/-- Lines 12 to 15 of Algorithm 42 in ZKNOX, for the butterfly at `j`. -/
def istep (z : Int) (len : Nat) (w : Array Int) (j : Nat) : Array Int :=
  let t := w.getD j 0
  let w := w.setIfInBounds j ((t + w.getD (j + len) 0) % (MLDSA.q : Int))
  let w := w.setIfInBounds (j + len) ((t - w.getD (j + len) 0) % (MLDSA.q : Int))
  w.setIfInBounds (j + len) ((z * w.getD (j + len) 0) % (MLDSA.q : Int))

def ilo (a b : Int) : Int := (a + b) % (MLDSA.q : Int)
def ihi (z a b : Int) : Int := (z * ((a - b) % (MLDSA.q : Int))) % (MLDSA.q : Int)

theorem istep_spec (z : Int) (len : Nat) (hlen : 0 < len) (w : Array Int) (j : Nat) (hw : w.size = 256)
    (hj : j + len < 256) : (istep z len w j).size = 256 ∧ ∀ x,
      (istep z len w j).getD x 0 = if x = j then ilo (w.getD j 0) (w.getD (j + len) 0)
        else if x = j + len then ihi z (w.getD j 0) (w.getD (j + len) 0) else w.getD x 0 := by
  unfold istep
  refine ⟨by simp [hw], fun x => ?_⟩
  simp only [getD_set, Array.size_setIfInBounds, hw]
  have hl0 : len ≠ 0 := by omega
  by_cases h1 : x = j
  · subst h1; simp [ilo, hl0]; omega
  · by_cases h2 : x = j + len
    · subst h2; simp [ihi, hl0, hj]
    · simp [h1, h2]

theorem invFor_eq (z : Int) (len start : Nat) (w : Array Int) :
    MLDSA.FIPS204.invFor z len start w = (List.range len).foldl (fun w o => istep z len w (start + o)) w := rfl

/-- The loop on `start` of Algorithm 42 in ZKNOX, entry by entry. -/
theorem invWhile_spec (len : Nat) (hl : Lens len) : ∀ (n start m : Nat) (w : Array Int), w.size = 256 →
    start + 2 * len * n ≤ 256 → n ≤ m →
    (MLDSA.FIPS204.invWhile len n start (m, w)).1 = m - n ∧
    (MLDSA.FIPS204.invWhile len n start (m, w)).2.size = 256 ∧
    ∀ x, (MLDSA.FIPS204.invWhile len n start (m, w)).2.getD x 0 =
      if start ≤ x ∧ x < start + 2 * len * n then
        (if (x - start) % (2 * len) < len
          then ilo (w.getD x 0) (w.getD (x + len) 0)
          else ihi (-(MLDSA.FIPS204.zetas (m - 1 - (x - start) / (2 * len)) : Int)) (w.getD (x - len) 0) (w.getD x 0))
      else w.getD x 0
  | 0, start, m, w, hw, _, _ => ⟨by simp [MLDSA.FIPS204.invWhile], hw,
      fun x => by simp only [MLDSA.FIPS204.invWhile]; rw [if_neg (by omega)]⟩
  | n + 1, start, m, w, hw, hs, hm => by
    have hpos := lens_pos hl
    have hb := butterflies (istep (-(MLDSA.FIPS204.zetas (m - 1) : Int)) len) len start
      ilo (ihi (-(MLDSA.FIPS204.zetas (m - 1) : Int)))
      (fun w j hw hj => istep_spec _ len hpos w j hw hj) w hw (by rw [Nat.mul_succ] at hs; omega) len (Nat.le_refl _)
    rw [← invFor_eq] at hb
    obtain ⟨hb1, hb2⟩ := hb
    have ih := invWhile_spec len hl n (start + 2 * len) (m - 1) _ hb1 (by rw [Nat.mul_succ] at hs; omega) (by omega)
    simp only [MLDSA.FIPS204.invWhile]
    refine ⟨by rw [ih.1]; omega, ih.2.1, fun x => ?_⟩
    rw [ih.2.2 x]
    have hs' : start + 2 * len * (n + 1) = start + 2 * len + 2 * len * n := by rw [Nat.mul_succ]; omega
    rw [hs']
    by_cases hx : start + 2 * len ≤ x ∧ x < start + 2 * len + 2 * len * n
    · have hx' : start ≤ x ∧ x < start + 2 * len + 2 * len * n := by omega
      rw [if_pos hx, if_pos hx']
      rw [ar1 hl hx.1, ar2 hl hx.1, show m - 1 - ((x - (start + 2 * len)) / (2 * len) + 1) =
        m - 1 - 1 - (x - (start + 2 * len)) / (2 * len) by omega]
      by_cases hlo : (x - (start + 2 * len)) % (2 * len) < len
      · rw [if_pos hlo, if_pos hlo]
        have : x + len < start + 2 * len + 2 * len * n := ar3 hl (by omega) hlo
        rw [hb2 x, hb2 (x + len)]
        rw [if_neg (show ¬(start ≤ x ∧ x < start + len) by omega),
          if_neg (show ¬(start + len ≤ x ∧ x < start + len + len) by omega),
          if_neg (show ¬(start ≤ x + len ∧ x + len < start + len) by omega),
          if_neg (show ¬(start + len ≤ x + len ∧ x + len < start + len + len) by omega)]
      · rw [if_neg hlo, if_neg hlo]
        have : start + 2 * len ≤ x - len := by have := ar4 hl hx.1 hlo; omega
        rw [hb2 x, hb2 (x - len)]
        rw [if_neg (show ¬(start ≤ x ∧ x < start + len) by omega),
          if_neg (show ¬(start + len ≤ x ∧ x < start + len + len) by omega),
          if_neg (show ¬(start ≤ x - len ∧ x - len < start + len) by omega),
          if_neg (show ¬(start + len ≤ x - len ∧ x - len < start + len + len) by omega)]
    · rw [if_neg hx, hb2 x]
      by_cases hx0 : start ≤ x ∧ x < start + 2 * len
      · rw [if_pos (show start ≤ x ∧ x < start + 2 * len + 2 * len * n by omega)]
        rw [ar5 hl hx0, Nat.sub_zero]
        by_cases hlo : start ≤ x ∧ x < start + len
        · rw [if_pos hlo, if_pos (ar6 hl hlo)]
        · rw [if_neg hlo, if_pos (show start + len ≤ x ∧ x < start + len + len by omega),
            if_neg (ar7 hl (by omega))]
      · rw [if_neg (show ¬(start ≤ x ∧ x < start + len) by omega),
          if_neg (show ¬(start + len ≤ x ∧ x < start + len + len) by omega),
          if_neg (show ¬(start ≤ x ∧ x < start + 2 * len + 2 * len * n) by omega)]

theorem fin_ilo (a b : Z q) : ilo (a.val : Int) (b.val : Int) = ((a + b).val : Int) := by
  unfold ilo
  rw [Fin.val_add]
  show ((a.val : Int) + (b.val : Int)) % 8380417 = (((a.val + b.val) % 8380417 : Nat) : Int)
  omega

theorem ihi_nat (a b z : Nat) (ha : a < 8380417) (hb : b < 8380417) (hz : z < 8380417) :
    ((-(z : Int)) * (((a : Int) - (b : Int)) % 8380417)) % 8380417 =
      ((((8380417 - z) % 8380417) * ((8380417 - b + a) % 8380417) % 8380417 : Nat) : Int) := by
  have e1 : ((a : Int) - (b : Int)) % 8380417 = (((8380417 - b + a) % 8380417 : Nat) : Int) := by omega
  rw [e1]
  generalize (8380417 - b + a) % 8380417 = D
  rw [Int.natCast_emod, Int.natCast_mul, Int.natCast_emod]
  rw [Int.mul_emod, Int.mul_emod (((8380417 - z : Nat) : Int) % ((8380417 : Nat) : Int))]
  have e2 : (-(z : Int)) % 8380417 = (((8380417 - z : Nat) : Int) % ((8380417 : Nat) : Int)) % ((8380417 : Nat) : Int) := by
    omega
  rw [e2]
  rfl

theorem fin_ihi (a b z : Z q) : ihi (-(z.val : Int)) (a.val : Int) (b.val : Int) = ((-z * (a - b)).val : Int) := by
  unfold ihi
  rw [Fin.val_mul, Fin.sub_def, Fin.neg_def]
  exact ihi_nat a.val b.val z.val a.isLt b.isLt z.isLt

theorem lens_div' (len : Nat) (hl : Lens len) : 2 * len * (128 / len) = 256 ∧ 128 / len ≤ 256 / len ∧
    256 / len - 128 / len = 128 / len ∧ 255 / (2 * len) < 128 / len ∧ 256 / len ≤ 256 := by
  unfold Lens at hl; rcases hl with h | h | h | h | h | h | h | h <;> subst h <;> decide

/-- **One layer of Algorithm 42**: ZKNOX's loop on `start` is Anthropic's `backward`. -/
theorem layer_inv (len : Nat) (hl : Lens len) (w : Array Int) (f : Vector (Z q) 256) (hR : Rel w f) :
    (MLDSA.FIPS204.invWhile len (128 / len) 0 (256 / len, w)).1 = 128 / len ∧
      Rel (MLDSA.FIPS204.invWhile len (128 / len) 0 (256 / len, w)).2 (backward f len) := by
  have ⟨d1, d2, d3, d4, d5⟩ := lens_div' len hl
  have hpos := lens_pos hl
  obtain ⟨h1, h2, h3⟩ := invWhile_spec len hl (128 / len) 0 (256 / len) w hR.1 (by omega) d2
  refine ⟨by rw [h1]; omega, h2, fun x hx => ?_⟩
  rw [h3, if_pos (by omega), backward, layer, Vector.getElem_ofFn, Nat.sub_zero]
  have ⟨hk', hk⟩ : 256 / len - (x / (2 * len) + 1) < 256 ∧
      256 / len - 1 - x / (2 * len) = 256 / len - (x / (2 * len) + 1) := by
    unfold Lens at hl; rcases hl with h | h | h | h | h | h | h | h <;> subst h <;> omega
  rw [hk]
  split
  · next hlo =>
    have hxl : x + len < 256 := by
      unfold Lens at hl; rcases hl with h | h | h | h | h | h | h | h <;> subst h <;> omega
    rw [hR.2 x hx, hR.2 (x + len) hxl, entry_eq _ _ hx, entry_eq _ _ hxl, fin_ilo]
  · next hhi =>
    have hxl : len ≤ x := by
      unfold Lens at hl; rcases hl with h | h | h | h | h | h | h | h <;> subst h <;> omega
    rw [hR.2 x hx, hR.2 (x - len) (by omega), entry_eq _ _ hx, entry_eq _ _ (by omega), zeta_eq _ hk',
      fin_ihi]

/-- Successive lengths of the outer loop of Algorithm 42. -/
def Chain' : List Nat → Nat → Prop
  | [], _ => True
  | len :: L, m => Lens len ∧ m = 256 / len ∧ Chain' L (128 / len)

theorem layers_inv : ∀ (L : List Nat) (m : Nat) (w : Array Int) (f : Vector (Z q) 256), Chain' L m → Rel w f →
    Rel (L.foldl (fun state len => MLDSA.FIPS204.invWhile len (128 / len) 0 state) (m, w)).2 (L.foldl backward f)
  | [], _, _, _, _, hR => hR
  | len :: L, m, w, f, ⟨hl, hm, hc⟩, hR => by
    subst hm
    have h := layer_inv len hl w f hR
    rw [List.foldl_cons, List.foldl_cons]
    rw [← h.1] at hc
    exact layers_inv L _ _ _ hc h.2

/-- **Algorithm 42 of the two transcriptions.** -/
theorem nttInv_eq (w : Array Int) (f : Tq) (hR : Rel w f) : Rel (MLDSA.FIPS204.NTTinv w) (Fips204.NTTinv f) := by
  rw [NTTinv_eq]
  unfold MLDSA.FIPS204.NTTinv
  dsimp only
  have h0 : Rel (MLDSA.FIPS204.poly fun j => MLDSA.FIPS204.coeff w j) f := by
    refine ⟨poly_size _, ?_⟩
    intro x hx
    have h1 := coeff_poly (fun j => MLDSA.FIPS204.coeff w j) x hx
    unfold MLDSA.FIPS204.coeff at h1 ⊢
    rw [h1]
    exact hR.2 x hx
  have hL := layers_inv [1, 2, 4, 8, 16, 32, 64, 128] 256 _ f (by simp [Chain', Lens]) h0
  generalize List.foldl (fun state len => MLDSA.FIPS204.invWhile len (128 / len) 0 state)
    (256, MLDSA.FIPS204.poly fun j => MLDSA.FIPS204.coeff w j) [1, 2, 4, 8, 16, 32, 64, 128] = out at hL ⊢
  generalize List.foldl backward f [1, 2, 4, 8, 16, 32, 64, 128] = g at hL ⊢
  refine ⟨poly_size _, fun x hx => ?_⟩
  rw [getD_scale out.2 x hx]
  rw [hL.2 x hx, Vector.getElem_map, Fin.val_mul]
  generalize g[x] = v
  have hv := v.isLt
  show (8347681 * (v.val : Int)) % 8380417 = (((8347681 % 8380417) * v.val % 8380417 : Nat) : Int)
  omega

end L7
