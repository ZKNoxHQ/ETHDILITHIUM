/- SPDX-License-Identifier: MIT
   **L23a: the generic ML-DSA-65 verifier with the SHAKE helper deployed on the devnet (V20).**
   The helper actually deployed with ZKNOX_dilithium65 by HegotaDevnet's DeployMldsaMain.s.sol is f1600_65.hex "V20"
   (17,286 bytes, keccak 0xae0a…ac11, `MLDSA.KS.Helper.V.imgV20`), not f1600_170.hex (`L12f.img170`) of L12f..L21e.
   * `helperSpec_v20`: L12g's code-level helper specification `HelperSpec170` holds for V20 (every frame that runs
     V20 on an input I, |I| < 2^32, |I| ≠ 800, returns SHAKE256(I) (136·(I mod 256) bytes); on |I| = 800 it applies
     Keccak-f[1600] to the state), proved from the bytes of V20 (L23a/H).
   * `verifierCallV65_v20` / `verifierCtx65_v20`: L12j's `VerifierCallV` and L20c's context entry for the world
     model `VerifierModel65S … imgV20`; `_closed`: their witnesses, no hypothesis at all.
   * `wire_frontend65_v20_explicit_closed`: L21e's closed wire front end (ACVP key, explicit transport) with V20.
   * `verifierCallV65_v20_deployed`: the verifier created by its pinned init code with the helper V20 (the
     constructor's run regenerated for V20's code hash, L23a/Dep), and `wire_frontend65_v20_deployed_closed`. -/
import L23a.V.L12j.Final
import L23a.V.L20c.Final
import L23a.V.L21e.Closed65
import L23a.V.L21e.Deploy65
import L23a.Dep.H65
import L23a.Dep.W65

set_option autoImplicit false
set_option relaxedAutoImplicit false

namespace L23a
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Q MLDSA.KS.Wire L12 L12b L12g L12h
open L15 (Ext World frame callI CodeKept)

/-- **The SHAKE helper V20 meets L12g's helper specification**, from its bytes. -/
theorem helperSpec_v20 : HelperSpec170 MLDSA.KS.Helper.V.imgV20 :=
  MLDSA.KS.Helper.V.helperSpec170_v20

/-- **`VerifierCallV` for ML-DSA-65 with the helper V20**, from the bytecode/world model alone. -/
theorem verifierCallV65_v20 (E : Env3) (v hp hh fw mx : Nat)
    (M : VerifierModel65S E v hp hh fw mx MLDSA.KS.Helper.V.imgV20)
    (x y : Nat) (err : PhaseError) (a b : Nat) : VerifierCallV E v .l65 x y err a b :=
  L23a.L12jV.verifierCallV65 E v hp hh fw mx M x y err a b

/-- Closed: in L12g's witness world with the helper V20, no hypothesis. -/
theorem verifierCallV65_v20_closed (v x y : Nat) (err : PhaseError) (a b : Nat) :
    VerifierCallV (worldS MLDSA.KS.Helper.V.imgV20 v) v .l65 x y err a b :=
  L23a.L12jV.verifierCallV65_closed v x y err a b

/-- **The context entry (L20c's `verifierCtx65`) with the helper V20.** -/
theorem verifierCtx65_v20 (E : Env3) (v hp hh fw mx : Nat)
    (M : VerifierModel65S E v hp hh fw mx MLDSA.KS.Helper.V.imgV20)
    (x y : Nat) (err : PhaseError) (a b : Nat) : L19b.VerifierCtxV E v .l65 x y err a b :=
  L23a.L20cV.verifierCtx65 E v hp hh fw mx M x y err a b

/-- Closed: the context entry in the witness world with the helper V20. -/
theorem verifierCtx65_v20_closed (v x y : Nat) (err : PhaseError) (a b : Nat) :
    L19b.VerifierCtxV (worldS MLDSA.KS.Helper.V.imgV20 v) v .l65 x y err a b :=
  L23a.L20cV.verifierCtx65_closed v x y err a b

/-- **Closed wire front end** (ACVP ML-DSA-65 key, explicit transport), the helper V20 in the frame's world. -/
theorem wire_frontend65_v20_explicit_closed :
    RunEnd5 (L23a.L21eV.W65 explicitPlan) ⟨0, [], fun _ => 0, 0⟩ [] (L23a.L21eV.acc65 explicitPlan) ↔
      FIPS204.Verify .l65 (FIPS204.shake 255 1) L11.pkLit L21e.dig0.val [] [] = some true :=
  L23a.L21eV.wire_frontend65_explicit_closed

/-- **The deployed verifier with the helper V20**: s created by ZKNOX_dilithium65's pinned init code with argument
    hp, where the code at hp is V20 (so the constructor's code-hash check takes V20's branch), in any later world whose
    codes are kept, for any frame whose calls are L15's ideal calls. -/
theorem verifierCallV65_v20_deployed (X : Ext) (w0 : World) (creator s hp : Nat) (w1 w2 : World)
    (hhp : hp < 2 ^ 160) (hcode : (w0 hp).code = MLDSA.KS.Helper.V.imgV20) (KC : L23a.Dep.V65.Kec X)
    (KF : L19c.KFresh X w0 s L23a.Dep.V65.Imx L23a.Dep.V65.Ifw)
    (hd : L19c.DeployedX X w0 creator (L23a.Dep.V65.initOf hp) 0 s w1) (hk : CodeKept w1 w2) (E : Env3) (k : Nat)
    (hE : E.toEnv.call = callI X w2 (k + 2)) (x y : Nat) (err : PhaseError) (a b : Nat) :
    VerifierCallV E s .l65 x y err a b :=
  L23a.Dep.V65.verifierCallV65_deployed X w0 creator s hp w1 w2 hhp hcode KC KF hd hk E k hE x y err a b

/-- **The deployed forms fire in a concrete world with V20** (L21e's `wire_frontend65_deployed_closed` with V20):
    ZKNOX_dilithium65 created at 1 by its pinned init code with helper 5 holding V20, and the front end's frame
    runs on the ACVP key for every transport whose derived polynomials take one block. -/
theorem wire_frontend65_v20_deployed_closed (plan : MLDSA.Wire.Plan) (h1 : ∀ f b, plan.blocks f = some b → b = 1) :
    ∃ (Xw : Ext) (w0 w1 : World), L19c.DeployedX Xw w0 0 (L23a.Dep.V65.initOf 5) 0 1 w1 ∧
      (w0 5).code = MLDSA.KS.Helper.V.imgV20 ∧
      (RunEnd5 (L21e.wworldD Xw w1 1024 (L21e.wire65 plan) L21e.dig0 []) ⟨0, [], fun _ => 0, 0⟩ []
          (.ret (acceptOut ((L21e.wworldD Xw w1 1024 (L21e.wire65 plan) L21e.dig0 []).keccak
            ((serialize L11.keyLit).map UInt8.toNat)))) ↔
        FIPS204.Verify .l65 (FIPS204.shake 255 1) L11.pkLit L21e.dig0.val [] [] = some true) :=
  L23a.L21eV.wire_frontend65_deployed_closed plan h1

end L23a
