/- SPDX-License-Identifier: MIT
   L17g: the generic ML-DSA-87 verifier, closed. With `ChalStage87` proved (`chalStage87_proved`: first block,
   L17f/First.lean, and refill, L17g/Chal.lean with the refill routine of L17g/RRun.lean), `VerifierCallV` and the two
   wire frontends for ML-DSA-87 depend only on the world/deployment model (`VerifierModel87S`, `WireCode`,
   `VerifyCall`, keccak bound): they are L17f's `…S` / `…R` statements with the stage hypothesis removed.

   Non-vacuity: L17f's witness world `worldS87 img170 v` (the pinned generic ML-DSA-87 runtime with helper = 1,
   codehash = 0, forward kernel = 2 and matrix kernel = 3 patched in, sub-calls answered by frames running the
   installed codes) satisfies `VerifierModel87S` (`verifierModel87S_nonvacuous`); `verifierCallV87_closed`: in that
   world, `VerifierCallV` for ML-DSA-87 holds with no hypothesis at all. -/
import L17g.Chal
import L17f.Final

set_option autoImplicit false

namespace L17g
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Wire L17b L17f
open L12g (VerifierCallV)

/-- **`VerifierCallV` for ML-DSA-87**, from the bytecode/world model alone (no stage hypothesis). -/
theorem verifierCallV87 (E : Env3) (v hp hh fw mx : Nat) (M : VerifierModel87S E v hp hh fw mx L12f.img170)
    (x y : Nat) (err : PhaseError) (a b : Nat) : VerifierCallV E v .l87 x y err a b :=
  verifierCallV87_stage E v hp hh fw mx M (chalStage87_proved hp hh fw mx) x y err a b

/-- **Wire frontend, NIST form**, for ML-DSA-87: no hypothesis on the verifier beyond the world model. -/
theorem wire_frontend87_nist (X : Env5) (v44 v65 v87 h44 h65 h87 : Nat) (C : WireCode X.E v44 v65 v87 h44 h65 h87)
    (S : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat) (x y : Nat) (err : PhaseError) (a b : Nat)
    (hp hh fw mx : Nat) (M : VerifierModel87S X.E v87 hp hh fw mx L12f.img170)
    (hk256 : ∀ l, X.keccak l < 2^256)
    (pk : Bytes) (key : Key) (hpk : pk.length = Level.l87.pkBytes) (hk : expandFront .l87 (fips x y) pk = some key)
    (digest : Digest) (sig : Bytes) (D : VerifyCall X.E (Wire.encode .l87 (fips x y) pk key explicitPlan) digest sig)
    (hs : sig.length < 2^32) (hv : v87 ≠ 0)
    (hdef : (verifyNoble .l87 (fips x y) pk digest.val sig []).isSome = true) :
    RunEnd5 X ⟨0, S, mem, rds⟩ buf (.ret (acceptOut (X.keccak ((serialize key).map UInt8.toNat)))) ↔
      FIPS204.Verify .l87 (FIPS204.shake x y) pk digest.val sig [] = some true :=
  wire_frontend87_nistS X v44 v65 v87 h44 h65 h87 C S mem rds buf x y err a b hp hh fw mx M
    (chalStage87_proved hp hh fw mx) hk256 pk key hpk hk digest sig D hs hv hdef

/-- **Wire frontend, soundness form**, for ML-DSA-87: an accepting run means FIPS 204 accepts, or keccak collides. -/
theorem wire_frontend87_sound (X : Env5) (v44 v65 v87 h44 h65 h87 : Nat) (C : WireCode X.E v44 v65 v87 h44 h65 h87)
    (S : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat) (x y : Nat) (err : PhaseError) (a b : Nat)
    (hp hh fw mx : Nat) (M : VerifierModel87S X.E v87 hp hh fw mx L12f.img170)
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
    (chalStage87_proved hp hh fw mx) hk256 wire digest sig D hlen hhead hs hv p pk key hpk hk hdef hacc

/-- **Closed non-vacuity witness**: in the witness world whose verifier frames run the generic ML-DSA-87 runtime
    with the pinned helper image `img170`, `VerifierCallV` for ML-DSA-87 holds, with no hypothesis. -/
theorem verifierCallV87_closed (v x y : Nat) (err : PhaseError) (a b : Nat) :
    VerifierCallV (worldS87 L12f.img170 v) v .l87 x y err a b :=
  verifierCallV87_closedS v x y err a b (chalStage87_proved 1 0 2 3)

/-- The closed witness of the model hypothesis itself (L17f), restated: `VerifierModel87S` is satisfiable. -/
theorem verifierModel87S_witness (v : Nat) : VerifierModel87S (worldS87 L12f.img170 v) v 1 0 2 3 L12f.img170 :=
  verifierModel87S_nonvacuous L12f.img170 v

/-- The memory predicate `Bz` of the refill routine (cells outside [96, 22906) are bytes; L17g/RMem) is satisfiable;
    in `chal_refill87` it is discharged from the memory at pc 3458. -/
theorem bz_nonvacuous : L17g.J.Bz (fun _ => 0) := fun _ _ => show (0 : Nat) < 256 by decide

end L17g
