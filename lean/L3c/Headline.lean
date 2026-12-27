/- SPDX-License-Identifier: MIT
   L3c: **the headline theorems of DFQ65G2 and DFQ65G3 from their deployment**.

   `dfq65g2_correct_deployed`: take the creation frame of the artifact's init code (`CtorCtxG`), a run of the
   constructor that returns (`Returns`), the world after the transaction (`Installed`), the frame of a call of
   `verify(bytes,bytes32,bytes)` running the installed code (`RunsCode`), the account model (`CallModelG`,
   `ExtCodeOf`), calldata reading 0 past its end (`hcdz`), the answers of the contract to itself on huge marked
   inputs (`hhuge`), the key registration (`KeyRegG`) and the ABI calldata. Then

     the frame returns the success word ⇔ FIPS 204 ML-DSA.Verify accepts ⇔ Anthropic's ML_DSA.Verify accepts.

   `_ctx`: the same for `verify(bytes,bytes,bytes,bytes)`, for every |ctx| and |sig|. The same for G3.
   Everything else of L4e's `dfq65g{2,3}_correct` (`HostEnvGS`, `HelperCallG`, `hraw`, impl, helper and the
   self-call frames) is derived (`deployed_envG2/G3`). -/
import L3c.World

set_option autoImplicit false
set_option relaxedAutoImplicit false
set_option linter.deprecated false

namespace L3c
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Q MLDSA.KS.Deploy MLDSA.KS.Host
open MLDSA.KS.L4e (HugeG)
open MLDSA.KS.Host.M (shakeM)

/-- **DFQ65G2, deployed: `verify(bytes,bytes32,bytes)` returns the success word ⇔ FIPS 204 ⇔ Anthropic.** -/
theorem dfq65g2_correct_deployed (pk : Bytes) (key : Key)
    (hkey : ∃ a c, expandNoble .l65 (fips a c) pk = some key) (hpk : pk.length = 1952)
    (C : Ctx) (D : CtorCtxG C G2.initCode) (out : List Nat) (made : List (Nat × List Nat))
    (hret : Returns C out made) (W : Codes) (hW : Installed W C out made)
    (E : Env3) (hE : RunsCode E (W C.self)) (CM : CallModelG E W C.self) (hX : ExtCodeOf E W)
    (hcdz : ∀ i, E.cdsize ≤ i → E.toEnv.cd i = 0)
    (hhuge : ∀ J, HugeG J.length → E.toEnv.call C.self (wordBytes markG ++ J) = some (shakeM J))
    (addr : Nat → Nat) (dir : Nat → List UInt8) (K : KeyRegG E W key addr dir)
    (po so : Nat) (msg sig : Bytes) (A : Abi3 E po so sig.length)
    (hml : msg.length = 32) (hm : ∀ i, i < 32 → E.toEnv.cd (36 + i) = msg.getD i 0)
    (hs : SigAt E.toEnv.cd (4 + so + 32) sig) :
    (Ends E (.ret (wordBytes OKW)) ↔ FIPS204.Verdict .l65 pk msg sig [] true) ∧
    (Ends E (.ret (wordBytes OKW)) ↔ L7.AVerify .l65 pk msg sig [] = some true) := by
  obtain ⟨X, HC, hraw⟩ := deployed_envG2 key C D out made hret W hW E hE CM hX addr dir K
  exact L4e.dfq65g2_correct pk key hkey hpk E C.self C.self (selfOfG CM) addr dir X HC hraw hhuge hcdz po so msg sig
    A hml hm hs

/-- **DFQ65G2, deployed, context entry**: `verify(bytes,bytes,bytes,bytes)` returns 1 ⇔ FIPS 204 ⇔ Anthropic, for
    every |ctx| and |sig|. -/
theorem dfq65g2_correct_deployed_ctx (pk : Bytes) (key : Key)
    (hkey : ∃ a c, expandNoble .l65 (fips a c) pk = some key) (hpk : pk.length = 1952)
    (C : Ctx) (D : CtorCtxG C G2.initCode) (out : List Nat) (made : List (Nat × List Nat))
    (hret : Returns C out made) (W : Codes) (hW : Installed W C out made)
    (E : Env3) (hE : RunsCode E (W C.self)) (CM : CallModelG E W C.self) (hX : ExtCodeOf E W)
    (hcdz : ∀ i, E.cdsize ≤ i → E.toEnv.cd i = 0)
    (hhuge : ∀ J, HugeG J.length → E.toEnv.call C.self (wordBytes markG ++ J) = some (shakeM J))
    (addr : Nat → Nat) (dir : Nat → List UInt8) (K : KeyRegG E W key addr dir)
    (po mo so co : Nat) (msg sig ctx : Bytes) (A : Abi4 E po mo so co msg.length sig.length ctx.length)
    (hm : SigAt E.toEnv.cd (4 + mo + 32) msg) (hs : SigAt E.toEnv.cd (4 + so + 32) sig)
    (hc' : SigAt E.toEnv.cd (4 + co + 32) ctx) :
    (Ends E (.ret (wordBytes 1)) ↔ FIPS204.Verdict .l65 pk msg sig ctx true) ∧
    (Ends E (.ret (wordBytes 1)) ↔ L7.AVerify .l65 pk msg sig ctx = some true) := by
  obtain ⟨X, HC, hraw⟩ := deployed_envG2 key C D out made hret W hW E hE CM hX addr dir K
  exact L4e.dfq65g2_correct_ctx pk key hkey hpk E C.self C.self (selfOfG CM) addr dir X HC hraw hhuge hcdz
    po mo so co msg sig ctx A hm hs hc'

/-- **DFQ65G3, deployed: `verify(bytes,bytes32,bytes)` returns the success word ⇔ FIPS 204 ⇔ Anthropic.** -/
theorem dfq65g3_correct_deployed (pk : Bytes) (key : Key)
    (hkey : ∃ a c, expandNoble .l65 (fips a c) pk = some key) (hpk : pk.length = 1952)
    (C : Ctx) (D : CtorCtxG C G3.initCode) (out : List Nat) (made : List (Nat × List Nat))
    (hret : Returns C out made) (W : Codes) (hW : Installed W C out made)
    (E : Env3) (hE : RunsCode E (W C.self)) (CM : CallModelG E W C.self) (hX : ExtCodeOf E W)
    (hcdz : ∀ i, E.cdsize ≤ i → E.toEnv.cd i = 0)
    (hhuge : ∀ J, HugeG J.length → E.toEnv.call C.self (wordBytes markG ++ J) = some (shakeM J))
    (addr : Nat → Nat) (dir : Nat → List UInt8) (K : KeyRegG E W key addr dir)
    (po so : Nat) (msg sig : Bytes) (A : Abi3 E po so sig.length)
    (hml : msg.length = 32) (hm : ∀ i, i < 32 → E.toEnv.cd (36 + i) = msg.getD i 0)
    (hs : SigAt E.toEnv.cd (4 + so + 32) sig) :
    (Ends E (.ret (wordBytes OKW)) ↔ FIPS204.Verdict .l65 pk msg sig [] true) ∧
    (Ends E (.ret (wordBytes OKW)) ↔ L7.AVerify .l65 pk msg sig [] = some true) := by
  obtain ⟨X, HC, hraw⟩ := deployed_envG3 key C D out made hret W hW E hE CM hX addr dir K
  exact L4e.dfq65g3_correct pk key hkey hpk E C.self C.self (selfOfG CM) addr dir X HC hraw hhuge hcdz po so msg sig
    A hml hm hs

/-- **DFQ65G3, deployed, context entry**, for every |ctx| and |sig|. -/
theorem dfq65g3_correct_deployed_ctx (pk : Bytes) (key : Key)
    (hkey : ∃ a c, expandNoble .l65 (fips a c) pk = some key) (hpk : pk.length = 1952)
    (C : Ctx) (D : CtorCtxG C G3.initCode) (out : List Nat) (made : List (Nat × List Nat))
    (hret : Returns C out made) (W : Codes) (hW : Installed W C out made)
    (E : Env3) (hE : RunsCode E (W C.self)) (CM : CallModelG E W C.self) (hX : ExtCodeOf E W)
    (hcdz : ∀ i, E.cdsize ≤ i → E.toEnv.cd i = 0)
    (hhuge : ∀ J, HugeG J.length → E.toEnv.call C.self (wordBytes markG ++ J) = some (shakeM J))
    (addr : Nat → Nat) (dir : Nat → List UInt8) (K : KeyRegG E W key addr dir)
    (po mo so co : Nat) (msg sig ctx : Bytes) (A : Abi4 E po mo so co msg.length sig.length ctx.length)
    (hm : SigAt E.toEnv.cd (4 + mo + 32) msg) (hs : SigAt E.toEnv.cd (4 + so + 32) sig)
    (hc' : SigAt E.toEnv.cd (4 + co + 32) ctx) :
    (Ends E (.ret (wordBytes 1)) ↔ FIPS204.Verdict .l65 pk msg sig ctx true) ∧
    (Ends E (.ret (wordBytes 1)) ↔ L7.AVerify .l65 pk msg sig ctx = some true) := by
  obtain ⟨X, HC, hraw⟩ := deployed_envG3 key C D out made hret W hW E hE CM hX addr dir K
  exact L4e.dfq65g3_correct_ctx pk key hkey hpk E C.self C.self (selfOfG CM) addr dir X HC hraw hhuge hcdz
    po mo so co msg sig ctx A hm hs hc'

end L3c
