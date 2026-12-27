/- SPDX-License-Identifier: MIT
   L12i: L12h's challenge stage `ChalStage65` from the first-block case (`chal_first`, proved) and the refill case
   `ChalRefill65` (the same conclusion, restricted to inputs whose first SHAKE256 block of c~ does not supply the
   49 draws), and the composed verifier statements of L12h with `ChalRefill65` in place of `ChalStage65`. -/
import L12i.First

set_option autoImplicit false

namespace L12i
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Q MLDSA.KS.Wire L12 L12b L12g L12h
open MLDSA.KS.Dec (accepted)

/-- **The refill case of the challenge stage**: `ChalStage65` for the inputs whose first SHAKE256 block of c~
    yields fewer than 49 accepted draws (the runtime then takes the JUMPI at pc 2442 to the refill at 3014). -/
def ChalRefill65 (hp hh fw mx : Nat) : Prop :=
  ∀ (F : Env3) (I : List Nat), Frame65 F hp hh fw mx I → SubCalls65 F hp fw mx L12f.img170 →
  (accepted 49 207 ((MLDSA.KS.Host.shakeK (ctIn F.toEnv.cd)).drop 8)).length ≠ 49 →
  ∀ (Bh Z0 Z1 Z2 Z3 Z4 : List Nat) (y : Nat) (c : Poly),
    sampleEvm .l65 (signs (shake256 ((ctIn F.toEnv.cd).map UInt8.ofNat) (136 * y)))
      (draws (shake256 ((ctIn F.toEnv.cd).map UInt8.ofNat) (136 * y))) = some c →
    ∃ (M' : Nat → Nat) (Bc : List Nat),
      Run F ⟨2417, stC fw hp, memC F.toEnv.cd Bh Z0 Z1 Z2 Z3 Z4, (MLDSA.KS.Host.shakeK (ctIn F.toEnv.cd)).length⟩
        (MLDSA.KS.Host.shakeK (ctIn F.toEnv.cd))
        ⟨2452, [1, 0x442, 898, 132, hp, 258, 0x9584, 783, 128, 0xfdb52ce7, 0x24ad318], M', 3080⟩ Bc ∧
      FwdOut65 Bc (fun k => (transformE false c).getD k 0) ∧
      (∀ x, x < 3080 → M' (16490 + x) = Bc.getD x 0) ∧
      ∀ a, 96 ≤ a → a < 16490 → M' a = memC F.toEnv.cd Bh Z0 Z1 Z2 Z3 Z4 a

/-- `ChalStage65` from its refill case: the first-block case is `chal_first`. -/
theorem chalStage65_of (hp hh fw mx : Nat) (CR : ChalRefill65 hp hh fw mx) : ChalStage65 hp hh fw mx := by
  intro F I Fr SC Bh Z0 Z1 Z2 Z3 Z4 y c hc
  by_cases hno : (accepted 49 207 ((MLDSA.KS.Host.shakeK (ctIn F.toEnv.cd)).drop 8)).length = 49
  · exact chal_first F hp hh fw mx I Fr SC Bh Z0 Z1 Z2 Z3 Z4 y c hc hno
  · exact CR F I Fr SC hno Bh Z0 Z1 Z2 Z3 Z4 y c hc

/-- **`VerifierCallV` for ML-DSA-65** from the bytecode model and the refill case of the challenge stage. -/
theorem verifierCallV_R (E : Env3) (v hp hh fw mx : Nat) (M : VerifierModel65S E v hp hh fw mx L12f.img170)
    (CR : ChalRefill65 hp hh fw mx) (x y : Nat) (err : PhaseError) (a b : Nat) : VerifierCallV E v .l65 x y err a b :=
  verifierCallV_stage E v hp hh fw mx M (chalStage65_of hp hh fw mx CR) x y err a b

theorem wire_frontend65_nistR (X : Env5) (v44 v65 v87 h44 h65 h87 : Nat) (C : WireCode X.E v44 v65 v87 h44 h65 h87)
    (S : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat) (x y : Nat) (err : PhaseError) (a b : Nat)
    (hp hh fw mx : Nat) (M : VerifierModel65S X.E v65 hp hh fw mx L12f.img170)
    (CR : ChalRefill65 hp hh fw mx) (hk256 : ∀ l, X.keccak l < 2^256)
    (pk : Bytes) (key : Key) (hpk : pk.length = Level.l65.pkBytes) (hk : expandFront .l65 (fips x y) pk = some key)
    (digest : Digest) (sig : Bytes) (D : VerifyCall X.E (Wire.encode .l65 (fips x y) pk key explicitPlan) digest sig)
    (hs : sig.length < 2^32) (hv : v65 ≠ 0)
    (hdef : (verifyNoble .l65 (fips x y) pk digest.val sig []).isSome = true) :
    RunEnd5 X ⟨0, S, mem, rds⟩ buf (.ret (acceptOut (X.keccak ((serialize key).map UInt8.toNat)))) ↔
      FIPS204.Verify .l65 (FIPS204.shake x y) pk digest.val sig [] = some true :=
  wire_frontend65_nistC X v44 v65 v87 h44 h65 h87 C S mem rds buf x y err a b hp hh fw mx M
    (chalStage65_of hp hh fw mx CR) hk256 pk key hpk hk digest sig D hs hv hdef

theorem wire_frontend65_soundR (X : Env5) (v44 v65 v87 h44 h65 h87 : Nat) (C : WireCode X.E v44 v65 v87 h44 h65 h87)
    (S : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat) (x y : Nat) (err : PhaseError) (a b : Nat)
    (hp hh fw mx : Nat) (M : VerifierModel65S X.E v65 hp hh fw mx L12f.img170)
    (CR : ChalRefill65 hp hh fw mx) (hk256 : ∀ l, X.keccak l < 2^256)
    (wire : Bytes) (digest : Digest) (sig : Bytes)
    (D : VerifyCall X.E wire digest sig) (hlen : wire.length = 26565)
    (hhead : wire.take 5 = Wire.headerBytes .l65 false 0x3fffffff)
    (hs : sig.length < 2^32) (hv : v65 ≠ 0)
    (p : Level) (pk : Bytes) (key : Key) (hpk : pk.length = p.pkBytes) (hk : expandFront p (fips x y) pk = some key)
    (hdef : (walletCall .l65 (fips x y) (serialize key) digest sig err a b).isSome = true)
    (hacc : RunEnd5 X ⟨0, S, mem, rds⟩ buf (.ret (acceptOut (X.keccak ((serialize key).map UInt8.toNat))))) :
    FIPS204.Verify p (FIPS204.shake x y) pk digest.val sig [] = some true ∨
      ∃ B : List Nat, B ≠ (serialize key).map UInt8.toNat ∧ X.keccak B = X.keccak ((serialize key).map UInt8.toNat) :=
  wire_frontend65_soundC X v44 v65 v87 h44 h65 h87 C S mem rds buf x y err a b hp hh fw mx M
    (chalStage65_of hp hh fw mx CR) hk256 wire digest sig D hlen hhead hs hv p pk key hpk hk hdef hacc

end L12i
