/- SPDX-License-Identifier: MIT
   L16h: the headlines of DFS44G3 / DFS44G3C (L16d `dfs44g3_correct` / `dfs44g3c_correct`) with `TailSpec`
   discharged by `tailSpec_of`. The code facts of the tail come from the deployed runtime (L16g `tail_code`);
   the frame needs `HostEnvT`: L16d's `HostEnvR` without `tail` and with `TailEnv` (the helper, the key contract
   at the root address, tr in the root's code). The helper (`hH`), the one-block conditions (`hc`, `hno`) stay. -/
import L16h.Main
import L16d.Headline
import L16g.CodeRt

set_option autoImplicit false

namespace L16h
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Evm5 MLDSA.KS.Deploy L3c MLDSA.KS.Q
open MLDSA.KS.Host (Abi3 SigAt verdict shakeK)
open MLDSA.KS.Dec (accepted)
open L16d.H (HintCall ctIn MARK)

/-- The frame of a call of `verify` of DFS44G3 / DFS44G3C at the deployed address s, without any hypothesis on
    the tail's run: the hint parser, the root key contract's size and bytes, and `TailEnv`. -/
structure HostEnvT (E : Env3) (xs : Nat → Nat) (key : Key) (Hm : List Nat → List Nat) (s ksz kof : Nat) : Prop where
  hint : ∀ sg, HintCall E s sg
  rootSize : xs (E.sload 0) = ksz
  codeBytes : ∀ i, E.extcode (E.sload 0) i < 256
  tailEnv : TailEnv E s kof Hm key

/-- **DFS44G3 is correct, with the tail proved**: `HostEnvR` of L16d from `HostEnvT` and the deployed code. -/
theorem dfs44g3_correct_T (pk : Bytes) (key : Key)
    (hkey : ∃ a c, expandNoble .l44 (fips a c) pk = some key) (hpk : pk.length = 1312)
    (C : Ctx) (D : CtorCtxG C L16d.S.initCode) (out : List Nat) (made : List (Nat × List Nat))
    (hret : Returns C out made)
    (W : Codes) (hW : Installed W C out made) (E : Env3) (xs : Nat → Nat) (hE : RunsCode E (W C.self))
    (Hm : List Nat → List Nat) (hH : ∀ J, Hm (wordBytes MARK ++ J) = shakeK J)
    (R : HostEnvT E xs key Hm C.self 53110 53046)
    (po so : Nat) (msg sig : Bytes) (A : Abi3 E po so sig.length)
    (hml : msg.length = 32) (hm : ∀ i, i < 32 → E.toEnv.cd (36 + i) = msg.getD i 0)
    (hs : SigAt E.toEnv.cd (4 + so + 32) sig)
    (hno : ∀ B, (accepted 39 217 ((Hm (ctIn E 53046 Hm (4 + so + 32) B)).drop 8)).length = 39)
    (hc : (FIPS204.SampleInBall .l44 (FIPS204.shake 0 1) (FIPS204.sigDecode .l44 sig).1).isSome) :
    (Ends5 E xs (.ret (verdict true)) ↔ FIPS204.Verdict .l44 pk msg sig [] true) ∧
    (Ends5 E xs (.ret (verdict true)) ↔ L7.AVerify .l44 pk msg sig [] = some true) := by
  obtain ⟨-, -, hout⟩ := L16d.deployS_returns C D out made hret
  obtain ⟨TC, C44, CI⟩ := L16g.RtS.tail_code E C.self (fun p => by rw [hE.code, hW.self, hout]) hE.jd
  exact L16d.dfs44g3_correct pk key hkey hpk C D out made hret W hW E xs hE Hm hH
    ⟨R.hint, R.tailEnv.helperCall, R.rootSize, R.codeBytes,
      tailSpec_of E xs C.self C.self C.self 53046 Hm key TC C44 CI R.tailEnv⟩
    po so msg sig A hml hm hs hno hc

/-- **DFS44G3C is correct, with the tail proved** (compact key contract of 47,723 bytes). -/
theorem dfs44g3c_correct_T (pk : Bytes) (key : Key)
    (hkey : ∃ a c, expandNoble .l44 (fips a c) pk = some key) (hpk : pk.length = 1312)
    (C : Ctx) (D : CtorCtxG C L16d.C.initCode) (out : List Nat) (made : List (Nat × List Nat))
    (hret : Returns C out made)
    (W : Codes) (hW : Installed W C out made) (E : Env3) (xs : Nat → Nat) (hE : RunsCode E (W C.self))
    (Hm : List Nat → List Nat) (hH : ∀ J, Hm (wordBytes MARK ++ J) = shakeK J)
    (R : HostEnvT E xs key Hm C.self 47723 47659)
    (po so : Nat) (msg sig : Bytes) (A : Abi3 E po so sig.length)
    (hml : msg.length = 32) (hm : ∀ i, i < 32 → E.toEnv.cd (36 + i) = msg.getD i 0)
    (hs : SigAt E.toEnv.cd (4 + so + 32) sig)
    (hno : ∀ B, (accepted 39 217 ((Hm (ctIn E 47659 Hm (4 + so + 32) B)).drop 8)).length = 39)
    (hc : (FIPS204.SampleInBall .l44 (FIPS204.shake 0 1) (FIPS204.sigDecode .l44 sig).1).isSome) :
    (Ends5 E xs (.ret (verdict true)) ↔ FIPS204.Verdict .l44 pk msg sig [] true) ∧
    (Ends5 E xs (.ret (verdict true)) ↔ L7.AVerify .l44 pk msg sig [] = some true) := by
  obtain ⟨-, -, hout⟩ := L16d.deployC_returns C D out made hret
  obtain ⟨TC, C44, CI⟩ := L16g.RtC.tail_code E C.self (fun p => by rw [hE.code, hW.self, hout]) hE.jd
  exact L16d.dfs44g3c_correct pk key hkey hpk C D out made hret W hW E xs hE Hm hH
    ⟨R.hint, R.tailEnv.helperCall, R.rootSize, R.codeBytes,
      tailSpec_of E xs C.self C.self C.self 47659 Hm key TC C44 CI R.tailEnv⟩
    po so msg sig A hml hm hs hno hc

end L16h
