/- SPDX-License-Identifier: MIT
   L17b: the ML-DSA-87 generic verifier as the verifier behind the wire front end (L9's `VerifierCallB` for level 87,
   in the corrected form `VerifierCallV` of L12b/L12g: key fields < 2^23 and `walletCall` answers).

   * `VerifierModel87 E v hp hh fw mx`: calls of `E` to `v` run frames of the pinned ZKNOX_dilithium87 runtime
     (`Frame87`) and answer the end of the frame (as L12's `VerifierModel65`).
   * `verifier_reject87`: on the inputs that `walletCall .l87` rejects in front (signature length ≠ 4627, key of the
     wrong shape), the call answers `(walletCall …).bind replyOut`, from the bytecode.
   * `VerifierAccept87V`: the rest of `VerifierCallV` (4627-byte signature, key of the right shape, `KeyBound`,
     `walletCall` answers) as a hypothesis; `verifierCallV87_of` composes the two into `VerifierCallV … .l87 …`.
   * `keyBound_vkey87`: the blobs that the wire front end passes to the ML-DSA-87 verifier have fields < 2^23 (they
     are 23-bit wire fields), so they satisfy `KeyBound` (and the stronger lane hypothesis of the matrix kernel,
     fields < 2^23 + 2, L17b/Lanes87.lean).
   * `wire_frontend87_nistV` / `wire_frontend87_soundV`: L9's `wire_frontend87_nistB` / `_soundB` from
     `VerifierCallV`; `wire_frontend87_nistM` / `_soundM`: the same from `VerifierModel87` and `VerifierAccept87V`. -/
import L17b.Reject87
import L12g.Budget
set_option autoImplicit false

namespace L17b
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Wire MLDSA.KS.Q
open L12 (resOut start0 vi_short)
open L12b (KeyBound)
open L12g (VerifierCallV frontOut_hash)

/-- **Calls of `E` to `v` run the generic ML-DSA-87 verifier** (inputs shorter than 2^64 bytes). -/
structure VerifierModel87 (E : Env3) (v hp hh fw mx : Nat) : Prop where
  frame : ∀ I : List Nat, I.length < 2^64 → ∃ F : Env3, Frame87 F hp hh fw mx I ∧
    ∀ r m' bb, Halted r → Reach4 F start0 ((r, m'), bb) → E.toEnv.call v I = resOut r

theorem call87_of_end {E : Env3} {v hp hh fw mx : Nat} (M : VerifierModel87 E v hp hh fw mx) (I : List Nat)
    (hI : I.length < 2^64) (r : Res) (hr : Halted r)
    (hrun : ∀ F, Frame87 F hp hh fw mx I → RunEnd F ⟨0, [], fun _ => 0, 0⟩ [] r) :
    E.toEnv.call v I = resOut r := by
  obtain ⟨F, Fr, hF⟩ := M.frame I hI
  obtain ⟨m', bb, h⟩ := hrun F Fr 0
  exact hF r m' bb hr h

theorem call87_of_rev {E : Env3} {v hp hh fw mx : Nat} (M : VerifierModel87 E v hp hh fw mx) (I : List Nat)
    (hI : I.length < 2^64)
    (hrun : ∀ F, Frame87 F hp hh fw mx I → ∃ out, RunEnd F ⟨0, [], fun _ => 0, 0⟩ [] (.rev out)) :
    E.toEnv.call v I = none := by
  obtain ⟨F, Fr, hF⟩ := M.frame I hI
  obtain ⟨out, h⟩ := hrun F Fr
  obtain ⟨m', bb, h⟩ := h 0
  exact hF (.rev out) m' bb trivial h

/-- **The rejected inputs, from the bytecode**: a signature whose length is not 4627, or a 4627-byte signature
    with a key of the wrong shape. -/
theorem verifier_reject87 (E : Env3) (v hp hh fw mx : Nat) (M : VerifierModel87 E v hp hh fw mx) (x y : Nat)
    (err : PhaseError) (a b : Nat) (blob : Bytes) (digest : Digest) (sig : Bytes)
    (hb : blob.length < 2^32) (hs : sig.length < 2^32) (hrej : sig.length ≠ 4627 ∨ shape .l87 blob = false) :
    E.toEnv.call v (verifyInput (blob.map UInt8.toNat) (digest.val.map UInt8.toNat) (sig.map UInt8.toNat)) =
      (walletCall .l87 (fips x y) blob digest sig err a b).bind replyOut := by
  have hd : (digest.val.map UInt8.toNat).length = 32 := by rw [List.length_map, digest.property]
  have hbl : (blob.map UInt8.toNat).length = blob.length := List.length_map _
  have hsl : (sig.map UInt8.toNat).length = sig.length := List.length_map _
  have hI := vi_short (blob.map UInt8.toNat) (digest.val.map UInt8.toNat) (sig.map UInt8.toNat) hd (by omega) (by omega)
  by_cases h1 : sig.length = 4627
  · have hsh : shape .l87 blob = false := by
      rcases hrej with h | h
      · exact absurd h1 h
      · exact h
    have hw : walletCall .l87 (fips x y) blob digest sig err a b = some .badPubKeyBlob := by
      unfold walletCall
      rw [show Level.l87.sigBytes = 4627 by decide, if_neg (by rw [h1]; decide), if_pos hsh]
    rw [hw]
    show _ = none
    apply call87_of_rev M _ hI
    intro F Fr
    by_cases h2 : blob.length = 67680
    · exact hdr87 F hp hh fw mx blob _ _ Fr hd (by omega) h2 hsh [] (fun _ => 0) 0 []
    · exact len87 F hp hh fw mx _ _ _ Fr hd (by omega) (by omega) (by omega) [] (fun _ => 0) 0 []
  · have hw : walletCall .l87 (fips x y) blob digest sig err a b = some (walletCode false) := by
      unfold walletCall
      rw [show Level.l87.sigBytes = 4627 by decide, if_pos h1]
    rw [hw]
    show _ = some (wbytes ((0xffffffff : UInt32).toNat * 2^224))
    exact call87_of_end M _ hI (.ret _) trivial
      (fun F Fr => sig87 F hp hh fw mx _ _ _ Fr hd (by omega) (by omega) (by omega) [] (fun _ => 0) 0 [])

/-- **The accepting part of the ML-DSA-87 verifier on the inputs where `walletCall` answers** (hypothesis). -/
structure VerifierAccept87V (E : Env3) (v : Nat) (x y : Nat) (err : PhaseError) (a b : Nat) : Prop where
  spec : ∀ (blob : Bytes) (digest : Digest) (sig : Bytes), blob.length < 2^32 → sig.length = 4627 →
    shape .l87 blob = true → KeyBound .l87 blob → (walletCall .l87 (fips x y) blob digest sig err a b).isSome = true →
    E.toEnv.call v (verifyInput (blob.map UInt8.toNat) (digest.val.map UInt8.toNat) (sig.map UInt8.toNat)) =
      (walletCall .l87 (fips x y) blob digest sig err a b).bind replyOut

/-- **`VerifierCallV` for ML-DSA-87** from the bytecode on the rejected inputs and `VerifierAccept87V`. -/
theorem verifierCallV87_of (E : Env3) (v hp hh fw mx : Nat) (M : VerifierModel87 E v hp hh fw mx) (x y : Nat)
    (err : PhaseError) (a b : Nat) (A : VerifierAccept87V E v x y err a b) : VerifierCallV E v .l87 x y err a b := by
  refine ⟨fun blob digest sig hb hs hk hw => ?_⟩
  by_cases h : sig.length = 4627 ∧ shape .l87 blob = true
  · exact A.spec blob digest sig hb h.1 h.2 hk hw
  · apply verifier_reject87 E v hp hh fw mx M x y err a b blob digest sig hb hs
    by_cases h1 : sig.length = 4627
    · right; cases hc : shape .l87 blob
      · rfl
      · exact absurd ⟨h1, hc⟩ h
    · left; exact h1

/-! ### The front end's blobs -/

theorem keySlots_key87_lt (cd : Nat → UInt8) : ∀ a ∈ keySlots (key87 cd), ∀ x ∈ a.toList, x < 2^23 := by
  intro a ha x hx
  unfold keySlots key87 Wire.toMatrix at ha
  simp only [List.mem_append, List.mem_flatMap, List.mem_map] at ha
  rcases ha with ⟨row, ⟨r, hr, rfl⟩, ha⟩ | ha
  · simp only [List.mem_map] at ha
    obtain ⟨l, hl, rfl⟩ := ha
    unfold Wire.rows at hr
    simp only [List.mem_map] at hr
    obtain ⟨i, _, rfl⟩ := hr
    simp only [List.mem_map] at hl
    obtain ⟨j, _, rfl⟩ := hl
    rcases L12b.getD_mem_or (wPolys cd 6028 56) (i * Level.l87.l + j) [] with h | h
    · exact L12b.wPolys_lt cd _ _ _ h x hx
    · rw [h] at hx; simp at hx
  · obtain ⟨l, hl, rfl⟩ := ha
    exact L12b.wPolys_lt cd _ _ l hl x hx

theorem keySlots_key87_length (cd : Nat → UInt8) : (keySlots (key87 cd)).length = 64 := by
  unfold keySlots key87 Wire.toMatrix Wire.rows
  simp [List.length_flatMap, wPolys, Function.comp_def, Level.l, Level.k]
  decide

/-- **The blobs that the wire front end passes to the ML-DSA-87 verifier satisfy `KeyBound`.** -/
theorem keyBound_vkey87 (cd : Nat → UInt8) : KeyBound .l87 (serialize (vkey87 cd)) :=
  L12b.keyBound_of .l87 _ (by rw [vkey87, keySlots_key87_length]; decide) (keySlots_key87_lt _)

theorem wallet87_isSome (x y : Nat) (pk : Bytes) (digest : Digest) (sig : Bytes) (key : Key) (err : PhaseError)
    (a b : Nat) (hpk : pk.length = Level.l87.pkBytes) (hk : expandFront .l87 (fips x y) pk = some key) :
    (walletCall .l87 (fips x y) (serialize key) digest sig err a b).isSome =
      (verifyNoble .l87 (fips x y) pk digest.val sig []).isSome := by
  rw [wallet_call_eq .l87 x y pk digest sig key err a b hpk hk, Option.isSome_map]

theorem verify87_modelV (X : Env5) (v44 v65 v87 h44 h65 h87 : Nat) (C : WireCode X.E v44 v65 v87 h44 h65 h87)
    (S : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat) (x y : Nat) (err : PhaseError) (a b : Nat)
    (V : VerifierCallV X.E v87 .l87 x y err a b) (wire : Bytes) (digest : Digest) (sig : Bytes)
    (D : VerifyCall X.E wire digest sig) (hlen : wire.length = 47176)
    (hhead : wire.take 8 = Wire.headerBytes .l87 false 0xffffffffffffff)
    (hs : sig.length < 2^32) (hv : v87 ≠ 0)
    (hw : (walletCall .l87 (fips x y) (serialize (vkey87 X.E.toEnv.cd)) digest sig err a b).isSome = true) :
    FrontRealizes X ⟨0, S, mem, rds⟩ buf x y err a b wire digest sig := by
  have r := verify87_run X v44 v65 v87 h44 h65 h87 C S mem rds buf wire digest sig D hlen hhead hs hv
  rw [V.spec (serialize (vkey87 X.E.toEnv.cd)) digest sig (by rw [vser87_length]; decide) hs
    (keyBound_vkey87 _) hw] at r
  refine ⟨_, _, ?_, r⟩
  unfold Wire.verify
  rw [vdecode87 (fips x y) X.E wire digest sig D hlen hhead]

theorem vkey87_encode (X : Env5) (x y : Nat) (pk : Bytes) (key : Key) (hpk : pk.length = Level.l87.pkBytes)
    (hk : expandFront .l87 (fips x y) pk = some key) (digest : Digest) (sig : Bytes)
    (D : VerifyCall X.E (Wire.encode .l87 (fips x y) pk key explicitPlan) digest sig) :
    vkey87 X.E.toEnv.cd = key := by
  obtain ⟨hlen, hhead⟩ := encode87_shape (fips x y) pk key hk (fips_length x y 64 pk)
  have hdec := vdecode87 (fips x y) X.E _ digest sig D hlen hhead
  rw [Wire.decode_encode .l87 (fips x y) pk key explicitPlan hpk hk (fips_length x y 64 pk)
    (explicitPlan_valid _ _ _)] at hdec
  injection hdec with h
  exact (Prod.mk.inj h).2.symm

/-- **wire_frontend_nist, ML-DSA-87, with `VerifierCallV`** (L9's `wire_frontend87_nistB`, when nist-lean's verifier
    answers at the budgets (x, y)). -/
theorem wire_frontend87_nistV (X : Env5) (v44 v65 v87 h44 h65 h87 : Nat) (C : WireCode X.E v44 v65 v87 h44 h65 h87)
    (S : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat) (x y : Nat) (err : PhaseError) (a b : Nat)
    (V : VerifierCallV X.E v87 .l87 x y err a b) (hk256 : ∀ l, X.keccak l < 2^256)
    (pk : Bytes) (key : Key) (hpk : pk.length = Level.l87.pkBytes) (hk : expandFront .l87 (fips x y) pk = some key)
    (digest : Digest) (sig : Bytes) (D : VerifyCall X.E (Wire.encode .l87 (fips x y) pk key explicitPlan) digest sig)
    (hs : sig.length < 2^32) (hv : v87 ≠ 0)
    (hdef : (verifyNoble .l87 (fips x y) pk digest.val sig []).isSome = true) :
    RunEnd5 X ⟨0, S, mem, rds⟩ buf (.ret (acceptOut (X.keccak ((serialize key).map UInt8.toNat)))) ↔
      FIPS204.Verify .l87 (FIPS204.shake x y) pk digest.val sig [] = some true := by
  obtain ⟨hlen, hhead⟩ := encode87_shape (fips x y) pk key hk (fips_length x y 64 pk)
  have hw : (walletCall .l87 (fips x y) (serialize (vkey87 X.E.toEnv.cd)) digest sig err a b).isSome = true := by
    rw [vkey87_encode X x y pk key hpk hk digest sig D, wallet87_isSome x y pk digest sig key err a b hpk hk]
    exact hdef
  exact front_nist X _ buf .l87 x y pk key explicitPlan digest sig err a b hpk hk (explicitPlan_valid _ _ _) hk256
    (verify87_modelV X v44 v65 v87 h44 h65 h87 C S mem rds buf x y err a b V _ digest sig D hlen hhead hs hv hw)

/-- **wire_frontend_sound, ML-DSA-87, with `VerifierCallV`** (L9's `wire_frontend87_soundB`, when `walletCall`
    answers at the budgets (x, y) on the expanded key of `pk`). -/
theorem wire_frontend87_soundV (X : Env5) (v44 v65 v87 h44 h65 h87 : Nat) (C : WireCode X.E v44 v65 v87 h44 h65 h87)
    (S : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat) (x y : Nat) (err : PhaseError) (a b : Nat)
    (V : VerifierCallV X.E v87 .l87 x y err a b) (hk256 : ∀ l, X.keccak l < 2^256)
    (wire : Bytes) (digest : Digest) (sig : Bytes)
    (D : VerifyCall X.E wire digest sig) (hlen : wire.length = 47176)
    (hhead : wire.take 8 = Wire.headerBytes .l87 false 0xffffffffffffff)
    (hs : sig.length < 2^32) (hv : v87 ≠ 0)
    (p : Level) (pk : Bytes) (key : Key) (hpk : pk.length = p.pkBytes) (hk : expandFront p (fips x y) pk = some key)
    (hdef : (walletCall .l87 (fips x y) (serialize key) digest sig err a b).isSome = true)
    (hacc : RunEnd5 X ⟨0, S, mem, rds⟩ buf (.ret (acceptOut (X.keccak ((serialize key).map UInt8.toNat))))) :
    FIPS204.Verify p (FIPS204.shake x y) pk digest.val sig [] = some true ∨
      ∃ B : List Nat, B ≠ (serialize key).map UInt8.toNat ∧ X.keccak B = X.keccak ((serialize key).map UInt8.toNat) := by
  by_cases hw : (walletCall .l87 (fips x y) (serialize (vkey87 X.E.toEnv.cd)) digest sig err a b).isSome = true
  · exact front_sound X _ buf p x y pk key wire digest sig err a b hpk hk hk256
      (verify87_modelV X v44 v65 v87 h44 h65 h87 C S mem rds buf x y err a b V wire digest sig D hlen hhead hs hv hw)
      hacc
  · right
    have r := verify87_run X v44 v65 v87 h44 h65 h87 C S mem rds buf wire digest sig D hlen hhead hs hv
    have e := end5_unique r hacc (frontOut_halted _ _) trivial
    have hh := frontOut_hash _ _ _ (hk256 _) (hk256 _) e
    refine ⟨_, fun hB => hw ?_, hh⟩
    rw [map_toNat_inj _ _ hB]
    exact hdef

/-- **wire_frontend_nist, ML-DSA-87, from the verifier's bytecode** (rejected inputs) and its accepting part. -/
theorem wire_frontend87_nistM (X : Env5) (v44 v65 v87 h44 h65 h87 : Nat) (C : WireCode X.E v44 v65 v87 h44 h65 h87)
    (S : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat) (x y : Nat) (err : PhaseError) (a b : Nat)
    (hp hh fw mx : Nat) (M : VerifierModel87 X.E v87 hp hh fw mx) (A : VerifierAccept87V X.E v87 x y err a b)
    (hk256 : ∀ l, X.keccak l < 2^256)
    (pk : Bytes) (key : Key) (hpk : pk.length = Level.l87.pkBytes) (hk : expandFront .l87 (fips x y) pk = some key)
    (digest : Digest) (sig : Bytes) (D : VerifyCall X.E (Wire.encode .l87 (fips x y) pk key explicitPlan) digest sig)
    (hs : sig.length < 2^32) (hv : v87 ≠ 0)
    (hdef : (verifyNoble .l87 (fips x y) pk digest.val sig []).isSome = true) :
    RunEnd5 X ⟨0, S, mem, rds⟩ buf (.ret (acceptOut (X.keccak ((serialize key).map UInt8.toNat)))) ↔
      FIPS204.Verify .l87 (FIPS204.shake x y) pk digest.val sig [] = some true :=
  wire_frontend87_nistV X v44 v65 v87 h44 h65 h87 C S mem rds buf x y err a b
    (verifierCallV87_of X.E v87 hp hh fw mx M x y err a b A) hk256 pk key hpk hk digest sig D hs hv hdef

/-- **wire_frontend_sound, ML-DSA-87, from the verifier's bytecode** (rejected inputs) and its accepting part. -/
theorem wire_frontend87_soundM (X : Env5) (v44 v65 v87 h44 h65 h87 : Nat) (C : WireCode X.E v44 v65 v87 h44 h65 h87)
    (S : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat) (x y : Nat) (err : PhaseError) (a b : Nat)
    (hp hh fw mx : Nat) (M : VerifierModel87 X.E v87 hp hh fw mx) (A : VerifierAccept87V X.E v87 x y err a b)
    (hk256 : ∀ l, X.keccak l < 2^256)
    (wire : Bytes) (digest : Digest) (sig : Bytes)
    (D : VerifyCall X.E wire digest sig) (hlen : wire.length = 47176)
    (hhead : wire.take 8 = Wire.headerBytes .l87 false 0xffffffffffffff)
    (hs : sig.length < 2^32) (hv : v87 ≠ 0)
    (p : Level) (pk : Bytes) (key : Key) (hpk : pk.length = p.pkBytes) (hk : expandFront p (fips x y) pk = some key)
    (hdef : (walletCall .l87 (fips x y) (serialize key) digest sig err a b).isSome = true)
    (hacc : RunEnd5 X ⟨0, S, mem, rds⟩ buf (.ret (acceptOut (X.keccak ((serialize key).map UInt8.toNat))))) :
    FIPS204.Verify p (FIPS204.shake x y) pk digest.val sig [] = some true ∨
      ∃ B : List Nat, B ≠ (serialize key).map UInt8.toNat ∧ X.keccak B = X.keccak ((serialize key).map UInt8.toNat) :=
  wire_frontend87_soundV X v44 v65 v87 h44 h65 h87 C S mem rds buf x y err a b
    (verifierCallV87_of X.E v87 hp hh fw mx M x y err a b A) hk256 wire digest sig D hlen hhead hs hv p pk key hpk hk
    hdef hacc

end L17b
