/- SPDX-License-Identifier: MIT -/
import MLDSA.Nist.Bits
import MLDSA.Verify

/-!
RejNTTPoly, ExpandA and SampleInBall of FIPS 204 against `expandNoble` and
`sampleNoble`. The standard squeezes three bytes, or one byte, at a time.
The Noble model filters a whole stream. Both stop on the same byte.
-/
namespace MLDSA.FIPS204

/-! ### Polynomials as arrays -/

theorem poly_size (f : Nat → Int) : (poly f).size = 256 := by
  simp [poly]

theorem coeff_poly (f : Nat → Int) (k : Nat) :
    coeff (poly f) k = if k < 256 then f k else 0 := by
  unfold coeff poly
  rw [Array.getD_eq_getD_getElem?, Array.getElem?_ofFn]
  split <;> rfl

theorem coeff_poly_lt (f : Nat → Int) (k : Nat) (hk : k < 256) : coeff (poly f) k = f k := by
  rw [coeff_poly, if_pos hk]

theorem poly_congr (f g : Nat → Int) (h : ∀ k, k < 256 → f k = g k) : poly f = poly g := by
  unfold poly
  congr 1
  funext k
  exact h k.val k.isLt

theorem coeff_set (c : Array Int) (i k : Nat) (x : Int) (hi : i < c.size) :
    coeff (c.setIfInBounds i x) k = if i = k then x else coeff c k := by
  unfold coeff
  simp only [Array.getD_eq_getD_getElem?, Array.getElem?_setIfInBounds, hi]
  split <;> simp_all

/-! ### RejNTTPoly and ExpandA -/

theorem coeffFromThreeBytes_eq (b0 b1 b2 : UInt8) :
    CoeffFromThreeBytes b0 b1 b2 =
      (if (b0.toNat + 256 * b1.toNat + 65536 * b2.toNat) % 8388608 < q then
        some ((b0.toNat + 256 * b1.toNat + 65536 * b2.toNat) % 8388608) else none) := by
  have h0 := b0.toNat_lt
  have h1 := b1.toNat_lt
  have h2 := b2.toNat_lt
  have e : (2 ^ 16 * (if b2.toNat > 127 then b2.toNat - 128 else b2.toNat) + 2 ^ 8 * b1.toNat
      + b0.toNat) = (b0.toNat + 256 * b1.toNat + 65536 * b2.toNat) % 8388608 := by
    split <;> omega
  simp only [CoeffFromThreeBytes, e]

/-- The loop of Algorithm 30 returns the first n accepted candidates. -/
theorem rejWhile_eq (m : Nat) : ∀ (n : Nat) (bs : Bytes), bs.length ≤ m →
    rejWhile n bs =
      if ((candidates bs).take n).length = n then some ((candidates bs).take n) else none := by
  induction m with
  | zero =>
    intro n bs hl
    have : bs = [] := List.eq_nil_of_length_eq_zero (by omega)
    subst this
    cases n <;> simp [rejWhile, candidates]
  | succ m ih =>
    intro n bs hl
    cases n with
    | zero => simp [rejWhile]
    | succ n =>
      match bs, hl with
      | [], _ => simp [rejWhile, candidates]
      | [_], _ => simp [rejWhile, candidates]
      | [_, _], _ => simp [rejWhile, candidates]
      | s0 :: s1 :: s2 :: ctx, hl =>
        have hc : ctx.length ≤ m := by
          simp only [List.length_cons] at hl
          omega
        rw [rejWhile, coeffFromThreeBytes_eq, candidates]
        by_cases hv : (s0.toNat + 256 * s1.toNat + 65536 * s2.toNat) % 8388608 < q
        · simp only [hv, if_true]
          rw [ih n ctx hc, List.take_succ_cons, List.length_cons]
          by_cases hh : ((candidates ctx).take n).length = n
          · simp [hh]
          · simp [hh]
        · simp only [hv, if_false]
          rw [ih (n + 1) ctx hc]

theorem rejNTTPoly_eq (H : Xof) (rho : Bytes) (r s : Nat) :
    (RejNTTPoly H (rho ++ IntegerToBytes s 1 ++ IntegerToBytes r 1)).map List.toArray =
      expandA H rho r s := by
  unfold RejNTTPoly expandA
  rw [rejWhile_eq _ _ _ (Nat.le_refl _), IntegerToBytes_one, IntegerToBytes_one,
    List.append_assoc]
  dsimp only [List.cons_append, List.nil_append]
  split <;> rfl

private theorem mapM_map {α β γ : Type} (f : α → Option β) (g : β → γ) (xs : List α) :
    xs.mapM (fun x => (f x).map g) = (xs.mapM f).map (List.map g) := by
  induction xs with
  | nil => rfl
  | cons x xs ih =>
    rw [List.mapM_cons, List.mapM_cons, ih]
    cases f x with
    | none => rfl
    | some y => cases xs.mapM f <;> rfl

/-- The matrix of an expanded Noble key, from the matrix of ExpandA. -/
def matrixOf (A : List (List (List Nat))) : Array (Array (Array Nat)) :=
  (A.map fun row => (row.map List.toArray).toArray).toArray

/-- Noble's key expansion is ExpandA, the transform of t1·2^d and tr. -/
theorem expandNoble_eq (p : Level) (H : Xof) (pk : Bytes) :
    expandNoble p H pk =
      (ExpandA p H (pk.take 32)).map fun A =>
        ⟨matrixOf A, ((List.range p.k).map fun i => transformN false (shifted pk i)).toArray,
          H.hash pk 64⟩ := by
  have hrow (i : Nat) :
      (do let row ← (List.range p.l).mapM (expandA H (pk.take 32) i); pure row.toArray) =
        ((List.range p.l).mapM fun s =>
          RejNTTPoly H (pk.take 32 ++ IntegerToBytes s 1 ++ IntegerToBytes i 1)).map
          (fun row => (row.map List.toArray).toArray) := by
    have hf : expandA H (pk.take 32) i = fun s =>
        (RejNTTPoly H (pk.take 32 ++ IntegerToBytes s 1 ++ IntegerToBytes i 1)).map
          List.toArray := by
      funext s
      exact (rejNTTPoly_eq H _ i s).symm
    rw [hf, mapM_map]
    cases (List.range p.l).mapM fun s =>
      RejNTTPoly H (pk.take 32 ++ IntegerToBytes s 1 ++ IntegerToBytes i 1) <;> rfl
  unfold expandNoble expandWith
  rw [batch_key_eq 56 (by decide)]
  simp only [hrow]
  rw [mapM_map]
  unfold ExpandA matrixOf
  cases (List.range p.k).mapM fun r => (List.range p.l).mapM fun s =>
    RejNTTPoly H (pk.take 32 ++ IntegerToBytes s 1 ++ IntegerToBytes r 1) <;> rfl

theorem getD_map_toArray {α β : Type} (l : List α) (g : α → β) (i : Nat) (d : α) (d' : β)
    (hd : g d = d') : (l.map g).toArray.getD i d' = g (l.getD i d) := by
  subst hd
  rw [Array.getD_eq_getD_getElem?, List.getElem?_toArray, List.getElem?_map,
    List.getD_eq_getElem?_getD]
  cases l[i]? <;> rfl

theorem getD_toArray {α : Type} (l : List α) (i : Nat) (d : α) :
    l.toArray.getD i d = l.getD i d := by
  rw [Array.getD_eq_getD_getElem?, List.getElem?_toArray, List.getD_eq_getElem?_getD]

/-- Coefficient n of entry (i, j) of the expanded matrix. -/
theorem matrixOf_get (A : List (List (List Nat))) (i j n : Nat) :
    (((matrixOf A).getD i #[]).getD j #[]).getD n 0 = ((A.getD i []).getD j []).getD n 0 := by
  unfold matrixOf
  rw [getD_map_toArray A (fun row => (row.map List.toArray).toArray) i [] #[] rfl,
    getD_map_toArray (A.getD i []) List.toArray j [] #[] rfl, getD_toArray]

/-! ### SampleInBall -/

theorem bit_getD (z : List Bool) (m : Nat) :
    z.getD m false = decide (bitsNat z / 2 ^ m % 2 = 1) := by
  induction m generalizing z with
  | zero =>
    cases z with
    | nil => simp [bitsNat]
    | cons b bs =>
      have : (b.toNat + 2 * bitsNat bs) % 2 = b.toNat := by cases b <;> simp <;> omega
      cases b <;> simp [bitsNat, this]
  | succ m ih =>
    cases z with
    | nil => simp [bitsNat]
    | cons b bs =>
      have hb : b.toNat ≤ 1 := by cases b <;> simp
      have e : (b.toNat + 2 * bitsNat bs) / 2 ^ (m + 1) = bitsNat bs / 2 ^ m := by
        rw [Nat.pow_succ, Nat.mul_comm (2 ^ m) 2, ← Nat.div_div_eq_div_mul]
        congr 1
        omega
      rw [List.getD_cons_succ, ih, bitsNat, e]

open Ball in
/-- Lines 7 to 10 of Algorithm 29 skip the bytes that Noble's loop rejects. -/
private theorem noble_squeeze (n i s : Nat) (f : Signed) (ctx : Bytes) :
    noble (n + 1) i s f (ctx.map UInt8.toNat) =
      match squeezeIndex i ctx with
      | none => none
      | some (j, rest) => noble n (i + 1) (s / 2) (insertN i j s f) (rest.map UInt8.toNat) := by
  induction ctx with
  | nil => rfl
  | cons b ctx ih =>
    rw [List.map_cons, noble, squeezeIndex]
    by_cases hb : b.toNat ≤ i
    · rw [if_pos hb, if_neg (by omega)]
    · rw [if_neg hb, if_pos (by omega), ih]

open Ball in
/-- The loop of Algorithm 29 on an array against Noble's loop on a function. -/
private theorem ball_eq (h : List Bool) (tau : Nat) :
    ∀ (n i s : Nat) (c : Array Int) (f : Signed) (ctx : Bytes),
      c.size = 256 → (∀ k, coeff c k = f k) → i + n ≤ 256 → 256 ≤ i + tau →
      (∀ m, h.getD (i + tau - 256 + m) false = decide (s / 2 ^ m % 2 = 1)) →
      (noble n i s f (ctx.map UInt8.toNat)).map (fun r k => Ball.repr (r.2.1 k)) =
        (ballFor h tau n i ctx c).map (fun c' k => Ball.repr (coeff c' k)) := by
  intro n
  induction n with
  | zero =>
    intro i s c f ctx _ hcf _ _ _
    simp only [noble, ballFor, Option.map_some]
    congr 1
    funext k
    rw [hcf]
  | succ n ih =>
    intro i s c f ctx hsize hcf hin htau hbits
    rw [noble_squeeze, ballFor]
    cases hsq : squeezeIndex i ctx with
    | none => rfl
    | some jr =>
      obtain ⟨j, rest⟩ := jr
      have hj : j ≤ i := by
        clear ih hbits hcf
        induction ctx with
        | nil => simp [squeezeIndex] at hsq
        | cons b ctx ihc =>
          rw [squeezeIndex] at hsq
          split at hsq
          · exact ihc hsq
          · simp only [Option.some.injEq, Prod.mk.injEq] at hsq
            omega
      dsimp only
      apply ih
      · simp [hsize]
      · intro k
        have hsign : (if h.getD (i + tau - 256) false = true then (-1 : Int) else 1) =
            1 - 2 * ((s % 2 : Nat) : Int) := by
          have h0 := hbits 0
          rw [Nat.add_zero, Nat.pow_zero, Nat.div_one] at h0
          rw [h0]
          have hs : s % 2 = 0 ∨ s % 2 = 1 := by omega
          rcases hs with hs | hs <;> simp [hs]
        rw [coeff_set _ _ _ _ (by simp [hsize]; omega), coeff_set _ _ _ _ (by omega), hsign,
          insertN, hcf, hcf]
        by_cases hkj : j = k
        · rw [if_pos hkj, if_pos (show k = j from hkj.symm)]
        · rw [if_neg hkj, if_neg (show ¬k = j from fun e => hkj e.symm)]
          by_cases hki : i = k
          · rw [if_pos hki, if_pos (show k = i from hki.symm)]
          · rw [if_neg hki, if_neg (show ¬k = i from fun e => hki e.symm)]
      · omega
      · omega
      · intro m
        have := hbits (m + 1)
        rw [show i + 1 + tau - 256 + m = i + tau - 256 + (m + 1) by omega, this,
          Nat.pow_succ, Nat.mul_comm, Nat.div_div_eq_div_mul]

/-- Algorithm 29 gives the challenge of the Noble model, residue by residue. -/
theorem sampleInBall_eq (p : Level) (H : Xof) (cTilde : Bytes) :
    sampleNoble p (signs (H.ball cTilde)) (draws (H.ball cTilde)) =
      (SampleInBall p H cTilde).map fun c k => Ball.repr (coeff c k) := by
  have htau : 0 < p.tau ∧ p.tau ≤ 256 := by cases p <;> decide
  have hmap (l : Bytes) : (l.map UInt8.toNat).map (· % 256) = l.map UInt8.toNat := by
    rw [List.map_map]
    apply List.map_congr_left
    intro b _
    have := b.toNat_lt
    simp only [Function.comp]
    omega
  unfold sampleNoble Ball.runN SampleInBall draws signs
  rw [hmap]
  by_cases hshort : (H.ball cTilde).length < 8
  · rw [if_pos hshort, List.drop_eq_nil_of_le (by omega)]
    obtain ⟨n, hn⟩ : ∃ n, p.tau = n + 1 := ⟨p.tau - 1, by omega⟩
    rw [hn]
    rfl
  · rw [if_neg hshort]
    dsimp only
    apply ball_eq
    · exact poly_size _
    · intro k
      rw [coeff_poly]
      split <;> rfl
    · omega
    · omega
    · intro m
      rw [show 256 - p.tau + p.tau - 256 + m = m by omega, bit_getD, bitsNat_BytesToBits]

end MLDSA.FIPS204
