/- SPDX-License-Identifier: MIT
   L17f: the composed ML-DSA-87 statements: `VerifierCallV` and the wire front ends from the bytecode model
   `VerifierModel87S` (helper image `img170`) and the challenge stage `ChalStage87`, with no accept hypothesis
   (`VerifierAccept87V` is discharged by `accept87_stage`); the `R` forms take only the refill case `ChalRefill87`
   (the first-block case is proved: `chal_first87`). -/
import L17f.Witness
import L17f.First

set_option autoImplicit false

namespace L17f
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Wire L17b
open L12g (VerifierCallV)

/-- **wire_frontend_nist, ML-DSA-87**, from the verifier's bytecode model and the challenge stage. -/
theorem wire_frontend87_nistS (X : Env5) (v44 v65 v87 h44 h65 h87 : Nat) (C : WireCode X.E v44 v65 v87 h44 h65 h87)
    (S : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat) (x y : Nat) (err : PhaseError) (a b : Nat)
    (hp hh fw mx : Nat) (M : VerifierModel87S X.E v87 hp hh fw mx L12f.img170) (CS : ChalStage87 hp hh fw mx)
    (hk256 : ∀ l, X.keccak l < 2^256)
    (pk : Bytes) (key : Key) (hpk : pk.length = Level.l87.pkBytes) (hk : expandFront .l87 (fips x y) pk = some key)
    (digest : Digest) (sig : Bytes) (D : VerifyCall X.E (Wire.encode .l87 (fips x y) pk key explicitPlan) digest sig)
    (hs : sig.length < 2^32) (hv : v87 ≠ 0)
    (hdef : (verifyNoble .l87 (fips x y) pk digest.val sig []).isSome = true) :
    RunEnd5 X ⟨0, S, mem, rds⟩ buf (.ret (acceptOut (X.keccak ((serialize key).map UInt8.toNat)))) ↔
      FIPS204.Verify .l87 (FIPS204.shake x y) pk digest.val sig [] = some true :=
  wire_frontend87_nistV X v44 v65 v87 h44 h65 h87 C S mem rds buf x y err a b
    (verifierCallV87_stage X.E v87 hp hh fw mx M CS x y err a b) hk256 pk key hpk hk digest sig D hs hv hdef

/-- **wire_frontend_sound, ML-DSA-87**, from the verifier's bytecode model and the challenge stage. -/
theorem wire_frontend87_soundS (X : Env5) (v44 v65 v87 h44 h65 h87 : Nat) (C : WireCode X.E v44 v65 v87 h44 h65 h87)
    (S : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat) (x y : Nat) (err : PhaseError) (a b : Nat)
    (hp hh fw mx : Nat) (M : VerifierModel87S X.E v87 hp hh fw mx L12f.img170) (CS : ChalStage87 hp hh fw mx)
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
    (verifierCallV87_stage X.E v87 hp hh fw mx M CS x y err a b) hk256 wire digest sig D hlen hhead hs hv p pk key hpk
    hk hdef hacc

/-- **Closed composition, modulo the challenge stage**: in the witness world whose verifier frames run the generic
    ML-DSA-87 runtime with the pinned helper image `img170`, `VerifierCallV` for ML-DSA-87 holds given
    `ChalStage87 1 0 2 3` alone. -/
theorem verifierCallV87_closedS (v x y : Nat) (err : PhaseError) (a b : Nat) (CS : ChalStage87 1 0 2 3) :
    VerifierCallV (worldS87 L12f.img170 v) v .l87 x y err a b :=
  verifierCallV87_stage _ v 1 0 2 3 (verifierModel87S_nonvacuous L12f.img170 v) CS x y err a b

theorem wire_frontend87_nistR (X : Env5) (v44 v65 v87 h44 h65 h87 : Nat) (C : WireCode X.E v44 v65 v87 h44 h65 h87)
    (S : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat) (x y : Nat) (err : PhaseError) (a b : Nat)
    (hp hh fw mx : Nat) (M : VerifierModel87S X.E v87 hp hh fw mx L12f.img170) (CR : ChalRefill87 hp hh fw mx)
    (hk256 : ∀ l, X.keccak l < 2^256)
    (pk : Bytes) (key : Key) (hpk : pk.length = Level.l87.pkBytes) (hk : expandFront .l87 (fips x y) pk = some key)
    (digest : Digest) (sig : Bytes) (D : VerifyCall X.E (Wire.encode .l87 (fips x y) pk key explicitPlan) digest sig)
    (hs : sig.length < 2^32) (hv : v87 ≠ 0)
    (hdef : (verifyNoble .l87 (fips x y) pk digest.val sig []).isSome = true) :
    RunEnd5 X ⟨0, S, mem, rds⟩ buf (.ret (acceptOut (X.keccak ((serialize key).map UInt8.toNat)))) ↔
      FIPS204.Verify .l87 (FIPS204.shake x y) pk digest.val sig [] = some true :=
  wire_frontend87_nistS X v44 v65 v87 h44 h65 h87 C S mem rds buf x y err a b hp hh fw mx M
    (chalStage87_of hp hh fw mx CR) hk256 pk key hpk hk digest sig D hs hv hdef

theorem wire_frontend87_soundR (X : Env5) (v44 v65 v87 h44 h65 h87 : Nat) (C : WireCode X.E v44 v65 v87 h44 h65 h87)
    (S : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat) (x y : Nat) (err : PhaseError) (a b : Nat)
    (hp hh fw mx : Nat) (M : VerifierModel87S X.E v87 hp hh fw mx L12f.img170) (CR : ChalRefill87 hp hh fw mx)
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
  wire_frontend87_soundS X v44 v65 v87 h44 h65 h87 C S mem rds buf x y err a b hp hh fw mx M
    (chalStage87_of hp hh fw mx CR) hk256 wire digest sig D hlen hhead hs hv p pk key hpk hk hdef hacc

/-- **Closed composition, modulo the refill case**: in the witness world, `VerifierCallV` for ML-DSA-87 holds given
    `ChalRefill87 1 0 2 3` alone (the inputs whose first SHAKE256 block of c~ yields fewer than 60 draws). -/
theorem verifierCallV87_closedR (v x y : Nat) (err : PhaseError) (a b : Nat) (CR : ChalRefill87 1 0 2 3) :
    VerifierCallV (worldS87 L12f.img170 v) v .l87 x y err a b :=
  verifierCallV87_closedS v x y err a b (chalStage87_of 1 0 2 3 CR)

/-- `ChalRefill87` is not contradictory: it holds (vacuously) when the helper address does not fit the
    runtime's PUSH20 bound (`VCode87.hpLt`). This only shows consistency; the content of the hypothesis is the
    refill path of the deployed runtime (REPORT). -/
theorem chalRefill87_consistent : ChalRefill87 (2^160) 0 0 0 := by
  intro F I Fr
  exact absurd Fr.code.hpLt (by decide)

end L17f
