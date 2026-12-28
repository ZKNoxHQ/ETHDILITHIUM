/- SPDX-License-Identifier: MIT
   L17a: the hypothesis on the ML-DSA-44 verifier of the wire front end (`VerifierCallV E v .l44 …`, L12g), discharged
   from the bytecode of the generic ML-DSA-44 verifier ZKNOX_dilithium on the inputs that `walletCall .l44` rejects,
   and the front end re-stated with only the accepting part of the verifier as a hypothesis (the ML-DSA-44
   instance of L12/Call65.lean + L12b/Canon.lean + L12g/Budget.lean).

   * `VerifierModel44 E v hp hh fw mx`: a call of `E` to `v` runs a frame of the pinned generic ML-DSA-44 verifier
     (`Frame44`) and answers the end of that frame.
   * `VerifierAccept44V E v x y err a b`: `VerifierCallV.spec` (L12g) on the inputs that pass the front checks
     (2420-byte signature, key of the right `shape`), with the key bound `KeyBound .l44` (L12b: every key field
     below 2^23, see L17a/KeyBound44.lean) and the SHAKE budget premise `(walletCall …).isSome`.
   * `verifier_reject44`, `verifierCallV44_of`: the two give `VerifierCallV E v .l44 x y err a b`.
   * `keyBound_vkey44`: the wire front end only passes blobs with `KeyBound .l44`.
   * `wire_frontend44_nistV` / `_soundV`: L9's `wire_frontend44_nistB` / `_soundB` from `VerifierCallV`, under the
     budget premise `hdef` (as L12g's ML-DSA-65 statements); `…_nistG44` / `…_soundG44`: the same with the verifier
     hypothesis replaced by `VerifierModel44` and `VerifierAccept44V`. -/
import L17a.Reject44
import L12g.Budget
set_option autoImplicit false

namespace L17a
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Wire MLDSA.KS.Q
open L12 (resOut start0 vi_short)
open L12b (KeyBound keyBound_of fields23_lt wPolys_lt getD_mem_or)
open L12g (VerifierCallV frontOut_hash)

/-- **Calls of `E` to `v` run the generic ML-DSA-44 verifier** (inputs shorter than 2^64 bytes). -/
structure VerifierModel44 (E : Env3) (v hp hh fw mx : Nat) : Prop where
  frame : ∀ I : List Nat, I.length < 2^64 → ∃ F : Env3, Frame44 F hp hh fw mx I ∧
    ∀ r m' bb, Halted r → Reach4 F start0 ((r, m'), bb) → E.toEnv.call v I = resOut r

/-- **The accepting part of the ML-DSA-44 verifier, as a hypothesis**: `VerifierCallV.spec` on 2420-byte
    signatures and keys of the right shape. -/
structure VerifierAccept44V (E : Env3) (v : Nat) (x y : Nat) (err : PhaseError) (a b : Nat) : Prop where
  spec : ∀ (blob : Bytes) (digest : Digest) (sig : Bytes), blob.length < 2^32 → sig.length = 2420 →
    shape .l44 blob = true → KeyBound .l44 blob → (walletCall .l44 (fips x y) blob digest sig err a b).isSome = true →
    E.toEnv.call v (verifyInput (blob.map UInt8.toNat) (digest.val.map UInt8.toNat) (sig.map UInt8.toNat)) =
      (walletCall .l44 (fips x y) blob digest sig err a b).bind replyOut

/-- The call's result from a run of its frame to an end. -/
theorem call_of_end44 {E : Env3} {v hp hh fw mx : Nat} (M : VerifierModel44 E v hp hh fw mx) (I : List Nat)
    (hI : I.length < 2^64) (r : Res) (hr : Halted r)
    (hrun : ∀ F, Frame44 F hp hh fw mx I → RunEnd F ⟨0, [], fun _ => 0, 0⟩ [] r) :
    E.toEnv.call v I = resOut r := by
  obtain ⟨F, Fr, hF⟩ := M.frame I hI
  obtain ⟨m', bb, h⟩ := hrun F Fr 0
  exact hF r m' bb hr h

/-- A call whose frames revert fails. -/
theorem call_of_rev44 {E : Env3} {v hp hh fw mx : Nat} (M : VerifierModel44 E v hp hh fw mx) (I : List Nat)
    (hI : I.length < 2^64)
    (hrun : ∀ F, Frame44 F hp hh fw mx I → ∃ out, RunEnd F ⟨0, [], fun _ => 0, 0⟩ [] (.rev out)) :
    E.toEnv.call v I = none := by
  obtain ⟨F, Fr, hF⟩ := M.frame I hI
  obtain ⟨out, h⟩ := hrun F Fr
  obtain ⟨m', bb, h⟩ := h 0
  exact hF (.rev out) m' bb trivial h

/-- **The verifier's answer on the rejected inputs, from the bytecode**: a signature whose length is not 2420, or
    a 2420-byte signature with a key of the wrong shape. -/
theorem verifier_reject44 (E : Env3) (v hp hh fw mx : Nat) (M : VerifierModel44 E v hp hh fw mx) (x y : Nat)
    (err : PhaseError) (a b : Nat) (blob : Bytes) (digest : Digest) (sig : Bytes)
    (hb : blob.length < 2^32) (hs : sig.length < 2^32) (hrej : sig.length ≠ 2420 ∨ shape .l44 blob = false) :
    E.toEnv.call v (verifyInput (blob.map UInt8.toNat) (digest.val.map UInt8.toNat) (sig.map UInt8.toNat)) =
      (walletCall .l44 (fips x y) blob digest sig err a b).bind replyOut := by
  have hd : (digest.val.map UInt8.toNat).length = 32 := by rw [List.length_map, digest.property]
  have hbl : (blob.map UInt8.toNat).length = blob.length := List.length_map _
  have hsl : (sig.map UInt8.toNat).length = sig.length := List.length_map _
  have hI := vi_short (blob.map UInt8.toNat) (digest.val.map UInt8.toNat) (sig.map UInt8.toNat) hd (by omega) (by omega)
  by_cases h1 : sig.length = 2420
  · have hsh : shape .l44 blob = false := by
      rcases hrej with h | h
      · exact absurd h1 h
      · exact h
    have hw : walletCall .l44 (fips x y) blob digest sig err a b = some .badPubKeyBlob := by
      unfold walletCall
      rw [show Level.l44.sigBytes = 2420 by decide, if_neg (by rw [h1]; decide), if_pos hsh]
    rw [hw]
    show _ = none
    apply call_of_rev44 M _ hI
    intro F Fr
    by_cases h2 : blob.length = 21216
    · exact hdr44 F hp hh fw mx blob _ _ Fr hd (by omega) h2 hsh [] (fun _ => 0) 0 []
    · exact len44 F hp hh fw mx _ _ _ Fr hd (by omega) (by omega) (by omega) [] (fun _ => 0) 0 []
  · have hw : walletCall .l44 (fips x y) blob digest sig err a b = some (walletCode false) := by
      unfold walletCall
      rw [show Level.l44.sigBytes = 2420 by decide, if_pos h1]
    rw [hw]
    show _ = some (wbytes ((0xffffffff : UInt32).toNat * 2^224))
    exact call_of_end44 M _ hI (.ret _) trivial
      (fun F Fr => sig44 F hp hh fw mx _ _ _ Fr hd (by omega) (by omega) (by omega) [] (fun _ => 0) 0 [])

/-- **`VerifierCallV` for ML-DSA-44** from the bytecode of the generic verifier (rejected inputs) and the
    accepting part as a hypothesis. -/
theorem verifierCallV44_of (E : Env3) (v hp hh fw mx : Nat) (M : VerifierModel44 E v hp hh fw mx) (x y : Nat)
    (err : PhaseError) (a b : Nat) (A : VerifierAccept44V E v x y err a b) : VerifierCallV E v .l44 x y err a b := by
  refine ⟨fun blob digest sig hb hs hk hw => ?_⟩
  by_cases h : sig.length = 2420 ∧ shape .l44 blob = true
  · exact A.spec blob digest sig hb h.1 h.2 hk hw
  · apply verifier_reject44 E v hp hh fw mx M x y err a b blob digest sig hb hs
    by_cases h1 : sig.length = 2420
    · right; cases hc : shape .l44 blob
      · rfl
      · exact absurd ⟨h1, hc⟩ h
    · left; exact h1

/-! ### The blobs of the wire front end, and the front-end theorems -/

theorem keySlots_key44_lt (cd : Nat → UInt8) : ∀ a ∈ keySlots (key44 cd), ∀ x ∈ a.toList, x < 2^23 := by
  intro a ha x hx
  unfold keySlots key44 Wire.toMatrix at ha
  simp only [List.mem_append, List.mem_flatMap, List.mem_map] at ha
  rcases ha with ⟨row, ⟨r, hr, rfl⟩, ha⟩ | ha
  · simp only [List.mem_map] at ha
    obtain ⟨l, hl, rfl⟩ := ha
    unfold Wire.rows at hr
    simp only [List.mem_map] at hr
    obtain ⟨i, _, rfl⟩ := hr
    simp only [List.mem_map] at hl
    obtain ⟨j, _, rfl⟩ := hl
    rcases getD_mem_or (wPolys cd 3079 16) (i * Level.l44.l + j) [] with h | h
    · exact wPolys_lt cd _ _ _ h x hx
    · rw [h] at hx; simp at hx
  · obtain ⟨l, hl, rfl⟩ := ha
    exact wPolys_lt cd _ _ l hl x hx

theorem keySlots_key44_length (cd : Nat → UInt8) : (keySlots (key44 cd)).length = 20 := by
  unfold keySlots key44 Wire.toMatrix Wire.rows
  simp [List.length_flatMap, wPolys, Function.comp_def, Level.l, Level.k]
  decide

/-- **The blobs that the wire front end passes to the ML-DSA-44 verifier satisfy `KeyBound`.** -/
theorem keyBound_vkey44 (cd : Nat → UInt8) : KeyBound .l44 (serialize (vkey44 cd)) :=
  keyBound_of .l44 _ (by rw [vkey44, keySlots_key44_length]; decide) (keySlots_key44_lt _)

/-- `walletCall` on an expanded ML-DSA-44 key answers exactly when nist-lean's verifier does. -/
theorem wallet_isSome44 (x y : Nat) (pk : Bytes) (digest : Digest) (sig : Bytes) (key : Key) (err : PhaseError)
    (a b : Nat) (hpk : pk.length = Level.l44.pkBytes) (hk : expandFront .l44 (fips x y) pk = some key) :
    (walletCall .l44 (fips x y) (serialize key) digest sig err a b).isSome =
      (verifyNoble .l44 (fips x y) pk digest.val sig []).isSome := by
  rw [wallet_call_eq .l44 x y pk digest sig key err a b hpk hk, Option.isSome_map]

theorem verify44_modelV (X : Env5) (v44 v65 v87 h44 h65 h87 : Nat) (C : WireCode X.E v44 v65 v87 h44 h65 h87)
    (S : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat) (x y : Nat) (err : PhaseError) (a b : Nat)
    (V : VerifierCallV X.E v44 .l44 x y err a b) (wire : Bytes) (digest : Digest) (sig : Bytes)
    (D : VerifyCall X.E wire digest sig) (hlen : wire.length = 14787) (hhead : wire.take 3 = [0x40, 0xff, 0xff])
    (hs : sig.length < 2^32) (hv : v44 ≠ 0)
    (hw : (walletCall .l44 (fips x y) (serialize (vkey44 X.E.toEnv.cd)) digest sig err a b).isSome = true) :
    FrontRealizes X ⟨0, S, mem, rds⟩ buf x y err a b wire digest sig := by
  have r := verify44_run X v44 v65 v87 h44 h65 h87 C S mem rds buf wire digest sig D hlen hhead hs hv
  rw [V.spec (serialize (vkey44 X.E.toEnv.cd)) digest sig (by rw [vser44_length]; decide) hs
    (keyBound_vkey44 _) hw] at r
  refine ⟨_, _, ?_, r⟩
  unfold Wire.verify
  rw [vdecode44 (fips x y) X.E wire digest sig D hlen hhead]

theorem vkey44_encode (X : Env5) (x y : Nat) (pk : Bytes) (key : Key) (hpk : pk.length = Level.l44.pkBytes)
    (hk : expandFront .l44 (fips x y) pk = some key) (digest : Digest) (sig : Bytes)
    (D : VerifyCall X.E (Wire.encode .l44 (fips x y) pk key explicitPlan) digest sig) :
    vkey44 X.E.toEnv.cd = key := by
  obtain ⟨hlen, hhead⟩ := encode44_shape (fips x y) pk key hk (fips_length x y 64 pk)
  have hdec := vdecode44 (fips x y) X.E _ digest sig D hlen hhead
  rw [Wire.decode_encode .l44 (fips x y) pk key explicitPlan hpk hk (fips_length x y 64 pk)
    (explicitPlan_valid _ _ _)] at hdec
  injection hdec with h
  exact (Prod.mk.inj h).2.symm

/-- **wire_frontend_nist, ML-DSA-44, with `VerifierCallV`** (L9's `wire_frontend44_nistB` when nist-lean's
    verifier answers at the budgets (x, y), `hdef`). -/
theorem wire_frontend44_nistV (X : Env5) (v44 v65 v87 h44 h65 h87 : Nat) (C : WireCode X.E v44 v65 v87 h44 h65 h87)
    (S : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat) (x y : Nat) (err : PhaseError) (a b : Nat)
    (V : VerifierCallV X.E v44 .l44 x y err a b) (hk256 : ∀ l, X.keccak l < 2^256)
    (pk : Bytes) (key : Key) (hpk : pk.length = Level.l44.pkBytes) (hk : expandFront .l44 (fips x y) pk = some key)
    (digest : Digest) (sig : Bytes) (D : VerifyCall X.E (Wire.encode .l44 (fips x y) pk key explicitPlan) digest sig)
    (hs : sig.length < 2^32) (hv : v44 ≠ 0)
    (hdef : (verifyNoble .l44 (fips x y) pk digest.val sig []).isSome = true) :
    RunEnd5 X ⟨0, S, mem, rds⟩ buf (.ret (acceptOut (X.keccak ((serialize key).map UInt8.toNat)))) ↔
      FIPS204.Verify .l44 (FIPS204.shake x y) pk digest.val sig [] = some true := by
  obtain ⟨hlen, hhead⟩ := encode44_shape (fips x y) pk key hk (fips_length x y 64 pk)
  have hw : (walletCall .l44 (fips x y) (serialize (vkey44 X.E.toEnv.cd)) digest sig err a b).isSome = true := by
    rw [vkey44_encode X x y pk key hpk hk digest sig D, wallet_isSome44 x y pk digest sig key err a b hpk hk]
    exact hdef
  exact front_nist X _ buf .l44 x y pk key explicitPlan digest sig err a b hpk hk (explicitPlan_valid _ _ _) hk256
    (verify44_modelV X v44 v65 v87 h44 h65 h87 C S mem rds buf x y err a b V _ digest sig D hlen hhead hs hv hw)

/-- **wire_frontend_sound, explicit ML-DSA-44 wire keys, with `VerifierCallV`** (L9's `wire_frontend44_soundB`
    when `walletCall` answers at the budgets (x, y) on the expanded key, `hdef`). -/
theorem wire_frontend44_soundV (X : Env5) (v44 v65 v87 h44 h65 h87 : Nat) (C : WireCode X.E v44 v65 v87 h44 h65 h87)
    (S : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat) (x y : Nat) (err : PhaseError) (a b : Nat)
    (V : VerifierCallV X.E v44 .l44 x y err a b) (hk256 : ∀ l, X.keccak l < 2^256)
    (wire : Bytes) (digest : Digest) (sig : Bytes)
    (D : VerifyCall X.E wire digest sig) (hlen : wire.length = 14787) (hhead : wire.take 3 = [0x40, 0xff, 0xff])
    (hs : sig.length < 2^32) (hv : v44 ≠ 0)
    (p : Level) (pk : Bytes) (key : Key) (hpk : pk.length = p.pkBytes) (hk : expandFront p (fips x y) pk = some key)
    (hdef : (walletCall .l44 (fips x y) (serialize key) digest sig err a b).isSome = true)
    (hacc : RunEnd5 X ⟨0, S, mem, rds⟩ buf (.ret (acceptOut (X.keccak ((serialize key).map UInt8.toNat))))) :
    FIPS204.Verify p (FIPS204.shake x y) pk digest.val sig [] = some true ∨
      ∃ B : List Nat, B ≠ (serialize key).map UInt8.toNat ∧ X.keccak B = X.keccak ((serialize key).map UInt8.toNat) := by
  by_cases hw : (walletCall .l44 (fips x y) (serialize (vkey44 X.E.toEnv.cd)) digest sig err a b).isSome = true
  · exact front_sound X _ buf p x y pk key wire digest sig err a b hpk hk hk256
      (verify44_modelV X v44 v65 v87 h44 h65 h87 C S mem rds buf x y err a b V wire digest sig D hlen hhead hs hv hw)
      hacc
  · right
    have r := verify44_run X v44 v65 v87 h44 h65 h87 C S mem rds buf wire digest sig D hlen hhead hs hv
    have e := end5_unique r hacc (frontOut_halted _ _) trivial
    have hh := frontOut_hash _ _ _ (hk256 _) (hk256 _) e
    refine ⟨_, fun hB => hw ?_, hh⟩
    rw [map_toNat_inj _ _ hB]
    exact hdef

/-- **wire_frontend_nist, ML-DSA-44, on the generic verifier's bytecode**: the verifier hypothesis is
    `VerifierModel44` (bytecode, rejected inputs) and `VerifierAccept44V` (accepting part). -/
theorem wire_frontend44_nistG (X : Env5) (v44 v65 v87 h44 h65 h87 : Nat) (C : WireCode X.E v44 v65 v87 h44 h65 h87)
    (S : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat) (x y : Nat) (err : PhaseError) (a b : Nat)
    (hp hh fw mx : Nat) (M : VerifierModel44 X.E v44 hp hh fw mx) (A : VerifierAccept44V X.E v44 x y err a b)
    (hk256 : ∀ l, X.keccak l < 2^256)
    (pk : Bytes) (key : Key) (hpk : pk.length = Level.l44.pkBytes) (hk : expandFront .l44 (fips x y) pk = some key)
    (digest : Digest) (sig : Bytes) (D : VerifyCall X.E (Wire.encode .l44 (fips x y) pk key explicitPlan) digest sig)
    (hs : sig.length < 2^32) (hv : v44 ≠ 0)
    (hdef : (verifyNoble .l44 (fips x y) pk digest.val sig []).isSome = true) :
    RunEnd5 X ⟨0, S, mem, rds⟩ buf (.ret (acceptOut (X.keccak ((serialize key).map UInt8.toNat)))) ↔
      FIPS204.Verify .l44 (FIPS204.shake x y) pk digest.val sig [] = some true :=
  wire_frontend44_nistV X v44 v65 v87 h44 h65 h87 C S mem rds buf x y err a b
    (verifierCallV44_of X.E v44 hp hh fw mx M x y err a b A) hk256 pk key hpk hk digest sig D hs hv hdef

/-- **wire_frontend_sound, ML-DSA-44, on the generic verifier's bytecode** (`VerifierModel44`,
    `VerifierAccept44V`). -/
theorem wire_frontend44_soundG (X : Env5) (v44 v65 v87 h44 h65 h87 : Nat) (C : WireCode X.E v44 v65 v87 h44 h65 h87)
    (S : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat) (x y : Nat) (err : PhaseError) (a b : Nat)
    (hp hh fw mx : Nat) (M : VerifierModel44 X.E v44 hp hh fw mx) (A : VerifierAccept44V X.E v44 x y err a b)
    (hk256 : ∀ l, X.keccak l < 2^256)
    (wire : Bytes) (digest : Digest) (sig : Bytes)
    (D : VerifyCall X.E wire digest sig) (hlen : wire.length = 14787) (hhead : wire.take 3 = [0x40, 0xff, 0xff])
    (hs : sig.length < 2^32) (hv : v44 ≠ 0)
    (p : Level) (pk : Bytes) (key : Key) (hpk : pk.length = p.pkBytes) (hk : expandFront p (fips x y) pk = some key)
    (hdef : (walletCall .l44 (fips x y) (serialize key) digest sig err a b).isSome = true)
    (hacc : RunEnd5 X ⟨0, S, mem, rds⟩ buf (.ret (acceptOut (X.keccak ((serialize key).map UInt8.toNat))))) :
    FIPS204.Verify p (FIPS204.shake x y) pk digest.val sig [] = some true ∨
      ∃ B : List Nat, B ≠ (serialize key).map UInt8.toNat ∧ X.keccak B = X.keccak ((serialize key).map UInt8.toNat) :=
  wire_frontend44_soundV X v44 v65 v87 h44 h65 h87 C S mem rds buf x y err a b
    (verifierCallV44_of X.E v44 hp hh fw mx M x y err a b A) hk256 wire digest sig D hlen hhead hs hv p pk key hpk hk
    hdef hacc

end L17a
