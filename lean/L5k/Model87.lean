/- SPDX-License-Identifier: MIT
   From the calldata and the memory of the host of DFQ87X2 to the terms of the base model at level
   .l87 (port of L5f/Model44.lean).

   kHint87_idx / kHint87_cnt / kPoly87_poly: the calldata of the kernel calls are the hint section and
   the polynomials of the response of the signature; good_iff87: the range checks of the seven calls are
   `goodN .l87`; cmp64: the two word comparisons of the tail are the comparison of the 64 bytes of c̃;
   core_cases87: the four outcomes of `coreNoble .l87`. -/
import L5k.Decode87
import L5g.Link87
import MLDSA.KS.Host.Model

set_option autoImplicit false

namespace MLDSA.KS.H87
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Q MLDSA.KS.Fwd
open MLDSA.KS.Hint (slice)
open MLDSA.KS.Host (SigAt bytes_ext slice_getD getD_range_map ofNat_toNat toNat_ofNat getD_take' getD_drop'
  getD_map_ofNat)
open MLDSA.KS.L5g (ZRange87)

theorem indices87 (sig : Bytes) : indices .l87 sig = (sig.drop 4544).take 75 := rfl
theorem counts87 (sig : Bytes) : counts .l87 sig = sig.drop 4619 := rfl
theorem fields87 (sig : Bytes) : fields .l87 sig = little ((sig.drop 64).take 4480) := rfl

/-- The hint call receives the index bytes of the signature. -/
theorem kHint87_idx (cd : Nat → UInt8) (sg : Nat) (sig : Bytes) (hl : sig.length = 4627) (hs : SigAt cd sg sig) :
    idxOf87 (cdOfL (kHint87 cd sg)) = indices .l87 sig := by
  rw [indices87]
  apply bytes_ext _ _ 75 (Hint.slice_length _ _ _) (by rw [List.length_take, List.length_drop, hl]; rfl)
  intro i hi
  rw [slice_getD _ _ _ _ hi]
  show UInt8.ofNat ((kHint87 cd sg).getD (32 + i) 0) = _
  unfold kHint87
  rw [getD_range_map 115 _ (32 + i) (by omega), if_neg (by omega), ofNat_toNat, getD_take' _ _ _ _ hi, getD_drop',
    show sg + 4512 + (32 + i) = sg + (4544 + i) by omega, hs _ (by rw [hl]; omega)]

/-- The hint call receives the eight running counts of the signature. -/
theorem kHint87_cnt (cd : Nat → UInt8) (sg : Nat) (sig : Bytes) (hl : sig.length = 4627) (hs : SigAt cd sg sig) :
    cntOf87 (cdOfL (kHint87 cd sg)) = counts .l87 sig := by
  rw [counts87]
  apply bytes_ext _ _ 8 (Hint.slice_length _ _ _) (by rw [List.length_drop, hl])
  intro i hi
  rw [slice_getD _ _ _ _ hi]
  show UInt8.ofNat ((kHint87 cd sg).getD (107 + i) 0) = _
  unfold kHint87
  rw [getD_range_map 115 _ (107 + i) (by omega), if_neg (by omega), ofNat_toNat, getD_drop',
    show sg + 4512 + (107 + i) = sg + (4619 + i) by omega, hs _ (by rw [hl]; omega)]

/-- The call for polynomial j receives its 640 bytes. -/
theorem kPoly87_poly (cd : Nat → UInt8) (sg : Nat) (sig : Bytes) (hl : sig.length = 4627) (hs : SigAt cd sg sig)
    (j : Nat) (hj : j < 7) : Dec.PolyOf (cdOfL (kPoly87 cd sg j)) ((sig.drop 64).take 4480) j := by
  intro i hi
  show UInt8.ofNat ((kPoly87 cd sg j).getD (4 + i) 0) = _
  unfold kPoly87
  rw [getD_range_map 644 _ (4 + i) (by omega), if_neg (by omega), ofNat_toNat, getD_take' _ _ _ _ (by omega),
    getD_drop', show sg + 60 + 640 * j + (4 + i) = sg + (64 + (640 * j + i)) by omega, hs _ (by rw [hl]; omega)]

/-- The range checks of the seven calls are the norm check of the response. -/
theorem good_iff87 (cd : Nat → UInt8) (sg : Nat) (sig : Bytes) (hl : sig.length = 4627) (hs : SigAt cd sg sig) :
    goodN .l87 (fields .l87 sig) = true ↔ ∀ j, j < 7 → ZRange87 (cdOfL (kPoly87 cd sg j)) := by
  have zr := fun j (hj : j < 7) => L5g.zrange87_noble _ _ j (kPoly87_poly cd sg sig hl hs j hj)
  rw [fields87]
  unfold goodN
  rw [List.all_eq_true]
  constructor
  · intro h j hj
    apply (zr j hj).mpr
    intro k hk
    exact h (256 * j + k) (List.mem_range.mpr (by show 256 * j + k < 7 * 256; omega))
  · intro h i hi
    have hi' : i < 7 * 256 := List.mem_range.mp hi
    have := (zr (i / 256) (by omega)).mp (h _ (by omega)) (i % 256) (Nat.mod_lt _ (by decide))
    rw [show 256 * (i / 256) + i % 256 = i from Nat.div_add_mod i 256] at this
    exact this

/-- The two word comparisons of the tail are the comparison of the 64 bytes of c̃. -/
theorem cmp64 (sig : Bytes) (hl : 64 ≤ sig.length) (out : List Nat) (ho : 64 ≤ out.length) (hb : ∀ v ∈ out, v < 256)
    (f : Nat → Nat) (sg : Nat) (hf : ∀ i, i < 64 → f (sg + i) = (sig.getD i 0).toNat) :
    (readMem f sg 32 = out.take 32 ∧ readMem f (sg + 32) 32 = (out.drop 32).take 32) ↔
      sig.take 64 = (out.take 64).map UInt8.ofNat := by
  have P1 : (readMem f sg 32 = out.take 32 ∧ readMem f (sg + 32) 32 = (out.drop 32).take 32) ↔
      ∀ i, i < 64 → (sig.getD i 0).toNat = out.getD i 0 := by
    rw [rm_eq_iff _ _ _ _ (by rw [List.length_take]; omega),
      rm_eq_iff _ _ _ _ (by rw [List.length_take, List.length_drop]; omega)]
    constructor
    · rintro ⟨h1, h2⟩ i hi
      by_cases h : i < 32
      · have := h1 i h
        rw [hf i hi, getD_take' _ _ _ _ h] at this
        exact this
      · have := h2 (i - 32) (by omega)
        rw [show sg + 32 + (i - 32) = sg + i by omega, hf i hi, getD_take' _ _ _ _ (by omega), getD_drop',
          show 32 + (i - 32) = i by omega] at this
        exact this
    · intro h
      constructor
      · intro j hj
        rw [hf j (by omega), getD_take' _ _ _ _ hj]
        exact h j (by omega)
      · intro j hj
        rw [show sg + 32 + j = sg + (32 + j) by omega, hf _ (by omega), getD_take' _ _ _ _ hj, getD_drop']
        exact h _ (by omega)
  rw [P1]
  constructor
  · intro h
    apply bytes_ext _ _ 64 (by rw [List.length_take]; omega) (by rw [List.length_map, List.length_take]; omega)
    intro i hi
    rw [getD_take' _ _ _ _ hi, getD_map_ofNat, getD_take' _ _ _ _ hi, ← h i hi, ofNat_toNat]
  · intro h i hi
    have := congrArg (fun l => (l.getD i 0).toNat) h
    try simp only at this
    rw [getD_take' _ _ _ _ hi, getD_map_ofNat, getD_take' _ _ _ _ hi, toNat_ofNat _ (Rec.getD_lt out hb i)] at this
    exact this

/-- The four outcomes of the verification of the base model at level .l87 with any XOF, for a result
    `some b`. -/
theorem core_cases87 (X : Xof) (key : Key) (msg sig ctx : Bytes) (b : Bool)
    (h : coreNoble .l87 X key msg sig ctx = some b) :
    (sig.length ≠ 4627 ∧ b = false) ∨
    (sig.length = 4627 ∧ hintsNoble .l87 (indices .l87 sig) (counts .l87 sig) = none ∧ b = false) ∨
    (sig.length = 4627 ∧ (∃ hr, hintsNoble .l87 (indices .l87 sig) (counts .l87 sig) = some hr) ∧
      goodN .l87 (fields .l87 sig) = false ∧ b = false) ∨
    (sig.length = 4627 ∧ ∃ hr c, hintsNoble .l87 (indices .l87 sig) (counts .l87 sig) = some hr ∧
      goodN .l87 (fields .l87 sig) = true ∧
      sampleNoble .l87 (signs (X.ball (sig.take 64))) (draws (X.ball (sig.take 64))) = some c ∧
      b = decide (sig.take 64 = X.hash
        (X.hash (msgN key.tr ctx msg) 64 ++ wN .l87 key (fields .l87 sig) hr c) 64)) := by
  unfold coreNoble at h
  simp only [bind, pure] at h
  by_cases hl : sig.length = 4627
  · rw [if_neg (by rw [hl]; decide)] at h
    simp only [Option.bind] at h
    cases hn : hintsNoble .l87 (indices .l87 sig) (counts .l87 sig) with
    | none =>
      rw [hn] at h
      simp only [] at h
      exact Or.inr (Or.inl ⟨hl, rfl, (Option.some.inj h).symm⟩)
    | some hr =>
      rw [hn] at h
      simp only [] at h
      cases hg : goodN .l87 (fields .l87 sig) with
      | false =>
        rw [hg] at h
        simp only [Bool.not_false, if_true] at h
        exact Or.inr (Or.inr (Or.inl ⟨hl, ⟨hr, rfl⟩, rfl, (Option.some.inj h).symm⟩))
      | true =>
        rw [hg] at h
        simp only [Bool.not_true, Bool.false_eq_true, if_false] at h
        cases hc : sampleNoble .l87 (signs (X.ball (sig.take 64))) (draws (X.ball (sig.take 64))) with
        | none =>
          rw [show Level.l87.ct = 64 from rfl, hc] at h
          cases h
        | some c =>
          rw [show Level.l87.ct = 64 from rfl, hc] at h
          exact Or.inr (Or.inr (Or.inr ⟨hl, hr, c, rfl, rfl, rfl, (Option.some.inj h).symm⟩))
  · rw [if_pos (by simpa [show Level.l87.sigBytes = 4627 from rfl] using hl)] at h
    exact Or.inl ⟨hl, (Option.some.inj h).symm⟩

/-- An XOF of the base model that the helper computes, at level .l87: the 64-byte hashes
    (µ and c̃) are prefixes of the answer of the helper, and the tape of the challenge is its answer. -/
structure XofOf87 (X0 : Xof) (H : List Nat → List Nat) : Prop where
  h64 : ∀ I, X0.hash I 64 = ((H (I.map UInt8.toNat)).take 64).map UInt8.ofNat
  tape : ∀ ct, X0.ball ct = (H (ct.map UInt8.toNat)).map UInt8.ofNat

/-- The verification of the base model at level .l87 reads its XOF through these 64-byte hashes and this
    tape. -/
theorem core_xof87 (X0 : Xof) (H : List Nat → List Nat) (hx : XofOf87 X0 H) (key : Key) (msg sig ctx : Bytes) :
    coreNoble .l87 X0 key msg sig ctx = coreNoble .l87 (Host.xofOf H) key msg sig ctx := by
  have a64 : ∀ I, (Host.xofOf H).hash I 64 = X0.hash I 64 := fun I => (hx.h64 I).symm
  have at' : ∀ ct, (Host.xofOf H).ball ct = X0.ball ct := fun ct => (hx.tape ct).symm
  unfold coreNoble
  rw [show Level.l87.ct = 64 from rfl]
  simp only [a64, at']

/-- From `verifyNoble .l87` on a public key to `coreNoble .l87` on its expansion. -/
theorem verify_core87 (X0 : Xof) (pk msg sig ctx : Bytes) (key : Key) (hkey : expandNoble .l87 X0 pk = some key)
    (b : Bool) (hb : verifyNoble .l87 X0 pk msg sig ctx = some b) : coreNoble .l87 X0 key msg sig ctx = some b := by
  unfold verifyNoble at hb
  simp only [bind, pure] at hb
  split at hb
  · cases hb
  · rw [hkey] at hb
    exact hb

end MLDSA.KS.H87
