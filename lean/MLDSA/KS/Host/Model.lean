/- SPDX-License-Identifier: MIT
   From the calldata and the memory of the host of DFQ65X2 to the terms of the base model.

   The base model (`coreNoble`, MLDSA/Verify.lean) works on the bytes of the signature: the hint
   section (`indices`, `counts`), the response as one number (`fields`), c̃ and the XOF outputs. The
   host works on calldata and memory. This file relates the two: the calldata of the kernel calls
   (`kHint`, `kPoly`) to the hint section and to the polynomials of the response, the range check of
   the kernel to `goodN`, the helper to an XOF (`xofOf`), the sign word and the candidates of the
   challenge to `signs` and `draws`, and the comparison of the tail to the comparison of c̃. -/
import MLDSA.KS.Host.Mu

namespace MLDSA.KS.Host
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Q MLDSA.KS.Fwd
open MLDSA.KS.Dec (bt ZRange zcoef PolyOf)
open MLDSA.KS.Hint (idxOf cntOf slice)

/-! Lists of bytes. -/

theorem ofNat_toNat (b : UInt8) : UInt8.ofNat b.toNat = b := by
  apply UInt8.toNat_inj.mp
  rw [u8, Nat.mod_eq_of_lt (UInt8.toNat_lt b)]

theorem toNat_ofNat (v : Nat) (h : v < 256) : (UInt8.ofNat v).toNat = v := by
  rw [u8, Nat.mod_eq_of_lt h]

theorem map_toNat_ofNat (l : List Nat) (h : ∀ v ∈ l, v < 256) : (l.map UInt8.ofNat).map UInt8.toNat = l := by
  induction l with
  | nil => rfl
  | cons x xs ih =>
    rw [List.map_cons, List.map_cons, toNat_ofNat x (h x (List.mem_cons_self ..)),
      ih (fun v hv => h v (List.mem_cons_of_mem _ hv))]

theorem getD_map_toNat (l : Bytes) (i : Nat) : (l.map UInt8.toNat).getD i 0 = (l.getD i 0).toNat := by
  rw [List.getD_eq_getElem?_getD, List.getD_eq_getElem?_getD, List.getElem?_map]
  cases l[i]? <;> rfl

theorem getD_map_ofNat (l : List Nat) (i : Nat) : (l.map UInt8.ofNat).getD i 0 = UInt8.ofNat (l.getD i 0) := by
  rw [List.getD_eq_getElem?_getD, List.getD_eq_getElem?_getD, List.getElem?_map]
  cases l[i]? <;> rfl

/-- Two lists of the same length with the same entries. -/
theorem bytes_ext (a b : Bytes) (n : Nat) (ha : a.length = n) (hb : b.length = n)
    (h : ∀ i, i < n → a.getD i 0 = b.getD i 0) : a = b := by
  apply List.ext_getElem (by rw [ha, hb])
  intro i h1 h2
  have := h i (by omega)
  rw [List.getD_eq_getElem?_getD, List.getD_eq_getElem?_getD, List.getElem?_eq_getElem h1,
    List.getElem?_eq_getElem h2] at this
  exact this

theorem slice_getD (cd : Nat → UInt8) : ∀ (n a i : Nat), i < n → (slice cd a n).getD i 0 = cd (a + i) := by
  intro n
  induction n with
  | zero => intro a i h; omega
  | succ n ih =>
    intro a i h
    cases i with
    | zero => rfl
    | succ i =>
      show (slice cd (a + 1) n).getD i 0 = _
      rw [ih (a + 1) i (by omega)]
      congr 1
      omega

theorem getD_drop' {α : Type} (l : List α) (d : α) (n i : Nat) : (l.drop n).getD i d = l.getD (n + i) d := by
  rw [List.getD_eq_getElem?_getD, List.getD_eq_getElem?_getD, List.getElem?_drop]

theorem getD_take' {α : Type} (l : List α) (d : α) (n i : Nat) (h : i < n) : (l.take n).getD i d = l.getD i d := by
  rw [List.getD_eq_getElem?_getD, List.getD_eq_getElem?_getD, List.getElem?_take_of_lt h]

theorem getD_append_l {α : Type} (l l' : List α) (d : α) (n : Nat) (h : n < l.length) :
    (l ++ l').getD n d = l.getD n d := by
  rw [List.getD_eq_getElem?_getD, List.getD_eq_getElem?_getD, List.getElem?_append_left h]

theorem getD_append_r {α : Type} (l l' : List α) (d : α) (n : Nat) (h : l.length ≤ n) :
    (l ++ l').getD n d = l'.getD (n - l.length) d := by
  rw [List.getD_eq_getElem?_getD, List.getD_eq_getElem?_getD, List.getElem?_append_right h]

/-! The forward transform reads 256 coefficients. -/

theorem startF_congr (u v : Nat → Nat) (h : ∀ k, k < 256 → u k = v k) : startF u = startF v := by
  have key : ∀ (n : Nat), n = 256 →
      Array.ofFn (fun i : Fin n => (u i : Int)) = Array.ofFn (fun i : Fin n => (v i : Int)) := by
    intro n hn
    subst hn
    apply congrArg
    funext i
    rw [h i i.isLt]
  exact key _ full_size_f

theorem s6_congr (u v : Nat → Nat) (h : ∀ k, k < 256 → u k = v k) : s6 u = s6 v := by
  unfold s6
  rw [startF_congr u v h]

theorem blockOK_congr (u v : Nat → Nat) (h : ∀ k, k < 256 → u k = v k) (B : List Nat) (hb : BlockOK u B) :
    BlockOK v B := by
  unfold BlockOK at hb ⊢
  rw [← s6_congr u v h]
  exact hb

theorem transformE_congr (u v : Nat → Nat) (h : ∀ k, k < 256 → u k = v k) :
    transformE false u = transformE false v := by
  rw [transform_fwd, transform_fwd, s6_congr u v h]

/-! The signature in the calldata. -/

/-- The bytes of the signature in the calldata, from offset sg. -/
def SigAt (cd : Nat → UInt8) (sg : Nat) (sig : Bytes) : Prop := ∀ i, i < sig.length → cd (sg + i) = sig.getD i 0

theorem indices65 (sig : Bytes) : indices .l65 sig = (sig.drop 3248).take 55 := rfl
theorem counts65 (sig : Bytes) : counts .l65 sig = sig.drop 3303 := rfl
theorem fields65 (sig : Bytes) : fields .l65 sig = little ((sig.drop 48).take 3200) := rfl

/-- The hint call receives the index bytes of the signature. -/
theorem kHint_idx (cd : Nat → UInt8) (sg : Nat) (sig : Bytes) (hl : sig.length = 3309) (hs : SigAt cd sg sig) :
    idxOf (cdOfL (kHint cd sg)) = indices .l65 sig := by
  rw [indices65]
  apply bytes_ext _ _ 55 (Hint.slice_length _ _ _) (by rw [List.length_take, List.length_drop, hl]; rfl)
  intro i hi
  rw [slice_getD _ _ _ _ hi]
  show UInt8.ofNat ((kHint cd sg).getD (32 + i) 0) = _
  unfold kHint
  rw [getD_range_map 93 _ (32 + i) (by omega), if_neg (by omega), ofNat_toNat, getD_take' _ _ _ _ hi, getD_drop',
    show sg + 3216 + (32 + i) = sg + (3248 + i) by omega, hs _ (by rw [hl]; omega)]

/-- The hint call receives the six running counts of the signature. -/
theorem kHint_cnt (cd : Nat → UInt8) (sg : Nat) (sig : Bytes) (hl : sig.length = 3309) (hs : SigAt cd sg sig) :
    cntOf (cdOfL (kHint cd sg)) = counts .l65 sig := by
  rw [counts65]
  apply bytes_ext _ _ 6 (Hint.slice_length _ _ _) (by rw [List.length_drop, hl])
  intro i hi
  rw [slice_getD _ _ _ _ hi]
  show UInt8.ofNat ((kHint cd sg).getD (87 + i) 0) = _
  unfold kHint
  rw [getD_range_map 93 _ (87 + i) (by omega), if_neg (by omega), ofNat_toNat, getD_drop',
    show sg + 3216 + (87 + i) = sg + (3303 + i) by omega, hs _ (by rw [hl]; omega)]

/-- The call for polynomial j receives its 640 bytes. -/
theorem kPoly_poly (cd : Nat → UInt8) (sg : Nat) (sig : Bytes) (hl : sig.length = 3309) (hs : SigAt cd sg sig)
    (j : Nat) (hj : j < 5) : PolyOf (cdOfL (kPoly cd sg j)) ((sig.drop 48).take 3200) j := by
  intro i hi
  show UInt8.ofNat ((kPoly cd sg j).getD (4 + i) 0) = _
  unfold kPoly
  rw [getD_range_map 644 _ (4 + i) (by omega), if_neg (by omega), ofNat_toNat, getD_take' _ _ _ _ (by omega),
    getD_drop', show sg + 44 + 640 * j + (4 + i) = sg + (48 + (640 * j + i)) by omega, hs _ (by rw [hl]; omega)]

/-- The range checks of the five calls are the norm check of the response. -/
theorem good_iff (cd : Nat → UInt8) (sg : Nat) (sig : Bytes) (hl : sig.length = 3309) (hs : SigAt cd sg sig) :
    goodN .l65 (fields .l65 sig) = true ↔ ∀ j, j < 5 → ZRange (cdOfL (kPoly cd sg j)) := by
  have zr := fun j (hj : j < 5) => Dec.zrange_noble _ _ j (kPoly_poly cd sg sig hl hs j hj)
  rw [fields65]
  unfold goodN
  rw [List.all_eq_true]
  constructor
  · intro h j hj
    apply (zr j hj).mpr
    intro k hk
    exact h (256 * j + k) (List.mem_range.mpr (by show 256 * j + k < 5 * 256; omega))
  · intro h i hi
    have hi' : i < 5 * 256 := List.mem_range.mp hi
    have := (zr (i / 256) (by omega)).mp (h _ (by omega)) (i % 256) (Nat.mod_lt _ (by decide))
    rw [show 256 * (i / 256) + i % 256 = i from Nat.div_add_mod i 256] at this
    exact this

/-! The helper as the XOF of the base model. -/

/-- The XOF given by the helper, whose answer on an input is H: the hash is a prefix of the answer,
    the tape of the challenge is the whole answer. -/
def xofOf (H : List Nat → List Nat) : Xof where
  matrix := fun _ => []
  ball := fun ct => (H (ct.map UInt8.toNat)).map UInt8.ofNat
  hash := fun I n => ((H (I.map UInt8.toNat)).take n).map UInt8.ofNat

/-- The XOF of the base model whose hashes are prefixes of H and whose challenge tape is T. `xofOf H` is
    `xofT H H`; a longer tape serves the challenge whose draws need more than one block. -/
def xofT (H T : List Nat → List Nat) : Xof where
  matrix := fun _ => []
  ball := fun ct => (T (ct.map UInt8.toNat)).map UInt8.ofNat
  hash := fun I n => ((H (I.map UInt8.toNat)).take n).map UInt8.ofNat

theorem xofOf_eq (H : List Nat → List Nat) : xofOf H = xofT H H := rfl

/-- The sign word of the challenge: the first eight bytes of the tape, first byte lowest. -/
theorem signs_of (out : List Nat) (hb : ∀ v ∈ out, v < 256) (hl : 8 ≤ out.length) :
    signs (out.map UInt8.ofNat) = Rec.sgnOf out := by
  match out, hl, hb with
  | a0 :: a1 :: a2 :: a3 :: a4 :: a5 :: a6 :: a7 :: rest, _, hb =>
    have b0 := hb a0 (by simp); have b1 := hb a1 (by simp); have b2 := hb a2 (by simp); have b3 := hb a3 (by simp)
    have b4 := hb a4 (by simp); have b5 := hb a5 (by simp); have b6 := hb a6 (by simp); have b7 := hb a7 (by simp)
    simp only [signs, List.map_cons, List.take, little, Rec.sgnOf, Rec.sgn8, List.getD_cons_zero, List.getD_cons_succ,
      toNat_ofNat _ b0, toNat_ofNat _ b1, toNat_ofNat _ b2, toNat_ofNat _ b3, toNat_ofNat _ b4, toNat_ofNat _ b5,
      toNat_ofNat _ b6, toNat_ofNat _ b7]
    omega

/-- The candidates of the challenge: the tape after the sign bytes. -/
theorem draws_of (out : List Nat) (hb : ∀ v ∈ out, v < 256) : draws (out.map UInt8.ofNat) = out.drop 8 := by
  unfold draws
  rw [← List.map_drop, map_toNat_ofNat _ (fun v hv => hb v (List.mem_of_mem_drop hv))]

/-- The two word comparisons of the tail are the comparison of the 48 bytes of c̃. -/
theorem cmp48 (sig : Bytes) (hl : 48 ≤ sig.length) (out : List Nat) (ho : 48 ≤ out.length) (hb : ∀ v ∈ out, v < 256)
    (f : Nat → Nat) (sg : Nat) (hf : ∀ i, i < 48 → f (sg + i) = (sig.getD i 0).toNat) :
    (readMem f sg 32 = out.take 32 ∧ readMem f (sg + 16) 32 = (out.drop 16).take 32) ↔
      sig.take 48 = (out.take 48).map UInt8.ofNat := by
  have P1 : (readMem f sg 32 = out.take 32 ∧ readMem f (sg + 16) 32 = (out.drop 16).take 32) ↔
      ∀ i, i < 48 → (sig.getD i 0).toNat = out.getD i 0 := by
    rw [rm_eq_iff _ _ _ _ (by rw [List.length_take]; omega),
      rm_eq_iff _ _ _ _ (by rw [List.length_take, List.length_drop]; omega)]
    constructor
    · rintro ⟨h1, h2⟩ i hi
      by_cases h : i < 32
      · have := h1 i h
        rw [hf i hi, getD_take' _ _ _ _ h] at this
        exact this
      · have := h2 (i - 16) (by omega)
        rw [show sg + 16 + (i - 16) = sg + i by omega, hf i hi, getD_take' _ _ _ _ (by omega), getD_drop',
          show 16 + (i - 16) = i by omega] at this
        exact this
    · intro h
      constructor
      · intro j hj
        rw [hf j (by omega), getD_take' _ _ _ _ hj]
        exact h j (by omega)
      · intro j hj
        rw [show sg + 16 + j = sg + (16 + j) by omega, hf _ (by omega), getD_take' _ _ _ _ hj, getD_drop']
        exact h _ (by omega)
  rw [P1]
  constructor
  · intro h
    apply bytes_ext _ _ 48 (by rw [List.length_take]; omega) (by rw [List.length_map, List.length_take]; omega)
    intro i hi
    rw [getD_take' _ _ _ _ hi, getD_map_ofNat, getD_take' _ _ _ _ hi, ← h i hi, ofNat_toNat]
  · intro h i hi
    have := congrArg (fun l => (l.getD i 0).toNat) h
    try simp only at this
    rw [getD_take' _ _ _ _ hi, getD_map_ofNat, getD_take' _ _ _ _ hi, toNat_ofNat _ (Rec.getD_lt out hb i)] at this
    exact this

/-- The four outcomes of the verification of the base model with any XOF, for a result `some b`: a
    wrong length, a rejected hint section, a response out of range, or the comparison of c̃ for the
    challenge that the sampler draws. -/
theorem core_cases_x (X : Xof) (key : Key) (msg sig ctx : Bytes) (b : Bool)
    (h : coreNoble .l65 X key msg sig ctx = some b) :
    (sig.length ≠ 3309 ∧ b = false) ∨
    (sig.length = 3309 ∧ hintsNoble .l65 (indices .l65 sig) (counts .l65 sig) = none ∧ b = false) ∨
    (sig.length = 3309 ∧ (∃ hr, hintsNoble .l65 (indices .l65 sig) (counts .l65 sig) = some hr) ∧
      goodN .l65 (fields .l65 sig) = false ∧ b = false) ∨
    (sig.length = 3309 ∧ ∃ hr c, hintsNoble .l65 (indices .l65 sig) (counts .l65 sig) = some hr ∧
      goodN .l65 (fields .l65 sig) = true ∧
      sampleNoble .l65 (signs (X.ball (sig.take 48))) (draws (X.ball (sig.take 48))) = some c ∧
      b = decide (sig.take 48 = X.hash
        (X.hash (msgN key.tr ctx msg) 64 ++ wN .l65 key (fields .l65 sig) hr c) 48)) := by
  unfold coreNoble at h
  simp only [bind, pure] at h
  by_cases hl : sig.length = 3309
  · rw [if_neg (by rw [hl]; decide)] at h
    simp only [Option.bind] at h
    cases hn : hintsNoble .l65 (indices .l65 sig) (counts .l65 sig) with
    | none =>
      rw [hn] at h
      simp only [] at h
      exact Or.inr (Or.inl ⟨hl, rfl, (Option.some.inj h).symm⟩)
    | some hr =>
      rw [hn] at h
      simp only [] at h
      cases hg : goodN .l65 (fields .l65 sig) with
      | false =>
        rw [hg] at h
        simp only [Bool.not_false, if_true] at h
        exact Or.inr (Or.inr (Or.inl ⟨hl, ⟨hr, rfl⟩, rfl, (Option.some.inj h).symm⟩))
      | true =>
        rw [hg] at h
        simp only [Bool.not_true, Bool.false_eq_true, if_false] at h
        cases hc : sampleNoble .l65 (signs (X.ball (sig.take 48))) (draws (X.ball (sig.take 48))) with
        | none =>
          rw [show Level.l65.ct = 48 from rfl, hc] at h
          cases h
        | some c =>
          rw [show Level.l65.ct = 48 from rfl, hc] at h
          exact Or.inr (Or.inr (Or.inr ⟨hl, hr, c, rfl, rfl, rfl, (Option.some.inj h).symm⟩))
  · rw [if_pos (by simpa [show Level.l65.sigBytes = 3309 from rfl] using hl)] at h
    exact Or.inl ⟨hl, (Option.some.inj h).symm⟩

/-- The four outcomes of the verification of the base model with the XOF of the helper, for a result
    `some b`: a wrong length, a rejected hint section, a response out of range, or the comparison of c̃
    for the challenge that the sampler draws. -/
theorem core_cases (H : List Nat → List Nat) (key : Key) (msg sig ctx : Bytes) (b : Bool)
    (h : coreNoble .l65 (xofOf H) key msg sig ctx = some b) :
    (sig.length ≠ 3309 ∧ b = false) ∨
    (sig.length = 3309 ∧ hintsNoble .l65 (indices .l65 sig) (counts .l65 sig) = none ∧ b = false) ∨
    (sig.length = 3309 ∧ (∃ hr, hintsNoble .l65 (indices .l65 sig) (counts .l65 sig) = some hr) ∧
      goodN .l65 (fields .l65 sig) = false ∧ b = false) ∨
    (sig.length = 3309 ∧ ∃ hr c, hintsNoble .l65 (indices .l65 sig) (counts .l65 sig) = some hr ∧
      goodN .l65 (fields .l65 sig) = true ∧
      sampleNoble .l65 (signs ((xofOf H).ball (sig.take 48))) (draws ((xofOf H).ball (sig.take 48))) = some c ∧
      b = decide (sig.take 48 = (xofOf H).hash
        ((xofOf H).hash (msgN key.tr ctx msg) 64 ++ wN .l65 key (fields .l65 sig) hr c) 48)) :=
  core_cases_x (xofOf H) key msg sig ctx b h

/-- An XOF of the base model that the helper computes: the 64-byte and 48-byte hashes are prefixes of
    the answer of the helper, and the tape of the challenge is its answer, one block of 136 bytes. -/
structure XofOf (X0 : Xof) (H : List Nat → List Nat) : Prop where
  h64 : ∀ I, X0.hash I 64 = ((H (I.map UInt8.toNat)).take 64).map UInt8.ofNat
  h48 : ∀ I, X0.hash I 48 = ((H (I.map UInt8.toNat)).take 48).map UInt8.ofNat
  tape : ∀ ct, X0.ball ct = (H (ct.map UInt8.toNat)).map UInt8.ofNat

/-- The verification of the base model reads its XOF through these two hashes and this tape. -/
theorem core_xof (X0 : Xof) (H : List Nat → List Nat) (hx : XofOf X0 H) (key : Key) (msg sig ctx : Bytes) :
    coreNoble .l65 X0 key msg sig ctx = coreNoble .l65 (xofOf H) key msg sig ctx := by
  have a64 : ∀ I, (xofOf H).hash I 64 = X0.hash I 64 := fun I => (hx.h64 I).symm
  have a48 : ∀ I, (xofOf H).hash I 48 = X0.hash I 48 := fun I => (hx.h48 I).symm
  have at' : ∀ ct, (xofOf H).ball ct = X0.ball ct := fun ct => (hx.tape ct).symm
  unfold coreNoble
  rw [show Level.l65.ct = 48 from rfl]
  simp only [a64, a48, at']

/-- From `verifyNoble` on a public key to `coreNoble` on its expansion. -/
theorem verify_core (X0 : Xof) (pk msg sig ctx : Bytes) (key : Key) (hkey : expandNoble .l65 X0 pk = some key)
    (b : Bool) (hb : verifyNoble .l65 X0 pk msg sig ctx = some b) : coreNoble .l65 X0 key msg sig ctx = some b := by
  unfold verifyNoble at hb
  simp only [bind, pure] at hb
  split at hb
  · cases hb
  · rw [hkey] at hb
    exact hb

end MLDSA.KS.Host
