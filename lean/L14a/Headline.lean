/- SPDX-License-Identifier: MIT
   L14a: the headline theorems of DFQ44X2 (ML-DSA-44) **without L5f's one-block side condition**, for both
   entries, from the deployment.

   L5j's `dfq44x2_correct` assumes `hc` (SampleInBall of FIPS 204 ends within one SHAKE256 block of c̃).
   L5h proved the frame theorems for any number of blocks (`dfq44x2_verify_iff_fullH`) and for the context
   entry (`dfq44x2_verify_ctx_iff_fullH`), with the extra environment hypothesis `Host.PermEnv E helper
   keccakF` (the helper permutes 800-byte states). Here:

   * `deployed_full44`: `HostEnv44 … shakeH …` (L5j's `deployed_env44`) **and** `PermEnv … keccakF`, the
     latter from the code of the deployed helper (`Helper.permEnv_of_codeB` on L10's `helperCallB_of_D`)
     and `hcdz` (calldata reads zero past CALLDATASIZE, as in L10's `dfq65x2_correct`).
   * **`dfq44x2_correct_full`**: `verify(bytes,bytes32,bytes)` returns the success word ⇔ FIPS 204 accepts
     ⇔ Anthropic's ML_DSA.Verify accepts (L7) — no `hc`.
   * **`dfq44x2_correct_ctx`**: `verify(bytes,bytes,bytes,bytes)` returns the word 1 ⇔ FIPS 204 accepts with
     context ctx ⇔ Anthropic's ML_DSA.Verify accepts, for |sig| = 2420 and |ctx| ≤ 255.
   * `dfq44x2_returns_verdict{,_ctx}`: for every verdict b of FIPS 204 (equivalently of L7's AVerify), the
     deployed contract returns the word of b (rejections included).
   * `verifyIff44_full`: L5j's `VerifyIff44 pk key (fun _ => True)` is **not** derivable as stated (it has
     no `PermEnv`), so `dfq44x2_correct_full` is proved directly rather than through `dfq44x2_correct_of`. -/
import L5j.Headline
import L5h.CtxFull44
set_option autoImplicit false
set_option relaxedAutoImplicit false
set_option linter.deprecated false

namespace L14a
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Evm5 MLDSA.KS.Q
open MLDSA.KS.Host (Abi3 Abi4 SigAt verdict verdictC PermEnv keccakF)
open MLDSA.KS.Deploy (Codes Installed RunsCode ExtCodeOf Ctx Returns helperImg)
open MLDSA.KS.H44 (HostEnv44)
open MLDSA.KS.Helper (shakeH)
open L10 (CallModelD selfOf helperCallB_of_D)
open L5j (ExtSizeOf KeyReg44 deployed_env44 CtorCtx imgLit)

/-- **The two environment hypotheses of L5h's frame theorems, from the deployment of DFQ44X2.** -/
theorem deployed_full44 (key : Key) (C : Ctx) (helper : Nat) (D : CtorCtx C helper) (out : List Nat) (T : Nat)
    (hret : Returns C out [(T, imgLit)]) (W : Codes) (hW : Installed W C out [(T, imgLit)])
    (E : Env3) (xs : Nat → Nat) (hE : RunsCode E (W C.self)) (CM : CallModelD E W C.self helper)
    (hX : ExtCodeOf E W) (hXS : ExtSizeOf xs W)
    (hhash : E.codehash helper = C.codehash helper) (hcdz : ∀ i, E.cdsize ≤ i → E.toEnv.cd i = 0)
    (hH : W helper = helperImg)
    (hhuge : ∀ I, Helper.HugeLen I.length → E.toEnv.call helper I = some (Host.shakeK (I.map (· % 256))))
    (addr : Nat → Nat) (dir : Nat → List UInt8) (K : KeyReg44 E W key addr dir) :
    HostEnv44 E xs key shakeH C.self helper (C.codehash helper) C.self T (selfOf CM) addr dir ∧
      PermEnv E helper keccakF :=
  ⟨deployed_env44 key C helper D out T hret W hW E xs hE CM hX hXS hhash hH hhuge addr dir K,
    Helper.permEnv_of_codeB E helper _ (helperCallB_of_D E W C.self helper CM hH) hcdz⟩

/-- **DFQ44X2 is correct** (`verify(bytes,bytes32,bytes)`, empty context): the deployed contract returns the
    success word iff FIPS 204 ML-DSA-44.Verify accepts, iff Anthropic's ML_DSA.Verify accepts. No condition
    on SampleInBall (L5j's `hc` is gone); `hcdz` is new (calldata past its size reads zero). -/
theorem dfq44x2_correct_full (pk : Bytes) (key : Key)
    (hkey : ∃ a c, expandNoble .l44 (fips a c) pk = some key) (hpk : pk.length = 1312)
    (C : Ctx) (helper : Nat) (D : CtorCtx C helper) (out : List Nat) (T : Nat) (hret : Returns C out [(T, imgLit)])
    (W : Codes) (hW : Installed W C out [(T, imgLit)])
    (E : Env3) (xs : Nat → Nat) (hE : RunsCode E (W C.self)) (CM : CallModelD E W C.self helper)
    (hX : ExtCodeOf E W) (hXS : ExtSizeOf xs W)
    (hhash : E.codehash helper = C.codehash helper) (hcdz : ∀ i, E.cdsize ≤ i → E.toEnv.cd i = 0)
    (hH : W helper = helperImg)
    (hhuge : ∀ I, Helper.HugeLen I.length → E.toEnv.call helper I = some (Host.shakeK (I.map (· % 256))))
    (addr : Nat → Nat) (dir : Nat → List UInt8) (K : KeyReg44 E W key addr dir)
    (po so : Nat) (msg sig : Bytes) (A : Abi3 E po so sig.length)
    (hml : msg.length = 32) (hm : ∀ i, i < 32 → E.toEnv.cd (36 + i) = msg.getD i 0)
    (hs : SigAt E.toEnv.cd (4 + so + 32) sig) :
    (Ends5 E xs (.ret (verdict true)) ↔ FIPS204.Verdict .l44 pk msg sig [] true) ∧
    (Ends5 E xs (.ret (verdict true)) ↔ L7.AVerify .l44 pk msg sig [] = some true) := by
  obtain ⟨X, Y⟩ := deployed_full44 key C helper D out T hret W hW E xs hE CM hX hXS hhash hcdz hH hhuge addr dir K
  have I := H44.dfq44x2_verify_iff_fullH pk key hkey hpk E xs C.self helper (C.codehash helper) C.self T (selfOf CM)
    addr dir X Y po so msg sig A hml hm hs
  exact ⟨I, I.trans (L7.verdict_iff .l44 pk msg sig [] (Nat.zero_le _) true)⟩

/-- **The deployed DFQ44X2 returns the verdict of FIPS 204** (`verify(bytes,bytes32,bytes)`): for every b
    that FIPS 204 ML-DSA-44.Verify (some budget), equivalently Anthropic's ML_DSA.Verify, returns, the call
    returns `verdict b` (acceptance and rejection). -/
theorem dfq44x2_returns_verdict (pk : Bytes) (key : Key)
    (hkey : ∃ a c, expandNoble .l44 (fips a c) pk = some key) (hpk : pk.length = 1312)
    (C : Ctx) (helper : Nat) (D : CtorCtx C helper) (out : List Nat) (T : Nat) (hret : Returns C out [(T, imgLit)])
    (W : Codes) (hW : Installed W C out [(T, imgLit)])
    (E : Env3) (xs : Nat → Nat) (hE : RunsCode E (W C.self)) (CM : CallModelD E W C.self helper)
    (hX : ExtCodeOf E W) (hXS : ExtSizeOf xs W)
    (hhash : E.codehash helper = C.codehash helper) (hcdz : ∀ i, E.cdsize ≤ i → E.toEnv.cd i = 0)
    (hH : W helper = helperImg)
    (hhuge : ∀ I, Helper.HugeLen I.length → E.toEnv.call helper I = some (Host.shakeK (I.map (· % 256))))
    (addr : Nat → Nat) (dir : Nat → List UInt8) (K : KeyReg44 E W key addr dir)
    (po so : Nat) (msg sig : Bytes) (A : Abi3 E po so sig.length)
    (hml : msg.length = 32) (hm : ∀ i, i < 32 → E.toEnv.cd (36 + i) = msg.getD i 0)
    (hs : SigAt E.toEnv.cd (4 + so + 32) sig) (b : Bool) (hb : L7.AVerify .l44 pk msg sig [] = some b) :
    FIPS204.Verdict .l44 pk msg sig [] b ∧ Ends5 E xs (.ret (verdict b)) := by
  obtain ⟨X, Y⟩ := deployed_full44 key C helper D out T hret W hW E xs hE CM hX hXS hhash hcdz hH hhuge addr dir K
  have hv := (L7.verdict_iff .l44 pk msg sig [] (Nat.zero_le _) b).mpr hb
  exact ⟨hv, ends5_of E xs _ (H44.dfq44x2_verify_verdictH pk key hkey hpk E xs C.self helper (C.codehash helper)
    C.self T (selfOf CM) addr dir X Y po so msg sig A hml hm hs b hv)⟩

/-- **DFQ44X2 is correct on its context entry** `verify(bytes,bytes,bytes,bytes)`: the deployed contract
    returns the word 1 iff FIPS 204 ML-DSA-44.Verify with context ctx accepts, iff Anthropic's ML_DSA.Verify
    accepts, for a signature of 2420 bytes and a context of at most 255 bytes. -/
theorem dfq44x2_correct_ctx (pk : Bytes) (key : Key)
    (hkey : ∃ a c, expandNoble .l44 (fips a c) pk = some key) (hpk : pk.length = 1312)
    (C : Ctx) (helper : Nat) (D : CtorCtx C helper) (out : List Nat) (T : Nat) (hret : Returns C out [(T, imgLit)])
    (W : Codes) (hW : Installed W C out [(T, imgLit)])
    (E : Env3) (xs : Nat → Nat) (hE : RunsCode E (W C.self)) (CM : CallModelD E W C.self helper)
    (hX : ExtCodeOf E W) (hXS : ExtSizeOf xs W)
    (hhash : E.codehash helper = C.codehash helper) (hcdz : ∀ i, E.cdsize ≤ i → E.toEnv.cd i = 0)
    (hH : W helper = helperImg)
    (hhuge : ∀ I, Helper.HugeLen I.length → E.toEnv.call helper I = some (Host.shakeK (I.map (· % 256))))
    (addr : Nat → Nat) (dir : Nat → List UInt8) (K : KeyReg44 E W key addr dir)
    (po mo so co : Nat) (msg sig ctx : Bytes) (A : Abi4 E po mo so co msg.length sig.length ctx.length)
    (hsl : sig.length = 2420) (hcl : ctx.length ≤ 255)
    (hm : SigAt E.toEnv.cd (4 + mo + 32) msg) (hs : SigAt E.toEnv.cd (4 + so + 32) sig)
    (hc' : SigAt E.toEnv.cd (4 + co + 32) ctx) :
    (Ends5 E xs (.ret (wordBytes 1)) ↔ FIPS204.Verdict .l44 pk msg sig ctx true) ∧
    (Ends5 E xs (.ret (wordBytes 1)) ↔ L7.AVerify .l44 pk msg sig ctx = some true) := by
  obtain ⟨X, Y⟩ := deployed_full44 key C helper D out T hret W hW E xs hE CM hX hXS hhash hcdz hH hhuge addr dir K
  have I := H44.dfq44x2_verify_ctx_iff_fullH pk key hkey hpk E xs C.self helper (C.codehash helper) C.self T
    (selfOf CM) addr dir X Y po mo so co msg sig ctx A hsl hcl hm hs hc'
  exact ⟨I, I.trans (L7.verdict_iff .l44 pk msg sig ctx hcl true)⟩

/-- **The deployed DFQ44X2 returns the verdict of FIPS 204 on its context entry**: for every b that
    Anthropic's ML_DSA.Verify (equivalently FIPS 204) returns, the call returns `verdictC b` (the word 1 or 0). -/
theorem dfq44x2_returns_verdict_ctx (pk : Bytes) (key : Key)
    (hkey : ∃ a c, expandNoble .l44 (fips a c) pk = some key) (hpk : pk.length = 1312)
    (C : Ctx) (helper : Nat) (D : CtorCtx C helper) (out : List Nat) (T : Nat) (hret : Returns C out [(T, imgLit)])
    (W : Codes) (hW : Installed W C out [(T, imgLit)])
    (E : Env3) (xs : Nat → Nat) (hE : RunsCode E (W C.self)) (CM : CallModelD E W C.self helper)
    (hX : ExtCodeOf E W) (hXS : ExtSizeOf xs W)
    (hhash : E.codehash helper = C.codehash helper) (hcdz : ∀ i, E.cdsize ≤ i → E.toEnv.cd i = 0)
    (hH : W helper = helperImg)
    (hhuge : ∀ I, Helper.HugeLen I.length → E.toEnv.call helper I = some (Host.shakeK (I.map (· % 256))))
    (addr : Nat → Nat) (dir : Nat → List UInt8) (K : KeyReg44 E W key addr dir)
    (po mo so co : Nat) (msg sig ctx : Bytes) (A : Abi4 E po mo so co msg.length sig.length ctx.length)
    (hsl : sig.length = 2420) (hcl : ctx.length ≤ 255)
    (hm : SigAt E.toEnv.cd (4 + mo + 32) msg) (hs : SigAt E.toEnv.cd (4 + so + 32) sig)
    (hc' : SigAt E.toEnv.cd (4 + co + 32) ctx) (b : Bool) (hb : L7.AVerify .l44 pk msg sig ctx = some b) :
    FIPS204.Verdict .l44 pk msg sig ctx b ∧ Ends5 E xs (.ret (verdictC b)) := by
  obtain ⟨X, Y⟩ := deployed_full44 key C helper D out T hret W hW E xs hE CM hX hXS hhash hcdz hH hhuge addr dir K
  have hv := (L7.verdict_iff .l44 pk msg sig ctx hcl b).mpr hb
  exact ⟨hv, ends5_of E xs _ (H44.dfq44x2_verify_ctx_verdictH pk key hkey hpk E xs C.self helper (C.codehash helper)
    C.self T (selfOf CM) addr dir X Y po mo so co msg sig ctx A hsl hcl hm hs hc' b hv)⟩

end L14a
