import L7.Encode
/-! Algorithms 44 to 48 of FIPS 204 (arithmetic under the NTT): ZKNOX's transcription against Anthropic's,
under the relation `Rel` of `L7.Ntt`. -/
namespace L7
open Standards Standards.Fips204

theorem rel_getD {w : Array Int} {f : Vector (Z q) 256} (h : Rel w f) (x : Nat) (hx : x < 256) :
    MLDSA.FIPS204.coeff w x = ((f[x]).val : Int) := by
  unfold MLDSA.FIPS204.coeff; exact h.2 x hx

theorem rel_poly {g : Nat → Int} {f : Vector (Z q) 256} (h : ∀ x (hx : x < 256), g x = ((f[x]).val : Int)) :
    Rel (MLDSA.FIPS204.poly g) f :=
  ⟨poly_size g, fun x hx => by rw [getD_poly _ x hx, h x hx]⟩

/-- Algorithm 44. -/
theorem rel_add {a b : Array Int} {f g : Tq} (ha : Rel a f) (hb : Rel b g) :
    Rel (MLDSA.FIPS204.AddNTT a b) (f + g) := by
  unfold MLDSA.FIPS204.AddNTT
  refine rel_poly fun x hx => ?_
  rw [rel_getD ha x hx, rel_getD hb x hx, Vector.getElem_add, Fin.val_add]
  have := f[x].isLt; have := g[x].isLt
  show ((f[x].val : Int) + (g[x].val : Int)) % 8380417 = (((f[x].val + g[x].val) % 8380417 : Nat) : Int)
  omega

/-- Algorithm 45. -/
theorem rel_mul {a b : Array Int} {f g : Tq} (ha : Rel a f) (hb : Rel b g) :
    Rel (MLDSA.FIPS204.MultiplyNTT a b) (MultiplyNTT f g) := by
  unfold MLDSA.FIPS204.MultiplyNTT MultiplyNTT
  refine rel_poly fun x hx => ?_
  rw [rel_getD ha x hx, rel_getD hb x hx, Vector.getElem_ofFn, Fin.val_mul]
  have e : ((f[x].val : Int) * (g[x].val : Int)) = ((f[x].val * g[x].val : Nat) : Int) := by push_cast; rfl
  rw [e]
  generalize f[x].val * g[x].val = P
  show (P : Int) % 8380417 = ((P % 8380417 : Nat) : Int)
  omega

/-- Line 9 of Algorithm 8: the difference in T_q. -/
theorem rel_sub {a b : Array Int} {f g : Tq} (ha : Rel a f) (hb : Rel b g) :
    Rel (MLDSA.FIPS204.SubNTT a b) (f - g) := by
  unfold MLDSA.FIPS204.SubNTT
  refine rel_poly fun x hx => ?_
  rw [rel_getD ha x hx, rel_getD hb x hx, Vector.getElem_sub, Fin.sub_def]
  have : f[x].val < 8380417 := f[x].isLt
  have : g[x].val < 8380417 := g[x].isLt
  show ((f[x].val : Int) - (g[x].val : Int)) % 8380417 = (((8380417 - g[x].val + f[x].val) % 8380417 : Nat) : Int)
  omega

theorem rel_zero : Rel (MLDSA.FIPS204.poly fun _ => 0) (0 : Tq) :=
  rel_poly fun x hx => by rw [Vector.getElem_zero]; rfl

/-- Â[r, s] of ZKNOX, from the lists of numbers that ExpandA returns. -/
theorem rel_entry (A : List (List (List Nat))) (r s : Nat) (f : Tq)
    (h : (A.getD r []).getD s [] = f.toList.map Fin.val) : Rel (MLDSA.FIPS204.entry A r s) f := by
  unfold MLDSA.FIPS204.entry
  refine rel_poly fun x hx => ?_
  rw [h, List.getD_eq_getElem?_getD, List.getElem?_map, Vector.getElem?_toList, Vector.getElem?_eq_getElem hx]
  rfl

/-- Algorithm 48, one row. -/
theorem rel_row {ℓ : Nat} (M : Nat → Array Int) (v : List (Array Int)) (Mh : Vector Tq ℓ) (vh : Vector Tq ℓ)
    (hM : ∀ j : Fin ℓ, Rel (M j) Mh[j]) (hv : ∀ j : Fin ℓ, Rel (v.getD j #[]) vh[j]) :
    ∀ (L : List (Fin ℓ)) (acc : Array Int) (accA : Tq), Rel acc accA →
      Rel ((L.map Fin.val).foldl (fun acc j => MLDSA.FIPS204.AddNTT acc (MLDSA.FIPS204.MultiplyNTT (M j) (v.getD j #[])))
        acc) (L.foldl (fun w j => w + MultiplyNTT Mh[j] vh[j]) accA)
  | [], _, _, h => h
  | j :: L, acc, accA, h => by
    simp only [List.map_cons, List.foldl_cons]
    exact rel_row M v Mh vh hM hv L _ _ (rel_add h (rel_mul (hM j) (hv j)))

/-- Algorithm 48. -/
theorem rel_matrixVector (p : MLDSA.Level) (M : Nat → Nat → Array Int) (v : List (Array Int))
    (Mh : Vector (Vector Tq (PS p).ℓ) (PS p).k) (vh : Vector Tq (PS p).ℓ)
    (hM : ∀ (i : Fin (PS p).k) (j : Fin (PS p).ℓ), Rel (M i j) Mh[i][j])
    (hv : ∀ j : Fin (PS p).ℓ, Rel (v.getD j #[]) vh[j]) (i : Fin (PS p).k) :
    Rel ((MLDSA.FIPS204.MatrixVectorNTT p M v).getD i.val #[]) (MatrixVectorNTT Mh vh)[i] := by
  have hi : i.val < p.k := PS_k p ▸ i.isLt
  unfold MLDSA.FIPS204.MatrixVectorNTT
  rw [List.getD_eq_getElem?_getD, List.getElem?_map, List.getElem?_range hi, Option.map_some, Option.getD_some,
    Fin.getElem_fin, getElem_MatrixVectorNTT, ← PS_l p, ← L7.Shake.finRange_val]
  exact rel_row (M i) v Mh[i] vh (hM i) hv _ _ _ rel_zero

end L7
