/- SPDX-License-Identifier: MIT
   L16d: the headline theorems of DFS44G3 and DFS44G3C (ML-DSA-44, S-ring), as L5j's `dfq44x2_correct`.

   `dfs44g3_correct` / `dfs44g3c_correct`: for the contract deployed by its constructor (`CtorCtxG`, `Returns`,
   L16d/Deploy.lean), installed (`Installed`) and run (`RunsCode`), whose frame satisfies `HostEnvR` (the hint
   parser, the helper, the root key contract and the tail, all stated as hypotheses, see L16d/Verify.lean), and
   whose calldata encodes msg and sig (`Abi3`, `hml`, `hm`, `hs`):

     the call returns the success word ⇔ FIPS 204 ML-DSA-44.Verify accepts ⇔ L7 AVerify accepts,

   under the one-block condition `hc` (as L5j). The host code (`HCode`) is derived from the deployment. -/
import L16d.Verify
import L16d.CodeS
import L16d.CodeC
import L16d.Deploy
import MLDSA.KS.Deploy.World

set_option autoImplicit false
set_option linter.deprecated false

namespace L16d
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Evm5 MLDSA.KS.Deploy L3c MLDSA.KS.Q
open MLDSA.KS.Host (Abi3 SigAt verdict shakeK)
open MLDSA.KS.Dec (accepted)
open L16d.H (HCode HintCall HelperCall TailSpec HostEnvS ctIn MARK)

/-- `HostEnvS` without the code: what the frame needs besides the deployed runtime. -/
structure HostEnvR (E : Env3) (xs : Nat → Nat) (key : Key) (Hm : List Nat → List Nat) (s ksz kof : Nat) : Prop where
  hint : ∀ sg, HintCall E s sg
  helperCall : HelperCall E s Hm
  rootSize : xs (E.sload 0) = ksz
  codeBytes : ∀ i, E.extcode (E.sload 0) i < 256
  tail : TailSpec E xs s s s kof Hm key

theorem deployed_hcodeS (C : Ctx) (D : CtorCtxG C S.initCode) (out : List Nat) (made : List (Nat × List Nat))
    (hret : Returns C out made) (W : Codes) (hW : Installed W C out made) (E : Env3) (hE : RunsCode E (W C.self)) :
    HCode E C.self C.self C.self 53110 53046 := by
  obtain ⟨-, -, hout⟩ := deployS_returns C D out made hret
  have hs : C.self < 2 ^ 256 := by have := D.self; omega
  exact S.hcode_of_rt E C.self (fun p => by rw [hE.code, hW.self, hout]) hE.jd hs

theorem deployed_hcodeC (C : Ctx) (D : CtorCtxG C L16d.C.initCode) (out : List Nat) (made : List (Nat × List Nat))
    (hret : Returns C out made) (W : Codes) (hW : Installed W C out made) (E : Env3) (hE : RunsCode E (W C.self)) :
    HCode E C.self C.self C.self 47723 47659 := by
  obtain ⟨-, -, hout⟩ := deployC_returns C D out made hret
  have hs : C.self < 2 ^ 256 := by have := D.self; omega
  exact L16d.C.hcode_of_rt E C.self (fun p => by rw [hE.code, hW.self, hout]) hE.jd hs

/-- **DFS44G3 is correct** (under `HostEnvR`, which holds the tail as `TailSpec`): `verify(bytes,bytes32,bytes)`
    of the deployed contract returns the success word iff FIPS 204 ML-DSA-44.Verify accepts, iff L7's
    ML_DSA.Verify accepts. -/
theorem dfs44g3_correct (pk : Bytes) (key : Key)
    (hkey : ∃ a c, expandNoble .l44 (fips a c) pk = some key) (hpk : pk.length = 1312)
    (C : Ctx) (D : CtorCtxG C S.initCode) (out : List Nat) (made : List (Nat × List Nat)) (hret : Returns C out made)
    (W : Codes) (hW : Installed W C out made) (E : Env3) (xs : Nat → Nat) (hE : RunsCode E (W C.self))
    (Hm : List Nat → List Nat) (hH : ∀ J, Hm (wordBytes MARK ++ J) = shakeK J)
    (R : HostEnvR E xs key Hm C.self 53110 53046)
    (po so : Nat) (msg sig : Bytes) (A : Abi3 E po so sig.length)
    (hml : msg.length = 32) (hm : ∀ i, i < 32 → E.toEnv.cd (36 + i) = msg.getD i 0)
    (hs : SigAt E.toEnv.cd (4 + so + 32) sig)
    (hno : ∀ B, (accepted 39 217 ((Hm (ctIn E 53046 Hm (4 + so + 32) B)).drop 8)).length = 39)
    (hc : (FIPS204.SampleInBall .l44 (FIPS204.shake 0 1) (FIPS204.sigDecode .l44 sig).1).isSome) :
    (Ends5 E xs (.ret (verdict true)) ↔ FIPS204.Verdict .l44 pk msg sig [] true) ∧
    (Ends5 E xs (.ret (verdict true)) ↔ L7.AVerify .l44 pk msg sig [] = some true) :=
  H.dfs44g3_verify_iff_L7 pk key hkey hpk Hm hH E xs C.self C.self C.self 53110 53046
    ⟨deployed_hcodeS C D out made hret W hW E hE, R.hint, R.helperCall, R.rootSize, R.codeBytes, R.tail⟩
    po so msg sig A hml hm hs hno hc

/-- **DFS44G3C is correct** (compact key contract of 47,723 bytes), same statement. -/
theorem dfs44g3c_correct (pk : Bytes) (key : Key)
    (hkey : ∃ a c, expandNoble .l44 (fips a c) pk = some key) (hpk : pk.length = 1312)
    (C : Ctx) (D : CtorCtxG C L16d.C.initCode) (out : List Nat) (made : List (Nat × List Nat))
    (hret : Returns C out made)
    (W : Codes) (hW : Installed W C out made) (E : Env3) (xs : Nat → Nat) (hE : RunsCode E (W C.self))
    (Hm : List Nat → List Nat) (hH : ∀ J, Hm (wordBytes MARK ++ J) = shakeK J)
    (R : HostEnvR E xs key Hm C.self 47723 47659)
    (po so : Nat) (msg sig : Bytes) (A : Abi3 E po so sig.length)
    (hml : msg.length = 32) (hm : ∀ i, i < 32 → E.toEnv.cd (36 + i) = msg.getD i 0)
    (hs : SigAt E.toEnv.cd (4 + so + 32) sig)
    (hno : ∀ B, (accepted 39 217 ((Hm (ctIn E 47659 Hm (4 + so + 32) B)).drop 8)).length = 39)
    (hc : (FIPS204.SampleInBall .l44 (FIPS204.shake 0 1) (FIPS204.sigDecode .l44 sig).1).isSome) :
    (Ends5 E xs (.ret (verdict true)) ↔ FIPS204.Verdict .l44 pk msg sig [] true) ∧
    (Ends5 E xs (.ret (verdict true)) ↔ L7.AVerify .l44 pk msg sig [] = some true) :=
  H.dfs44g3_verify_iff_L7 pk key hkey hpk Hm hH E xs C.self C.self C.self 47723 47659
    ⟨deployed_hcodeC C D out made hret W hW E hE, R.hint, R.helperCall, R.rootSize, R.codeBytes, R.tail⟩
    po so msg sig A hml hm hs hno hc

end L16d
