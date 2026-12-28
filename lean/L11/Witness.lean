/- SPDX-License-Identifier: MIT
   L11: **closed joint non-vacuity witnesses of the headline theorems, `hkey` included.**

   L10 (`Headline/Witness.lean`) and L3c (`L3c/WitnessG.lean`) build, for every `pk` and `key` with
   `hkey : ∃ a c, expandNoble .l65 (fips a c) pk = some key`, one deployment, world, frame and calldata satisfying
   every other hypothesis of `L10.dfq65x2_correct(_ctx)` and `L3c.dfq65g{2,3}_correct_deployed(_ctx)` together.
   Here `hkey` and `hpk` are discharged in the kernel by `L11.hkey_pkLit` (ExpandA of the ACVP pk `pkLit` ends and
   returns the explicit `keyLit`), so the statements below have no hypothesis at all. The key contracts of the
   witness worlds are the code that the Lean generator of the slab contracts produces from `keyLit`
   (`Slab.slabCode keyLit 1 cc`, `KeyReg.code` / `KeyRegG.code`), followed by the directory and `tr` of `keyLit`.

   `*_fires`: the headline theorem applied to that witness, so the hypotheses are jointly accepted by the theorem
   itself (an equivalence between the success word of the deployed code and FIPS 204 / Anthropic on `pkLit`). -/
import L11.Key
import Headline.Witness
import L3c.WitnessG

set_option autoImplicit false
set_option relaxedAutoImplicit false
set_option linter.deprecated false

namespace L11
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Q MLDSA.KS.Deploy MLDSA.KS.Host
open MLDSA.KS.L4e (HugeG)
open MLDSA.KS.Host.M (shakeM)
open L10 (CallModelD)
open L3c (CtorCtxG CallModelG KeyRegG)

/-! DFQ65X2. -/

/-- **Every hypothesis of `L10.dfq65x2_correct` holds together**, `hkey` and `hpk` included. -/
theorem dfq65x2_correct_nonvacuous_closed :
    ∃ (pk : Bytes) (key : Key), (∃ a c, expandNoble .l65 (fips a c) pk = some key) ∧ pk.length = 1952 ∧
    ∃ (C : Ctx) (helper : Nat) (out : List Nat) (T : Nat) (W : Codes) (E : Env3) (addr : Nat → Nat)
      (dir : Nat → List UInt8) (po so : Nat) (msg sig : Bytes),
      CtorCtx C helper ∧ Returns C out [(T, imgLit)] ∧ Installed W C out [(T, imgLit)] ∧
      RunsCode E (W C.self) ∧ CallModelD E W C.self helper ∧ ExtCodeOf E W ∧
      E.codehash helper = C.codehash helper ∧ (∀ i, E.cdsize ≤ i → E.toEnv.cd i = 0) ∧
      W helper = helperImg ∧
      (∀ I, Helper.HugeLen I.length → E.toEnv.call helper I = some (Host.shakeK (I.map (· % 256)))) ∧
      KeyReg E W key addr dir ∧
      Host.Abi3 E po so sig.length ∧ msg.length = 32 ∧ (∀ i, i < 32 → E.toEnv.cd (36 + i) = msg.getD i 0) ∧
      Host.SigAt E.toEnv.cd (4 + so + 32) sig :=
  ⟨pkLit, keyLit, hkey_pkLit.1, hkey_pkLit.2, L10.dfq65x2_correct_nonvacuous pkLit keyLit hkey_pkLit.1⟩

/-- **Every hypothesis of `L10.dfq65x2_correct_ctx` holds together**, `hkey` and `hpk` included. -/
theorem dfq65x2_correct_ctx_nonvacuous_closed :
    ∃ (pk : Bytes) (key : Key), (∃ a c, expandNoble .l65 (fips a c) pk = some key) ∧ pk.length = 1952 ∧
    ∃ (C : Ctx) (helper : Nat) (out : List Nat) (T : Nat) (W : Codes) (E : Env3) (addr : Nat → Nat)
      (dir : Nat → List UInt8) (po mo so co : Nat) (msg sig ctx : Bytes),
      CtorCtx C helper ∧ Returns C out [(T, imgLit)] ∧ Installed W C out [(T, imgLit)] ∧
      RunsCode E (W C.self) ∧ CallModelD E W C.self helper ∧ ExtCodeOf E W ∧
      E.codehash helper = C.codehash helper ∧ (∀ i, E.cdsize ≤ i → E.toEnv.cd i = 0) ∧
      W helper = helperImg ∧
      (∀ I, Helper.HugeLen I.length → E.toEnv.call helper I = some (Host.shakeK (I.map (· % 256)))) ∧
      KeyReg E W key addr dir ∧
      Host.Abi4 E po mo so co msg.length sig.length ctx.length ∧ Host.SigAt E.toEnv.cd (4 + mo + 32) msg ∧
      Host.SigAt E.toEnv.cd (4 + so + 32) sig ∧ Host.SigAt E.toEnv.cd (4 + co + 32) ctx :=
  ⟨pkLit, keyLit, hkey_pkLit.1, hkey_pkLit.2, L10.dfq65x2_correct_ctx_nonvacuous pkLit keyLit hkey_pkLit.1⟩

/-- `L10.dfq65x2_correct` applied to the witness. -/
theorem dfq65x2_correct_fires :
    ∃ (E : Env3) (msg sig : Bytes),
      (Ends E (.ret (wordBytes OKW)) ↔ FIPS204.Verdict .l65 pkLit msg sig [] true) ∧
      (Ends E (.ret (wordBytes OKW)) ↔ L7.AVerify .l65 pkLit msg sig [] = some true) := by
  obtain ⟨C, helper, out, T, W, E, addr, dir, po, so, msg, sig, D, hret, hW, hE, CM, hX, hhash, hcdz, hH, hhuge, K,
    A, hml, hm, hs⟩ := L10.dfq65x2_correct_nonvacuous pkLit keyLit hkey_pkLit.1
  exact ⟨E, msg, sig, L10.dfq65x2_correct pkLit keyLit hkey_pkLit.1 hkey_pkLit.2 C helper D out T hret W hW E hE CM
    hX hhash hcdz hH hhuge addr dir K po so msg sig A hml hm hs⟩

/-- `L10.dfq65x2_correct_ctx` applied to the witness. -/
theorem dfq65x2_correct_ctx_fires :
    ∃ (E : Env3) (msg sig ctx : Bytes),
      (Ends E (.ret (wordBytes 1)) ↔ FIPS204.Verdict .l65 pkLit msg sig ctx true) ∧
      (Ends E (.ret (wordBytes 1)) ↔ L7.AVerify .l65 pkLit msg sig ctx = some true) := by
  obtain ⟨C, helper, out, T, W, E, addr, dir, po, mo, so, co, msg, sig, ctx, D, hret, hW, hE, CM, hX, hhash, hcdz,
    hH, hhuge, K, A, hm, hs, hc⟩ := L10.dfq65x2_correct_ctx_nonvacuous pkLit keyLit hkey_pkLit.1
  exact ⟨E, msg, sig, ctx, L10.dfq65x2_correct_ctx pkLit keyLit hkey_pkLit.1 hkey_pkLit.2 C helper D out T hret W hW
    E hE CM hX hhash hcdz hH hhuge addr dir K po mo so co msg sig ctx A hm hs hc⟩

/-! DFQ65G2 and DFQ65G3. -/

/-- **Every hypothesis of `L3c.dfq65g2_correct_deployed` holds together**, `hkey` and `hpk` included. -/
theorem dfq65g2_correct_deployed_nonvacuous_closed :
    ∃ (pk : Bytes) (key : Key), (∃ a c, expandNoble .l65 (fips a c) pk = some key) ∧ pk.length = 1952 ∧
    ∃ (C : Ctx) (out : List Nat) (made : List (Nat × List Nat)) (W : Codes) (E : Env3) (addr : Nat → Nat)
      (dir : Nat → List UInt8) (po so : Nat) (msg sig : Bytes),
      CtorCtxG C L3c.G2.initCode ∧ Returns C out made ∧ Installed W C out made ∧ RunsCode E (W C.self) ∧
      CallModelG E W C.self ∧ ExtCodeOf E W ∧ (∀ i, E.cdsize ≤ i → E.toEnv.cd i = 0) ∧
      (∀ J, HugeG J.length → E.toEnv.call C.self (wordBytes markG ++ J) = some (shakeM J)) ∧
      KeyRegG E W key addr dir ∧
      Abi3 E po so sig.length ∧ msg.length = 32 ∧ (∀ i, i < 32 → E.toEnv.cd (36 + i) = msg.getD i 0) ∧
      SigAt E.toEnv.cd (4 + so + 32) sig :=
  ⟨pkLit, keyLit, hkey_pkLit.1, hkey_pkLit.2, L3c.W.dfq65g2_correct_deployed_nonvacuous pkLit keyLit hkey_pkLit.1⟩

/-- **Every hypothesis of `L3c.dfq65g2_correct_deployed_ctx` holds together**, `hkey` and `hpk` included. -/
theorem dfq65g2_correct_deployed_ctx_nonvacuous_closed :
    ∃ (pk : Bytes) (key : Key), (∃ a c, expandNoble .l65 (fips a c) pk = some key) ∧ pk.length = 1952 ∧
    ∃ (C : Ctx) (out : List Nat) (made : List (Nat × List Nat)) (W : Codes) (E : Env3) (addr : Nat → Nat)
      (dir : Nat → List UInt8) (po mo so co : Nat) (msg sig ctx : Bytes),
      CtorCtxG C L3c.G2.initCode ∧ Returns C out made ∧ Installed W C out made ∧ RunsCode E (W C.self) ∧
      CallModelG E W C.self ∧ ExtCodeOf E W ∧ (∀ i, E.cdsize ≤ i → E.toEnv.cd i = 0) ∧
      (∀ J, HugeG J.length → E.toEnv.call C.self (wordBytes markG ++ J) = some (shakeM J)) ∧
      KeyRegG E W key addr dir ∧
      Abi4 E po mo so co msg.length sig.length ctx.length ∧ SigAt E.toEnv.cd (4 + mo + 32) msg ∧
      SigAt E.toEnv.cd (4 + so + 32) sig ∧ SigAt E.toEnv.cd (4 + co + 32) ctx :=
  ⟨pkLit, keyLit, hkey_pkLit.1, hkey_pkLit.2,
    L3c.W.dfq65g2_correct_deployed_ctx_nonvacuous pkLit keyLit hkey_pkLit.1⟩

/-- **Every hypothesis of `L3c.dfq65g3_correct_deployed` holds together**, `hkey` and `hpk` included. -/
theorem dfq65g3_correct_deployed_nonvacuous_closed :
    ∃ (pk : Bytes) (key : Key), (∃ a c, expandNoble .l65 (fips a c) pk = some key) ∧ pk.length = 1952 ∧
    ∃ (C : Ctx) (out : List Nat) (made : List (Nat × List Nat)) (W : Codes) (E : Env3) (addr : Nat → Nat)
      (dir : Nat → List UInt8) (po so : Nat) (msg sig : Bytes),
      CtorCtxG C L3c.G3.initCode ∧ Returns C out made ∧ Installed W C out made ∧ RunsCode E (W C.self) ∧
      CallModelG E W C.self ∧ ExtCodeOf E W ∧ (∀ i, E.cdsize ≤ i → E.toEnv.cd i = 0) ∧
      (∀ J, HugeG J.length → E.toEnv.call C.self (wordBytes markG ++ J) = some (shakeM J)) ∧
      KeyRegG E W key addr dir ∧
      Abi3 E po so sig.length ∧ msg.length = 32 ∧ (∀ i, i < 32 → E.toEnv.cd (36 + i) = msg.getD i 0) ∧
      SigAt E.toEnv.cd (4 + so + 32) sig :=
  ⟨pkLit, keyLit, hkey_pkLit.1, hkey_pkLit.2, L3c.W.dfq65g3_correct_deployed_nonvacuous pkLit keyLit hkey_pkLit.1⟩

/-- **Every hypothesis of `L3c.dfq65g3_correct_deployed_ctx` holds together**, `hkey` and `hpk` included. -/
theorem dfq65g3_correct_deployed_ctx_nonvacuous_closed :
    ∃ (pk : Bytes) (key : Key), (∃ a c, expandNoble .l65 (fips a c) pk = some key) ∧ pk.length = 1952 ∧
    ∃ (C : Ctx) (out : List Nat) (made : List (Nat × List Nat)) (W : Codes) (E : Env3) (addr : Nat → Nat)
      (dir : Nat → List UInt8) (po mo so co : Nat) (msg sig ctx : Bytes),
      CtorCtxG C L3c.G3.initCode ∧ Returns C out made ∧ Installed W C out made ∧ RunsCode E (W C.self) ∧
      CallModelG E W C.self ∧ ExtCodeOf E W ∧ (∀ i, E.cdsize ≤ i → E.toEnv.cd i = 0) ∧
      (∀ J, HugeG J.length → E.toEnv.call C.self (wordBytes markG ++ J) = some (shakeM J)) ∧
      KeyRegG E W key addr dir ∧
      Abi4 E po mo so co msg.length sig.length ctx.length ∧ SigAt E.toEnv.cd (4 + mo + 32) msg ∧
      SigAt E.toEnv.cd (4 + so + 32) sig ∧ SigAt E.toEnv.cd (4 + co + 32) ctx :=
  ⟨pkLit, keyLit, hkey_pkLit.1, hkey_pkLit.2,
    L3c.W.dfq65g3_correct_deployed_ctx_nonvacuous pkLit keyLit hkey_pkLit.1⟩

/-- `L3c.dfq65g2_correct_deployed` applied to the witness. -/
theorem dfq65g2_correct_deployed_fires :
    ∃ (E : Env3) (msg sig : Bytes),
      (Ends E (.ret (wordBytes OKW)) ↔ FIPS204.Verdict .l65 pkLit msg sig [] true) ∧
      (Ends E (.ret (wordBytes OKW)) ↔ L7.AVerify .l65 pkLit msg sig [] = some true) := by
  obtain ⟨C, out, made, W, E, addr, dir, po, so, msg, sig, D, hret, hW, hE, CM, hX, hcdz, hhuge, K, A, hml, hm, hs⟩ :=
    L3c.W.dfq65g2_correct_deployed_nonvacuous pkLit keyLit hkey_pkLit.1
  exact ⟨E, msg, sig, L3c.dfq65g2_correct_deployed pkLit keyLit hkey_pkLit.1 hkey_pkLit.2 C D out made hret W hW E hE
    CM hX hcdz hhuge addr dir K po so msg sig A hml hm hs⟩

/-- `L3c.dfq65g2_correct_deployed_ctx` applied to the witness. -/
theorem dfq65g2_correct_deployed_ctx_fires :
    ∃ (E : Env3) (msg sig ctx : Bytes),
      (Ends E (.ret (wordBytes 1)) ↔ FIPS204.Verdict .l65 pkLit msg sig ctx true) ∧
      (Ends E (.ret (wordBytes 1)) ↔ L7.AVerify .l65 pkLit msg sig ctx = some true) := by
  obtain ⟨C, out, made, W, E, addr, dir, po, mo, so, co, msg, sig, ctx, D, hret, hW, hE, CM, hX, hcdz, hhuge, K, A,
    hm, hs, hc⟩ := L3c.W.dfq65g2_correct_deployed_ctx_nonvacuous pkLit keyLit hkey_pkLit.1
  exact ⟨E, msg, sig, ctx, L3c.dfq65g2_correct_deployed_ctx pkLit keyLit hkey_pkLit.1 hkey_pkLit.2 C D out made hret
    W hW E hE CM hX hcdz hhuge addr dir K po mo so co msg sig ctx A hm hs hc⟩

/-- `L3c.dfq65g3_correct_deployed` applied to the witness. -/
theorem dfq65g3_correct_deployed_fires :
    ∃ (E : Env3) (msg sig : Bytes),
      (Ends E (.ret (wordBytes OKW)) ↔ FIPS204.Verdict .l65 pkLit msg sig [] true) ∧
      (Ends E (.ret (wordBytes OKW)) ↔ L7.AVerify .l65 pkLit msg sig [] = some true) := by
  obtain ⟨C, out, made, W, E, addr, dir, po, so, msg, sig, D, hret, hW, hE, CM, hX, hcdz, hhuge, K, A, hml, hm, hs⟩ :=
    L3c.W.dfq65g3_correct_deployed_nonvacuous pkLit keyLit hkey_pkLit.1
  exact ⟨E, msg, sig, L3c.dfq65g3_correct_deployed pkLit keyLit hkey_pkLit.1 hkey_pkLit.2 C D out made hret W hW E hE
    CM hX hcdz hhuge addr dir K po so msg sig A hml hm hs⟩

/-- `L3c.dfq65g3_correct_deployed_ctx` applied to the witness. -/
theorem dfq65g3_correct_deployed_ctx_fires :
    ∃ (E : Env3) (msg sig ctx : Bytes),
      (Ends E (.ret (wordBytes 1)) ↔ FIPS204.Verdict .l65 pkLit msg sig ctx true) ∧
      (Ends E (.ret (wordBytes 1)) ↔ L7.AVerify .l65 pkLit msg sig ctx = some true) := by
  obtain ⟨C, out, made, W, E, addr, dir, po, mo, so, co, msg, sig, ctx, D, hret, hW, hE, CM, hX, hcdz, hhuge, K, A,
    hm, hs, hc⟩ := L3c.W.dfq65g3_correct_deployed_ctx_nonvacuous pkLit keyLit hkey_pkLit.1
  exact ⟨E, msg, sig, ctx, L3c.dfq65g3_correct_deployed_ctx pkLit keyLit hkey_pkLit.1 hkey_pkLit.2 C D out made hret
    W hW E hE CM hX hcdz hhuge addr dir K po mo so co msg sig ctx A hm hs hc⟩

end L11
