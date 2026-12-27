/- SPDX-License-Identifier: MIT
   L12j: the generic ML-DSA-65 verifier, closed. With `RefillRun65` proved (`L12j.refillRun65`), the challenge
   stage `ChalStage65` holds outright, and `VerifierCallV` and the two wire frontends for ML-DSA-65 depend only on
   the world/deployment model (`VerifierModel65S`, `WireCode`, `VerifyCall`, keccak bound). -/
import L12j.Run
import L12g.Witness

set_option autoImplicit false

namespace L12j
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Q MLDSA.KS.Wire L12 L12b L12g L12h

/-- **The challenge stage of the generic ML-DSA-65 verifier holds**, for every immutables. -/
theorem chalStage65_proved (hp hh fw mx : Nat) : ChalStage65 hp hh fw mx :=
  L12i.chalStage65_rf hp hh fw mx (refillRun65 hp hh fw mx)

/-- **`VerifierCallV` for ML-DSA-65**, from the bytecode/world model alone (no stage hypothesis). -/
theorem verifierCallV65 (E : Env3) (v hp hh fw mx : Nat) (M : VerifierModel65S E v hp hh fw mx L12f.img170)
    (x y : Nat) (err : PhaseError) (a b : Nat) : VerifierCallV E v .l65 x y err a b :=
  L12i.verifierCallV_RR E v hp hh fw mx M (refillRun65 hp hh fw mx) x y err a b

/-- **Wire frontend, NIST form**, for ML-DSA-65: no hypothesis on the verifier beyond the world model. -/
theorem wire_frontend65_nist (X : Env5) (v44 v65 v87 h44 h65 h87 : Nat) (C : WireCode X.E v44 v65 v87 h44 h65 h87)
    (S : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat) (x y : Nat) (err : PhaseError) (a b : Nat)
    (hp hh fw mx : Nat) (M : VerifierModel65S X.E v65 hp hh fw mx L12f.img170)
    (hk256 : ∀ l, X.keccak l < 2^256)
    (pk : Bytes) (key : Key) (hpk : pk.length = Level.l65.pkBytes) (hk : expandFront .l65 (fips x y) pk = some key)
    (digest : Digest) (sig : Bytes) (D : VerifyCall X.E (Wire.encode .l65 (fips x y) pk key explicitPlan) digest sig)
    (hs : sig.length < 2^32) (hv : v65 ≠ 0)
    (hdef : (verifyNoble .l65 (fips x y) pk digest.val sig []).isSome = true) :
    RunEnd5 X ⟨0, S, mem, rds⟩ buf (.ret (acceptOut (X.keccak ((serialize key).map UInt8.toNat)))) ↔
      FIPS204.Verify .l65 (FIPS204.shake x y) pk digest.val sig [] = some true :=
  L12i.wire_frontend65_nistRR X v44 v65 v87 h44 h65 h87 C S mem rds buf x y err a b hp hh fw mx M
    (refillRun65 hp hh fw mx) hk256 pk key hpk hk digest sig D hs hv hdef

/-- **Wire frontend, soundness form**, for ML-DSA-65: an accepting run means FIPS 204 accepts, or keccak collides. -/
theorem wire_frontend65_sound (X : Env5) (v44 v65 v87 h44 h65 h87 : Nat) (C : WireCode X.E v44 v65 v87 h44 h65 h87)
    (S : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat) (x y : Nat) (err : PhaseError) (a b : Nat)
    (hp hh fw mx : Nat) (M : VerifierModel65S X.E v65 hp hh fw mx L12f.img170)
    (hk256 : ∀ l, X.keccak l < 2^256)
    (wire : Bytes) (digest : Digest) (sig : Bytes)
    (D : VerifyCall X.E wire digest sig) (hlen : wire.length = 26565)
    (hhead : wire.take 5 = Wire.headerBytes .l65 false 0x3fffffff)
    (hs : sig.length < 2^32) (hv : v65 ≠ 0)
    (p : Level) (pk : Bytes) (key : Key) (hpk : pk.length = p.pkBytes) (hk : expandFront p (fips x y) pk = some key)
    (hdef : (walletCall .l65 (fips x y) (serialize key) digest sig err a b).isSome = true)
    (hacc : RunEnd5 X ⟨0, S, mem, rds⟩ buf (.ret (acceptOut (X.keccak ((serialize key).map UInt8.toNat))))) :
    FIPS204.Verify p (FIPS204.shake x y) pk digest.val sig [] = some true ∨
      ∃ B : List Nat, B ≠ (serialize key).map UInt8.toNat ∧ X.keccak B = X.keccak ((serialize key).map UInt8.toNat) :=
  L12i.wire_frontend65_soundRR X v44 v65 v87 h44 h65 h87 C S mem rds buf x y err a b hp hh fw mx M
    (refillRun65 hp hh fw mx) hk256 wire digest sig D hlen hhead hs hv p pk key hpk hk hdef hacc

/-- **Closed non-vacuity**: in L12g's witness world, whose verifier frames run the generic runtime with the
    pinned helper image `img170`, `VerifierCallV` for ML-DSA-65 holds with no hypothesis at all. -/
theorem verifierCallV65_closed (v x y : Nat) (err : PhaseError) (a b : Nat) :
    VerifierCallV (worldS L12f.img170 v) v .l65 x y err a b :=
  verifierCallV65 _ v 1 0 2 3 (verifierModel65S_nonvacuous L12f.img170 v) x y err a b

end L12j
