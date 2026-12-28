/- SPDX-License-Identifier: MIT
   L14c: the headline theorems of DFQ87X2 (ML-DSA-87) **without L5k's one-block side condition**, from the
   deployment (as L14a/Headline.lean for DFQ44X2).

   * `hostCode87X_of_rt`: the extra code regions of the host (`HostCode87X`, the refill of the challenge, the
     sponge and the ABI checks of the dispatcher) in the deployed runtime.
   * `deployed_full87`: `HostEnv87 … shakeH …` (L14b's `deployed_env87`), `HostCode87X` and
     `PermEnv … keccakF`, the latter from the code of the deployed helper (`Helper.permEnv_of_codeB` on L10's
     `helperCallB_of_D`) and `hcdz` (calldata reads zero past CALLDATASIZE).
   * **`dfq87x2_correct_full`**: `verify(bytes,bytes32,bytes)` returns the success word ⇔ FIPS 204 accepts
     ⇔ Anthropic's ML_DSA.Verify accepts (L7) — no `hc`.
   * `dfq87x2_returns_verdict`: for every verdict b of FIPS 204 (equivalently of L7's AVerify), the deployed
     contract returns the word of b (rejections included).
   * **`dfq87x2_correct_ctx`**: `verify(bytes,bytes,bytes,bytes)` returns the word 1 ⇔ FIPS 204 accepts with
     context ctx ⇔ Anthropic's ML_DSA.Verify accepts, for |sig| = 4627 and |ctx| ≤ 255;
     `dfq87x2_returns_verdict_ctx`: the same for every verdict. -/
import L14b.Headline87
import L14c.Full87
import L14c.CtxFull87
import L14c.RtRegX87
set_option autoImplicit false
set_option relaxedAutoImplicit false
set_option linter.deprecated false

namespace L14c
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Evm5 MLDSA.KS.Q
open MLDSA.KS.Host (Abi3 Abi4 SigAt verdict verdictC PermEnv keccakF)
open MLDSA.KS.Deploy (Codes Installed RunsCode ExtCodeOf Ctx Returns helperImg JdOK)
open MLDSA.KS.H87 (HostEnv87 HostCode87X)
open MLDSA.KS.Helper (shakeH)
open L10 (CallModelD selfOf helperCallB_of_D)
open L5j (ExtSizeOf)
open L14b (CtorCtx imgLit KeyReg87 deployed_env87 rtOut regC jdC deploy_returns)

/-- **The extra code regions of the host of DFQ87X2 in the deployed runtime.** -/
theorem hostCode87X_of_rt (F : Env3) (h s hs T : Nat) (hc : ∀ p, F.toEnv.code p = (rtOut h s hs T).getD p 0)
    (hj : JdOK F) : HostCode87X F where
  k := regC F h s hs T hc rk_hK
  v := regC F h s hs T hc rk_hV
  h := regC F h s hs T hc rk_hH
  i := regC F h s hs T hc rk_hI
  j := regC F h s hs T hc rk_hJ
  m := regC F h s hs T hc rk_hM
  n := regC F h s hs T hc rk_hN
  r := regC F h s hs T hc rk_hR
  p := regC F h s hs T hc rk_hP
  g := regC F h s hs T hc rk_hG
  w := regC F h s hs T hc rk_hW
  q := regC F h s hs T hc rk_hQ
  jd := jdC F h s hs T hc hj _ jdx_rt

/-- **The three environment hypotheses of L14c's frame theorems, from the deployment of DFQ87X2.** -/
theorem deployed_full87 (key : Key) (C : Ctx) (helper : Nat) (D : CtorCtx C helper) (out : List Nat) (T : Nat)
    (hret : Returns C out [(T, imgLit)]) (W : Codes) (hW : Installed W C out [(T, imgLit)])
    (E : Env3) (xs : Nat → Nat) (hE : RunsCode E (W C.self)) (CM : CallModelD E W C.self helper)
    (hX : ExtCodeOf E W) (hXS : ExtSizeOf xs W)
    (hhash : E.codehash helper = C.codehash helper) (hcdz : ∀ i, E.cdsize ≤ i → E.toEnv.cd i = 0)
    (hH : W helper = helperImg)
    (hhuge : ∀ I, Helper.HugeLen I.length → E.toEnv.call helper I = some (Host.shakeK (I.map (· % 256))))
    (addr : Nat → Nat) (dir : Nat → List UInt8) (K : KeyReg87 E W key addr dir) :
    HostEnv87 E xs key shakeH C.self helper (C.codehash helper) C.self T (selfOf CM) addr dir ∧
      HostCode87X E ∧ PermEnv E helper keccakF := by
  refine ⟨deployed_env87 key C helper D out T hret W hW E xs hE CM hX hXS hhash hH hhuge addr dir K, ?_,
    Helper.permEnv_of_codeB E helper _ (helperCallB_of_D E W C.self helper CM hH) hcdz⟩
  obtain ⟨T', hT0, hT', hm', hout⟩ := deploy_returns C helper D out _ hret
  have hTT : T = T' := congrArg (fun l => (l.headD (0, [])).1) hm'
  subst hTT
  have hWs : W C.self = rtOut helper C.self (C.codehash helper) T := by rw [hW.self, hout]
  exact hostCode87X_of_rt E helper C.self (C.codehash helper) T (fun p => by rw [hE.code p, hWs]) hE.jd

/-- **DFQ87X2 is correct** (`verify(bytes,bytes32,bytes)`, empty context): the deployed contract returns the
    success word iff FIPS 204 ML-DSA-87.Verify accepts, iff Anthropic's ML_DSA.Verify accepts. No condition
    on SampleInBall (L14b's `hc` is gone); `hcdz` is new (calldata past its size reads zero), as in L14a. -/
theorem dfq87x2_correct_full (pk : Bytes) (key : Key)
    (hkey : ∃ a c, expandNoble .l87 (fips a c) pk = some key) (hpk : pk.length = 2592)
    (C : Ctx) (helper : Nat) (D : CtorCtx C helper) (out : List Nat) (T : Nat) (hret : Returns C out [(T, imgLit)])
    (W : Codes) (hW : Installed W C out [(T, imgLit)])
    (E : Env3) (xs : Nat → Nat) (hE : RunsCode E (W C.self)) (CM : CallModelD E W C.self helper)
    (hX : ExtCodeOf E W) (hXS : ExtSizeOf xs W)
    (hhash : E.codehash helper = C.codehash helper) (hcdz : ∀ i, E.cdsize ≤ i → E.toEnv.cd i = 0)
    (hH : W helper = helperImg)
    (hhuge : ∀ I, Helper.HugeLen I.length → E.toEnv.call helper I = some (Host.shakeK (I.map (· % 256))))
    (addr : Nat → Nat) (dir : Nat → List UInt8) (K : KeyReg87 E W key addr dir)
    (po so : Nat) (msg sig : Bytes) (A : Abi3 E po so sig.length)
    (hml : msg.length = 32) (hm : ∀ i, i < 32 → E.toEnv.cd (36 + i) = msg.getD i 0)
    (hs : SigAt E.toEnv.cd (4 + so + 32) sig) :
    (Ends5 E xs (.ret (verdict true)) ↔ FIPS204.Verdict .l87 pk msg sig [] true) ∧
    (Ends5 E xs (.ret (verdict true)) ↔ L7.AVerify .l87 pk msg sig [] = some true) := by
  obtain ⟨X, XC, Y⟩ := deployed_full87 key C helper D out T hret W hW E xs hE CM hX hXS hhash hcdz hH hhuge addr dir K
  have I := H87.dfq87x2_verify_iff_fullH pk key hkey hpk E xs C.self helper (C.codehash helper) C.self T (selfOf CM)
    addr dir X XC Y po so msg sig A hml hm hs
  exact ⟨I, I.trans (L7.verdict_iff .l87 pk msg sig [] (Nat.zero_le _) true)⟩

/-- **The deployed DFQ87X2 returns the verdict of FIPS 204** (`verify(bytes,bytes32,bytes)`): for every b
    that Anthropic's ML_DSA.Verify (equivalently FIPS 204 ML-DSA-87.Verify at some budget) returns, the call
    returns `verdict b` (acceptance and rejection). -/
theorem dfq87x2_returns_verdict (pk : Bytes) (key : Key)
    (hkey : ∃ a c, expandNoble .l87 (fips a c) pk = some key) (hpk : pk.length = 2592)
    (C : Ctx) (helper : Nat) (D : CtorCtx C helper) (out : List Nat) (T : Nat) (hret : Returns C out [(T, imgLit)])
    (W : Codes) (hW : Installed W C out [(T, imgLit)])
    (E : Env3) (xs : Nat → Nat) (hE : RunsCode E (W C.self)) (CM : CallModelD E W C.self helper)
    (hX : ExtCodeOf E W) (hXS : ExtSizeOf xs W)
    (hhash : E.codehash helper = C.codehash helper) (hcdz : ∀ i, E.cdsize ≤ i → E.toEnv.cd i = 0)
    (hH : W helper = helperImg)
    (hhuge : ∀ I, Helper.HugeLen I.length → E.toEnv.call helper I = some (Host.shakeK (I.map (· % 256))))
    (addr : Nat → Nat) (dir : Nat → List UInt8) (K : KeyReg87 E W key addr dir)
    (po so : Nat) (msg sig : Bytes) (A : Abi3 E po so sig.length)
    (hml : msg.length = 32) (hm : ∀ i, i < 32 → E.toEnv.cd (36 + i) = msg.getD i 0)
    (hs : SigAt E.toEnv.cd (4 + so + 32) sig) (b : Bool) (hb : L7.AVerify .l87 pk msg sig [] = some b) :
    FIPS204.Verdict .l87 pk msg sig [] b ∧ Ends5 E xs (.ret (verdict b)) := by
  obtain ⟨X, XC, Y⟩ := deployed_full87 key C helper D out T hret W hW E xs hE CM hX hXS hhash hcdz hH hhuge addr dir K
  have hv := (L7.verdict_iff .l87 pk msg sig [] (Nat.zero_le _) b).mpr hb
  exact ⟨hv, ends5_of E xs _ (H87.dfq87x2_verify_verdictH pk key hkey hpk E xs C.self helper (C.codehash helper)
    C.self T (selfOf CM) addr dir X XC Y po so msg sig A hml hm hs b hv)⟩

/-- **DFQ87X2 is correct on its context entry** `verify(bytes,bytes,bytes,bytes)`: the deployed contract
    returns the word 1 iff FIPS 204 ML-DSA-87.Verify with context ctx accepts, iff Anthropic's ML_DSA.Verify
    accepts, for a signature of 4627 bytes and a context of at most 255 bytes. -/
theorem dfq87x2_correct_ctx (pk : Bytes) (key : Key)
    (hkey : ∃ a c, expandNoble .l87 (fips a c) pk = some key) (hpk : pk.length = 2592)
    (C : Ctx) (helper : Nat) (D : CtorCtx C helper) (out : List Nat) (T : Nat) (hret : Returns C out [(T, imgLit)])
    (W : Codes) (hW : Installed W C out [(T, imgLit)])
    (E : Env3) (xs : Nat → Nat) (hE : RunsCode E (W C.self)) (CM : CallModelD E W C.self helper)
    (hX : ExtCodeOf E W) (hXS : ExtSizeOf xs W)
    (hhash : E.codehash helper = C.codehash helper) (hcdz : ∀ i, E.cdsize ≤ i → E.toEnv.cd i = 0)
    (hH : W helper = helperImg)
    (hhuge : ∀ I, Helper.HugeLen I.length → E.toEnv.call helper I = some (Host.shakeK (I.map (· % 256))))
    (addr : Nat → Nat) (dir : Nat → List UInt8) (K : KeyReg87 E W key addr dir)
    (po mo so co : Nat) (msg sig ctx : Bytes) (A : Abi4 E po mo so co msg.length sig.length ctx.length)
    (hsl : sig.length = 4627) (hcl : ctx.length ≤ 255)
    (hm : SigAt E.toEnv.cd (4 + mo + 32) msg) (hs : SigAt E.toEnv.cd (4 + so + 32) sig)
    (hc' : SigAt E.toEnv.cd (4 + co + 32) ctx) :
    (Ends5 E xs (.ret (wordBytes 1)) ↔ FIPS204.Verdict .l87 pk msg sig ctx true) ∧
    (Ends5 E xs (.ret (wordBytes 1)) ↔ L7.AVerify .l87 pk msg sig ctx = some true) := by
  obtain ⟨X, XC, Y⟩ := deployed_full87 key C helper D out T hret W hW E xs hE CM hX hXS hhash hcdz hH hhuge addr dir K
  have I := H87.dfq87x2_verify_ctx_iff_fullH pk key hkey hpk E xs C.self helper (C.codehash helper) C.self T
    (selfOf CM) addr dir X XC Y po mo so co msg sig ctx A hsl hcl hm hs hc'
  exact ⟨I, I.trans (L7.verdict_iff .l87 pk msg sig ctx hcl true)⟩

/-- **The deployed DFQ87X2 returns the verdict of FIPS 204 on its context entry**: for every b that
    Anthropic's ML_DSA.Verify (equivalently FIPS 204) returns, the call returns `verdictC b` (the word 1 or 0). -/
theorem dfq87x2_returns_verdict_ctx (pk : Bytes) (key : Key)
    (hkey : ∃ a c, expandNoble .l87 (fips a c) pk = some key) (hpk : pk.length = 2592)
    (C : Ctx) (helper : Nat) (D : CtorCtx C helper) (out : List Nat) (T : Nat) (hret : Returns C out [(T, imgLit)])
    (W : Codes) (hW : Installed W C out [(T, imgLit)])
    (E : Env3) (xs : Nat → Nat) (hE : RunsCode E (W C.self)) (CM : CallModelD E W C.self helper)
    (hX : ExtCodeOf E W) (hXS : ExtSizeOf xs W)
    (hhash : E.codehash helper = C.codehash helper) (hcdz : ∀ i, E.cdsize ≤ i → E.toEnv.cd i = 0)
    (hH : W helper = helperImg)
    (hhuge : ∀ I, Helper.HugeLen I.length → E.toEnv.call helper I = some (Host.shakeK (I.map (· % 256))))
    (addr : Nat → Nat) (dir : Nat → List UInt8) (K : KeyReg87 E W key addr dir)
    (po mo so co : Nat) (msg sig ctx : Bytes) (A : Abi4 E po mo so co msg.length sig.length ctx.length)
    (hsl : sig.length = 4627) (hcl : ctx.length ≤ 255)
    (hm : SigAt E.toEnv.cd (4 + mo + 32) msg) (hs : SigAt E.toEnv.cd (4 + so + 32) sig)
    (hc' : SigAt E.toEnv.cd (4 + co + 32) ctx) (b : Bool) (hb : L7.AVerify .l87 pk msg sig ctx = some b) :
    FIPS204.Verdict .l87 pk msg sig ctx b ∧ Ends5 E xs (.ret (verdictC b)) := by
  obtain ⟨X, XC, Y⟩ := deployed_full87 key C helper D out T hret W hW E xs hE CM hX hXS hhash hcdz hH hhuge addr dir K
  have hv := (L7.verdict_iff .l87 pk msg sig ctx hcl b).mpr hb
  exact ⟨hv, ends5_of E xs _ (H87.dfq87x2_verify_ctx_verdictH pk key hkey hpk E xs C.self helper (C.codehash helper)
    C.self T (selfOf CM) addr dir X XC Y po mo so co msg sig ctx A hsl hcl hm hs hc' b hv)⟩

end L14c
