/- SPDX-License-Identifier: MIT
   L9: the wire front-end theorems of L6b with a satisfiable verifier hypothesis.

   `VerifierCallB` is `VerifierCall` (Wire/VBase.lean) with `spec` restricted to keys and signatures shorter
   than 2^32 bytes (the front end's own bound on the signature, `hs`). L6b's proofs use `spec` once, on the
   wire key (14787, 26565 or 47176 bytes) and the signature (`hs`), so they go through unchanged
   (`verify{44,65,87}_modelB`, `wire_frontend{44,65,87}_{nist,sound}B`, the statements of L6b with
   `VerifierCall` replaced by `VerifierCallB`). `verifyInput` is injective on such inputs
   (`verifyInput_inj`), so `VerifierCallB` holds in a frame whose calls of v answer `walletCall`
   (`verifierCallB_nonvacuous`). -/
import MLDSA.KS.Wire.Verify65
import MLDSA.KS.Wire.Verify87
set_option autoImplicit false
set_option relaxedAutoImplicit false

namespace MLDSA.KS.Wire
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4

/-- `VerifierCall` on the inputs that a call can carry: key and signature shorter than 2^32 bytes. -/
structure VerifierCallB (E : Env3) (v : Nat) (p : Level) (x y : Nat) (err : PhaseError) (a b : Nat) : Prop where
  spec : ∀ (blob : Bytes) (digest : Digest) (sig : Bytes), blob.length < 2^32 → sig.length < 2^32 →
    E.toEnv.call v (verifyInput (blob.map UInt8.toNat) (digest.val.map UInt8.toNat) (sig.map UInt8.toNat)) =
      (walletCall p (fips x y) blob digest sig err a b).bind replyOut

/-- **The bytecode realizes the model, explicit ML-DSA-44 wire keys.** -/
theorem verify44_modelB (X : Env5) (v44 v65 v87 h44 h65 h87 : Nat) (C : WireCode X.E v44 v65 v87 h44 h65 h87)
    (S : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat) (x y : Nat) (err : PhaseError) (a b : Nat)
    (V : VerifierCallB X.E v44 .l44 x y err a b) (wire : Bytes) (digest : Digest) (sig : Bytes)
    (D : VerifyCall X.E wire digest sig) (hlen : wire.length = 14787) (hhead : wire.take 3 = [0x40, 0xff, 0xff])
    (hs : sig.length < 2^32) (hv : v44 ≠ 0) :
    FrontRealizes X ⟨0, S, mem, rds⟩ buf x y err a b wire digest sig := by
  have r := verify44_run X v44 v65 v87 h44 h65 h87 C S mem rds buf wire digest sig D hlen hhead hs hv
  rw [V.spec (serialize (vkey44 X.E.toEnv.cd)) digest sig (by rw [vser44_length]; decide) hs] at r
  refine ⟨_, _, ?_, r⟩
  unfold Wire.verify
  rw [vdecode44 (fips x y) X.E wire digest sig D hlen hhead]

/-- **wire_frontend_nist, ML-DSA-44.** On the pinned bytecode, with the ML-DSA-44 verifier as the hypothesis
    `VerifierCall`, the call `verify(Wire.encode .l44 (fips x y) pk key explicitPlan, digest, sig)` returns
    the magic value and the keccak256 of `serialize key` exactly when ML-DSA.Verify accepts. -/
theorem wire_frontend44_nistB (X : Env5) (v44 v65 v87 h44 h65 h87 : Nat) (C : WireCode X.E v44 v65 v87 h44 h65 h87)
    (S : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat) (x y : Nat) (err : PhaseError) (a b : Nat)
    (V : VerifierCallB X.E v44 .l44 x y err a b) (hk256 : ∀ l, X.keccak l < 2^256)
    (pk : Bytes) (key : Key) (hpk : pk.length = Level.l44.pkBytes) (hk : expandFront .l44 (fips x y) pk = some key)
    (digest : Digest) (sig : Bytes) (D : VerifyCall X.E (Wire.encode .l44 (fips x y) pk key explicitPlan) digest sig)
    (hs : sig.length < 2^32) (hv : v44 ≠ 0) :
    RunEnd5 X ⟨0, S, mem, rds⟩ buf (.ret (acceptOut (X.keccak ((serialize key).map UInt8.toNat)))) ↔
      FIPS204.Verify .l44 (FIPS204.shake x y) pk digest.val sig [] = some true := by
  obtain ⟨hlen, hhead⟩ := encode44_shape (fips x y) pk key hk (fips_length x y 64 pk)
  exact front_nist X _ buf .l44 x y pk key explicitPlan digest sig err a b hpk hk (explicitPlan_valid _ _ _) hk256
    (verify44_modelB X v44 v65 v87 h44 h65 h87 C S mem rds buf x y err a b V _ digest sig D hlen hhead hs hv)

/-- **wire_frontend_sound, explicit ML-DSA-44 wire keys.** Whatever the bytes of an explicit ML-DSA-44 wire
    key, if the front end returns the magic value with the keccak256 of the expanded key of a public key
    `pk` of level p, then ML-DSA.Verify accepts under `pk`, or the front end found a keccak256 collision. -/
theorem wire_frontend44_soundB (X : Env5) (v44 v65 v87 h44 h65 h87 : Nat) (C : WireCode X.E v44 v65 v87 h44 h65 h87)
    (S : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat) (x y : Nat) (err : PhaseError) (a b : Nat)
    (V : VerifierCallB X.E v44 .l44 x y err a b) (hk256 : ∀ l, X.keccak l < 2^256)
    (wire : Bytes) (digest : Digest) (sig : Bytes)
    (D : VerifyCall X.E wire digest sig) (hlen : wire.length = 14787) (hhead : wire.take 3 = [0x40, 0xff, 0xff])
    (hs : sig.length < 2^32) (hv : v44 ≠ 0)
    (p : Level) (pk : Bytes) (key : Key) (hpk : pk.length = p.pkBytes) (hk : expandFront p (fips x y) pk = some key)
    (hacc : RunEnd5 X ⟨0, S, mem, rds⟩ buf (.ret (acceptOut (X.keccak ((serialize key).map UInt8.toNat))))) :
    FIPS204.Verify p (FIPS204.shake x y) pk digest.val sig [] = some true ∨
      ∃ B : List Nat, B ≠ (serialize key).map UInt8.toNat ∧ X.keccak B = X.keccak ((serialize key).map UInt8.toNat) :=
  front_sound X _ buf p x y pk key wire digest sig err a b hpk hk hk256
    (verify44_modelB X v44 v65 v87 h44 h65 h87 C S mem rds buf x y err a b V wire digest sig D hlen hhead hs hv) hacc

theorem verify65_modelB (X : Env5) (v44 v65 v87 h44 h65 h87 : Nat) (C : WireCode X.E v44 v65 v87 h44 h65 h87)
    (S : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat) (x y : Nat) (err : PhaseError) (a b : Nat)
    (V : VerifierCallB X.E v65 .l65 x y err a b) (wire : Bytes) (digest : Digest) (sig : Bytes)
    (D : VerifyCall X.E wire digest sig) (hlen : wire.length = 26565)
    (hhead : wire.take 5 = Wire.headerBytes .l65 false 0x3fffffff)
    (hs : sig.length < 2^32) (hv : v65 ≠ 0) :
    FrontRealizes X ⟨0, S, mem, rds⟩ buf x y err a b wire digest sig := by
  have r := verify65_run X v44 v65 v87 h44 h65 h87 C S mem rds buf wire digest sig D hlen hhead hs hv
  rw [V.spec (serialize (vkey65 X.E.toEnv.cd)) digest sig (by rw [vser65_length]; decide) hs] at r
  refine ⟨_, _, ?_, r⟩
  unfold Wire.verify
  rw [vdecode65 (fips x y) X.E wire digest sig D hlen hhead]

/-- **wire_frontend_nist, ML-DSA-65** (as `wire_frontend44_nist`). -/
theorem wire_frontend65_nistB (X : Env5) (v44 v65 v87 h44 h65 h87 : Nat) (C : WireCode X.E v44 v65 v87 h44 h65 h87)
    (S : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat) (x y : Nat) (err : PhaseError) (a b : Nat)
    (V : VerifierCallB X.E v65 .l65 x y err a b) (hk256 : ∀ l, X.keccak l < 2^256)
    (pk : Bytes) (key : Key) (hpk : pk.length = Level.l65.pkBytes) (hk : expandFront .l65 (fips x y) pk = some key)
    (digest : Digest) (sig : Bytes) (D : VerifyCall X.E (Wire.encode .l65 (fips x y) pk key explicitPlan) digest sig)
    (hs : sig.length < 2^32) (hv : v65 ≠ 0) :
    RunEnd5 X ⟨0, S, mem, rds⟩ buf (.ret (acceptOut (X.keccak ((serialize key).map UInt8.toNat)))) ↔
      FIPS204.Verify .l65 (FIPS204.shake x y) pk digest.val sig [] = some true := by
  obtain ⟨hlen, hhead⟩ := encode65_shape (fips x y) pk key hk (fips_length x y 64 pk)
  exact front_nist X _ buf .l65 x y pk key explicitPlan digest sig err a b hpk hk (explicitPlan_valid _ _ _) hk256
    (verify65_modelB X v44 v65 v87 h44 h65 h87 C S mem rds buf x y err a b V _ digest sig D hlen hhead hs hv)

/-- **wire_frontend_sound, explicit ML-DSA-65 wire keys** (as `wire_frontend44_sound`). -/
theorem wire_frontend65_soundB (X : Env5) (v44 v65 v87 h44 h65 h87 : Nat) (C : WireCode X.E v44 v65 v87 h44 h65 h87)
    (S : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat) (x y : Nat) (err : PhaseError) (a b : Nat)
    (V : VerifierCallB X.E v65 .l65 x y err a b) (hk256 : ∀ l, X.keccak l < 2^256)
    (wire : Bytes) (digest : Digest) (sig : Bytes)
    (D : VerifyCall X.E wire digest sig) (hlen : wire.length = 26565)
    (hhead : wire.take 5 = Wire.headerBytes .l65 false 0x3fffffff)
    (hs : sig.length < 2^32) (hv : v65 ≠ 0)
    (p : Level) (pk : Bytes) (key : Key) (hpk : pk.length = p.pkBytes) (hk : expandFront p (fips x y) pk = some key)
    (hacc : RunEnd5 X ⟨0, S, mem, rds⟩ buf (.ret (acceptOut (X.keccak ((serialize key).map UInt8.toNat))))) :
    FIPS204.Verify p (FIPS204.shake x y) pk digest.val sig [] = some true ∨
      ∃ B : List Nat, B ≠ (serialize key).map UInt8.toNat ∧ X.keccak B = X.keccak ((serialize key).map UInt8.toNat) :=
  front_sound X _ buf p x y pk key wire digest sig err a b hpk hk hk256
    (verify65_modelB X v44 v65 v87 h44 h65 h87 C S mem rds buf x y err a b V wire digest sig D hlen hhead hs hv) hacc

theorem verify87_modelB (X : Env5) (v44 v65 v87 h44 h65 h87 : Nat) (C : WireCode X.E v44 v65 v87 h44 h65 h87)
    (S : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat) (x y : Nat) (err : PhaseError) (a b : Nat)
    (V : VerifierCallB X.E v87 .l87 x y err a b) (wire : Bytes) (digest : Digest) (sig : Bytes)
    (D : VerifyCall X.E wire digest sig) (hlen : wire.length = 47176)
    (hhead : wire.take 8 = Wire.headerBytes .l87 false 0xffffffffffffff)
    (hs : sig.length < 2^32) (hv : v87 ≠ 0) :
    FrontRealizes X ⟨0, S, mem, rds⟩ buf x y err a b wire digest sig := by
  have r := verify87_run X v44 v65 v87 h44 h65 h87 C S mem rds buf wire digest sig D hlen hhead hs hv
  rw [V.spec (serialize (vkey87 X.E.toEnv.cd)) digest sig (by rw [vser87_length]; decide) hs] at r
  refine ⟨_, _, ?_, r⟩
  unfold Wire.verify
  rw [vdecode87 (fips x y) X.E wire digest sig D hlen hhead]

/-- **wire_frontend_nist, ML-DSA-87** (as `wire_frontend44_nist`). -/
theorem wire_frontend87_nistB (X : Env5) (v44 v65 v87 h44 h65 h87 : Nat) (C : WireCode X.E v44 v65 v87 h44 h65 h87)
    (S : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat) (x y : Nat) (err : PhaseError) (a b : Nat)
    (V : VerifierCallB X.E v87 .l87 x y err a b) (hk256 : ∀ l, X.keccak l < 2^256)
    (pk : Bytes) (key : Key) (hpk : pk.length = Level.l87.pkBytes) (hk : expandFront .l87 (fips x y) pk = some key)
    (digest : Digest) (sig : Bytes) (D : VerifyCall X.E (Wire.encode .l87 (fips x y) pk key explicitPlan) digest sig)
    (hs : sig.length < 2^32) (hv : v87 ≠ 0) :
    RunEnd5 X ⟨0, S, mem, rds⟩ buf (.ret (acceptOut (X.keccak ((serialize key).map UInt8.toNat)))) ↔
      FIPS204.Verify .l87 (FIPS204.shake x y) pk digest.val sig [] = some true := by
  obtain ⟨hlen, hhead⟩ := encode87_shape (fips x y) pk key hk (fips_length x y 64 pk)
  exact front_nist X _ buf .l87 x y pk key explicitPlan digest sig err a b hpk hk (explicitPlan_valid _ _ _) hk256
    (verify87_modelB X v44 v65 v87 h44 h65 h87 C S mem rds buf x y err a b V _ digest sig D hlen hhead hs hv)

/-- **wire_frontend_sound, explicit ML-DSA-87 wire keys** (as `wire_frontend44_sound`). -/
theorem wire_frontend87_soundB (X : Env5) (v44 v65 v87 h44 h65 h87 : Nat) (C : WireCode X.E v44 v65 v87 h44 h65 h87)
    (S : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat) (x y : Nat) (err : PhaseError) (a b : Nat)
    (V : VerifierCallB X.E v87 .l87 x y err a b) (hk256 : ∀ l, X.keccak l < 2^256)
    (wire : Bytes) (digest : Digest) (sig : Bytes)
    (D : VerifyCall X.E wire digest sig) (hlen : wire.length = 47176)
    (hhead : wire.take 8 = Wire.headerBytes .l87 false 0xffffffffffffff)
    (hs : sig.length < 2^32) (hv : v87 ≠ 0)
    (p : Level) (pk : Bytes) (key : Key) (hpk : pk.length = p.pkBytes) (hk : expandFront p (fips x y) pk = some key)
    (hacc : RunEnd5 X ⟨0, S, mem, rds⟩ buf (.ret (acceptOut (X.keccak ((serialize key).map UInt8.toNat))))) :
    FIPS204.Verify p (FIPS204.shake x y) pk digest.val sig [] = some true ∨
      ∃ B : List Nat, B ≠ (serialize key).map UInt8.toNat ∧ X.keccak B = X.keccak ((serialize key).map UInt8.toNat) :=
  front_sound X _ buf p x y pk key wire digest sig err a b hpk hk hk256
    (verify87_modelB X v44 v65 v87 h44 h65 h87 C S mem rds buf x y err a b V wire digest sig D hlen hhead hs hv) hacc

/-! Non-vacuity of `VerifierCallB`. -/

theorem wbytes_inj_l9 (u w : Nat) (hu : u < 2^256) (hw : w < 2^256) (h : wbytes u = wbytes w) : u = w := by
  have a := wordN_wbytes (fun i => (wbytes u).getD i 0) 0 u hu (fun i _ => by rw [Nat.zero_add])
  have b := wordN_wbytes (fun i => (wbytes u).getD i 0) 0 w hw (fun i _ => by rw [Nat.zero_add, h])
  exact a.symm.trans b

theorem append_inj_len {l1 l2 l1' l2' : List Nat} (h : l1 ++ l2 = l1' ++ l2') (hl : l1.length = l1'.length) :
    l1 = l1' ∧ l2 = l2' := List.append_inj h hl

theorem verifyInput_inj (B D S B' D' S' : List Nat) (hD : D.length = 32) (hD' : D'.length = 32)
    (hB : B.length < 2^256) (hB' : B'.length < 2^256) (hS : S.length < 2^256) (hS' : S'.length < 2^256)
    (h : verifyInput B D S = verifyInput B' D' S') : B = B' ∧ D = D' ∧ S = S' := by
  unfold verifyInput at h
  have h1 := List.append_cancel_left h
  have h2 := List.append_cancel_left h1
  obtain ⟨eD, h3⟩ := append_inj_len h2 (by rw [hD, hD'])
  obtain ⟨_, h4⟩ := append_inj_len h3 (by rw [wbytes_length, wbytes_length])
  obtain ⟨eB, h5⟩ := append_inj_len h4 (by rw [wbytes_length, wbytes_length])
  have lB := wbytes_inj_l9 _ _ hB hB' eB
  obtain ⟨eB', h6⟩ := append_inj_len h5 lB
  obtain ⟨eS, h7⟩ := append_inj_len h6 (by rw [wbytes_length, wbytes_length])
  have lS := wbytes_inj_l9 _ _ hS hS' eS
  obtain ⟨eS', _⟩ := append_inj_len h7 lS
  exact ⟨eB', eD, eS'⟩

theorem map_toNat_inj_l9 : ∀ (L L' : Bytes), L.map UInt8.toNat = L'.map UInt8.toNat → L = L'
  | [], [], _ => rfl
  | [], _ :: _, h => by simp at h
  | _ :: _, [], h => by simp at h
  | a :: L, a' :: L', h => by
    simp only [List.map_cons, List.cons.injEq] at h
    rw [UInt8.toNat_inj.1 h.1, map_toNat_inj_l9 L L' h.2]

open Classical in
/-- The answer of a verifier that runs `walletCall` on the calls it can decode. -/
noncomputable def verifierAns (p : Level) (x y : Nat) (err : PhaseError) (a b : Nat) (I : List Nat) :
    Option (List Nat) :=
  if h : ∃ t : Bytes × Digest × Bytes, t.1.length < 2^32 ∧ t.2.2.length < 2^32 ∧
      verifyInput (t.1.map UInt8.toNat) (t.2.1.val.map UInt8.toNat) (t.2.2.map UInt8.toNat) = I then
    (walletCall p (fips x y) (Classical.choose h).1 (Classical.choose h).2.1 (Classical.choose h).2.2 err a b).bind
      replyOut
  else none

/-- **`VerifierCallB` is satisfiable**: in the frame whose calls of v run `verifierAns`. -/
theorem verifierCallB_nonvacuous (E : Env3) (v : Nat) (p : Level) (x y : Nat) (err : PhaseError) (a b : Nat) :
    VerifierCallB { E with toEnv := { E.toEnv with call := fun _ I => verifierAns p x y err a b I } }
      v p x y err a b := by
  refine ⟨fun blob digest sig hb hs => ?_⟩
  show verifierAns p x y err a b _ = _
  have hx : ∃ t : Bytes × Digest × Bytes, t.1.length < 2^32 ∧ t.2.2.length < 2^32 ∧
      verifyInput (t.1.map UInt8.toNat) (t.2.1.val.map UInt8.toNat) (t.2.2.map UInt8.toNat) =
        verifyInput (blob.map UInt8.toNat) (digest.val.map UInt8.toNat) (sig.map UInt8.toNat) :=
    ⟨(blob, digest, sig), hb, hs, rfl⟩
  unfold verifierAns
  rw [dif_pos hx]
  obtain ⟨h1, h2, h3⟩ := Classical.choose_spec hx
  have big : (2 : Nat) ^ 32 < 2 ^ 256 := by decide
  obtain ⟨eB, eD, eS⟩ := verifyInput_inj _ _ _ _ _ _ (by simp [(Classical.choose hx).2.1.property])
    (by simp [digest.property]) (by simp; omega) (by simp; omega) (by simp; omega) (by simp; omega) h3
  have eB' := map_toNat_inj_l9 _ _ eB
  have eS' := map_toNat_inj_l9 _ _ eS
  have eD' : (Classical.choose hx).2.1 = digest := Subtype.ext (map_toNat_inj_l9 _ _ eD)
  rw [eB', eS', eD']

end MLDSA.KS.Wire
