/- SPDX-License-Identifier: MIT
   L12g: the front-end theorems of ML-DSA-65 with the verifier's bytecode, its sub-calls and the forward kernel's
   contract in place of L12b's verifier hypothesis.

   `wire_frontend65_nistS`, `wire_frontend65_soundS`: L12g's `wire_frontend65_nistV`/`_soundV` (L12b's
   `wire_frontend65_nistW`/`_soundW` on the inputs where nist-lean's verifier answers at the SHAKE budgets) with
   `VerifierCallV` given by `verifierCallV_of_rest`: the world/deployment facts `VerifierModel65S` (the call to
   v65 runs the verifier's code, whose sub-calls run the installed forward kernel, matrix kernel and helper), lot
   L12e's `FwdSpec65`, and `AcceptRest65` (the accepting path past `decode`: challenge, matrix rows, w1, μ, final
   comparison). Once L12e and a proof of `AcceptRest65` land, these are one-line instantiations. -/
import L12g.Reject

set_option autoImplicit false

namespace L12g
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Wire L12 L12b

theorem wire_frontend65_nistS (X : Env5) (v44 v65 v87 h44 h65 h87 : Nat) (C : WireCode X.E v44 v65 v87 h44 h65 h87)
    (S : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat) (x y : Nat) (err : PhaseError) (a b : Nat)
    (hp hh fw mx : Nat) (hc : List UInt8) (M : VerifierModel65S X.E v65 hp hh fw mx hc) (FS : FwdSpec65)
    (R : AcceptRest65 X.E v65 x y err a b) (hk256 : ∀ l, X.keccak l < 2^256)
    (pk : Bytes) (key : Key) (hpk : pk.length = Level.l65.pkBytes) (hk : expandFront .l65 (fips x y) pk = some key)
    (digest : Digest) (sig : Bytes) (D : VerifyCall X.E (Wire.encode .l65 (fips x y) pk key explicitPlan) digest sig)
    (hs : sig.length < 2^32) (hv : v65 ≠ 0)
    (hdef : (verifyNoble .l65 (fips x y) pk digest.val sig []).isSome = true) :
    RunEnd5 X ⟨0, S, mem, rds⟩ buf (.ret (acceptOut (X.keccak ((serialize key).map UInt8.toNat)))) ↔
      FIPS204.Verify .l65 (FIPS204.shake x y) pk digest.val sig [] = some true :=
  wire_frontend65_nistV X v44 v65 v87 h44 h65 h87 C S mem rds buf x y err a b
    (verifierCallV_of_rest X.E v65 hp hh fw mx hc M FS x y err a b R) hk256 pk key hpk hk digest sig D hs hv hdef

theorem wire_frontend65_soundS (X : Env5) (v44 v65 v87 h44 h65 h87 : Nat) (C : WireCode X.E v44 v65 v87 h44 h65 h87)
    (S : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat) (x y : Nat) (err : PhaseError) (a b : Nat)
    (hp hh fw mx : Nat) (hc : List UInt8) (M : VerifierModel65S X.E v65 hp hh fw mx hc) (FS : FwdSpec65)
    (R : AcceptRest65 X.E v65 x y err a b) (hk256 : ∀ l, X.keccak l < 2^256)
    (wire : Bytes) (digest : Digest) (sig : Bytes)
    (D : VerifyCall X.E wire digest sig) (hlen : wire.length = 26565)
    (hhead : wire.take 5 = Wire.headerBytes .l65 false 0x3fffffff)
    (hs : sig.length < 2^32) (hv : v65 ≠ 0)
    (p : Level) (pk : Bytes) (key : Key) (hpk : pk.length = p.pkBytes) (hk : expandFront p (fips x y) pk = some key)
    (hdef : (walletCall .l65 (fips x y) (serialize key) digest sig err a b).isSome = true)
    (hacc : RunEnd5 X ⟨0, S, mem, rds⟩ buf (.ret (acceptOut (X.keccak ((serialize key).map UInt8.toNat))))) :
    FIPS204.Verify p (FIPS204.shake x y) pk digest.val sig [] = some true ∨
      ∃ B : List Nat, B ≠ (serialize key).map UInt8.toNat ∧ X.keccak B = X.keccak ((serialize key).map UInt8.toNat) :=
  wire_frontend65_soundV X v44 v65 v87 h44 h65 h87 C S mem rds buf x y err a b
    (verifierCallV_of_rest X.E v65 hp hh fw mx hc M FS x y err a b R) hk256 wire digest sig D hlen hhead hs hv
    p pk key hpk hk hdef hacc

end L12g
