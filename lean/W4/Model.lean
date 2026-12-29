/- SPDX-License-Identifier: MIT -/
import MLDSA.WireKey

/-!
# The wire front end with counts first

Model of `src/ZKNOX_mldsa_wire4x.sol`. The wire key is that of `MLDSA/Wire.lean`, except that the counts of
SHAKE128 blocks of the derived polynomials come before the polynomials of Â, all together and in the order of
their polynomials:

    wire key = mode (1) | mask (M) | [rho (32)] | tr (64) | t1 | counts (d) | A

d is the number of clear bits of the mask. The contract reads the counts first because it derives the
polynomials four at a time. The readers of the mode, of the mask, of rho, of t1 and of an explicit polynomial are
those of `MLDSA/Wire.lean`; the reader of a derived polynomial is `Wire.derived` with its count put back in front.

`decode_encode`: on the wire key of a FIPS 204 public key, for every transport that the front end can follow, the
model gives the expanded key that `expandFront` computes.
-/

set_option autoImplicit false

namespace MLDSA.Wire4x
open MLDSA.FIPS204 MLDSA.Wire

/-- The number of derived polynomials before polynomial f: the place of its count. -/
def rank (mask : Nat) : Nat → Nat
  | 0 => 0
  | f + 1 => rank mask f + if mask / 2 ^ f % 2 = 1 then 0 else 1

/-- Polynomial f = row·ℓ + col of Â: explicit when bit f of the mask is set, derived from its count otherwise. -/
def polyA (H : Xof) (rho : Bytes) (p : Level) (mask : Nat) (counts : Bytes) (f : Nat) : Parser (List Nat) := fun bs =>
  if mask / 2 ^ f % 2 = 1 then poly23 bs
  else derived H rho (f / p.l) (f % p.l) (counts.getD (rank mask f) 0 :: bs)

/-- The level of a wire key and the content of its expanded key. The key must end with its last polynomial. -/
def decode (H : Xof) (wire : Bytes) : Except Fault (Level × Key) :=
  andThen (header wire) fun head rest =>
    andThen (seed head.p head.mask rest) fun rho rest =>
      andThen (take 64 rest) fun tr rest =>
        andThen (many (fun _ => if head.fipsT1 then polyT1 else poly23) 0 head.p.k rest) fun t rest =>
          andThen (take (rank head.mask (head.p.k * head.p.l)) rest) fun counts rest =>
            andThen (many (polyA H rho head.p head.mask counts) 0 (head.p.k * head.p.l) rest) fun a rest =>
              if rest.length = 0 then
                .ok (head.p, ⟨toMatrix (rows head.p a), (t.map List.toArray).toArray, tr⟩)
              else .error .badKey

/-- `expandKey(bytes)`: the `pk` argument of the verifier of the level. -/
def expand (H : Xof) (wire : Bytes) : Except Fault (Level × Bytes) :=
  match decode H wire with
  | .error e => .error e
  | .ok (p, key) => .ok (p, serialize key)

/-- `verify(bytes,bytes32,bytes)`: the answer of the verifier of the level of the key to
`verify(pk, hash, signature)` on the rebuilt expanded key, and that expanded key. -/
def verify (H : Xof) (wire : Bytes) (digest : Digest) (sig : Bytes) (err : PhaseError) (padA padB : Nat) :
    Except Fault (Option Reply × Bytes) :=
  match decode H wire with
  | .error e => .error e
  | .ok (p, key) => .ok (walletCall p H (serialize key) digest sig err padA padB, serialize key)

/-! ### Wire keys of a FIPS 204 public key -/

/-- The counts of a transport, in the order of the polynomials. -/
def countsOf (n : Nat) (blocks : Nat → Option Nat) : Bytes :=
  (List.range n).flatMap fun f =>
    match blocks f with
    | none => []
    | some b => [UInt8.ofNat b]

/-- Polynomial f of Â: its 32 words, or the words that its blocks do not fill. -/
def encodeA (H : Xof) (p : Level) (rho : Bytes) (key : Key) (blocks : Nat → Option Nat) (f : Nat) : Bytes :=
  match blocks f with
  | none => pack23 (fun n => ((key.a.getD (f / p.l) #[]).getD (f % p.l) #[]).getD n 0) 0 32
  | some b =>
    pack23 (fun n => ((key.a.getD (f / p.l) #[]).getD (f % p.l) #[]).getD n 0)
      (wordsOf (streamOf H p rho f) b) (32 - wordsOf (streamOf H p rho f) b)

/-- The wire key of the FIPS 204 public key `pk`, whose expanded key is `key`, for a transport. -/
def encode (p : Level) (H : Xof) (pk : Bytes) (key : Key) (plan : Plan) : Bytes :=
  headerBytes p plan.fipsT1 (maskOf (p.k * p.l) plan.blocks) ++
    ((if maskOf (p.k * p.l) plan.blocks = 2 ^ (p.k * p.l) - 1 then [] else pk.take 32) ++
      (key.tr ++
        (((List.range p.k).flatMap fun i => encodeT pk key plan.fipsT1 i) ++
          (countsOf (p.k * p.l) plan.blocks ++
            ((List.range (p.k * p.l)).flatMap fun f => encodeA H p (pk.take 32) key plan.blocks f)))))

/-! ### Facts on lists and on ExpandA (as in `MLDSA/WireKey.lean`) -/

theorem map_range_getD {α : Type} (l : List α) (n : Nat) (d : α) (h : l.length = n) :
    (List.range n).map (fun i => l.getD i d) = l := by
  apply List.ext_getElem?
  intro i
  rw [List.getElem?_map]
  by_cases hi : i < n
  · rw [List.getElem?_range hi]
    show some (l.getD i d) = l[i]?
    rw [List.getD_eq_getElem?_getD, List.getElem?_eq_getElem (by omega)]
    rfl
  · rw [List.getElem?_eq_none (by simp; omega), List.getElem?_eq_none (by omega)]
    rfl

theorem candidates_lt (m : Nat) : ∀ (bs : Bytes), bs.length ≤ m →
    ∀ x ∈ candidates bs, x < q := by
  induction m with
  | zero =>
    intro bs hl x hx
    have : bs = [] := List.eq_nil_of_length_eq_zero (by omega)
    subst this
    simp [candidates] at hx
  | succ m ih =>
    intro bs hl x hx
    match bs, hl, hx with
    | [], _, hx => simp [candidates] at hx
    | [_], _, hx => simp [candidates] at hx
    | [_, _], _, hx => simp [candidates] at hx
    | b0 :: b1 :: b2 :: rest, hl, hx =>
      have hr : rest.length ≤ m := by
        simp only [List.length_cons] at hl
        omega
      rw [candidates] at hx
      split at hx
      · rcases List.mem_cons.mp hx with h | h
        · rw [h]; assumption
        · exact ih rest hr x h
      · exact ih rest hr x hx

theorem mapM_some {α β : Type} (f : α → Option β) :
    ∀ (xs : List α) (ys : List β), xs.mapM f = some ys →
      ys.length = xs.length ∧ ∀ i (h : i < xs.length), some (f xs[i]) = some ys[i]? := by
  intro xs
  induction xs with
  | nil =>
    intro ys h
    rw [List.mapM_nil] at h
    cases h
    exact ⟨rfl, fun i hi => absurd hi (Nat.not_lt_zero i)⟩
  | cons x xs ih =>
    intro ys h
    rw [List.mapM_cons] at h
    cases hx : f x with
    | none => rw [hx] at h; cases h
    | some y =>
      cases hr : xs.mapM f with
      | none => rw [hx, hr] at h; cases h
      | some zs =>
        rw [hx, hr] at h
        cases h
        obtain ⟨hl, hi⟩ := ih zs hr
        refine ⟨by simp [hl], ?_⟩
        intro i h
        cases i with
        | zero => simp [hx]
        | succ i => simpa using hi i (by simpa using h)

theorem mapM_range {β : Type} (f : Nat → Option β) (n : Nat) (ys : List β) (d : β)
    (h : (List.range n).mapM f = some ys) :
    ys.length = n ∧ ∀ i, i < n → f i = some (ys.getD i d) := by
  obtain ⟨hl, hi⟩ := mapM_some f _ ys h
  rw [List.length_range] at hl
  refine ⟨hl, ?_⟩
  intro i hin
  have := hi i (by rw [List.length_range]; exact hin)
  rw [List.getElem_range, Option.some.injEq] at this
  rw [this, List.getD_eq_getElem?_getD, List.getElem?_eq_getElem (by omega)]
  rfl

/-- What a successful ExpandA returns: k rows of ℓ polynomials, each the
first 256 candidates of its stream. -/
theorem expandA_facts (p : Level) (H : Xof) (rho : Bytes) (A : List (List (List Nat)))
    (hA : ExpandA p H rho = some A) :
    A.length = p.k ∧ (∀ i, i < p.k → (A.getD i []).length = p.l) ∧
    ∀ f, f < p.k * p.l →
      (A.getD (f / p.l) []).getD (f % p.l) [] = (candidates (streamOf H p rho f)).take 256 ∧
      ((A.getD (f / p.l) []).getD (f % p.l) []).length = 256 := by
  have hl : 0 < p.l := by cases p <;> decide
  unfold ExpandA at hA
  obtain ⟨hlen, hrows⟩ := mapM_range _ _ A [] hA
  refine ⟨hlen, fun i hi => (mapM_range _ _ _ [] (hrows i hi)).1, ?_⟩
  intro f hf
  have hi : f / p.l < p.k := Nat.div_lt_of_lt_mul (by rw [Nat.mul_comm]; exact hf)
  have hj : f % p.l < p.l := Nat.mod_lt _ hl
  have hpoly := (mapM_range _ _ _ [] (hrows _ hi)).2 _ hj
  unfold RejNTTPoly at hpoly
  rw [rejWhile_eq _ _ _ (Nat.le_refl _), IntegerToBytes_one, IntegerToBytes_one,
    List.append_assoc] at hpoly
  unfold streamOf
  by_cases hc : ((candidates (H.matrix (rho ++ ([UInt8.ofNat (f % p.l)] ++
      [UInt8.ofNat (f / p.l)])))).take 256).length = 256
  · rw [if_pos hc, Option.some.injEq] at hpoly
    exact ⟨hpoly.symm, by rw [← hpoly]; exact hc⟩
  · rw [if_neg hc] at hpoly
    cases hpoly

theorem rows_eq (p : Level) (A : List (List (List Nat))) (hk : A.length = p.k)
    (hl : ∀ i, i < p.k → (A.getD i []).length = p.l) :
    rows p ((List.range (p.k * p.l)).map fun f => (A.getD (f / p.l) []).getD (f % p.l) []) =
      A := by
  have hpos : 0 < p.l := by cases p <;> decide
  unfold rows
  rw [← map_range_getD A p.k [] hk]
  apply List.map_congr_left
  intro i hi
  have hi' : i < p.k := List.mem_range.mp hi
  rw [map_range_getD A p.k [] hk, ← map_range_getD (A.getD i []) p.l [] (hl i hi')]
  apply List.map_congr_left
  intro j hj
  have hj' : j < p.l := List.mem_range.mp hj
  have hlt : i * p.l + j < p.k * p.l := by
    have := Nat.mul_le_mul_right p.l (Nat.succ_le_of_lt hi')
    rw [Nat.succ_mul] at this
    omega
  rw [getD_map_range _ _ _ _ hlt, Nat.mul_comm i, Nat.mul_add_div hpos, Nat.mul_add_mod,
    Nat.div_eq_of_lt hj', Nat.mod_eq_of_lt hj', Nat.add_zero]

theorem transformN_size (v : Nat → Nat) : (transformN false v).size = 256 := by
  simp [transformN, toCoeffs]

theorem transformN_lt (v : Nat → Nat) (n : Nat) : (transformN false v).getD n 0 < q := by
  by_cases hn : n < 256
  · have h := transformN_get false v n hn
    have hlt : coeff (nttNobleArray (schedule false) v) n % (q : Int) < (q : Int) :=
      Int.emod_lt_of_pos _ (by decide)
    omega
  · rw [Array.getD_eq_getD_getElem?, Array.getElem?_eq_none (by rw [transformN_size]; omega)]
    decide

theorem toList_range (T : Array Nat) (h : T.size = 256) :
    (List.range 256).map (fun n => T.getD n 0) = T.toList := by
  have := map_range_getD T.toList 256 0 (by simpa using h)
  rw [← this]
  apply List.map_congr_left
  intro n _
  rw [Array.getD_eq_getD_getElem?, List.getD_eq_getElem?_getD, Array.getElem?_toList]

theorem prefix_getD_lt (stream : Bytes) (P : List Nat)
    (hP : P = (candidates stream).take 256) (n : Nat) : P.getD n 0 < 2 ^ 23 := by
  rw [List.getD_eq_getElem?_getD]
  cases hn : P[n]? with
  | none => decide
  | some x =>
    have hx : x ∈ candidates stream := by
      have := List.mem_of_getElem? hn
      rw [hP] at this
      exact List.mem_of_mem_take this
    have := candidates_lt _ stream (Nat.le_refl _) x hx
    unfold q at this
    show x < 2 ^ 23
    omega

/-! ### Counts -/

theorem counts_rank (n : Nat) (blocks : Nat → Option Nat) : ∀ m, m ≤ n →
    (countsOf m blocks).length = rank (maskOf n blocks) m := by
  intro m
  induction m with
  | zero => intro _; rfl
  | succ m ih =>
    intro h
    unfold countsOf rank
    rw [List.range_succ, List.flatMap_append, List.length_append, ← ih (by omega)]
    congr 1
    rw [List.flatMap_cons, List.flatMap_nil, List.append_nil]
    cases hb : blocks m with
    | none => rw [if_pos ((maskOf_bit n blocks m (by omega)).mpr hb)]; rfl
    | some b =>
      rw [if_neg (fun h' => by rw [(maskOf_bit n blocks m (by omega)).mp h'] at hb; cases hb)]; rfl

theorem counts_get (n : Nat) (blocks : Nat → Option Nat) (f b : Nat) (hf : f < n) (hb : blocks f = some b) :
    (countsOf n blocks).getD (rank (maskOf n blocks) f) 0 = UInt8.ofNat b := by
  rw [← counts_rank n blocks f (by omega)]
  have e : countsOf n blocks = countsOf f blocks ++ ([UInt8.ofNat b] ++
      ((List.range (n - f - 1)).flatMap fun i => match blocks (f + 1 + i) with
        | none => []
        | some b => [UInt8.ofNat b])) := by
    unfold countsOf
    rw [show List.range n = List.range (f + (1 + (n - f - 1))) by congr 1; omega, List.range_add, List.flatMap_append,
      List.range_add, List.map_append, List.flatMap_append, List.map_map]
    congr 1
    congr 1
    · simp [hb]
    · rw [List.flatMap_map]
      apply flatMap_congr
      intro i _
      show (match blocks (f + (1 + i)) with
        | none => []
        | some b => [UInt8.ofNat b]) = _
      rw [Nat.add_assoc]
  rw [e, List.getD_eq_getElem?_getD, List.getElem?_append_right (Nat.le_refl _), Nat.sub_self]
  rfl

/-! ### The front end rebuilds the expanded key -/

/-- For every FIPS 204 public key, every transport that the front end can follow and both forms of t1, decoding the
wire key gives the level and the expanded key of the public key. -/
theorem decode_encode (p : Level) (H : Xof) (pk : Bytes) (key : Key) (plan : Plan)
    (hpk : pk.length = p.pkBytes) (hk : expandFront p H pk = some key)
    (hh : (H.hash pk 64).length = 64) (hv : plan.Valid p H (pk.take 32)) :
    decode H (encode p H pk key plan) = .ok (p, key) := by
  rw [expand_eq, expandNoble_eq] at hk
  cases hA : ExpandA p H (pk.take 32) with
  | none => rw [hA] at hk; cases hk
  | some A =>
    rw [hA] at hk
    have hkey : (⟨matrixOf A,
        ((List.range p.k).map fun i => transformN false (shifted pk i)).toArray,
        H.hash pk 64⟩ : Key) = key := Option.some.inj hk
    have ka : key.a = matrixOf A := by rw [← hkey]
    have kt : key.t = ((List.range p.k).map fun i => transformN false (shifted pk i)).toArray := by
      rw [← hkey]
    have ktr : key.tr = H.hash pk 64 := by rw [← hkey]
    obtain ⟨hAk, hAl, hpoly⟩ := expandA_facts p H _ A hA
    have hpk32 : (pk.take 32).length = 32 := by
      rw [List.length_take, hpk, Level.pkBytes]
      omega
    -- the polynomials of t1, in both forms
    have ht : ∀ i r, 0 ≤ i → i < 0 + p.k →
        (fun _ : Nat => if plan.fipsT1 then polyT1 else poly23) i
            (encodeT pk key plan.fipsT1 i ++ r) =
          .ok ((transformN false (shifted pk i)).toList, r) := by
      intro i r _ hi
      have hi' : i < p.k := by omega
      unfold encodeT
      cases plan.fipsT1 with
      | true =>
        have hlen : ((pk.drop (32 + 320 * i)).take 320).length = 320 := by
          rw [List.length_take, List.length_drop, hpk, Level.pkBytes]
          omega
        simp only [if_true]
        rw [polyT1_wire pk i r hlen, transform_eq]
      | false =>
        simp only [Bool.false_eq_true, if_false]
        have hT : key.t.getD i #[] = transformN false (shifted pk i) := by
          rw [kt, getD_toArray, getD_map_range _ _ _ _ hi']
        rw [hT, poly23_pack _ r (fun n => by
          have := transformN_lt (shifted pk i) n
          unfold q at this
          show (transformN false (shifted pk i)).getD n 0 < 2 ^ 23
          omega), toList_range _ (transformN_size _)]
    -- the polynomials of Â, explicit or derived
    have ha : ∀ (rho' : Bytes),
        (maskOf (p.k * p.l) plan.blocks ≠ 2 ^ (p.k * p.l) - 1 → rho' = pk.take 32) →
        ∀ f r, 0 ≤ f → f < 0 + p.k * p.l →
        polyA H rho' p (maskOf (p.k * p.l) plan.blocks) (countsOf (p.k * p.l) plan.blocks) f
            (encodeA H p (pk.take 32) key plan.blocks f ++ r) =
          .ok ((A.getD (f / p.l) []).getD (f % p.l) [], r) := by
      intro rho' hrho f r _ hf
      have hf' : f < p.k * p.l := by omega
      obtain ⟨hP, hlen⟩ := hpoly f hf'
      have hc : (fun n => ((key.a.getD (f / p.l) #[]).getD (f % p.l) #[]).getD n 0) =
          fun n => ((A.getD (f / p.l) []).getD (f % p.l) []).getD n 0 := by
        funext n
        rw [ka, matrixOf_get]
      unfold encodeA polyA
      rw [hc]
      cases hb : plan.blocks f with
      | none =>
        rw [if_pos ((maskOf_bit _ _ f hf').mpr hb)]
        dsimp only
        rw [poly23_pack _ r (prefix_getD_lt _ _ hP), map_range_getD _ 256 0 hlen]
      | some b =>
        have hbit : ¬maskOf (p.k * p.l) plan.blocks / 2 ^ f % 2 = 1 := by
          intro h
          have := (maskOf_bit _ _ f hf').mp h
          rw [hb] at this
          cases this
        have hne : maskOf (p.k * p.l) plan.blocks ≠ 2 ^ (p.k * p.l) - 1 := by
          intro h
          exact hbit (h ▸ full_bit _ f hf')
        rw [if_neg hbit, hrho hne, counts_get _ _ f b hf' hb]
        exact derived_encode H (pk.take 32) (f / p.l) (f % p.l) b _ r (hv.count f b hb) hP hlen
          (hv.stream f b hb)
    unfold decode encode
    rw [header_bytes _ _ _ _ (maskOf_lt _ _)]
    simp only [andThen]
    have hseed : ∀ rest, seed p (maskOf (p.k * p.l) plan.blocks)
        ((if maskOf (p.k * p.l) plan.blocks = 2 ^ (p.k * p.l) - 1 then [] else pk.take 32) ++
          rest) =
        .ok (if maskOf (p.k * p.l) plan.blocks = 2 ^ (p.k * p.l) - 1 then [] else pk.take 32,
          rest) := by
      intro rest
      unfold seed
      by_cases hfull : maskOf (p.k * p.l) plan.blocks = 2 ^ (p.k * p.l) - 1
      · simp only [if_pos hfull]
        rfl
      · simp only [if_neg hfull]
        exact take_append _ _ 32 hpk32
    rw [hseed]
    simp only [andThen]
    rw [take_append _ _ 64 (by rw [ktr]; exact hh)]
    simp only [andThen]
    have hmt := many_encode (fun _ : Nat => if plan.fipsT1 then polyT1 else poly23)
      (encodeT pk key plan.fipsT1) (fun i => (transformN false (shifted pk i)).toList) p.k 0
    simp only [Nat.zero_add] at hmt
    rw [hmt _ (by simpa using ht)]
    simp only [andThen]
    rw [take_append _ _ _ (counts_rank _ plan.blocks _ (Nat.le_refl _))]
    simp only [andThen]
    have hma := many_encode
      (polyA H (if maskOf (p.k * p.l) plan.blocks = 2 ^ (p.k * p.l) - 1 then [] else pk.take 32)
        p (maskOf (p.k * p.l) plan.blocks) (countsOf (p.k * p.l) plan.blocks))
      (encodeA H p (pk.take 32) key plan.blocks)
      (fun f => (A.getD (f / p.l) []).getD (f % p.l) []) (p.k * p.l) 0 []
    simp only [Nat.zero_add, List.append_nil] at hma
    rw [hma (by simpa using ha _ (fun hne => by rw [if_neg hne]))]
    simp only [andThen, List.length_nil, if_true]
    rw [rows_eq p A hAk hAl, List.map_map]
    have hts : (List.range p.k).map (List.toArray ∘ fun i => (transformN false (shifted pk i)).toList) =
        (List.range p.k).map fun i => transformN false (shifted pk i) := by
      apply List.map_congr_left
      intro i _
      exact Array.toArray_toList
    rw [hts, ← hkey]
    rfl

end MLDSA.Wire4x
