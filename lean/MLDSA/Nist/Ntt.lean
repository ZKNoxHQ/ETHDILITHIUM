/- SPDX-License-Identifier: MIT -/
import MLDSA.Nist.Sample

/-!
Algorithms 41 and 42 of FIPS 204 against the butterfly schedule of the Noble
model. The loops of the standard are unfolded into the list of butterflies
that they execute, in order. That list is the schedule of `Key.lean`,
butterfly for butterfly, and each butterfly computes the same two residues.
-/
namespace MLDSA.FIPS204

private theorem foldl_congr {α β : Type} (f g : α → β → α) (l : List β) (a : α)
    (h : ∀ a, ∀ b ∈ l, f a b = g a b) : l.foldl f a = l.foldl g a := by
  induction l generalizing a with
  | nil => rfl
  | cons x xs ih =>
    rw [List.foldl_cons, List.foldl_cons, h a x (by simp),
      ih _ (fun a b hb => h a b (by simp [hb]))]

theorem flatMap_congr {α β : Type} (f g : α → List β) (l : List α)
    (h : ∀ a ∈ l, f a = g a) : l.flatMap f = l.flatMap g := by
  induction l with
  | nil => rfl
  | cons x xs ih =>
    rw [List.flatMap_cons, List.flatMap_cons, h x (by simp),
      ih (fun a ha => h a (by simp [ha]))]

theorem nobleStep_size (v : Array Int) (s : Butterfly) : (nobleStep v s).size = v.size := by
  cases hs : s.inverse
  · rw [nobleStep_forward v s hs]; simp
  · rw [nobleStep_inverse v s hs]; simp

theorem fold_size (ops : List Butterfly) (v : Array Int) :
    (ops.foldl nobleStep v).size = v.size := by
  induction ops generalizing v with
  | nil => rfl
  | cons s ops ih => rw [List.foldl_cons, ih, nobleStep_size]

private theorem getD_set_ne (w : Array Int) (i j : Nat) (x : Int) (h : i ≠ j) :
    (w.setIfInBounds i x).getD j 0 = w.getD j 0 := by
  simp only [Array.getD_eq_getD_getElem?, Array.getElem?_setIfInBounds, h, if_false]

private theorem getD_set_eq (w : Array Int) (i : Nat) (x : Int) (h : i < w.size) :
    (w.setIfInBounds i x).getD i 0 = x := by
  simp only [Array.getD_eq_getD_getElem?, Array.getElem?_setIfInBounds, h, if_true]
  rfl

/-! ### Algorithm 41 -/

/-- Lines 12 to 14 of Algorithm 41 are one forward butterfly. -/
private theorem forward_step (w : Array Int) (j len zt : Nat) (hlen : 0 < len) :
    (let t := ((zt : Int) * w.getD (j + len) 0) % (q : Int)
     let w1 := w.setIfInBounds (j + len) ((w.getD j 0 - t) % (q : Int))
     w1.setIfInBounds j ((w1.getD j 0 + t) % (q : Int))) =
      nobleStep w ⟨j, j + len, zt, false⟩ := by
  rw [nobleStep_forward _ _ rfl]
  dsimp only
  rw [getD_set_ne _ _ _ _ (by omega), Int.mul_comm (zt : Int),
    Array.setIfInBounds_comm _ _ (by omega : j + len ≠ j)]

/-- The butterflies of one run of the loop on `start`. -/
def whileOps (len n start m : Nat) : List Butterfly :=
  (List.range n).flatMap fun g => (List.range len).map fun o =>
    ⟨start + 2 * len * g + o, start + 2 * len * g + o + len, zetas (m + 1 + g), false⟩

private theorem nttFor_eq (zt len start : Nat) (w : Array Int) (hlen : 0 < len) :
    nttFor (zt : Int) len start w =
      ((List.range len).map fun o => (⟨start + o, start + o + len, zt, false⟩ : Butterfly)).foldl
        nobleStep w := by
  unfold nttFor
  rw [List.foldl_map]
  apply foldl_congr
  intro a o _
  exact forward_step a (start + o) len zt hlen

private theorem whileOps_succ (len n start m : Nat) :
    whileOps len (n + 1) start m =
      ((List.range len).map fun o => (⟨start + o, start + o + len, zetas (m + 1), false⟩ : Butterfly))
        ++ whileOps len n (start + 2 * len) (m + 1) := by
  unfold whileOps
  rw [List.range_succ_eq_map, List.flatMap_cons, List.flatMap_map]
  congr 1
  apply flatMap_congr
  intro g _
  apply List.map_congr_left
  intro o _
  simp only [Nat.succ_eq_add_one, Butterfly.mk.injEq, and_true]
  refine ⟨?_, ?_, ?_⟩
  · rw [Nat.mul_add, Nat.mul_one]; omega
  · rw [Nat.mul_add, Nat.mul_one]; omega
  · congr 1; omega

private theorem nttWhile_eq (len : Nat) (hlen : 0 < len) :
    ∀ (n start m : Nat) (w : Array Int),
      nttWhile len n start (m, w) = (m + n, (whileOps len n start m).foldl nobleStep w) := by
  intro n
  induction n with
  | zero => intro start m w; rfl
  | succ n ih =>
    intro start m w
    rw [nttWhile, ih, whileOps_succ, List.foldl_append, nttFor_eq _ _ _ _ hlen]
    congr 1
    omega

/-- The butterflies of the outer loop, for the successive values of `len`. -/
def loopOps : List Nat → Nat → List Butterfly
  | [], _ => []
  | len :: rest, m => whileOps len (128 / len) 0 m ++ loopOps rest (m + 128 / len)

private theorem loop_eq (lens : List Nat) (hpos : ∀ len ∈ lens, 0 < len) (m : Nat)
    (w : Array Int) :
    (lens.foldl (fun state len => nttWhile len (128 / len) 0 state) (m, w)).2 =
      (loopOps lens m).foldl nobleStep w := by
  induction lens generalizing m w with
  | nil => rfl
  | cons len rest ih =>
    rw [List.foldl_cons, nttWhile_eq len (hpos len (by simp)), loopOps, List.foldl_append,
      ih (fun l hl => hpos l (by simp [hl]))]

/-- Algorithm 41 runs the forward schedule of the Noble model. -/
theorem loopOps_forward : loopOps [128, 64, 32, 16, 8, 4, 2, 1] 0 = schedule false := by
  decide +kernel

private theorem size_forward :
    (schedule false).foldl (fun size s => max size (max s.i s.j + 1)) 256 = 256 := by
  decide +kernel

private theorem size_inverse :
    (schedule true).foldl (fun size s => max size (max s.i s.j + 1)) 256 = 256 := by
  decide +kernel

private theorem start_eq (v : Nat → Nat) (n : Nat) (hn : n = 256) :
    Array.ofFn (fun i : Fin n => (v i : Int)) = poly fun i => (v i : Int) := by
  subst hn
  rfl

theorem noble_forward (v : Nat → Nat) :
    nttNobleArray (schedule false) v =
      (schedule false).foldl nobleStep (poly fun i => (v i : Int)) := by
  rw [nttNobleArray_def, start_eq v _ size_forward]

theorem noble_inverse (v : Nat → Nat) :
    nttNobleArray (schedule true) v =
      (schedule true).foldl nobleStep (poly fun i => (v i : Int)) := by
  rw [nttNobleArray_def, start_eq v _ size_inverse]

/-- NTT of the standard is the forward network of the Noble model, on
any natural representatives of the residues of the input. -/
theorem ntt_eq (w : Array Int) (v : Nat → Nat)
    (h : ∀ j, j < 256 → coeff w j % (q : Int) = (v j : Int)) :
    NTT w = nttNobleArray (schedule false) v := by
  unfold NTT
  rw [loop_eq _ (by decide), loopOps_forward, noble_forward, poly_congr _ _ h]

/-! ### Algorithm 42 -/

private theorem inverse_twiddle (a b : Int) (zt : Nat) (hz : zt < q) :
    ((b - a) % (q : Int) * ((q : Int) - ((q - zt : Nat) : Int))) % (q : Int) =
      (-(zt : Int) * ((a - b) % (q : Int))) % (q : Int) := by
  have e1 : (q : Int) - ((q - zt : Nat) : Int) = zt := by omega
  have e2 : -(zt : Int) * (a - b) = (b - a) * zt := by
    rw [Int.neg_mul, ← Int.mul_neg, Int.neg_sub, Int.mul_comm]
  rw [e1, Int.mul_emod, Int.emod_emod, ← Int.mul_emod,
    Int.mul_emod (-(zt : Int)), Int.emod_emod, ← Int.mul_emod, e2]

/-- Lines 12 to 15 of Algorithm 42 are one inverse butterfly. -/
private theorem inverse_step (w : Array Int) (j len zt : Nat) (hlen : 0 < len)
    (hz : zt < q) (hb : j + len < w.size) :
    (let t := w.getD j 0
     let w1 := w.setIfInBounds j ((t + w.getD (j + len) 0) % (q : Int))
     let w2 := w1.setIfInBounds (j + len) ((t - w1.getD (j + len) 0) % (q : Int))
     w2.setIfInBounds (j + len) ((-(zt : Int) * w2.getD (j + len) 0) % (q : Int))) =
      nobleStep w ⟨j, j + len, q - zt, true⟩ := by
  rw [nobleStep_inverse _ _ rfl]
  dsimp only
  rw [getD_set_ne _ _ _ _ (by omega), getD_set_eq _ _ _ (by simp; omega),
    inverse_twiddle _ _ _ hz, Int.add_comm (w.getD j 0)]
  apply Array.ext_getElem?
  intro k
  simp only [Array.getElem?_setIfInBounds, Array.size_setIfInBounds]
  split <;> rfl

/-- The butterflies of one run of the loop on `start`, m counting down. -/
def invOps (len n start m : Nat) : List Butterfly :=
  (List.range n).flatMap fun g => (List.range len).map fun o =>
    ⟨start + 2 * len * g + o, start + 2 * len * g + o + len, q - zetas (m - 1 - g), true⟩

private theorem zetas_lt (k : Nat) : zetas k < q := Nat.mod_lt _ (by decide)

private theorem invFor_eq (zt len start : Nat) (w : Array Int) (hlen : 0 < len)
    (hz : zt < q) (hb : start + 2 * len ≤ w.size) :
    invFor (-(zt : Int)) len start w =
      ((List.range len).map fun o =>
        (⟨start + o, start + o + len, q - zt, true⟩ : Butterfly)).foldl nobleStep w := by
  unfold invFor
  rw [List.foldl_map]
  -- the bound is kept along the fold: every step preserves the size
  have key : ∀ (l : List Nat) (a : Array Int), a.size = w.size → (∀ o ∈ l, o < len) →
      l.foldl (fun w o =>
        let j := start + o
        let t := w.getD j 0
        let w := w.setIfInBounds j ((t + w.getD (j + len) 0) % (q : Int))
        let w := w.setIfInBounds (j + len) ((t - w.getD (j + len) 0) % (q : Int))
        w.setIfInBounds (j + len) ((-(zt : Int) * w.getD (j + len) 0) % (q : Int))) a =
      l.foldl (fun x o => nobleStep x ⟨start + o, start + o + len, q - zt, true⟩) a := by
    intro l
    induction l with
    | nil => intro a _ _; rfl
    | cons o os ih =>
      intro a ha hl
      have ho : o < len := hl o (by simp)
      rw [List.foldl_cons, List.foldl_cons,
        inverse_step a (start + o) len zt hlen hz (by omega)]
      exact ih _ (by rw [nobleStep_size, ha]) (fun x hx => hl x (by simp [hx]))
  exact key _ w rfl (fun o ho => List.mem_range.mp ho)

private theorem invOps_succ (len n start m : Nat) :
    invOps len (n + 1) start m =
      ((List.range len).map fun o =>
        (⟨start + o, start + o + len, q - zetas (m - 1), true⟩ : Butterfly))
        ++ invOps len n (start + 2 * len) (m - 1) := by
  unfold invOps
  rw [List.range_succ_eq_map, List.flatMap_cons, List.flatMap_map]
  congr 1
  apply flatMap_congr
  intro g _
  apply List.map_congr_left
  intro o _
  simp only [Nat.succ_eq_add_one, Butterfly.mk.injEq, and_true]
  refine ⟨?_, ?_, ?_⟩
  · rw [Nat.mul_add, Nat.mul_one]; omega
  · rw [Nat.mul_add, Nat.mul_one]; omega
  · congr 2; omega

private theorem invWhile_eq (len : Nat) (hlen : 0 < len) :
    ∀ (n start m : Nat) (w : Array Int), start + 2 * len * n ≤ w.size →
      invWhile len n start (m, w) = (m - n, (invOps len n start m).foldl nobleStep w) := by
  intro n
  induction n with
  | zero => intro start m w _; rfl
  | succ n ih =>
    intro start m w hb
    have hb' : start + 2 * len + 2 * len * n ≤ w.size := by
      rw [Nat.mul_add, Nat.mul_one] at hb; omega
    have hfor := invFor_eq (zetas (m - 1)) len start w hlen (zetas_lt _) (by omega)
    rw [invWhile, hfor, ih _ _ _ (by rw [fold_size]; exact hb'), invOps_succ, List.foldl_append]
    congr 1
    omega

/-- The butterflies of the outer loop, for the successive values of `len`. -/
def invLoopOps : List Nat → Nat → List Butterfly
  | [], _ => []
  | len :: rest, m => invOps len (128 / len) 0 m ++ invLoopOps rest (m - 128 / len)

private theorem invLoop_eq (lens : List Nat)
    (hpos : ∀ len ∈ lens, 0 < len ∧ 2 * len * (128 / len) ≤ 256) (m : Nat)
    (w : Array Int) (hw : w.size = 256) :
    (lens.foldl (fun state len => invWhile len (128 / len) 0 state) (m, w)).2 =
      (invLoopOps lens m).foldl nobleStep w := by
  induction lens generalizing m w with
  | nil => rfl
  | cons len rest ih =>
    have hl := hpos len (by simp)
    rw [List.foldl_cons, invWhile_eq len hl.1 _ _ _ _ (by rw [hw]; omega), invLoopOps,
      List.foldl_append, ih (fun l h => hpos l (by simp [h])) _ _ (by rw [fold_size, hw])]

/-- Algorithm 42 runs the inverse schedule of the Noble model. -/
theorem invLoopOps_inverse : invLoopOps [1, 2, 4, 8, 16, 32, 64, 128] 256 = schedule true := by
  decide +kernel

/-- NTT⁻¹ of the standard is the inverse network of the Noble model followed
by the multiplication by f = 256⁻¹. -/
theorem nttInv_eq (wHat : Array Int) (v : Nat → Nat)
    (h : ∀ j, j < 256 → coeff wHat j = (v j : Int)) :
    NTTinv wHat =
      poly fun j => (8347681 * coeff (nttNobleArray (schedule true) v) j) % (q : Int) := by
  unfold NTTinv
  dsimp only
  rw [invLoop_eq _ (by decide) _ _ (poly_size _), invLoopOps_inverse, noble_inverse,
    poly_congr _ _ h]

end MLDSA.FIPS204
