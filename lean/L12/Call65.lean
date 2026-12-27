/- SPDX-License-Identifier: MIT
   L12: L9's hypothesis `VerifierCallB` for ML-DSA-65, discharged from the bytecode of the generic verifier on the
   inputs where nist-lean's `walletCall` rejects, and the wire front end re-stated with only the accepting part
   of the verifier as a hypothesis.

   * `VerifierModel65 E v hp hh fw mx`: a call of `E` to `v` runs a frame of the pinned generic ML-DSA-65 verifier
     (`Frame65`: its code with the immutables `hp hh fw mx`, the input as calldata, no value, the helper's code hash
     equal to the selected one); the call's result is the end of that frame: the return data on RETURN, a failure
     (`none`) on REVERT or an exceptional halt. As `CallModelD`/`CallModelG` (L10/L3c), with the revert case.
   * `VerifierAccept65 E v x y err a b`: `VerifierCallB.spec` on the inputs that pass the verifier's front checks
     (3309-byte signature, key of the right `shape`). This is the part of the verifier not proved here.
   * `verifierCallB_of`: the two give `VerifierCallB E v .l65 x y err a b`.
   * `wire_frontend65_nistG` / `_soundG`: L9's `wire_frontend65_nistB` / `_soundB` with `VerifierCallB` replaced
     by `VerifierModel65` and `VerifierAccept65`. -/
import L12.Reject65
import L9.WireB
set_option autoImplicit false

namespace L12
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Wire MLDSA.KS.Q

/-- The result of a call whose frame ended with `r`. -/
def resOut : Res → Option (List Nat)
  | .ret B => some B
  | _ => none

/-- The start of a frame. -/
def start0 : (Res × Nat) × List Nat := ((.run ⟨0, [], fun _ => 0, 0⟩, 0), [])

/-- **Calls of `E` to `v` run the generic ML-DSA-65 verifier** (inputs shorter than 2^64 bytes). -/
structure VerifierModel65 (E : Env3) (v hp hh fw mx : Nat) : Prop where
  frame : ∀ I : List Nat, I.length < 2^64 → ∃ F : Env3, Frame65 F hp hh fw mx I ∧
    ∀ r m' bb, Halted r → Reach4 F start0 ((r, m'), bb) → E.toEnv.call v I = resOut r

/-- **The accepting part of the verifier, as a hypothesis**: `VerifierCallB.spec` on 3309-byte signatures and keys
    of the right shape. -/
structure VerifierAccept65 (E : Env3) (v : Nat) (x y : Nat) (err : PhaseError) (a b : Nat) : Prop where
  spec : ∀ (blob : Bytes) (digest : Digest) (sig : Bytes), blob.length < 2^32 → sig.length = 3309 →
    shape .l65 blob = true →
    E.toEnv.call v (verifyInput (blob.map UInt8.toNat) (digest.val.map UInt8.toNat) (sig.map UInt8.toNat)) =
      (walletCall .l65 (fips x y) blob digest sig err a b).bind replyOut

theorem vi_short (blob dig sig : List Nat) (hd : dig.length = 32) (hb : blob.length < 2^32) (hs : sig.length < 2^32) :
    (verifyInput blob dig sig).length < 2^64 := by
  rw [vi_length blob dig sig hd]
  have := (ceil32_le sig.length).2
  omega

/-- The call's result from a run of its frame to an end. -/
theorem call_of_end {E : Env3} {v hp hh fw mx : Nat} (M : VerifierModel65 E v hp hh fw mx) (I : List Nat)
    (hI : I.length < 2^64) (r : Res) (hr : Halted r)
    (hrun : ∀ F, Frame65 F hp hh fw mx I → RunEnd F ⟨0, [], fun _ => 0, 0⟩ [] r) :
    E.toEnv.call v I = resOut r := by
  obtain ⟨F, Fr, hF⟩ := M.frame I hI
  obtain ⟨m', bb, h⟩ := hrun F Fr 0
  exact hF r m' bb hr h

/-- A call whose frames revert fails. -/
theorem call_of_rev {E : Env3} {v hp hh fw mx : Nat} (M : VerifierModel65 E v hp hh fw mx) (I : List Nat)
    (hI : I.length < 2^64)
    (hrun : ∀ F, Frame65 F hp hh fw mx I → ∃ out, RunEnd F ⟨0, [], fun _ => 0, 0⟩ [] (.rev out)) :
    E.toEnv.call v I = none := by
  obtain ⟨F, Fr, hF⟩ := M.frame I hI
  obtain ⟨out, h⟩ := hrun F Fr
  obtain ⟨m', bb, h⟩ := h 0
  exact hF (.rev out) m' bb trivial h

/-- **`VerifierCallB` on the rejected inputs, from the bytecode**: a signature whose length is not 3309, or a
    3309-byte signature with a key of the wrong shape. -/
theorem verifier_reject (E : Env3) (v hp hh fw mx : Nat) (M : VerifierModel65 E v hp hh fw mx) (x y : Nat)
    (err : PhaseError) (a b : Nat) (blob : Bytes) (digest : Digest) (sig : Bytes)
    (hb : blob.length < 2^32) (hs : sig.length < 2^32) (hrej : sig.length ≠ 3309 ∨ shape .l65 blob = false) :
    E.toEnv.call v (verifyInput (blob.map UInt8.toNat) (digest.val.map UInt8.toNat) (sig.map UInt8.toNat)) =
      (walletCall .l65 (fips x y) blob digest sig err a b).bind replyOut := by
  have hd : (digest.val.map UInt8.toNat).length = 32 := by rw [List.length_map, digest.property]
  have hbl : (blob.map UInt8.toNat).length = blob.length := List.length_map _
  have hsl : (sig.map UInt8.toNat).length = sig.length := List.length_map _
  have hI := vi_short (blob.map UInt8.toNat) (digest.val.map UInt8.toNat) (sig.map UInt8.toNat) hd (by omega) (by omega)
  by_cases h1 : sig.length = 3309
  · have hsh : shape .l65 blob = false := by
      rcases hrej with h | h
      · exact absurd h1 h
      · exact h
    have hw : walletCall .l65 (fips x y) blob digest sig err a b = some .badPubKeyBlob := by
      unfold walletCall
      rw [show Level.l65.sigBytes = 3309 by decide, if_neg (by rw [h1]; decide), if_pos hsh]
    rw [hw]
    show _ = none
    apply call_of_rev M _ hI
    intro F Fr
    by_cases h2 : blob.length = 38112
    · exact hdr65 F hp hh fw mx blob _ _ Fr hd (by omega) h2 hsh [] (fun _ => 0) 0 []
    · exact len65 F hp hh fw mx _ _ _ Fr hd (by omega) (by omega) (by omega) [] (fun _ => 0) 0 []
  · have hw : walletCall .l65 (fips x y) blob digest sig err a b = some (walletCode false) := by
      unfold walletCall
      rw [show Level.l65.sigBytes = 3309 by decide, if_pos h1]
    rw [hw]
    show _ = some (wbytes ((0xffffffff : UInt32).toNat * 2^224))
    exact call_of_end M _ hI (.ret _) trivial
      (fun F Fr => sig65 F hp hh fw mx _ _ _ Fr hd (by omega) (by omega) (by omega) [] (fun _ => 0) 0 [])

/-- **`VerifierCallB` for ML-DSA-65**, from the bytecode of the generic verifier (rejected inputs) and the
    accepting part as a hypothesis. -/
theorem verifierCallB_of (E : Env3) (v hp hh fw mx : Nat) (M : VerifierModel65 E v hp hh fw mx) (x y : Nat)
    (err : PhaseError) (a b : Nat) (A : VerifierAccept65 E v x y err a b) : VerifierCallB E v .l65 x y err a b := by
  refine ⟨fun blob digest sig hb hs => ?_⟩
  by_cases h : sig.length = 3309 ∧ shape .l65 blob = true
  · exact A.spec blob digest sig hb h.1 h.2
  · apply verifier_reject E v hp hh fw mx M x y err a b blob digest sig hb hs
    by_cases h1 : sig.length = 3309
    · right; cases hc : shape .l65 blob
      · rfl
      · exact absurd ⟨h1, hc⟩ h
    · left; exact h1

/-- **wire_frontend_nist, ML-DSA-65, with the generic verifier's bytecode** (L9's `wire_frontend65_nistB`, whose
    `VerifierCallB` is now `VerifierModel65` and `VerifierAccept65`). -/
theorem wire_frontend65_nistG (X : Env5) (v44 v65 v87 h44 h65 h87 : Nat) (C : WireCode X.E v44 v65 v87 h44 h65 h87)
    (S : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat) (x y : Nat) (err : PhaseError) (a b : Nat)
    (hp hh fw mx : Nat) (M : VerifierModel65 X.E v65 hp hh fw mx) (A : VerifierAccept65 X.E v65 x y err a b)
    (hk256 : ∀ l, X.keccak l < 2^256)
    (pk : Bytes) (key : Key) (hpk : pk.length = Level.l65.pkBytes) (hk : expandFront .l65 (fips x y) pk = some key)
    (digest : Digest) (sig : Bytes) (D : VerifyCall X.E (Wire.encode .l65 (fips x y) pk key explicitPlan) digest sig)
    (hs : sig.length < 2^32) (hv : v65 ≠ 0) :
    RunEnd5 X ⟨0, S, mem, rds⟩ buf (.ret (acceptOut (X.keccak ((serialize key).map UInt8.toNat)))) ↔
      FIPS204.Verify .l65 (FIPS204.shake x y) pk digest.val sig [] = some true :=
  wire_frontend65_nistB X v44 v65 v87 h44 h65 h87 C S mem rds buf x y err a b
    (verifierCallB_of X.E v65 hp hh fw mx M x y err a b A) hk256 pk key hpk hk digest sig D hs hv

/-- **wire_frontend_sound, ML-DSA-65, with the generic verifier's bytecode** (L9's `wire_frontend65_soundB`). -/
theorem wire_frontend65_soundG (X : Env5) (v44 v65 v87 h44 h65 h87 : Nat) (C : WireCode X.E v44 v65 v87 h44 h65 h87)
    (S : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat) (x y : Nat) (err : PhaseError) (a b : Nat)
    (hp hh fw mx : Nat) (M : VerifierModel65 X.E v65 hp hh fw mx) (A : VerifierAccept65 X.E v65 x y err a b)
    (hk256 : ∀ l, X.keccak l < 2^256)
    (wire : Bytes) (digest : Digest) (sig : Bytes)
    (D : VerifyCall X.E wire digest sig) (hlen : wire.length = 26565)
    (hhead : wire.take 5 = Wire.headerBytes .l65 false 0x3fffffff)
    (hs : sig.length < 2^32) (hv : v65 ≠ 0)
    (p : Level) (pk : Bytes) (key : Key) (hpk : pk.length = p.pkBytes) (hk : expandFront p (fips x y) pk = some key)
    (hacc : RunEnd5 X ⟨0, S, mem, rds⟩ buf (.ret (acceptOut (X.keccak ((serialize key).map UInt8.toNat))))) :
    FIPS204.Verify p (FIPS204.shake x y) pk digest.val sig [] = some true ∨
      ∃ B : List Nat, B ≠ (serialize key).map UInt8.toNat ∧ X.keccak B = X.keccak ((serialize key).map UInt8.toNat) :=
  wire_frontend65_soundB X v44 v65 v87 h44 h65 h87 C S mem rds buf x y err a b
    (verifierCallB_of X.E v65 hp hh fw mx M x y err a b A) hk256 wire digest sig D hlen hhead hs hv p pk key hpk hk hacc

end L12
