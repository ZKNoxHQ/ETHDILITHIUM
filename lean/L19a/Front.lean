/- SPDX-License-Identifier: MIT
   L19a: the wire front end on `VerifierCallV` (L12g), for any transport, once the bytecode run is known.

   `FrontRuns X st buf v pv H wire digest sig`: the model decodes `wire` to a key K of level pv, the expanded key is
   shorter than 2^32 bytes, and the front end's run ends with `frontOut` of the verifier's answer at v to
   `verify(serialize K, digest, sig)` and the keccak256 of `serialize K`. This is what L6d's `verify{44,65,87}D_run`
   and L6f's `vend*M1`/`vrun*M1{D,F}` prove from the bytecode; it says nothing on the verifier.

   * `realizes_of_runs`: with `VerifierCallV` (`KeyBound` from `decode_keyBound`) and `walletCall` answering on
     the decoded key, the bytecode realizes `Wire.verify` (`FrontRealizes`);
   * `nist_of_runs`: on `Wire.encode pv (fips x y) pk key plan`, accept ⇔ FIPS 204 accepts, when nist-lean's
     verifier answers at (x, y) (`hdef`, as L12g's / L17a's V headlines);
   * `sound_of_runs`: an accepting run gives FIPS 204 accept or a keccak collision, when `walletCall` answers on the
     expanded key of the claimed pk (`hdef`); when it does not answer on the decoded key, the run's hash is the
     keccak of a different blob (the collision disjunct). -/
import L19a.KeyBound
import L12g.Budget

set_option autoImplicit false
set_option relaxedAutoImplicit false

namespace L19a
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Wire
open L12g (VerifierCallV frontOut_hash)

/-- The front end's run on `wire`, from the bytecode: decoded key K of level pv, and the run's end. -/
def FrontRuns (X : Env5) (st : St) (buf : List Nat) (v : Nat) (pv : Level) (H : Xof) (wire : Bytes)
    (digest : Digest) (sig : Bytes) : Prop :=
  ∃ K : Key, MLDSA.Wire.decode H wire = .ok (pv, K) ∧ (serialize K).length < 2^32 ∧
    RunEnd5 X st buf (frontOut (X.E.toEnv.call v (verifyInput ((serialize K).map UInt8.toNat)
      (digest.val.map UInt8.toNat) (sig.map UInt8.toNat))) (X.keccak ((serialize K).map UInt8.toNat)))

theorem realizes_of_runs (X : Env5) (st : St) (buf : List Nat) (v : Nat) (pv : Level) (x y : Nat)
    (err : PhaseError) (a b : Nat) (V : VerifierCallV X.E v pv x y err a b) (wire : Bytes) (digest : Digest)
    (sig : Bytes) (R : FrontRuns X st buf v pv (fips x y) wire digest sig) (hs : sig.length < 2^32)
    (hw : ∀ K, MLDSA.Wire.decode (fips x y) wire = .ok (pv, K) →
      (walletCall pv (fips x y) (serialize K) digest sig err a b).isSome = true) :
    FrontRealizes X st buf x y err a b wire digest sig := by
  obtain ⟨K, hd, hl, r⟩ := R
  rw [V.spec (serialize K) digest sig hl hs (decode_keyBound _ _ _ _ hd) (hw K hd)] at r
  refine ⟨_, _, ?_, r⟩
  unfold MLDSA.Wire.verify
  rw [hd]

/-- **Accept ⇔ FIPS 204**, on the wire key of a valid transport, from the run and `VerifierCallV`. -/
theorem nist_of_runs (X : Env5) (st : St) (buf : List Nat) (v : Nat) (pv : Level) (x y : Nat)
    (err : PhaseError) (a b : Nat) (V : VerifierCallV X.E v pv x y err a b) (hk256 : ∀ l, X.keccak l < 2^256)
    (pk : Bytes) (key : Key) (hpk : pk.length = pv.pkBytes) (hk : expandFront pv (fips x y) pk = some key)
    (plan : MLDSA.Wire.Plan) (hpv : plan.Valid pv (fips x y) (pk.take 32)) (digest : Digest) (sig : Bytes)
    (R : FrontRuns X st buf v pv (fips x y) (MLDSA.Wire.encode pv (fips x y) pk key plan) digest sig)
    (hs : sig.length < 2^32) (hdef : (verifyNoble pv (fips x y) pk digest.val sig []).isSome = true) :
    RunEnd5 X st buf (.ret (acceptOut (X.keccak ((serialize key).map UInt8.toNat)))) ↔
      FIPS204.Verify pv (FIPS204.shake x y) pk digest.val sig [] = some true := by
  have hdec := MLDSA.Wire.decode_encode pv (fips x y) pk key plan hpk hk (fips_length x y 64 pk) hpv
  refine front_nist X st buf pv x y pk key plan digest sig err a b hpk hk hpv hk256
    (realizes_of_runs X st buf v pv x y err a b V _ digest sig R hs (fun K hK => ?_))
  rw [hdec] at hK
  injection hK with hK
  rw [← (Prod.mk.inj hK).2, wallet_call_eq pv x y pk digest sig key err a b hpk hk, Option.isSome_map]
  exact hdef

/-- **Accept ⇒ FIPS 204 or a keccak collision**, on any wire key the model decodes, from the run and
    `VerifierCallV`. -/
theorem sound_of_runs (X : Env5) (st : St) (buf : List Nat) (v : Nat) (pv : Level) (x y : Nat)
    (err : PhaseError) (a b : Nat) (V : VerifierCallV X.E v pv x y err a b) (hk256 : ∀ l, X.keccak l < 2^256)
    (wire : Bytes) (digest : Digest) (sig : Bytes) (R : FrontRuns X st buf v pv (fips x y) wire digest sig)
    (hs : sig.length < 2^32)
    (p : Level) (pk : Bytes) (key : Key) (hpk : pk.length = p.pkBytes) (hk : expandFront p (fips x y) pk = some key)
    (hdef : (walletCall pv (fips x y) (serialize key) digest sig err a b).isSome = true)
    (hacc : RunEnd5 X st buf (.ret (acceptOut (X.keccak ((serialize key).map UInt8.toNat))))) :
    FIPS204.Verify p (FIPS204.shake x y) pk digest.val sig [] = some true ∨
      ∃ B : List Nat, B ≠ (serialize key).map UInt8.toNat ∧ X.keccak B = X.keccak ((serialize key).map UInt8.toNat) := by
  obtain ⟨K, hd, hl, r⟩ := R
  by_cases hw : (walletCall pv (fips x y) (serialize K) digest sig err a b).isSome = true
  · refine front_sound X st buf p x y pk key wire digest sig err a b hpk hk hk256
      (realizes_of_runs X st buf v pv x y err a b V wire digest sig ⟨K, hd, hl, r⟩ hs (fun K' hK' => ?_)) hacc
    rw [hd] at hK'
    injection hK' with hK'
    rw [← (Prod.mk.inj hK').2]
    exact hw
  · right
    have e := end5_unique r hacc (frontOut_halted _ _) trivial
    have hh := frontOut_hash _ _ _ (hk256 _) (hk256 _) e
    refine ⟨_, fun hB => hw ?_, hh⟩
    rw [map_toNat_inj _ _ hB]
    exact hdef

end L19a
