/- SPDX-License-Identifier: MIT
   L12b: the key-coefficient bound under which the deployed generic verifier can answer `walletCall`.

   Finding (tools/l12b_canon.py, pyrevm on the pinned ZKNOX_dilithium65): on a valid signature, a blob whose key
   coefficient c is replaced by c + m·q (still a 32-bit field, so `decodeBlob`, `dotEvm` and hence `walletCall`
   are unchanged: they reduce mod q) is REJECTED by the deployed verifier for m ≥ 2 on t1 slots and m ≥ 16 on
   A slots (the lanes of the matrix kernel borrow or overflow), while `walletCall` accepts it. So L9's
   `VerifierCallB` and L12's `VerifierAccept65`, which quantify over every blob shorter than 2^32 bytes, are not
   satisfiable together with `VerifierModel65` by the deployed bytecode.

   The wire front end only ever passes `serialize (vkey65 cd)`, whose coefficients are 23-bit wire fields. This
   file restricts the verifier hypotheses to blobs whose key coefficients are below 2^23 (`KeyBound`), proves
   that the front end's blobs satisfy it (`keyBound_vkey65`), and re-derives L9's/L12's ML-DSA-65 front-end
   theorems from the restricted hypotheses (`wire_frontend65_nistW`/`_soundW`, `…GW`). -/
import L12.Witness65
set_option autoImplicit false

namespace L12b
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Wire L12

/-- Every key coefficient of the blob (each of the k·(l+1) polynomial slots) is below 2^23. -/
def KeyBound (p : Level) (blob : Bytes) : Prop :=
  ∀ slot k, slot < p.k * (p.l + 1) → k < 256 → blobCoeff blob slot k < 2^23

theorem getD_lt (a : Array Nat) (k B : Nat) (hB : 0 < B) (h : ∀ x ∈ a.toList, x < B) : a.getD k 0 < B := by
  unfold Array.getD
  split
  · rename_i hk
    exact h _ (Array.getElem_mem_toList hk)
  · exact hB

/-- A key whose slots hold values below 2^23 serializes to a blob with `KeyBound`. -/
theorem keyBound_of (p : Level) (key : Key) (hlen : p.k * (p.l + 1) ≤ (keySlots key).length)
    (hb : ∀ a ∈ keySlots key, ∀ x ∈ a.toList, x < 2^23) : KeyBound p (serialize key) := by
  intro slot k hs hk
  rw [blob_read key slot k (by omega) hk]
  exact Nat.lt_of_le_of_lt (Nat.mod_le _ _)
    (getD_lt _ k _ (by decide) (hb _ (List.getElem_mem (by omega))))

theorem fields23_lt (n : Nat) (bs : Bytes) : ∀ x ∈ Wire.fields23 n bs, x < 2^23 := by
  intro x hx
  unfold Wire.fields23 Wire.fields Wire.group at hx
  simp only [List.mem_flatMap, List.mem_map] at hx
  obtain ⟨_, _, t, _, rfl⟩ := hx
  exact Nat.mod_lt _ (by decide)

theorem wPolys_lt (cd : Nat → UInt8) (p n : Nat) : ∀ l ∈ wPolys cd p n, ∀ x ∈ l, x < 2^23 := by
  intro l hl x hx
  unfold wPolys at hl
  simp only [List.mem_map] at hl
  obtain ⟨_, _, rfl⟩ := hl
  exact fields23_lt _ _ x hx

theorem getD_mem_or {α : Type} (L : List α) (i : Nat) (d : α) : L.getD i d ∈ L ∨ L.getD i d = d := by
  rw [List.getD_eq_getElem?_getD]
  cases h : L[i]? with
  | none => right; rfl
  | some v => left; exact List.mem_of_getElem? h

theorem keySlots_key65_lt (cd : Nat → UInt8) : ∀ a ∈ keySlots (key65 cd), ∀ x ∈ a.toList, x < 2^23 := by
  intro a ha x hx
  unfold keySlots key65 Wire.toMatrix at ha
  simp only [List.mem_append, List.mem_flatMap, List.mem_map] at ha
  rcases ha with ⟨row, ⟨r, hr, rfl⟩, ha⟩ | ha
  · simp only [List.mem_map] at ha
    obtain ⟨l, hl, rfl⟩ := ha
    unfold Wire.rows at hr
    simp only [List.mem_map] at hr
    obtain ⟨i, _, rfl⟩ := hr
    simp only [List.mem_map] at hl
    obtain ⟨j, _, rfl⟩ := hl
    rcases getD_mem_or (wPolys cd 4553 30) (i * Level.l65.l + j) [] with h | h
    · exact wPolys_lt cd _ _ _ h x hx
    · rw [h] at hx; simp at hx
  · obtain ⟨l, hl, rfl⟩ := ha
    exact wPolys_lt cd _ _ l hl x hx

theorem keySlots_key65_length (cd : Nat → UInt8) : (keySlots (key65 cd)).length = 36 := by
  unfold keySlots key65 Wire.toMatrix Wire.rows
  simp [List.length_flatMap, wPolys, Function.comp_def, Level.l, Level.k]
  decide

/-- **The blobs that the wire front end passes to the ML-DSA-65 verifier satisfy `KeyBound`.** -/
theorem keyBound_vkey65 (cd : Nat → UInt8) : KeyBound .l65 (serialize (vkey65 cd)) :=
  keyBound_of .l65 _ (by rw [vkey65, keySlots_key65_length]; decide) (keySlots_key65_lt _)

/-! ### The restricted hypotheses -/

/-- **`VerifierCallB` on the blobs with `KeyBound`** (the only blobs the wire front end passes). -/
structure VerifierCallW (E : Env3) (v : Nat) (p : Level) (x y : Nat) (err : PhaseError) (a b : Nat) : Prop where
  spec : ∀ (blob : Bytes) (digest : Digest) (sig : Bytes), blob.length < 2^32 → sig.length < 2^32 →
    KeyBound p blob →
    E.toEnv.call v (verifyInput (blob.map UInt8.toNat) (digest.val.map UInt8.toNat) (sig.map UInt8.toNat)) =
      (walletCall p (fips x y) blob digest sig err a b).bind replyOut

/-- `VerifierCallW` is weaker than `VerifierCallB`. -/
theorem verifierCallW_of_B (E : Env3) (v : Nat) (p : Level) (x y : Nat) (err : PhaseError) (a b : Nat)
    (V : VerifierCallB E v p x y err a b) : VerifierCallW E v p x y err a b :=
  ⟨fun blob digest sig hb hs _ => V.spec blob digest sig hb hs⟩

/-- **`VerifierCallW` is satisfiable** (L9's witness world). -/
theorem verifierCallW_nonvacuous (E : Env3) (v : Nat) (p : Level) (x y : Nat) (err : PhaseError) (a b : Nat) :
    VerifierCallW { E with toEnv := { E.toEnv with call := fun _ I => verifierAns p x y err a b I } } v p x y err a b :=
  verifierCallW_of_B _ _ _ _ _ _ _ _ (verifierCallB_nonvacuous E v p x y err a b)

/-- L9's `verify65_modelB` with `VerifierCallW`. -/
theorem verify65_modelW (X : Env5) (v44 v65 v87 h44 h65 h87 : Nat) (C : WireCode X.E v44 v65 v87 h44 h65 h87)
    (S : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat) (x y : Nat) (err : PhaseError) (a b : Nat)
    (V : VerifierCallW X.E v65 .l65 x y err a b) (wire : Bytes) (digest : Digest) (sig : Bytes)
    (D : VerifyCall X.E wire digest sig) (hlen : wire.length = 26565)
    (hhead : wire.take 5 = Wire.headerBytes .l65 false 0x3fffffff)
    (hs : sig.length < 2^32) (hv : v65 ≠ 0) :
    FrontRealizes X ⟨0, S, mem, rds⟩ buf x y err a b wire digest sig := by
  have r := verify65_run X v44 v65 v87 h44 h65 h87 C S mem rds buf wire digest sig D hlen hhead hs hv
  rw [V.spec (serialize (vkey65 X.E.toEnv.cd)) digest sig (by rw [vser65_length]; decide) hs
    (keyBound_vkey65 _)] at r
  refine ⟨_, _, ?_, r⟩
  unfold Wire.verify
  rw [vdecode65 (fips x y) X.E wire digest sig D hlen hhead]

/-- **wire_frontend_nist, ML-DSA-65, with `VerifierCallW`** (L9's `wire_frontend65_nistB`). -/
theorem wire_frontend65_nistW (X : Env5) (v44 v65 v87 h44 h65 h87 : Nat) (C : WireCode X.E v44 v65 v87 h44 h65 h87)
    (S : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat) (x y : Nat) (err : PhaseError) (a b : Nat)
    (V : VerifierCallW X.E v65 .l65 x y err a b) (hk256 : ∀ l, X.keccak l < 2^256)
    (pk : Bytes) (key : Key) (hpk : pk.length = Level.l65.pkBytes) (hk : expandFront .l65 (fips x y) pk = some key)
    (digest : Digest) (sig : Bytes) (D : VerifyCall X.E (Wire.encode .l65 (fips x y) pk key explicitPlan) digest sig)
    (hs : sig.length < 2^32) (hv : v65 ≠ 0) :
    RunEnd5 X ⟨0, S, mem, rds⟩ buf (.ret (acceptOut (X.keccak ((serialize key).map UInt8.toNat)))) ↔
      FIPS204.Verify .l65 (FIPS204.shake x y) pk digest.val sig [] = some true := by
  obtain ⟨hlen, hhead⟩ := encode65_shape (fips x y) pk key hk (fips_length x y 64 pk)
  exact front_nist X _ buf .l65 x y pk key explicitPlan digest sig err a b hpk hk (explicitPlan_valid _ _ _) hk256
    (verify65_modelW X v44 v65 v87 h44 h65 h87 C S mem rds buf x y err a b V _ digest sig D hlen hhead hs hv)

/-- **wire_frontend_sound, ML-DSA-65, with `VerifierCallW`** (L9's `wire_frontend65_soundB`). -/
theorem wire_frontend65_soundW (X : Env5) (v44 v65 v87 h44 h65 h87 : Nat) (C : WireCode X.E v44 v65 v87 h44 h65 h87)
    (S : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat) (x y : Nat) (err : PhaseError) (a b : Nat)
    (V : VerifierCallW X.E v65 .l65 x y err a b) (hk256 : ∀ l, X.keccak l < 2^256)
    (wire : Bytes) (digest : Digest) (sig : Bytes)
    (D : VerifyCall X.E wire digest sig) (hlen : wire.length = 26565)
    (hhead : wire.take 5 = Wire.headerBytes .l65 false 0x3fffffff)
    (hs : sig.length < 2^32) (hv : v65 ≠ 0)
    (p : Level) (pk : Bytes) (key : Key) (hpk : pk.length = p.pkBytes) (hk : expandFront p (fips x y) pk = some key)
    (hacc : RunEnd5 X ⟨0, S, mem, rds⟩ buf (.ret (acceptOut (X.keccak ((serialize key).map UInt8.toNat))))) :
    FIPS204.Verify p (FIPS204.shake x y) pk digest.val sig [] = some true ∨
      ∃ B : List Nat, B ≠ (serialize key).map UInt8.toNat ∧ X.keccak B = X.keccak ((serialize key).map UInt8.toNat) :=
  front_sound X _ buf p x y pk key wire digest sig err a b hpk hk hk256
    (verify65_modelW X v44 v65 v87 h44 h65 h87 C S mem rds buf x y err a b V wire digest sig D hlen hhead hs hv) hacc

/-- **The accepting part of the generic ML-DSA-65 verifier, restricted to `KeyBound` blobs**: L12's
    `VerifierAccept65` with the extra premise `KeyBound .l65 blob`. This is the statement that the deployed
    bytecode can satisfy (see the module comment); its discharge is the open part (L12b report). -/
structure VerifierAccept65W (E : Env3) (v : Nat) (x y : Nat) (err : PhaseError) (a b : Nat) : Prop where
  spec : ∀ (blob : Bytes) (digest : Digest) (sig : Bytes), blob.length < 2^32 → sig.length = 3309 →
    shape .l65 blob = true → KeyBound .l65 blob →
    E.toEnv.call v (verifyInput (blob.map UInt8.toNat) (digest.val.map UInt8.toNat) (sig.map UInt8.toNat)) =
      (walletCall .l65 (fips x y) blob digest sig err a b).bind replyOut

theorem verifierAccept65W_of (E : Env3) (v x y : Nat) (err : PhaseError) (a b : Nat)
    (A : VerifierAccept65 E v x y err a b) : VerifierAccept65W E v x y err a b :=
  ⟨fun blob digest sig hb hs hsh _ => A.spec blob digest sig hb hs hsh⟩

/-- **`VerifierAccept65W` is satisfiable** (L9's witness world). -/
theorem verifierAccept65W_nonvacuous (E : Env3) (v x y : Nat) (err : PhaseError) (a b : Nat) :
    VerifierAccept65W { E with toEnv := { E.toEnv with call := fun _ I => verifierAns .l65 x y err a b I } }
      v x y err a b :=
  verifierAccept65W_of _ _ _ _ _ _ _ (verifierAccept65_nonvacuous E v x y err a b)

/-- **`VerifierCallW` for ML-DSA-65 from the bytecode on the rejected inputs and `VerifierAccept65W`.** -/
theorem verifierCallW_of (E : Env3) (v hp hh fw mx : Nat) (M : VerifierModel65 E v hp hh fw mx) (x y : Nat)
    (err : PhaseError) (a b : Nat) (A : VerifierAccept65W E v x y err a b) : VerifierCallW E v .l65 x y err a b := by
  refine ⟨fun blob digest sig hb hs hk => ?_⟩
  by_cases h : sig.length = 3309 ∧ shape .l65 blob = true
  · exact A.spec blob digest sig hb h.1 h.2 hk
  · apply verifier_reject E v hp hh fw mx M x y err a b blob digest sig hb hs
    by_cases h1 : sig.length = 3309
    · right; cases hc : shape .l65 blob
      · rfl
      · exact absurd ⟨h1, hc⟩ h
    · left; exact h1

/-- **wire_frontend_nist, ML-DSA-65, with the generic verifier's bytecode and the restricted accepting part.** -/
theorem wire_frontend65_nistGW (X : Env5) (v44 v65 v87 h44 h65 h87 : Nat) (C : WireCode X.E v44 v65 v87 h44 h65 h87)
    (S : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat) (x y : Nat) (err : PhaseError) (a b : Nat)
    (hp hh fw mx : Nat) (M : VerifierModel65 X.E v65 hp hh fw mx) (A : VerifierAccept65W X.E v65 x y err a b)
    (hk256 : ∀ l, X.keccak l < 2^256)
    (pk : Bytes) (key : Key) (hpk : pk.length = Level.l65.pkBytes) (hk : expandFront .l65 (fips x y) pk = some key)
    (digest : Digest) (sig : Bytes) (D : VerifyCall X.E (Wire.encode .l65 (fips x y) pk key explicitPlan) digest sig)
    (hs : sig.length < 2^32) (hv : v65 ≠ 0) :
    RunEnd5 X ⟨0, S, mem, rds⟩ buf (.ret (acceptOut (X.keccak ((serialize key).map UInt8.toNat)))) ↔
      FIPS204.Verify .l65 (FIPS204.shake x y) pk digest.val sig [] = some true :=
  wire_frontend65_nistW X v44 v65 v87 h44 h65 h87 C S mem rds buf x y err a b
    (verifierCallW_of X.E v65 hp hh fw mx M x y err a b A) hk256 pk key hpk hk digest sig D hs hv

/-- **wire_frontend_sound, ML-DSA-65, with the generic verifier's bytecode and the restricted accepting part.** -/
theorem wire_frontend65_soundGW (X : Env5) (v44 v65 v87 h44 h65 h87 : Nat) (C : WireCode X.E v44 v65 v87 h44 h65 h87)
    (S : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat) (x y : Nat) (err : PhaseError) (a b : Nat)
    (hp hh fw mx : Nat) (M : VerifierModel65 X.E v65 hp hh fw mx) (A : VerifierAccept65W X.E v65 x y err a b)
    (hk256 : ∀ l, X.keccak l < 2^256)
    (wire : Bytes) (digest : Digest) (sig : Bytes)
    (D : VerifyCall X.E wire digest sig) (hlen : wire.length = 26565)
    (hhead : wire.take 5 = Wire.headerBytes .l65 false 0x3fffffff)
    (hs : sig.length < 2^32) (hv : v65 ≠ 0)
    (p : Level) (pk : Bytes) (key : Key) (hpk : pk.length = p.pkBytes) (hk : expandFront p (fips x y) pk = some key)
    (hacc : RunEnd5 X ⟨0, S, mem, rds⟩ buf (.ret (acceptOut (X.keccak ((serialize key).map UInt8.toNat))))) :
    FIPS204.Verify p (FIPS204.shake x y) pk digest.val sig [] = some true ∨
      ∃ B : List Nat, B ≠ (serialize key).map UInt8.toNat ∧ X.keccak B = X.keccak ((serialize key).map UInt8.toNat) :=
  wire_frontend65_soundW X v44 v65 v87 h44 h65 h87 C S mem rds buf x y err a b
    (verifierCallW_of X.E v65 hp hh fw mx M x y err a b A) hk256 wire digest sig D hlen hhead hs hv p pk key hpk hk hacc

end L12b
