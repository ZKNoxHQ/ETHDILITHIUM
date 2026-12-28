/- SPDX-License-Identifier: MIT
   L12g: the SHAKE budget of `walletCall` and the deployed verifier.

   **Finding.** nist-lean's `walletCall .l65 (fips x y)` reads the challenge stream as a finite tape of y SHAKE256
   blocks (`fips x y`.ball = shake256 c~ (136·y)); `sampleEvm` returns `none` when SampleInBall runs out of that
   tape (`Ball.restart`), and so does `walletCall`. The deployed ZKNOX_dilithium65 has no such bound: when the
   first block does not give the 49 positions it refills (`_prepareChallenge65` → `_refillBall`, which squeezes
   as many blocks as needed through the helper's Keccak-f mode). So L12b's `VerifierAccept65W` (and L9's
   `VerifierCallB`, L12b's `VerifierCallW`) at a fixed y ask the deployed verifier to FAIL on every input whose
   challenge needs more than y blocks; with y = 0 this is every input with valid hints and response, on which the
   bytecode returns a word. Whether some c~ needs more than y ≥ 1 blocks is a property of SHAKE256 that no proof
   from the bytecode can decide. The statement that the bytecode can give is the one on the inputs where
   `walletCall` has an answer:

   * `VerifierAccept65V`, `VerifierCallV`: `VerifierAccept65W`, `VerifierCallW` restricted to
     `(walletCall …).isSome` (W ⇒ V: `verifierAccept65V_of_W`, `verifierCallV_of_W`);
   * `verifierCallV_of`: `VerifierModel65` (L12, rejected inputs) and `VerifierAccept65V` give `VerifierCallV`;
   * `wire_frontend65_nistV`, `wire_frontend65_soundV`: L12b's `wire_frontend65_nistW`/`_soundW` from
     `VerifierCallV`, with the premise `hdef` that nist-lean's verifier answers at the budgets (x, y)
     (`walletCall … (serialize key) …` is `some`; by `wallet_isSome` this is `verifyNoble … ≠ none`, i.e. the
     budgets are large enough for SampleInBall on this signature, as nist-lean's `nist_verdict` requires).
   * `verifierCallV_nonvacuous`, `verifierAccept65V_nonvacuous`: L9's witness world. -/
import L12b.Canon
set_option autoImplicit false

namespace L12g
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Wire L12 L12b

/-- **`VerifierCallW` on the inputs where `walletCall` answers** (the SHAKE budget y suffices). -/
structure VerifierCallV (E : Env3) (v : Nat) (p : Level) (x y : Nat) (err : PhaseError) (a b : Nat) : Prop where
  spec : ∀ (blob : Bytes) (digest : Digest) (sig : Bytes), blob.length < 2^32 → sig.length < 2^32 →
    KeyBound p blob → (walletCall p (fips x y) blob digest sig err a b).isSome = true →
    E.toEnv.call v (verifyInput (blob.map UInt8.toNat) (digest.val.map UInt8.toNat) (sig.map UInt8.toNat)) =
      (walletCall p (fips x y) blob digest sig err a b).bind replyOut

/-- **The accepting part of the generic ML-DSA-65 verifier on the inputs where `walletCall` answers.** -/
structure VerifierAccept65V (E : Env3) (v : Nat) (x y : Nat) (err : PhaseError) (a b : Nat) : Prop where
  spec : ∀ (blob : Bytes) (digest : Digest) (sig : Bytes), blob.length < 2^32 → sig.length = 3309 →
    shape .l65 blob = true → KeyBound .l65 blob → (walletCall .l65 (fips x y) blob digest sig err a b).isSome = true →
    E.toEnv.call v (verifyInput (blob.map UInt8.toNat) (digest.val.map UInt8.toNat) (sig.map UInt8.toNat)) =
      (walletCall .l65 (fips x y) blob digest sig err a b).bind replyOut

theorem verifierCallV_of_W (E : Env3) (v : Nat) (p : Level) (x y : Nat) (err : PhaseError) (a b : Nat)
    (V : VerifierCallW E v p x y err a b) : VerifierCallV E v p x y err a b :=
  ⟨fun blob digest sig hb hs hk _ => V.spec blob digest sig hb hs hk⟩

theorem verifierAccept65V_of_W (E : Env3) (v x y : Nat) (err : PhaseError) (a b : Nat)
    (A : VerifierAccept65W E v x y err a b) : VerifierAccept65V E v x y err a b :=
  ⟨fun blob digest sig hb hs hsh hk _ => A.spec blob digest sig hb hs hsh hk⟩

/-- **`VerifierCallV` is satisfiable** (L9's witness world). -/
theorem verifierCallV_nonvacuous (E : Env3) (v : Nat) (p : Level) (x y : Nat) (err : PhaseError) (a b : Nat) :
    VerifierCallV { E with toEnv := { E.toEnv with call := fun _ I => verifierAns p x y err a b I } } v p x y err a b :=
  verifierCallV_of_W _ _ _ _ _ _ _ _ (verifierCallW_nonvacuous E v p x y err a b)

/-- **`VerifierAccept65V` is satisfiable** (L9's witness world). -/
theorem verifierAccept65V_nonvacuous (E : Env3) (v x y : Nat) (err : PhaseError) (a b : Nat) :
    VerifierAccept65V { E with toEnv := { E.toEnv with call := fun _ I => verifierAns .l65 x y err a b I } }
      v x y err a b :=
  verifierAccept65V_of_W _ _ _ _ _ _ _ (verifierAccept65W_nonvacuous E v x y err a b)

/-- **`VerifierCallV` for ML-DSA-65 from the bytecode on the rejected inputs (L12) and `VerifierAccept65V`.** -/
theorem verifierCallV_of (E : Env3) (v hp hh fw mx : Nat) (M : VerifierModel65 E v hp hh fw mx) (x y : Nat)
    (err : PhaseError) (a b : Nat) (A : VerifierAccept65V E v x y err a b) : VerifierCallV E v .l65 x y err a b := by
  refine ⟨fun blob digest sig hb hs hk hw => ?_⟩
  by_cases h : sig.length = 3309 ∧ shape .l65 blob = true
  · exact A.spec blob digest sig hb h.1 h.2 hk hw
  · apply verifier_reject E v hp hh fw mx M x y err a b blob digest sig hb hs
    by_cases h1 : sig.length = 3309
    · right; cases hc : shape .l65 blob
      · rfl
      · exact absurd ⟨h1, hc⟩ h
    · left; exact h1

/-- `walletCall` on an expanded key answers exactly when nist-lean's verifier does at the same budgets. -/
theorem wallet_isSome (x y : Nat) (pk : Bytes) (digest : Digest) (sig : Bytes) (key : Key) (err : PhaseError)
    (a b : Nat) (hpk : pk.length = Level.l65.pkBytes) (hk : expandFront .l65 (fips x y) pk = some key) :
    (walletCall .l65 (fips x y) (serialize key) digest sig err a b).isSome =
      (verifyNoble .l65 (fips x y) pk digest.val sig []).isSome := by
  rw [wallet_call_eq .l65 x y pk digest sig key err a b hpk hk, Option.isSome_map]

/-- L12b's `verify65_modelW` with `VerifierCallV`, on the decoded key, when `walletCall` answers on it. -/
theorem verify65_modelV (X : Env5) (v44 v65 v87 h44 h65 h87 : Nat) (C : WireCode X.E v44 v65 v87 h44 h65 h87)
    (S : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat) (x y : Nat) (err : PhaseError) (a b : Nat)
    (V : VerifierCallV X.E v65 .l65 x y err a b) (wire : Bytes) (digest : Digest) (sig : Bytes)
    (D : VerifyCall X.E wire digest sig) (hlen : wire.length = 26565)
    (hhead : wire.take 5 = Wire.headerBytes .l65 false 0x3fffffff)
    (hs : sig.length < 2^32) (hv : v65 ≠ 0)
    (hw : (walletCall .l65 (fips x y) (serialize (vkey65 X.E.toEnv.cd)) digest sig err a b).isSome = true) :
    FrontRealizes X ⟨0, S, mem, rds⟩ buf x y err a b wire digest sig := by
  have r := verify65_run X v44 v65 v87 h44 h65 h87 C S mem rds buf wire digest sig D hlen hhead hs hv
  rw [V.spec (serialize (vkey65 X.E.toEnv.cd)) digest sig (by rw [vser65_length]; decide) hs
    (keyBound_vkey65 _) hw] at r
  refine ⟨_, _, ?_, r⟩
  unfold Wire.verify
  rw [vdecode65 (fips x y) X.E wire digest sig D hlen hhead]

/-- The decoded key of the wire key of `pk` is its expanded key. -/
theorem vkey65_encode (X : Env5) (x y : Nat) (pk : Bytes) (key : Key) (hpk : pk.length = Level.l65.pkBytes)
    (hk : expandFront .l65 (fips x y) pk = some key) (digest : Digest) (sig : Bytes)
    (D : VerifyCall X.E (Wire.encode .l65 (fips x y) pk key explicitPlan) digest sig) :
    vkey65 X.E.toEnv.cd = key := by
  obtain ⟨hlen, hhead⟩ := encode65_shape (fips x y) pk key hk (fips_length x y 64 pk)
  have hdec := vdecode65 (fips x y) X.E _ digest sig D hlen hhead
  rw [Wire.decode_encode .l65 (fips x y) pk key explicitPlan hpk hk (fips_length x y 64 pk)
    (explicitPlan_valid _ _ _)] at hdec
  injection hdec with h
  exact (Prod.mk.inj h).2.symm

/-- **wire_frontend_nist, ML-DSA-65, with `VerifierCallV`**: L12b's `wire_frontend65_nistW` when nist-lean's
    verifier answers at the budgets (x, y) (`hdef`). -/
theorem wire_frontend65_nistV (X : Env5) (v44 v65 v87 h44 h65 h87 : Nat) (C : WireCode X.E v44 v65 v87 h44 h65 h87)
    (S : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat) (x y : Nat) (err : PhaseError) (a b : Nat)
    (V : VerifierCallV X.E v65 .l65 x y err a b) (hk256 : ∀ l, X.keccak l < 2^256)
    (pk : Bytes) (key : Key) (hpk : pk.length = Level.l65.pkBytes) (hk : expandFront .l65 (fips x y) pk = some key)
    (digest : Digest) (sig : Bytes) (D : VerifyCall X.E (Wire.encode .l65 (fips x y) pk key explicitPlan) digest sig)
    (hs : sig.length < 2^32) (hv : v65 ≠ 0)
    (hdef : (verifyNoble .l65 (fips x y) pk digest.val sig []).isSome = true) :
    RunEnd5 X ⟨0, S, mem, rds⟩ buf (.ret (acceptOut (X.keccak ((serialize key).map UInt8.toNat)))) ↔
      FIPS204.Verify .l65 (FIPS204.shake x y) pk digest.val sig [] = some true := by
  obtain ⟨hlen, hhead⟩ := encode65_shape (fips x y) pk key hk (fips_length x y 64 pk)
  have hw : (walletCall .l65 (fips x y) (serialize (vkey65 X.E.toEnv.cd)) digest sig err a b).isSome = true := by
    rw [vkey65_encode X x y pk key hpk hk digest sig D, wallet_isSome x y pk digest sig key err a b hpk hk]
    exact hdef
  exact front_nist X _ buf .l65 x y pk key explicitPlan digest sig err a b hpk hk (explicitPlan_valid _ _ _) hk256
    (verify65_modelV X v44 v65 v87 h44 h65 h87 C S mem rds buf x y err a b V _ digest sig D hlen hhead hs hv hw)

/-- A front-end answer that is the accept output carries the hash it was given. -/
theorem frontOut_hash (c : Option (List Nat)) (h h' : Nat) (hh : h < 2^256) (hh' : h' < 2^256)
    (e : frontOut c h = .ret (acceptOut h')) : h = h' := by
  cases c with
  | none => simp [frontOut] at e
  | some out =>
    by_cases hl : out.length = 32
    · simp only [frontOut, hl, if_true, Res.ret.injEq, acceptOut] at e
      have e1 := List.append_inj e (by simp [wbytes_length, hl])
      exact wbytes_inj _ _ hh hh' e1.2
    · simp [frontOut, hl] at e

/-- **wire_frontend_sound, ML-DSA-65, with `VerifierCallV`**: L12b's `wire_frontend65_soundW` when nist-lean's
    `walletCall` answers at the budgets (x, y) on the expanded key of `pk` (`hdef`). -/
theorem wire_frontend65_soundV (X : Env5) (v44 v65 v87 h44 h65 h87 : Nat) (C : WireCode X.E v44 v65 v87 h44 h65 h87)
    (S : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat) (x y : Nat) (err : PhaseError) (a b : Nat)
    (V : VerifierCallV X.E v65 .l65 x y err a b) (hk256 : ∀ l, X.keccak l < 2^256)
    (wire : Bytes) (digest : Digest) (sig : Bytes)
    (D : VerifyCall X.E wire digest sig) (hlen : wire.length = 26565)
    (hhead : wire.take 5 = Wire.headerBytes .l65 false 0x3fffffff)
    (hs : sig.length < 2^32) (hv : v65 ≠ 0)
    (p : Level) (pk : Bytes) (key : Key) (hpk : pk.length = p.pkBytes) (hk : expandFront p (fips x y) pk = some key)
    (hdef : (walletCall .l65 (fips x y) (serialize key) digest sig err a b).isSome = true)
    (hacc : RunEnd5 X ⟨0, S, mem, rds⟩ buf (.ret (acceptOut (X.keccak ((serialize key).map UInt8.toNat))))) :
    FIPS204.Verify p (FIPS204.shake x y) pk digest.val sig [] = some true ∨
      ∃ B : List Nat, B ≠ (serialize key).map UInt8.toNat ∧ X.keccak B = X.keccak ((serialize key).map UInt8.toNat) := by
  by_cases hw : (walletCall .l65 (fips x y) (serialize (vkey65 X.E.toEnv.cd)) digest sig err a b).isSome = true
  · exact front_sound X _ buf p x y pk key wire digest sig err a b hpk hk hk256
      (verify65_modelV X v44 v65 v87 h44 h65 h87 C S mem rds buf x y err a b V wire digest sig D hlen hhead hs hv hw)
      hacc
  · right
    have r := verify65_run X v44 v65 v87 h44 h65 h87 C S mem rds buf wire digest sig D hlen hhead hs hv
    have e := end5_unique r hacc (frontOut_halted _ _) trivial
    have hh := frontOut_hash _ _ _ (hk256 _) (hk256 _) e
    refine ⟨_, fun hB => hw ?_, hh⟩
    rw [map_toNat_inj _ _ hB]
    exact hdef

end L12g
