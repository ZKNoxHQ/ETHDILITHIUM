/- SPDX-License-Identifier: MIT
   From the calldata and the memory of the host of DFQ44X2 to the terms of the base model at level
   .l44 (port of MLDSA/KS/Host/Model.lean).

   kHint44_idx / kHint44_cnt / kPoly44_poly: the calldata of the kernel calls are the hint section and
   the polynomials of the response of the signature; good_iff44: the range checks of the four calls are
   `goodN .l44`; cmp32: the comparison of the tail is the comparison of the 32 bytes of c̃;
   core_cases44: the four outcomes of `coreNoble .l44`. -/
import L5f.H44Decode
import MLDSA.KS.Host.Model

set_option autoImplicit false

namespace MLDSA.KS.H44
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Q MLDSA.KS.Fwd
open MLDSA.KS.Hint (slice)
open MLDSA.KS.Host (SigAt bytes_ext slice_getD getD_range_map ofNat_toNat toNat_ofNat getD_take' getD_drop'
  getD_map_ofNat xofT)
open MLDSA.KS.L5e (ZRange44 idxOf44 cntOf44 PolyOf44)

theorem indices44 (sig : Bytes) : indices .l44 sig = (sig.drop 2336).take 80 := rfl
theorem counts44 (sig : Bytes) : counts .l44 sig = sig.drop 2416 := rfl
theorem fields44 (sig : Bytes) : fields .l44 sig = little ((sig.drop 32).take 2304) := rfl

/-- The hint call receives the index bytes of the signature. -/
theorem kHint44_idx (cd : Nat → UInt8) (sg : Nat) (sig : Bytes) (hl : sig.length = 2420) (hs : SigAt cd sg sig) :
    idxOf44 (cdOfL (kHint44 cd sg)) = indices .l44 sig := by
  rw [indices44]
  apply bytes_ext _ _ 80 (Hint.slice_length _ _ _) (by rw [List.length_take, List.length_drop, hl]; rfl)
  intro i hi
  rw [slice_getD _ _ _ _ hi]
  show UInt8.ofNat ((kHint44 cd sg).getD (32 + i) 0) = _
  unfold kHint44
  rw [getD_range_map 116 _ (32 + i) (by omega), if_neg (by omega), ofNat_toNat, getD_take' _ _ _ _ hi, getD_drop',
    show sg + 2304 + (32 + i) = sg + (2336 + i) by omega, hs _ (by rw [hl]; omega)]

/-- The hint call receives the four running counts of the signature. -/
theorem kHint44_cnt (cd : Nat → UInt8) (sg : Nat) (sig : Bytes) (hl : sig.length = 2420) (hs : SigAt cd sg sig) :
    cntOf44 (cdOfL (kHint44 cd sg)) = counts .l44 sig := by
  rw [counts44]
  apply bytes_ext _ _ 4 (Hint.slice_length _ _ _) (by rw [List.length_drop, hl])
  intro i hi
  rw [slice_getD _ _ _ _ hi]
  show UInt8.ofNat ((kHint44 cd sg).getD (112 + i) 0) = _
  unfold kHint44
  rw [getD_range_map 116 _ (112 + i) (by omega), if_neg (by omega), ofNat_toNat, getD_drop',
    show sg + 2304 + (112 + i) = sg + (2416 + i) by omega, hs _ (by rw [hl]; omega)]

/-- The call for polynomial j receives its 576 bytes. -/
theorem kPoly44_poly (cd : Nat → UInt8) (sg : Nat) (sig : Bytes) (hl : sig.length = 2420) (hs : SigAt cd sg sig)
    (j : Nat) (hj : j < 4) : PolyOf44 (cdOfL (kPoly44 cd sg j)) ((sig.drop 32).take 2304) j := by
  intro i hi
  show UInt8.ofNat ((kPoly44 cd sg j).getD (6 + i) 0) = _
  unfold kPoly44
  rw [getD_range_map 582 _ (6 + i) (by omega), if_neg (by omega), ofNat_toNat, getD_take' _ _ _ _ (by omega),
    getD_drop', show sg + 26 + 576 * j + (6 + i) = sg + (32 + (576 * j + i)) by omega, hs _ (by rw [hl]; omega)]

/-- The range checks of the four calls are the norm check of the response. -/
theorem good_iff44 (cd : Nat → UInt8) (sg : Nat) (sig : Bytes) (hl : sig.length = 2420) (hs : SigAt cd sg sig) :
    goodN .l44 (fields .l44 sig) = true ↔ ∀ j, j < 4 → ZRange44 (cdOfL (kPoly44 cd sg j)) := by
  have zr := fun j (hj : j < 4) => L5e.zrange44_noble _ _ j (kPoly44_poly cd sg sig hl hs j hj)
  rw [fields44]
  unfold goodN
  rw [List.all_eq_true]
  constructor
  · intro h j hj
    apply (zr j hj).mpr
    intro k hk
    exact h (256 * j + k) (List.mem_range.mpr (by show 256 * j + k < 4 * 256; omega))
  · intro h i hi
    have hi' : i < 4 * 256 := List.mem_range.mp hi
    have := (zr (i / 256) (by omega)).mp (h _ (by omega)) (i % 256) (Nat.mod_lt _ (by decide))
    rw [show 256 * (i / 256) + i % 256 = i from Nat.div_add_mod i 256] at this
    exact this

/-- The word comparison of the tail is the comparison of the 32 bytes of c̃. -/
theorem cmp32 (sig : Bytes) (hl : 32 ≤ sig.length) (out : List Nat) (ho : 32 ≤ out.length) (hb : ∀ v ∈ out, v < 256)
    (f : Nat → Nat) (sg : Nat) (hf : ∀ i, i < 32 → f (sg + i) = (sig.getD i 0).toNat) :
    readMem f sg 32 = out.take 32 ↔ sig.take 32 = (out.take 32).map UInt8.ofNat := by
  have P1 : readMem f sg 32 = out.take 32 ↔ ∀ i, i < 32 → (sig.getD i 0).toNat = out.getD i 0 := by
    rw [rm_eq_iff _ _ _ _ (by rw [List.length_take]; omega)]
    constructor
    · intro h1 i hi
      have := h1 i hi
      rw [hf i hi, getD_take' _ _ _ _ hi] at this
      exact this
    · intro h j hj
      rw [hf j hj, getD_take' _ _ _ _ hj]
      exact h j hj
  rw [P1]
  constructor
  · intro h
    apply bytes_ext _ _ 32 (by rw [List.length_take]; omega) (by rw [List.length_map, List.length_take]; omega)
    intro i hi
    rw [getD_take' _ _ _ _ hi, getD_map_ofNat, getD_take' _ _ _ _ hi, ← h i hi, ofNat_toNat]
  · intro h i hi
    have := congrArg (fun l => (l.getD i 0).toNat) h
    try simp only at this
    rw [getD_take' _ _ _ _ hi, getD_map_ofNat, getD_take' _ _ _ _ hi, toNat_ofNat _ (Rec.getD_lt out hb i)] at this
    exact this

/-- The four outcomes of the verification of the base model at level .l44 with any XOF, for a result
    `some b`. -/
theorem core_cases44 (X : Xof) (key : Key) (msg sig ctx : Bytes) (b : Bool)
    (h : coreNoble .l44 X key msg sig ctx = some b) :
    (sig.length ≠ 2420 ∧ b = false) ∨
    (sig.length = 2420 ∧ hintsNoble .l44 (indices .l44 sig) (counts .l44 sig) = none ∧ b = false) ∨
    (sig.length = 2420 ∧ (∃ hr, hintsNoble .l44 (indices .l44 sig) (counts .l44 sig) = some hr) ∧
      goodN .l44 (fields .l44 sig) = false ∧ b = false) ∨
    (sig.length = 2420 ∧ ∃ hr c, hintsNoble .l44 (indices .l44 sig) (counts .l44 sig) = some hr ∧
      goodN .l44 (fields .l44 sig) = true ∧
      sampleNoble .l44 (signs (X.ball (sig.take 32))) (draws (X.ball (sig.take 32))) = some c ∧
      b = decide (sig.take 32 = X.hash
        (X.hash (msgN key.tr ctx msg) 64 ++ wN .l44 key (fields .l44 sig) hr c) 32)) := by
  unfold coreNoble at h
  simp only [bind, pure] at h
  by_cases hl : sig.length = 2420
  · rw [if_neg (by rw [hl]; decide)] at h
    simp only [Option.bind] at h
    cases hn : hintsNoble .l44 (indices .l44 sig) (counts .l44 sig) with
    | none =>
      rw [hn] at h
      simp only [] at h
      exact Or.inr (Or.inl ⟨hl, rfl, (Option.some.inj h).symm⟩)
    | some hr =>
      rw [hn] at h
      simp only [] at h
      cases hg : goodN .l44 (fields .l44 sig) with
      | false =>
        rw [hg] at h
        simp only [Bool.not_false, if_true] at h
        exact Or.inr (Or.inr (Or.inl ⟨hl, ⟨hr, rfl⟩, rfl, (Option.some.inj h).symm⟩))
      | true =>
        rw [hg] at h
        simp only [Bool.not_true, Bool.false_eq_true, if_false] at h
        cases hc : sampleNoble .l44 (signs (X.ball (sig.take 32))) (draws (X.ball (sig.take 32))) with
        | none =>
          rw [show Level.l44.ct = 32 from rfl, hc] at h
          cases h
        | some c =>
          rw [show Level.l44.ct = 32 from rfl, hc] at h
          exact Or.inr (Or.inr (Or.inr ⟨hl, hr, c, rfl, rfl, rfl, (Option.some.inj h).symm⟩))
  · rw [if_pos (by simpa [show Level.l44.sigBytes = 2420 from rfl] using hl)] at h
    exact Or.inl ⟨hl, (Option.some.inj h).symm⟩

/-- An XOF of the base model that the helper computes, at level .l44: the 64-byte and 32-byte hashes
    are prefixes of the answer of the helper, and the tape of the challenge is its answer. -/
structure XofOf44 (X0 : Xof) (H : List Nat → List Nat) : Prop where
  h64 : ∀ I, X0.hash I 64 = ((H (I.map UInt8.toNat)).take 64).map UInt8.ofNat
  h32 : ∀ I, X0.hash I 32 = ((H (I.map UInt8.toNat)).take 32).map UInt8.ofNat
  tape : ∀ ct, X0.ball ct = (H (ct.map UInt8.toNat)).map UInt8.ofNat

/-- The verification of the base model at level .l44 reads its XOF through these two hashes and this
    tape. -/
theorem core_xof44 (X0 : Xof) (H : List Nat → List Nat) (hx : XofOf44 X0 H) (key : Key) (msg sig ctx : Bytes) :
    coreNoble .l44 X0 key msg sig ctx = coreNoble .l44 (Host.xofOf H) key msg sig ctx := by
  have a64 : ∀ I, (Host.xofOf H).hash I 64 = X0.hash I 64 := fun I => (hx.h64 I).symm
  have a32 : ∀ I, (Host.xofOf H).hash I 32 = X0.hash I 32 := fun I => (hx.h32 I).symm
  have at' : ∀ ct, (Host.xofOf H).ball ct = X0.ball ct := fun ct => (hx.tape ct).symm
  unfold coreNoble
  rw [show Level.l44.ct = 32 from rfl]
  simp only [a64, a32, at']

/-- From `verifyNoble .l44` on a public key to `coreNoble .l44` on its expansion. -/
theorem verify_core44 (X0 : Xof) (pk msg sig ctx : Bytes) (key : Key) (hkey : expandNoble .l44 X0 pk = some key)
    (b : Bool) (hb : verifyNoble .l44 X0 pk msg sig ctx = some b) : coreNoble .l44 X0 key msg sig ctx = some b := by
  unfold verifyNoble at hb
  simp only [bind, pure] at hb
  split at hb
  · cases hb
  · rw [hkey] at hb
    exact hb

end MLDSA.KS.H44
