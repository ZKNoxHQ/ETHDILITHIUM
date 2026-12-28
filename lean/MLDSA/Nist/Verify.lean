/- SPDX-License-Identifier: MIT -/
import MLDSA.Nist.Decode

/-!
ML-DSA.Verify of FIPS 204 (Algorithms 3 and 8) against `verifyNoble`.
-/
namespace MLDSA.FIPS204

/-! ### Residues and natural representatives -/

private theorem cast_toNat_emod (x : Int) :
    (((x % (q : Int)).toNat : Nat) : Int) = x % (q : Int) :=
  Int.toNat_of_nonneg (Int.emod_nonneg _ (by decide))

private theorem mul_emod_right (a x : Int) :
    (a * (x % (q : Int))) % (q : Int) = (a * x) % (q : Int) := by
  rw [Int.mul_emod, Int.emod_emod, ← Int.mul_emod]

private theorem mul_emod_left (x a : Int) :
    ((x % (q : Int)) * a) % (q : Int) = (x * a) % (q : Int) := by
  rw [Int.mul_emod, Int.emod_emod, ← Int.mul_emod]

private theorem mul_emod_both (a x : Int) :
    ((a % (q : Int)) * (x % (q : Int))) % (q : Int) = (a * x) % (q : Int) := by
  rw [← Int.mul_emod]

theorem toCoeffs_get (g : Nat → Nat) (n : Nat) (h : n < 256) : (toCoeffs g).getD n 0 = g n := by
  unfold toCoeffs
  rw [Array.getD_eq_getD_getElem?, Array.getElem?_ofFn]
  simp [h]

/-- A coefficient of a Noble transform, as the residue of the network output. -/
theorem transformN_get (inv : Bool) (v : Nat → Nat) (n : Nat) (h : n < 256) :
    ((transformN inv v).getD n 0 : Int) =
      coeff (nttNobleArray (schedule inv) v) n % (q : Int) := by
  unfold transformN
  dsimp only
  rw [toCoeffs_get _ _ h, nttRead, cast_toNat_emod]
  rfl

theorem coeff_AddNTT (a b : Array Int) (j : Nat) (hj : j < 256) :
    coeff (AddNTT a b) j = (coeff a j + coeff b j) % (q : Int) := coeff_poly_lt _ _ hj

theorem coeff_MultiplyNTT (a b : Array Int) (j : Nat) (hj : j < 256) :
    coeff (MultiplyNTT a b) j = (coeff a j * coeff b j) % (q : Int) := coeff_poly_lt _ _ hj

theorem coeff_SubNTT (a b : Array Int) (j : Nat) (hj : j < 256) :
    coeff (SubNTT a b) j = (coeff a j - coeff b j) % (q : Int) := coeff_poly_lt _ _ hj

/-- Coefficient j of a row of MatrixVectorNTT. -/
private theorem coeff_fold (M V : Nat → Array Int) (L : List Nat) (a0 : Array Int) (j : Nat)
    (hj : j < 256) :
    coeff (L.foldl (fun acc s => AddNTT acc (MultiplyNTT (M s) (V s))) a0) j =
      L.foldl (fun acc s => (acc + (coeff (M s) j * coeff (V s) j) % (q : Int)) % (q : Int))
        (coeff a0 j) := by
  induction L generalizing a0 with
  | nil => rfl
  | cons s L ih =>
    rw [List.foldl_cons, List.foldl_cons, ih, coeff_AddNTT _ _ _ hj, coeff_MultiplyNTT _ _ _ hj]

/-- The eager accumulation of Noble on naturals is that of the standard. -/
private theorem fold_cast (aN zN : Nat → Nat) (aZ zZ : Nat → Int) (L : List Nat) (acc : Nat)
    (h : ∀ s ∈ L, (aZ s * zZ s) % (q : Int) = ((aN s * zN s : Nat) : Int) % (q : Int)) :
    ((L.foldl (fun acc s => (acc + (aN s * zN s) % q) % q) acc : Nat) : Int) =
      L.foldl (fun acc s => (acc + (aZ s * zZ s) % (q : Int)) % (q : Int)) (acc : Int) := by
  induction L generalizing acc with
  | nil => rfl
  | cons s L ih =>
    rw [List.foldl_cons, List.foldl_cons, ih _ (fun t ht => h t (by simp [ht])),
      Int.natCast_emod, Int.natCast_add, Int.natCast_emod, h s (by simp)]

/-! ### The two algorithms in closed form -/

theorem verifyNoble_def (p : Level) (H : Xof) (pk msg sig ctx : Bytes) :
    verifyNoble p H pk msg sig ctx =
      if pk.length ≠ p.pkBytes ∨ ctx.length > 255 then none
      else (expandNoble p H pk).bind fun key => coreNoble p H key msg sig ctx := by
  unfold verifyNoble
  by_cases h : pk.length ≠ p.pkBytes ∨ ctx.length > 255
  · rw [if_pos h]
    rcases h with h | h <;> simp [h]
  · rw [if_neg h]
    have h1 : pk.length = p.pkBytes := by
      apply Decidable.byContradiction
      intro hh
      exact h (Or.inl hh)
    have h2 : ¬ctx.length > 255 := fun hh => h (Or.inr hh)
    simp [h1, h2]

theorem coreNoble_def (p : Level) (H : Xof) (key : Key) (msg sig ctx : Bytes) :
    coreNoble p H key msg sig ctx =
      if sig.length ≠ p.sigBytes then some false
      else match hintsNoble p (indices p sig) (counts p sig) with
        | none => some false
        | some h =>
          if goodN p (fields p sig) = false then some false
          else
            (sampleNoble p (signs (H.ball (sig.take p.ct))) (draws (H.ball (sig.take p.ct)))).map
              fun c => decide (sig.take p.ct =
                H.hash (H.hash (msgN key.tr ctx msg) 64 ++ wN p key (fields p sig) h c) p.ct) := by
  unfold coreNoble
  by_cases hs : sig.length = p.sigBytes
  · rw [if_neg (not_not_intro hs)]
    cases hh : hintsNoble p (indices p sig) (counts p sig) with
    | none => simp [hs, hh]
    | some h =>
      by_cases hg : goodN p (fields p sig) = true
      · simp [hs, hh, hg]
        cases sampleNoble p (signs (H.ball (sig.take p.ct))) (draws (H.ball (sig.take p.ct))) <;> rfl
      · simp [hs, hh, hg]
  · rw [if_pos hs]
    simp [hs]

/-- Lines 9 and 10 of Algorithm 8. -/
def w1Of (p : Level) (h : List (Nat → Bool)) (AHat : List (List (List Nat))) (c : Array Int)
    (t1 z : List (Array Int)) : List (Array Int) :=
  let zHat := z.map NTT
  let cHat := NTT c
  let tHat := t1.map fun t => NTT (poly fun n => coeff t n * 2 ^ d)
  let Az := MatrixVectorNTT p (entry AHat) zHat
  let w'Approx := (List.range p.k).map fun i =>
    NTTinv (SubNTT (Az.getD i #[]) (MultiplyNTT cHat (tHat.getD i #[])))
  (List.range p.k).map fun i =>
    let hint := h.getD i (fun _ => false)
    let w := w'Approx.getD i #[]
    poly fun n => UseHint p (hint n) (coeff w n)

theorem verify_internal_def (p : Level) (H : Xof) (pk M' sigma : Bytes) :
    Verify_internal p H pk M' sigma =
      if pk.length ≠ pkLength p ∨ sigma.length ≠ sigLength p then some false
      else match (sigDecode p sigma).2.2 with
        | none => some false
        | some h =>
          match ExpandA p H (pkDecode p pk).1 with
          | none => none
          | some AHat =>
            match SampleInBall p H (sigDecode p sigma).1 with
            | none => none
            | some c =>
              some (normBelow p (sigDecode p sigma).2.1 (p.gamma1 - p.beta) &&
                decide ((sigDecode p sigma).1 =
                  H.hash (H.hash (H.hash pk 64 ++ M') 64 ++
                    w1Encode p (w1Of p h AHat c (pkDecode p pk).2 (sigDecode p sigma).2.1))
                    (lambda p / 4))) := rfl

/-! ### Line 9 of Algorithm 8, coefficient by coefficient -/

/-- The key of the Noble model, from the output of ExpandA. -/
def keyOf (p : Level) (pk tr : Bytes) (A : List (List (List Nat))) : Key :=
  ⟨matrixOf A, ((List.range p.k).map fun i => transformN false (shifted pk i)).toArray, tr⟩

/-- The challenge of the Noble model, from the output of SampleInBall. -/
def challengeOf (c : Array Int) : Nat → Nat := fun k => Ball.repr (coeff c k)

/-- The response of the Noble model before its transform, polynomial s. -/
def responseOf (p : Level) (sigma : Bytes) (s : Nat) : Nat → Nat := fun k =>
  (zNoble p (fieldN p.zBits (fields p sigma) (256 * s + k)) % (q : Int)).toNat

private theorem getD_map_lt {α β : Type} (l : List α) (f : α → β) (i : Nat) (d : α) (d' : β)
    (h : i < l.length) : (l.map f).getD i d' = f (l.getD i d) := by
  rw [List.getD_eq_getElem?_getD, List.getElem?_map, List.getD_eq_getElem?_getD,
    List.getElem?_eq_getElem h]
  rfl

private theorem getD_range_toArray {α : Type} (f : Nat → α) (n i : Nat) (d : α) (h : i < n) :
    ((List.range n).map f).toArray.getD i d = f i := by
  rw [getD_toArray, getD_map_range _ _ _ _ h]

private theorem z_length (p : Level) (sigma : Bytes) : (sigDecode p sigma).2.1.length = p.l := by
  simp [sigDecode]

private theorem t1_length (p : Level) (pk : Bytes) : (pkDecode p pk).2.length = p.k := by
  simp [pkDecode]

/-- NTT(z[s]) is the forward network on Noble's response. -/
private theorem zHat_eq (p : Level) (sigma : Bytes) (s : Nat) (hs : s < p.l) :
    ((sigDecode p sigma).2.1.map NTT).getD s #[] =
      nttNobleArray (schedule false) (responseOf p sigma s) := by
  rw [getD_map_lt _ _ _ #[] _ (by rw [z_length]; exact hs)]
  apply ntt_eq
  intro j hj
  rw [sigDecode_z p sigma s j hs hj, responseOf, cast_toNat_emod,
    z_decode p _ (field_bound p _ _)]

private theorem zNoble_get (p : Level) (sigma : Bytes) (s j : Nat) (hs : s < p.l)
    (hj : j < 256) :
    ((((responseN p (fields p sigma)).getD s #[]).getD j 0 : Nat) : Int) =
      coeff (nttNobleArray (schedule false) (responseOf p sigma s)) j % (q : Int) := by
  unfold responseN
  rw [getD_range_toArray _ _ _ _ hs]
  exact transformN_get false _ j hj

/-- NTT(t1[i]·2^d) is the forward network on Noble's shifted t1. -/
private theorem tHat_eq (p : Level) (pk : Bytes) (i : Nat) (hi : i < p.k) :
    ((pkDecode p pk).2.map fun t => NTT (poly fun n => coeff t n * 2 ^ d)).getD i #[] =
      nttNobleArray (schedule false) (shifted pk i) := by
  rw [getD_map_lt _ _ _ #[] _ (by rw [t1_length]; exact hi)]
  apply ntt_eq
  intro j hj
  have h2 : (2 : Int) ^ d = 8192 := by decide
  rw [coeff_poly_lt _ _ hj, pkDecode_t1 p pk i j hi hj, h2]
  have hb : fieldN 10 (little ((pk.drop (32 + 320 * i)).take 320)) j < 1024 :=
    Nat.mod_lt _ (by decide)
  show _ = ((fieldN 10 (little ((pk.drop (32 + 320 * i)).take 320)) j * 8192 : Nat) : Int)
  unfold q
  omega

private theorem tNoble_get (p : Level) (pk tr : Bytes) (A : List (List (List Nat)))
    (i j : Nat) (hi : i < p.k) (hj : j < 256) :
    (((((keyOf p pk tr A).t.getD i #[]).getD j 0 : Nat)) : Int) =
      coeff (nttNobleArray (schedule false) (shifted pk i)) j % (q : Int) := by
  unfold keyOf
  dsimp only
  rw [getD_range_toArray _ _ _ _ hi]
  exact transformN_get false _ j hj

/-- NTT(c) is the forward network on Noble's challenge. -/
private theorem cHat_eq (c : Array Int) :
    NTT c = nttNobleArray (schedule false) (challengeOf c) := by
  apply ntt_eq
  intro j _
  rw [challengeOf, Ball.repr, cast_toNat_emod]

/-- Row i of Â ∘ NTT(z): the eager sum of the Noble model. -/
private theorem Az_eq (p : Level) (pk tr sigma : Bytes) (A : List (List (List Nat)))
    (i j : Nat) (hi : i < p.k) (hj : j < 256) :
    coeff ((MatrixVectorNTT p (entry A) ((sigDecode p sigma).2.1.map NTT)).getD i #[]) j =
      (((matrixInput p (keyOf p pk tr A) (responseN p (fields p sigma)) i j).foldl
        (fun acc ab => (acc + (ab.1 * ab.2) % q) % q) 0 : Nat) : Int) := by
  unfold MatrixVectorNTT matrixInput
  rw [getD_map_range _ _ _ _ hi, List.foldl_map,
    coeff_fold (entry A i) (fun s => ((sigDecode p sigma).2.1.map NTT).getD s #[]) _ _ j hj,
    coeff_poly_lt _ _ hj]
  symm
  apply fold_cast
    (fun s => (((keyOf p pk tr A).a.getD i #[]).getD s #[]).getD j 0)
    (fun s => ((responseN p (fields p sigma)).getD s #[]).getD j 0)
  intro s hs
  have hs' : s < p.l := List.mem_range.mp hs
  have ha : coeff (entry A i s) j =
      (((((keyOf p pk tr A).a.getD i #[]).getD s #[]).getD j 0 : Nat) : Int) := by
    unfold entry keyOf
    dsimp only
    rw [coeff_poly_lt _ _ hj, matrixOf_get]
  rw [ha, zHat_eq p sigma s hs', Int.natCast_mul, zNoble_get p sigma s j hs' hj, mul_emod_right]

/-- Line 9 before the inverse transform, as a canonical residue. -/
private theorem dot_eq (p : Level) (pk tr sigma : Bytes) (A : List (List (List Nat)))
    (c : Array Int) (i j : Nat) (hi : i < p.k) (hj : j < 256) :
    coeff (SubNTT ((MatrixVectorNTT p (entry A) ((sigDecode p sigma).2.1.map NTT)).getD i #[])
        (MultiplyNTT (NTT c)
          (((pkDecode p pk).2.map fun t => NTT (poly fun n => coeff t n * 2 ^ d)).getD i #[])))
      j =
      ((dotNoble (matrixInput p (keyOf p pk tr A) (responseN p (fields p sigma)) i j)
        ((transformN false (challengeOf c)).getD j 0)
        (((keyOf p pk tr A).t.getD i #[]).getD j 0) : Nat) : Int) := by
  rw [coeff_SubNTT _ _ _ hj, coeff_MultiplyNTT _ _ _ hj, Az_eq p pk tr sigma A i j hi hj,
    cHat_eq, tHat_eq p pk i hi, dotNoble_def, cast_toNat_emod, Int.natCast_emod, Int.natCast_mul,
    transformN_get false _ j hj, tNoble_get p pk tr A i j hi hj, mul_emod_both]

/-! ### Lines 10 to 13 -/

private theorem w1Of_get (p : Level) (h : List (Nat → Bool)) (A : List (List (List Nat)))
    (c : Array Int) (t1 z : List (Array Int)) (i : Nat) (hi : i < p.k) :
    (w1Of p h A c t1 z).getD i #[] =
      poly fun n => UseHint p (h.getD i (fun _ => false) n)
        (coeff (NTTinv (SubNTT ((MatrixVectorNTT p (entry A) (z.map NTT)).getD i #[])
          (MultiplyNTT (NTT c)
            ((t1.map fun t => NTT (poly fun n => coeff t n * 2 ^ d)).getD i #[])))) n) := by
  unfold w1Of
  dsimp only
  rw [getD_map_range _ _ _ _ hi, getD_map_range _ _ _ _ hi]

/-- SimpleBitPack writes the packed fields of `Codec.lean`, little endian. -/
theorem simpleBitPack_eq (w : Array Int) (b c : Nat) (hc : bitlen b = c) :
    SimpleBitPack w b =
      emitLE (32 * c) (packN c ((List.range 256).map fun n => (coeff w n).toNat)) := by
  unfold SimpleBitPack
  rw [hc, ← List.flatMap_map (fun n => (coeff w n).toNat) (fun x => IntegerToBits x c),
    BitsToBytes_eq _ (32 * c) (by rw [fields_length]; simp; omega), bitsNat_fields]

/-- w1Encode of row i is the row that the Noble model hashes. -/
private theorem row_eq (p : Level) (pk tr sigma : Bytes) (A : List (List (List Nat)))
    (c : Array Int) (h : List (Nat → Bool)) (i : Nat) (hi : i < p.k) :
    SimpleBitPack ((w1Of p h A c (pkDecode p pk).2 (sigDecode p sigma).2.1).getD i #[])
        ((q - 1) / (2 * p.gamma2) - 1) =
      nobleRow p (keyOf p pk tr A) (responseN p (fields p sigma))
        (transformN false (challengeOf c)) h i := by
  obtain ⟨_, _, _, _, _, hm, hw, _⟩ := derived p
  rw [w1Of_get p h A c _ _ i hi, simpleBitPack_eq _ _ p.wBits (by rw [hm, hw])]
  unfold nobleRow
  refine congrArg (fun l => emitLE (32 * p.wBits) (packN p.wBits l)) ?_
  apply List.map_congr_left
  intro n hn
  have hn' : n < 256 := List.mem_range.mp hn
  rw [coeff_poly_lt _ _ hn',
    nttInv_eq _ _ (fun j hj => dot_eq p pk tr sigma A c i j hi hj), coeff_poly_lt _ _ hn',
    List.getD_eq_getElem?_getD]
  have hr : ((8347681 : Int) * coeff (nttNobleArray (schedule true) fun k =>
        dotNoble (matrixInput p (keyOf p pk tr A) (responseN p (fields p sigma)) i k)
          ((transformN false (challengeOf c)).getD k 0)
          (((keyOf p pk tr A).t.getD i #[]).getD k 0)) n) % (q : Int) =
      ((invScaled (transformN true fun k =>
        dotNoble (matrixInput p (keyOf p pk tr A) (responseN p (fields p sigma)) i k)
          ((transformN false (challengeOf c)).getD k 0)
          (((keyOf p pk tr A).t.getD i #[]).getD k 0)) n : Nat) : Int) := by
    rw [invScaled, Int.natCast_emod, Int.natCast_mul, transformN_get true _ n hn', mul_emod_left,
      Int.mul_comm]
    rfl
  have hlt : ∀ v : Array Nat, invScaled v n < q := fun v => Nat.mod_lt _ (by decide)
  rw [hr, useHint_eq p _ _ (hlt _), Int.toNat_natCast]

/-- The norm test of line 13 is the range test of the Noble model. -/
private theorem norm_cell (p : Level) (f : Nat) (hf : f < 2 * p.gamma1) :
    normZq ((p.gamma1 : Int) - f) < p.gamma1 - p.beta ↔ zGoodNoble p f = true := by
  rw [← zGood_eq p f hf]
  simp only [zGoodEvm, decide_eq_true_eq]
  unfold normZq modpm
  dsimp only
  by_cases hc : ((p.gamma1 : Int) - f) % ((q : Nat) : Int) > ((q / 2 : Nat) : Int)
  · rw [if_pos hc]
    have := Int.natAbs_eq (((p.gamma1 : Int) - f) % ((q : Nat) : Int) - ((q : Nat) : Int))
    cases p <;> simp only [Level.gamma1, Level.beta, q, Int.cast_ofNat_Int, Nat.reduceDiv] at * <;> omega
  · rw [if_neg hc]
    have := Int.natAbs_eq (((p.gamma1 : Int) - f) % ((q : Nat) : Int))
    cases p <;> simp only [Level.gamma1, Level.beta, q, Int.cast_ofNat_Int, Nat.reduceDiv] at * <;> omega

private theorem norm_eq (p : Level) (sigma : Bytes) :
    normBelow p (sigDecode p sigma).2.1 (p.gamma1 - p.beta) = goodN p (fields p sigma) := by
  unfold normBelow goodN
  apply Bool.eq_iff_iff.mpr
  simp only [List.all_eq_true, List.mem_range, decide_eq_true_eq]
  constructor
  · intro h t ht
    have hi : t / 256 < p.l := (Nat.div_lt_iff_lt_mul (by decide)).mpr ht
    have hj : t % 256 < 256 := Nat.mod_lt _ (by decide)
    have ht' := h (t / 256) hi (t % 256) hj
    rw [sigDecode_z p sigma _ _ hi hj, Nat.div_add_mod] at ht'
    exact (norm_cell p _ (field_bound p _ _)).mp ht'
  · intro h i hi j hj
    rw [sigDecode_z p sigma i j hi hj]
    exact (norm_cell p _ (field_bound p _ _)).mpr (h (256 * i + j) (by omega))

/-! ### ML-DSA.Verify -/

/-- The finite XOF streams suffice for lines 5 and 8 of Algorithm 8: the loops
of RejNTTPoly and of SampleInBall end before their streams do. -/
def Enough (p : Level) (H : Xof) (pk sigma : Bytes) : Prop :=
  (ExpandA p H (pkDecode p pk).1).isSome ∧ (SampleInBall p H (sigDecode p sigma).1).isSome

/-- FIPS 204 ML-DSA.Verify and the Noble model give the same answer on every
public key of the right length, every message, signature and context, as
soon as the XOF streams are long enough for the two sampling loops. -/
theorem verify_eq_noble (p : Level) (H : Xof) (pk M sigma ctx : Bytes)
    (hpk : pk.length = p.pkBytes) (enough : Enough p H pk sigma) :
    Verify p H pk M sigma ctx = verifyNoble p H pk M sigma ctx := by
  obtain ⟨A, hA⟩ := Option.isSome_iff_exists.mp enough.1
  obtain ⟨c, hc⟩ := Option.isSome_iff_exists.mp enough.2
  obtain ⟨hct, _, _, _, _, _, _, hpl, hsl⟩ := derived p
  unfold Verify
  rw [verifyNoble_def]
  by_cases hctx : ctx.length > 255
  · rw [if_pos hctx, if_pos (Or.inr hctx)]
  · have hnot : ¬(pk.length ≠ p.pkBytes ∨ ctx.length > 255) := by
      intro hh
      rcases hh with hh | hh
      · exact hh hpk
      · exact hctx hh
    rw [if_neg hctx, if_neg hnot, expandNoble_eq, ← pkDecode_rho p pk, hA]
    show Verify_internal p H pk _ sigma = coreNoble p H (keyOf p pk (H.hash pk 64) A) M sigma ctx
    rw [verify_internal_def, coreNoble_def, hpl, hsl]
    by_cases hs : sigma.length = p.sigBytes
    · have hlen : ¬(pk.length ≠ p.pkBytes ∨ sigma.length ≠ p.sigBytes) := by
        intro hh
        rcases hh with hh | hh
        · exact hh hpk
        · exact hh hs
      rw [if_neg hlen, if_neg (not_not_intro hs), sigDecode_h p sigma hs]
      cases hh : hintsNoble p (indices p sigma) (counts p sigma) with
      | none => rfl
      | some h =>
        have hw : w1Encode p (w1Of p h A c (pkDecode p pk).2 (sigDecode p sigma).2.1) =
            wN p (keyOf p pk (H.hash pk 64) A) (fields p sigma) h (challengeOf c) := by
          unfold w1Encode wN
          apply flatMap_congr
          intro i hi
          exact row_eq p pk (H.hash pk 64) sigma A c h i (List.mem_range.mp hi)
        have hm : H.hash pk 64 ++ (IntegerToBytes 0 1 ++ IntegerToBytes ctx.length 1 ++ ctx ++ M) =
            msgN (keyOf p pk (H.hash pk 64) A).tr ctx M := by
          simp [msgN, keyOf, IntegerToBytes_one]
        have hsample := sampleInBall_eq p H (sigma.take p.ct)
        rw [sigDecode_c] at hc
        rw [hc] at hsample
        dsimp only
        rw [hA]
        dsimp only
        rw [sigDecode_c, hc]
        dsimp only
        rw [hsample, norm_eq, hw, hm, hct]
        cases goodN p (fields p sigma) <;> rfl
    · have hlen : pk.length ≠ p.pkBytes ∨ sigma.length ≠ p.sigBytes := Or.inr hs
      rw [if_pos hlen, if_pos hs]

/-- An accepted signature never comes from a stream that ended too early:
acceptance in the standard gives the key length and the two streams. -/
theorem enough_of_verify (p : Level) (H : Xof) (pk M sigma ctx : Bytes)
    (h : Verify p H pk M sigma ctx = some true) :
    pk.length = p.pkBytes ∧ Enough p H pk sigma := by
  obtain ⟨_, _, _, _, _, _, _, hpl, _⟩ := derived p
  unfold Verify at h
  by_cases hctx : ctx.length > 255
  · rw [if_pos hctx] at h
    exact absurd h (by simp)
  · rw [if_neg hctx] at h
    dsimp only at h
    rw [verify_internal_def] at h
    by_cases hlen : pk.length ≠ pkLength p ∨ sigma.length ≠ sigLength p
    · rw [if_pos hlen] at h
      exact absurd h (by simp)
    · rw [if_neg hlen] at h
      have hpk : pk.length = p.pkBytes := by
        rw [← hpl]
        apply Decidable.byContradiction
        intro hh
        exact hlen (Or.inl hh)
      refine ⟨hpk, ?_⟩
      unfold Enough
      cases hh : (sigDecode p sigma).2.2 with
      | none => rw [hh] at h; exact absurd h (by simp)
      | some hint =>
        rw [hh] at h
        dsimp only at h
        cases hA : ExpandA p H (pkDecode p pk).1 with
        | none => rw [hA] at h; exact absurd h (by simp)
        | some A =>
          rw [hA] at h
          dsimp only at h
          cases hc : SampleInBall p H (sigDecode p sigma).1 with
          | none => rw [hc] at h; exact absurd h (by simp)
          | some c => exact ⟨rfl, rfl⟩

/-- Acceptance in the Noble model gives the key length and the two streams. -/
theorem enough_of_noble (p : Level) (H : Xof) (pk M sigma ctx : Bytes)
    (h : verifyNoble p H pk M sigma ctx = some true) :
    pk.length = p.pkBytes ∧ Enough p H pk sigma := by
  rw [verifyNoble_def] at h
  by_cases hdom : pk.length ≠ p.pkBytes ∨ ctx.length > 255
  · rw [if_pos hdom] at h
    exact absurd h (by simp)
  · rw [if_neg hdom, expandNoble_eq, ← pkDecode_rho p pk] at h
    have hpk : pk.length = p.pkBytes := by
      apply Decidable.byContradiction
      intro hh
      exact hdom (Or.inl hh)
    refine ⟨hpk, ?_⟩
    unfold Enough
    cases hA : ExpandA p H (pkDecode p pk).1 with
    | none => rw [hA] at h; exact absurd h (by simp)
    | some A =>
      rw [hA] at h
      change coreNoble p H (keyOf p pk (H.hash pk 64) A) M sigma ctx = some true at h
      rw [coreNoble_def] at h
      by_cases hs : sigma.length ≠ p.sigBytes
      · rw [if_pos hs] at h
        exact absurd h (by simp)
      · rw [if_neg hs] at h
        cases hh : hintsNoble p (indices p sigma) (counts p sigma) with
        | none => rw [hh] at h; exact absurd h (by simp)
        | some hint =>
          rw [hh] at h
          dsimp only at h
          by_cases hg : goodN p (fields p sigma) = false
          · rw [if_pos hg] at h
            exact absurd h (by simp)
          · rw [if_neg hg, sampleInBall_eq, ← sigDecode_c p sigma] at h
            cases hc : SampleInBall p H (sigDecode p sigma).1 with
            | none => rw [hc] at h; exact absurd h (by simp)
            | some c => exact ⟨rfl, rfl⟩

/-- **FIPS 204 and the Noble model accept the same signatures.** No hypothesis:
every level, every key, message, signature and context, every pair of XOF
streams. -/
theorem accept_iff (p : Level) (H : Xof) (pk M sigma ctx : Bytes) :
    Verify p H pk M sigma ctx = some true ↔ verifyNoble p H pk M sigma ctx = some true := by
  constructor
  · intro h
    obtain ⟨hpk, enough⟩ := enough_of_verify p H pk M sigma ctx h
    rw [← verify_eq_noble p H pk M sigma ctx hpk enough]
    exact h
  · intro h
    obtain ⟨hpk, enough⟩ := enough_of_noble p H pk M sigma ctx h
    rw [verify_eq_noble p H pk M sigma ctx hpk enough]
    exact h

end MLDSA.FIPS204
