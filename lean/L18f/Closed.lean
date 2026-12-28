/- SPDX-License-Identifier: MIT
   L18f: **the closed headlines of DFQ87G3** (ML-DSA-87, Bogota, EIP-8024): no hypothesis on the code.

   * `verifyIff87G3` / `verifyIff87G3Ctx`: L18c's verify theorems `VerifyIff87G G3.TOP G3.N G3.ps pk key (fun _ => True)`
     and `VerifyIff87GCtx …` for every `pk`, `key` with `hkey`, `hpk`: in every frame with L18c's environment
     `Env87G`, the corrected host environment (`hostEnvS_env`), the permutation (`permEnv_env`), the forward kernel
     (`fwdSpec87G3`, `fwdRaw87G3`) are derived, and L18b's / L18e's proofs on `HostEnv87G3S` (L18f/B, L18f/E) apply.
   * `dfq87g3_correct_closed` / `dfq87g3_correct_ctx_closed`: L18c's `dfq87g3_correct_of` / `_ctx_of` instantiated:
     deployed contract returns the success word (resp. the word 1) ⇔ `FIPS204.Verdict .l87 pk msg sig ctx true`
     ⇔ `L7.AVerify .l87 pk msg sig ctx = some true`. Hypotheses: deployment (`CtorCtxG`, `Returns`, `Installed`),
     world (`RunsCode`, `CallModelG`, `ExtCodeOf`, `ExtSizeOf`), key registration (`KeyReg87G`, `hkey`, `hpk`),
     calldata (ABI, `hcdz`).
   * `dfq87g3_correct_sel_closed`: from the selector 0x024ad318 alone (4 ≤ CALLDATASIZE < 2^64).
   * `dfq87g3_closed_sides`: the contract returns FIPS's verdict word whenever FIPS 204 has a verdict; it does not
     halt when the hints and the response pass and no n-block tape of the helper supplies the 60 draws (then FIPS 204
     has no accepting run either, by the iff). This is the only case where it does not return.
   * `dfq87g3_correct_world` / `dfq87g3_correct_ctx_world`: L15's world model (L18c's `_world_of`).
   * The same as `…_final1`-style statements for DFQ87G2 are **not** given: L18b's host theory is for the DFQ87G3
     host bytes (the DFQ87G2 host differs: 1379 vs 1373 instructions, other offsets). -/
import L18f.Env
import L18f.E.Spec
import L18c.World

set_option autoImplicit false
set_option relaxedAutoImplicit false
set_option linter.deprecated false

namespace L18f
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Evm5 MLDSA.KS.Q
open MLDSA.KS.Host (Abi3 Abi4 SigAt verdict verdictC keccakF tapeN cdBytes)
open MLDSA.KS.Deploy (Codes Installed RunsCode ExtCodeOf Ctx Returns codeOf)
open L5j (ExtSizeOf)
open L3c (CallModelG CtorCtxG selfOfG)
open L18c (Env87G VerifyIff87G VerifyIff87GCtx KeyReg87G KeyReg87GW)
open L15 (Ext World topG Deployed CodeKept WRet WOut)
open L16d.H (hOf)

/-- **The verify theorem of the deployed DFQ87G3** (`verify(bytes,bytes32,bytes)`, no side condition). -/
theorem verifyIff87G3 (pk : Bytes) (key : Key) (hkey : ∃ a c, expandNoble .l87 (fips a c) pk = some key)
    (hpk : pk.length = 2592) : VerifyIff87G L18c.G3.TOP L18c.G3.N L18c.G3.ps pk key (fun _ => True) :=
  fun E xs _ s addr dir V po so msg sig A hml hm hs _ =>
    L18f.E.dfq87g3_verify_iff_fullRS KC87 fwdSpec87G3 fwdRaw87G3 pk key hkey hpk E xs s s s s (selfOfG V.cm) addr dir
      (hostEnvS_env V) (permEnv_env V) po so msg sig A hml hm hs

/-- **The verify theorem of the context entry of the deployed DFQ87G3** (`verify(bytes,bytes,bytes,bytes)`). -/
theorem verifyIff87G3Ctx (pk : Bytes) (key : Key) (hkey : ∃ a c, expandNoble .l87 (fips a c) pk = some key)
    (hpk : pk.length = 2592) : VerifyIff87GCtx L18c.G3.TOP L18c.G3.N L18c.G3.ps pk key :=
  fun E xs _ s addr dir V po mo so co msg sig ctx A hsl hcl hm hs hc =>
    L18f.E.dfq87g3_verify_iff_fullR_ctxS KC87 fwdSpec87G3 fwdRaw87G3 pk key hkey hpk E xs s s s s (selfOfG V.cm) addr
      dir (hostEnvS_env V) (permEnv_env V) po mo so co msg sig ctx A hsl hcl hm hs hc

/-- **DFQ87G3 is correct** (`verify(bytes,bytes32,bytes)`, closed): the deployed contract returns the success word
    ⇔ FIPS 204 ML-DSA-87.Verify accepts ⇔ Anthropic's ML_DSA.Verify accepts (empty context, 32-byte message). -/
theorem dfq87g3_correct_closed (pk : Bytes) (key : Key) (hkey : ∃ a c, expandNoble .l87 (fips a c) pk = some key)
    (hpk : pk.length = 2592)
    (C : Ctx) (D : CtorCtxG C L18c.G3.initCode) (out : List Nat) (made : List (Nat × List Nat))
    (hret : Returns C out made) (W : Codes) (hW : Installed W C out made)
    (E : Env3) (xs : Nat → Nat) (hE : RunsCode E (W C.self)) (CM : CallModelG E W C.self)
    (hX : ExtCodeOf E W) (hXS : ExtSizeOf xs W)
    (addr : Nat → Nat) (dir : Nat → List UInt8) (K : KeyReg87G E W key addr dir)
    (po so : Nat) (msg sig : Bytes) (A : Abi3 E po so sig.length)
    (hml : msg.length = 32) (hm : ∀ i, i < 32 → E.toEnv.cd (36 + i) = msg.getD i 0)
    (hs : SigAt E.toEnv.cd (4 + so + 32) sig) (hcdz : ∀ i, E.cdsize ≤ i → E.toEnv.cd i = 0) :
    (Ends5 E xs (.ret (verdict true)) ↔ FIPS204.Verdict .l87 pk msg sig [] true) ∧
    (Ends5 E xs (.ret (verdict true)) ↔ L7.AVerify .l87 pk msg sig [] = some true) :=
  L18c.dfq87g3_correct_of pk key (fun _ => True) (verifyIff87G3 pk key hkey hpk) C D out made hret W hW E xs hE CM
    hX hXS addr dir K po so msg sig A hml hm hs hcdz trivial

/-- **DFQ87G3 is correct, context entry** (`verify(bytes,bytes,bytes,bytes)`, closed): the word 1 ⇔ FIPS 204
    (with context) ⇔ Anthropic's ML_DSA.Verify, for |sig| = 4627, |ctx| ≤ 255, every message length. -/
theorem dfq87g3_correct_ctx_closed (pk : Bytes) (key : Key)
    (hkey : ∃ a c, expandNoble .l87 (fips a c) pk = some key) (hpk : pk.length = 2592)
    (C : Ctx) (D : CtorCtxG C L18c.G3.initCode) (out : List Nat) (made : List (Nat × List Nat))
    (hret : Returns C out made) (W : Codes) (hW : Installed W C out made)
    (E : Env3) (xs : Nat → Nat) (hE : RunsCode E (W C.self)) (CM : CallModelG E W C.self)
    (hX : ExtCodeOf E W) (hXS : ExtSizeOf xs W)
    (addr : Nat → Nat) (dir : Nat → List UInt8) (K : KeyReg87G E W key addr dir)
    (po mo so co : Nat) (msg sig ctx : Bytes) (A : Abi4 E po mo so co msg.length sig.length ctx.length)
    (hsl : sig.length = 4627) (hcl : ctx.length ≤ 255)
    (hm : SigAt E.toEnv.cd (4 + mo + 32) msg) (hs : SigAt E.toEnv.cd (4 + so + 32) sig)
    (hc' : SigAt E.toEnv.cd (4 + co + 32) ctx) (hcdz : ∀ i, E.cdsize ≤ i → E.toEnv.cd i = 0) :
    (Ends5 E xs (.ret (wordBytes 1)) ↔ FIPS204.Verdict .l87 pk msg sig ctx true) ∧
    (Ends5 E xs (.ret (wordBytes 1)) ↔ L7.AVerify .l87 pk msg sig ctx = some true) :=
  L18c.dfq87g3_correct_ctx_of pk key (verifyIff87G3Ctx pk key hkey hpk) C D out made hret W hW E xs hE CM hX hXS
    addr dir K po mo so co msg sig ctx A hsl hcl hm hs hc' hcdz

/-- **DFQ87G3 from the selector alone** (closed): for a call whose selector is 0x024ad318 and whose calldata has
    between 4 and 2^64 bytes, the contract returns the success word iff the calldata is the ABI encoding of an empty
    key, a 32-byte message and a 4,627-byte signature which FIPS 204 (resp. Anthropic's ML_DSA.Verify) accepts. -/
theorem dfq87g3_correct_sel_closed (pk : Bytes) (key : Key)
    (hkey : ∃ a c, expandNoble .l87 (fips a c) pk = some key) (hpk : pk.length = 2592)
    (C : Ctx) (D : CtorCtxG C L18c.G3.initCode) (out : List Nat) (made : List (Nat × List Nat))
    (hret : Returns C out made) (W : Codes) (hW : Installed W C out made)
    (E : Env3) (xs : Nat → Nat) (hE : RunsCode E (W C.self)) (CM : CallModelG E W C.self)
    (hX : ExtCodeOf E W) (hXS : ExtSizeOf xs W)
    (addr : Nat → Nat) (dir : Nat → List UInt8) (K : KeyReg87G E W key addr dir)
    (hcdz : ∀ i, E.cdsize ≤ i → E.toEnv.cd i = 0)
    (hsel : Dec.selector E.toEnv.cd = 0x24ad318) (h4 : 4 ≤ E.cdsize) (hsz : E.cdsize < 2^64) :
    (Ends5 E xs (.ret (verdict true)) ↔ ∃ po so, Abi3 E po so 4627 ∧
      FIPS204.Verdict .l87 pk (cdBytes E 36 32) (cdBytes E (4 + so + 32) 4627) [] true) ∧
    (Ends5 E xs (.ret (verdict true)) ↔ ∃ po so, Abi3 E po so 4627 ∧
      L7.AVerify .l87 pk (cdBytes E 36 32) (cdBytes E (4 + so + 32) 4627) [] = some true) := by
  have V := L18c.deployed_env87g3 key C D out made hret W hW E xs hE CM hX hXS addr dir K hcdz
  have I := L18f.E.dfq87g3_verify_iff_fullR_selS KC87 fwdSpec87G3 fwdRaw87G3 pk key hkey hpk E xs C.self C.self C.self
    C.self (selfOfG V.cm) addr dir (hostEnvS_env V) (permEnv_env V) hsel h4 hsz
  refine ⟨I, I.trans ?_⟩
  constructor
  · rintro ⟨po, so, A, h⟩
    exact ⟨po, so, A, (L7.verdict_iff .l87 pk _ _ [] (Nat.zero_le _) true).mp h⟩
  · rintro ⟨po, so, A, h⟩
    exact ⟨po, so, A, (L7.verdict_iff .l87 pk _ _ [] (Nat.zero_le _) true).mpr h⟩

/-- **What the deployed DFQ87G3 does on every input of `verify(bytes,bytes32,bytes)`** (closed), in the frame of
    `dfq87g3_correct_closed`:
    1. whenever FIPS 204 has a verdict b, the run from byte 0 returns the verdict word of b (`RunEnd5`; Evm5 is
       deterministic, so this is the only halting result);
    2. the success word ⇔ FIPS 204 accepts;
    3. the only non-returning case: a 4,627-byte signature whose hints and response pass and whose challenge is
       supplied by no n-block tape `tapeN (hOf hS) keccakF n c̃` (the helper's SHAKE256 output extended by the raw
       permutation): then the frame does not halt (`NoHalt5`), and by 2. FIPS 204 does not accept. -/
theorem dfq87g3_closed_sides (pk : Bytes) (key : Key) (hkey : ∃ a c, expandNoble .l87 (fips a c) pk = some key)
    (hpk : pk.length = 2592)
    (C : Ctx) (D : CtorCtxG C L18c.G3.initCode) (out : List Nat) (made : List (Nat × List Nat))
    (hret : Returns C out made) (W : Codes) (hW : Installed W C out made)
    (E : Env3) (xs : Nat → Nat) (hE : RunsCode E (W C.self)) (CM : CallModelG E W C.self)
    (hX : ExtCodeOf E W) (hXS : ExtSizeOf xs W)
    (addr : Nat → Nat) (dir : Nat → List UInt8) (K : KeyReg87G E W key addr dir)
    (po so : Nat) (msg sig : Bytes) (A : Abi3 E po so sig.length)
    (hml : msg.length = 32) (hm : ∀ i, i < 32 → E.toEnv.cd (36 + i) = msg.getD i 0)
    (hs : SigAt E.toEnv.cd (4 + so + 32) sig) (hcdz : ∀ i, E.cdsize ≤ i → E.toEnv.cd i = 0) :
    (∀ b, FIPS204.Verdict .l87 pk msg sig [] b → RunEnd5 E xs ⟨0, [], fun _ => 0, 0⟩ [] (.ret (verdict b))) ∧
    (Ends5 E xs (.ret (verdict true)) ↔ FIPS204.Verdict .l87 pk msg sig [] true) ∧
    (sig.length = 4627 → ∀ hr, hintsNoble .l87 (indices .l87 sig) (counts .l87 sig) = some hr →
      goodN .l87 (fields .l87 sig) = true →
      (∀ n c, sampleNoble .l87 (MLDSA.KS.Rec.sgnOf (tapeN (hOf L16i.hS) keccakF n ((sig.take 64).map UInt8.toNat)))
        ((tapeN (hOf L16i.hS) keccakF n ((sig.take 64).map UInt8.toNat)).drop 8) ≠ some c) →
      MLDSA.KS.H44.NoHalt5 E xs ⟨0, [], fun _ => 0, 0⟩ []) := by
  have V := L18c.deployed_env87g3 key C D out made hret W hW E xs hE CM hX hXS addr dir K hcdz
  have X := hostEnvS_env V
  refine ⟨fun b hb => L18f.E.dfq87g3_verify_verdict_fullRS KC87 fwdSpec87G3 fwdRaw87G3 pk key hkey hpk E xs C.self C.self
      C.self C.self (selfOfG V.cm) addr dir X (permEnv_env V) po so msg sig A hml hm hs b hb,
    (dfq87g3_correct_closed pk key hkey hpk C D out made hret W hW E xs hE CM hX hXS addr dir K po so msg sig A hml
      hm hs hcdz).1, ?_⟩
  intro hl hr hn hg hnv
  exact L18f.B.verify3_div87GS KC87 fwdSpec87G3 key L16i.hS E xs C.self C.self C.self C.self (selfOfG V.cm) addr dir X
    keccakF (L18f.E.refillSpec87G_ofS KC87 fwdRaw87G3 key L16i.hS E xs C.self C.self C.self C.self (selfOfG V.cm) addr dir
      X keccakF (permEnv_env V)) po so msg sig A hml hm hs hl hr hn hg hnv

/-! L15's world model. -/

/-- **DFQ87G3 in the world model** (closed): the contract created in world w0 by a transaction carrying the
    artifact's init code, called in a later world w2 with no code change and the key registered: a bounded
    return of the success word ⇒ FIPS 204 accepts; FIPS 204 accepts ⇒ the success word or a frame leaves the model
    (`WOut`); the same with Anthropic's ML_DSA.Verify. -/
theorem dfq87g3_correct_world (pk : Bytes) (key : Key) (hkey : ∃ a c, expandNoble .l87 (fips a c) pk = some key)
    (hpk : pk.length = 2592)
    (X : Ext) (w0 : World) (creator : Nat) (init : List Nat) (hinit : codeOf init = L18c.G3.initCode)
    (s : Nat) (w1 : World) (hd : Deployed X w0 creator init 0 s w1) (w2 : World) (hk : CodeKept w1 w2)
    (addr : Nat → Nat) (dir : Nat → List UInt8) (K : KeyReg87GW w2 s key addr dir)
    (I : List Nat) (v : Nat) (po so : Nat) (msg sig : Bytes) (A : Abi3 (topG X w2 s I v) po so sig.length)
    (hml : msg.length = 32) (hm : ∀ i, i < 32 → cdOfL I (36 + i) = msg.getD i 0)
    (hs : SigAt (cdOfL I) (4 + so + 32) sig) :
    ((WRet X w2 s I v (verdict true) → FIPS204.Verdict .l87 pk msg sig [] true) ∧
      (FIPS204.Verdict .l87 pk msg sig [] true → WRet X w2 s I v (verdict true) ∨ WOut X w2 s I v)) ∧
    ((WRet X w2 s I v (verdict true) → L7.AVerify .l87 pk msg sig [] = some true) ∧
      (L7.AVerify .l87 pk msg sig [] = some true → WRet X w2 s I v (verdict true) ∨ WOut X w2 s I v)) :=
  L18c.dfq87g3_correct_world_of pk key (fun _ => True) (verifyIff87G3 pk key hkey hpk) X w0 creator init hinit s w1 hd
    w2 hk addr dir K I v po so msg sig A hml hm hs trivial

/-- **DFQ87G3 in the world model, context entry** (closed). -/
theorem dfq87g3_correct_ctx_world (pk : Bytes) (key : Key)
    (hkey : ∃ a c, expandNoble .l87 (fips a c) pk = some key) (hpk : pk.length = 2592)
    (X : Ext) (w0 : World) (creator : Nat) (init : List Nat) (hinit : codeOf init = L18c.G3.initCode)
    (s : Nat) (w1 : World) (hd : Deployed X w0 creator init 0 s w1) (w2 : World) (hk : CodeKept w1 w2)
    (addr : Nat → Nat) (dir : Nat → List UInt8) (K : KeyReg87GW w2 s key addr dir)
    (I : List Nat) (v : Nat) (po mo so co : Nat) (msg sig ctx : Bytes)
    (A : Abi4 (topG X w2 s I v) po mo so co msg.length sig.length ctx.length)
    (hsl : sig.length = 4627) (hcl : ctx.length ≤ 255)
    (hm : SigAt (cdOfL I) (4 + mo + 32) msg) (hs : SigAt (cdOfL I) (4 + so + 32) sig)
    (hc' : SigAt (cdOfL I) (4 + co + 32) ctx) :
    ((WRet X w2 s I v (wordBytes 1) → FIPS204.Verdict .l87 pk msg sig ctx true) ∧
      (FIPS204.Verdict .l87 pk msg sig ctx true → WRet X w2 s I v (wordBytes 1) ∨ WOut X w2 s I v)) ∧
    ((WRet X w2 s I v (wordBytes 1) → L7.AVerify .l87 pk msg sig ctx = some true) ∧
      (L7.AVerify .l87 pk msg sig ctx = some true → WRet X w2 s I v (wordBytes 1) ∨ WOut X w2 s I v)) :=
  L18c.dfq87g3_correct_ctx_world_of pk key (verifyIff87G3Ctx pk key hkey hpk) X w0 creator init hinit s w1 hd w2 hk
    addr dir K I v po mo so co msg sig ctx A hsl hcl hm hs hc'

end L18f
