/- SPDX-License-Identifier: MIT
   W4: the wire front end with the 4-way helper against FIPS 204, once the run of its bytecode is known.

   `FrontRuns4 X st buf v pv H wire digest sig`: the model decodes `wire` to a key K of level pv, the expanded key is
   shorter than 2^32 bytes, and the run ends with `frontOut` of the answer of the verifier at v to
   `verify(serialize K, digest, sig)` and the keccak256 of `serialize K`.

   `nist4_of_runs` (accept ⇔ FIPS 204 on the wire key of a valid transport) and `sound4_of_runs` (an accepting run
   gives FIPS 204 accept or a keccak256 collision) are L19a's `nist_of_runs` and `sound_of_runs` for the format of
   `Wire4x`. -/
import W4.KeyBound
import L19a.Front

set_option autoImplicit false
set_option relaxedAutoImplicit false

namespace W4
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Wire
open L12g (VerifierCallV frontOut_hash)

/-- The run of the front end on `wire`: decoded key K of level pv, and the end of the run. -/
def FrontRuns4 (X : Env5) (st : St) (buf : List Nat) (v : Nat) (pv : Level) (H : Xof) (wire : Bytes)
    (digest : Digest) (sig : Bytes) : Prop :=
  ∃ K : Key, Wire4x.decode H wire = .ok (pv, K) ∧ (serialize K).length < 2^32 ∧
    RunEnd5 X st buf (frontOut (X.E.toEnv.call v (verifyInput ((serialize K).map UInt8.toNat)
      (digest.val.map UInt8.toNat) (sig.map UInt8.toNat))) (X.keccak ((serialize K).map UInt8.toNat)))

/-- **Accept ⇔ FIPS 204**, on the wire key of a valid transport. -/
theorem nist4_of_runs (X : Env5) (st : St) (buf : List Nat) (v : Nat) (pv : Level) (x y : Nat)
    (err : PhaseError) (a b : Nat) (V : VerifierCallV X.E v pv x y err a b) (hk256 : ∀ l, X.keccak l < 2^256)
    (pk : Bytes) (key : Key) (hpk : pk.length = pv.pkBytes) (hk : expandFront pv (fips x y) pk = some key)
    (plan : MLDSA.Wire.Plan) (hpv : plan.Valid pv (fips x y) (pk.take 32)) (digest : Digest) (sig : Bytes)
    (R : FrontRuns4 X st buf v pv (fips x y) (Wire4x.encode pv (fips x y) pk key plan) digest sig)
    (hs : sig.length < 2^32) (hdef : (verifyNoble pv (fips x y) pk digest.val sig []).isSome = true) :
    RunEnd5 X st buf (.ret (acceptOut (X.keccak ((serialize key).map UInt8.toNat)))) ↔
      FIPS204.Verify pv (FIPS204.shake x y) pk digest.val sig [] = some true := by
  obtain ⟨K, hd, hl, r⟩ := R
  have hw : (walletCall pv (fips x y) (serialize key) digest sig err a b).isSome = true := by
    rw [wallet_call_eq pv x y pk digest sig key err a b hpk hk, Option.isSome_map]; exact hdef
  have hdec := Wire4x.decode_encode pv (fips x y) pk key plan hpk hk (fips_length x y 64 pk) hpv
  have hK : key = K := by
    rw [hdec] at hd
    injection hd with hd
    exact (Prod.mk.inj hd).2
  subst hK
  rw [V.spec (serialize key) digest sig hl hs (decode4_keyBound _ _ _ _ hdec) hw] at r
  rw [← nist_wallet_call pv x y pk digest sig key err a b hpk hk]
  constructor
  · intro hacc
    have e := end5_unique r hacc (frontOut_halted _ _) trivial
    exact (frontOut_accept _ _ _ (hk256 _) (hk256 _) e).1
  · intro h
    rw [h, frontOut_true] at r
    exact r

/-- The magic value is an answer of a verifier on a key of its own size. -/
theorem accepted_size (p : Level) (H : Xof) (blob : Bytes) (digest : Digest)
    (sig : Bytes) (err : PhaseError) (a b : Nat)
    (h : walletCall p H blob digest sig err a b = some (walletCode true)) :
    blob.length = p.blobBytes := by
  unfold walletCall at h
  by_cases hs : sig.length ≠ p.sigBytes
  · rw [if_pos hs] at h
    simp [walletCode] at h
  · rw [if_neg hs] at h
    by_cases hshape : shape p blob = false
    · rw [if_pos hshape] at h
      simp [walletCode] at h
    · have ht : shape p blob = true := by
        cases hsb : shape p blob
        · exact absurd hsb hshape
        · rfl
      unfold shape at ht
      simp only [Bool.and_eq_true, decide_eq_true_eq] at ht
      exact ht.1.1

/-- The verifier of level pv accepts the expanded key of a public key of level p only when FIPS 204 accepts. -/
theorem wallet_sound (pv : Level) (x y : Nat) (pk : Bytes) (digest : Digest) (sig : Bytes) (key : Key) (err : PhaseError)
    (a b : Nat) (p : Level) (hpk : pk.length = p.pkBytes) (hk : expandFront p (fips x y) pk = some key)
    (h : walletCall pv (fips x y) (serialize key) digest sig err a b = some (walletCode true)) :
    FIPS204.Verify p (FIPS204.shake x y) pk digest.val sig [] = some true := by
  have hsize := accepted_size pv _ _ digest sig err a b h
  have hlayout := expanded_layout p (fips x y) pk key (fips_length x y 64 pk) hk
  rw [blob_size p key hlayout] at hsize
  have hp : pv = p := by
    cases p <;> cases pv <;> simp [Level.blobBytes, Level.k, Level.l] at hsize <;> rfl
  rw [hp] at h
  exact (nist_wallet_call p x y pk digest sig key err a b hpk hk).mp h

/-- **Accept ⇒ FIPS 204 or a keccak256 collision**, on any wire key that the model decodes. -/
theorem sound4_of_runs (X : Env5) (st : St) (buf : List Nat) (v : Nat) (pv : Level) (x y : Nat)
    (err : PhaseError) (a b : Nat) (V : VerifierCallV X.E v pv x y err a b) (hk256 : ∀ l, X.keccak l < 2^256)
    (wire : Bytes) (digest : Digest) (sig : Bytes) (R : FrontRuns4 X st buf v pv (fips x y) wire digest sig)
    (hs : sig.length < 2^32)
    (p : Level) (pk : Bytes) (key : Key) (hpk : pk.length = p.pkBytes) (hk : expandFront p (fips x y) pk = some key)
    (hdef : (walletCall pv (fips x y) (serialize key) digest sig err a b).isSome = true)
    (hacc : RunEnd5 X st buf (.ret (acceptOut (X.keccak ((serialize key).map UInt8.toNat))))) :
    FIPS204.Verify p (FIPS204.shake x y) pk digest.val sig [] = some true ∨
      ∃ B : List Nat, B ≠ (serialize key).map UInt8.toNat ∧ X.keccak B = X.keccak ((serialize key).map UInt8.toNat) := by
  obtain ⟨K, hd, hl, r⟩ := R
  by_cases hB : (serialize K).map UInt8.toNat = (serialize key).map UInt8.toNat
  · left
    have hB' := map_toNat_inj _ _ hB
    rw [V.spec (serialize K) digest sig hl hs (decode4_keyBound _ _ _ _ hd) (by rw [hB']; exact hdef)] at r
    have e := end5_unique r hacc (frontOut_halted _ _) trivial
    have hr := (frontOut_accept _ _ _ (hk256 _) (hk256 _) e).1
    rw [hB'] at hr
    exact wallet_sound pv x y pk digest sig key err a b p hpk hk hr
  · right
    have e := end5_unique r hacc (frontOut_halted _ _) trivial
    exact ⟨_, hB, frontOut_hash _ _ _ (hk256 _) (hk256 _) e⟩

end W4
