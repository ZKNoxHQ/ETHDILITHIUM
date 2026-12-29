/- SPDX-License-Identifier: MIT
   L21a: **the headlines of DFQ44G2, closed** (ML-DSA-44, key-specific, Bogota profile; the DFQ44X2 forward kernel
   at 37346, everything behind it moved by -553 from DFQ44G3).

   The host theory of DFQ44G2 is L21a/G2 (L20b's host of DFQ44G3 ported by tools/l21a_port.py, generated pieces by
   tools/l21a_gen.py from DFQ44G2.bin; `--diff` checks instruction by instruction that only the places behind the
   kernel move). Its headlines take `TR : L21a.G2.TailRt44G2`, the statement of L20a's `tailSpec44G2S_rt`; the forward
   kernel and the self-call layer are L20a's (`KC44G2`, `fwdSpec44G2`, `fwd44g2_raw`, `selfKC2`, `term_env2`,
   `helperCallM_env2`, `permEnv_env2`). Below, `TR` is discharged by L20a's theorem, so the theorems take no premise
   beyond the deployment of `L19e.G2.initCode`, the world / frame model, the key registration and the ABI.

   As for G3, the data premises of the tail (`L5.ForwardOutN 5`, hint masks, terminal, key contract, helper) are
   discharged inside the ported host proof (`L21a.G2.stage_tail44G`), and every field of `HostEnv44G2S` comes from
   L19e's `Env44G` of the G2 image (`L21a.G2.hostEnvS_env`).

   * `verifyIff44G2`, `verifyIff44G2Ctx`: L19e's `VerifyIff44G` / `VerifyIff44GCtx` of the deployed DFQ44G2.
   * `dfq44g2_correct_closed`, `_ctx_closed`, `_sel_closed`, `dfq44g2_closed_sides`, `dfq44g2_correct_world`,
     `_ctx_world`.
   * `W2.hostEnvS_nonvacuous` and the `_fires` theorems: the closed ACVP-44 witnesses. -/
import L20a.Code
import L21a.G2.ClosedCtx
import L21a.WitG2

set_option autoImplicit false
set_option relaxedAutoImplicit false
set_option linter.deprecated false

namespace L21a
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Evm5 MLDSA.KS.Q
open MLDSA.KS.Host (Abi3 Abi4 SigAt verdict verdictC keccakF tapeN cdBytes PermEnv)
open MLDSA.KS.Deploy (Codes Installed RunsCode ExtCodeOf Ctx Returns codeOf)
open L5j (ExtSizeOf)
open L3c (CallModelG CtorCtxG selfOfG)
open L19e (Env44G VerifyIff44G VerifyIff44GCtx KeyReg44G KeyReg44GW)
open L15 (Ext World topG Deployed CodeKept WRet WOut)
open L16d.H (hOf)

/-- **The tail hypothesis of the ported host is L20a's theorem** (`TailSpec44G2S` of L21a.G2 at 49603 is
    `L20a.TailSpecAt44S E 49603`). -/
theorem tailRt44G2 : L21a.G2.TailRt44G2 :=
  fun E s hc hjd key Hm => L20a.tailSpec44G2S_rt E s hc hjd key Hm

/-- **The verify theorem of the deployed DFQ44G2** (`verify(bytes,bytes32,bytes)`). -/
theorem verifyIff44G2 (pk : Bytes) (key : Key)
    (hkey : ∃ a c, expandNoble .l44 (fips a c) pk = some key) (hpk : pk.length = 1312) :
    VerifyIff44G L19e.G2.TOP L19e.G2.N L19e.G2.ps pk key (fun _ => True) :=
  L21a.G2.verifyIff44G2 tailRt44G2 pk key hkey hpk

/-- **The verify theorem of the context entry of the deployed DFQ44G2.** -/
theorem verifyIff44G2Ctx (pk : Bytes) (key : Key)
    (hkey : ∃ a c, expandNoble .l44 (fips a c) pk = some key) (hpk : pk.length = 1312) :
    VerifyIff44GCtx L19e.G2.TOP L19e.G2.N L19e.G2.ps pk key :=
  L21a.G2.verifyIff44G2Ctx tailRt44G2 pk key hkey hpk

/-- **DFQ44G2 is correct** (`verify(bytes,bytes32,bytes)`, closed): the deployed contract returns the success
    word ⇔ FIPS 204 ML-DSA-44.Verify accepts ⇔ Anthropic's ML_DSA.Verify accepts (empty context, 32-byte message). -/
theorem dfq44g2_correct_closed (pk : Bytes) (key : Key)
    (hkey : ∃ a c, expandNoble .l44 (fips a c) pk = some key) (hpk : pk.length = 1312)
    (C : Ctx) (D : CtorCtxG C L19e.G2.initCode) (out : List Nat) (made : List (Nat × List Nat))
    (hret : Returns C out made) (W : Codes) (hW : Installed W C out made)
    (E : Env3) (xs : Nat → Nat) (hE : RunsCode E (W C.self)) (CM : CallModelG E W C.self)
    (hX : ExtCodeOf E W) (hXS : ExtSizeOf xs W)
    (addr : Nat → Nat) (dir : Nat → List UInt8) (K : KeyReg44G E W key addr dir)
    (po so : Nat) (msg sig : Bytes) (A : Abi3 E po so sig.length)
    (hml : msg.length = 32) (hm : ∀ i, i < 32 → E.toEnv.cd (36 + i) = msg.getD i 0)
    (hs : SigAt E.toEnv.cd (4 + so + 32) sig) (hcdz : ∀ i, E.cdsize ≤ i → E.toEnv.cd i = 0) :
    (Ends5 E xs (.ret (verdict true)) ↔ FIPS204.Verdict .l44 pk msg sig [] true) ∧
    (Ends5 E xs (.ret (verdict true)) ↔ L7.AVerify .l44 pk msg sig [] = some true) :=
  L21a.G2.dfq44g2_correct_closed tailRt44G2 pk key hkey hpk C D out made hret W hW E xs hE CM hX hXS addr dir K po so
    msg sig A hml hm hs hcdz

/-- **What the deployed DFQ44G2 does on every input of `verify(bytes,bytes32,bytes)`** (closed): FIPS's verdict
    word whenever FIPS 204 has a verdict; the success word ⇔ FIPS 204 accepts; no halt only when the hints and the
    response pass and no n-block tape of the helper supplies the 39 draws. -/
theorem dfq44g2_closed_sides (pk : Bytes) (key : Key)
    (hkey : ∃ a c, expandNoble .l44 (fips a c) pk = some key) (hpk : pk.length = 1312)
    (C : Ctx) (D : CtorCtxG C L19e.G2.initCode) (out : List Nat) (made : List (Nat × List Nat))
    (hret : Returns C out made) (W : Codes) (hW : Installed W C out made)
    (E : Env3) (xs : Nat → Nat) (hE : RunsCode E (W C.self)) (CM : CallModelG E W C.self)
    (hX : ExtCodeOf E W) (hXS : ExtSizeOf xs W)
    (addr : Nat → Nat) (dir : Nat → List UInt8) (K : KeyReg44G E W key addr dir)
    (po so : Nat) (msg sig : Bytes) (A : Abi3 E po so sig.length)
    (hml : msg.length = 32) (hm : ∀ i, i < 32 → E.toEnv.cd (36 + i) = msg.getD i 0)
    (hs : SigAt E.toEnv.cd (4 + so + 32) sig) (hcdz : ∀ i, E.cdsize ≤ i → E.toEnv.cd i = 0) :
    (∀ b, FIPS204.Verdict .l44 pk msg sig [] b → RunEnd5 E xs ⟨0, [], fun _ => 0, 0⟩ [] (.ret (verdict b))) ∧
    (Ends5 E xs (.ret (verdict true)) ↔ FIPS204.Verdict .l44 pk msg sig [] true) ∧
    (sig.length = 2420 → ∀ hr, hintsNoble .l44 (indices .l44 sig) (counts .l44 sig) = some hr →
      goodN .l44 (fields .l44 sig) = true →
      (∀ n c, sampleNoble .l44 (MLDSA.KS.Rec.sgnOf (tapeN (hOf L16i.hS) keccakF n ((sig.take 32).map UInt8.toNat)))
        ((tapeN (hOf L16i.hS) keccakF n ((sig.take 32).map UInt8.toNat)).drop 8) ≠ some c) →
      MLDSA.KS.H44.NoHalt5 E xs ⟨0, [], fun _ => 0, 0⟩ []) :=
  L21a.G2.dfq44g2_closed_sides tailRt44G2 pk key hkey hpk C D out made hret W hW E xs hE CM hX hXS addr dir K po so
    msg sig A hml hm hs hcdz

/-- **DFQ44G2 in the world model** (closed). -/
theorem dfq44g2_correct_world (pk : Bytes) (key : Key)
    (hkey : ∃ a c, expandNoble .l44 (fips a c) pk = some key) (hpk : pk.length = 1312)
    (X : Ext) (w0 : World) (creator : Nat) (init : List Nat) (hinit : codeOf init = L19e.G2.initCode)
    (s : Nat) (w1 : World) (hd : Deployed X w0 creator init 0 s w1) (w2 : World) (hk : CodeKept w1 w2)
    (addr : Nat → Nat) (dir : Nat → List UInt8) (K : KeyReg44GW w2 s key addr dir)
    (I : List Nat) (v : Nat) (po so : Nat) (msg sig : Bytes) (A : Abi3 (topG X w2 s I v) po so sig.length)
    (hml : msg.length = 32) (hm : ∀ i, i < 32 → cdOfL I (36 + i) = msg.getD i 0)
    (hs : SigAt (cdOfL I) (4 + so + 32) sig) :
    ((WRet X w2 s I v (verdict true) → FIPS204.Verdict .l44 pk msg sig [] true) ∧
      (FIPS204.Verdict .l44 pk msg sig [] true → WRet X w2 s I v (verdict true) ∨ WOut X w2 s I v)) ∧
    ((WRet X w2 s I v (verdict true) → L7.AVerify .l44 pk msg sig [] = some true) ∧
      (L7.AVerify .l44 pk msg sig [] = some true → WRet X w2 s I v (verdict true) ∨ WOut X w2 s I v)) :=
  L21a.G2.dfq44g2_correct_world tailRt44G2 pk key hkey hpk X w0 creator init hinit s w1 hd w2 hk addr dir K I v po so
    msg sig A hml hm hs

/-- **DFQ44G2 from the selector of `verify(bytes,bytes32,bytes)` alone** (closed). -/
theorem dfq44g2_correct_sel_closed (pk : Bytes) (key : Key)
    (hkey : ∃ a c, expandNoble .l44 (fips a c) pk = some key) (hpk : pk.length = 1312)
    (C : Ctx) (D : CtorCtxG C L19e.G2.initCode) (out : List Nat) (made : List (Nat × List Nat))
    (hret : Returns C out made) (W : Codes) (hW : Installed W C out made)
    (E : Env3) (xs : Nat → Nat) (hE : RunsCode E (W C.self)) (CM : CallModelG E W C.self)
    (hX : ExtCodeOf E W) (hXS : ExtSizeOf xs W)
    (addr : Nat → Nat) (dir : Nat → List UInt8) (K : KeyReg44G E W key addr dir)
    (hcdz : ∀ i, E.cdsize ≤ i → E.toEnv.cd i = 0)
    (hsel : Dec.selector E.toEnv.cd = 0x24ad318) (h4 : 4 ≤ E.cdsize) (hsz : E.cdsize < 2^64) :
    (Ends5 E xs (.ret (verdict true)) ↔ ∃ po so, Abi3 E po so 2420 ∧
      FIPS204.Verdict .l44 pk (cdBytes E 36 32) (cdBytes E (4 + so + 32) 2420) [] true) ∧
    (Ends5 E xs (.ret (verdict true)) ↔ ∃ po so, Abi3 E po so 2420 ∧
      L7.AVerify .l44 pk (cdBytes E 36 32) (cdBytes E (4 + so + 32) 2420) [] = some true) :=
  L21a.G2.dfq44g2_correct_sel_closed tailRt44G2 pk key hkey hpk C D out made hret W hW E xs hE CM hX hXS addr dir K
    hcdz hsel h4 hsz

/-- **DFQ44G2 is correct, context entry** (`verify(bytes,bytes,bytes,bytes)`, closed): the word 1 ⇔ FIPS 204
    (with context) ⇔ Anthropic's ML_DSA.Verify, for |sig| = 2420, |ctx| ≤ 255, every message length. -/
theorem dfq44g2_correct_ctx_closed (pk : Bytes) (key : Key)
    (hkey : ∃ a c, expandNoble .l44 (fips a c) pk = some key) (hpk : pk.length = 1312)
    (C : Ctx) (D : CtorCtxG C L19e.G2.initCode) (out : List Nat) (made : List (Nat × List Nat))
    (hret : Returns C out made) (W : Codes) (hW : Installed W C out made)
    (E : Env3) (xs : Nat → Nat) (hE : RunsCode E (W C.self)) (CM : CallModelG E W C.self)
    (hX : ExtCodeOf E W) (hXS : ExtSizeOf xs W)
    (addr : Nat → Nat) (dir : Nat → List UInt8) (K : KeyReg44G E W key addr dir)
    (po mo so co : Nat) (msg sig ctx : Bytes) (A : Abi4 E po mo so co msg.length sig.length ctx.length)
    (hsl : sig.length = 2420) (hcl : ctx.length ≤ 255)
    (hm : SigAt E.toEnv.cd (4 + mo + 32) msg) (hs : SigAt E.toEnv.cd (4 + so + 32) sig)
    (hc' : SigAt E.toEnv.cd (4 + co + 32) ctx) (hcdz : ∀ i, E.cdsize ≤ i → E.toEnv.cd i = 0) :
    (Ends5 E xs (.ret (wordBytes 1)) ↔ FIPS204.Verdict .l44 pk msg sig ctx true) ∧
    (Ends5 E xs (.ret (wordBytes 1)) ↔ L7.AVerify .l44 pk msg sig ctx = some true) :=
  L21a.G2.dfq44g2_correct_ctx_closed tailRt44G2 pk key hkey hpk C D out made hret W hW E xs hE CM hX hXS addr dir K po
    mo so co msg sig ctx A hsl hcl hm hs hc' hcdz

/-- **DFQ44G2 in the world model, context entry** (closed). -/
theorem dfq44g2_correct_ctx_world (pk : Bytes) (key : Key)
    (hkey : ∃ a c, expandNoble .l44 (fips a c) pk = some key) (hpk : pk.length = 1312)
    (X : Ext) (w0 : World) (creator : Nat) (init : List Nat) (hinit : codeOf init = L19e.G2.initCode)
    (s : Nat) (w1 : World) (hd : Deployed X w0 creator init 0 s w1) (w2 : World) (hk : CodeKept w1 w2)
    (addr : Nat → Nat) (dir : Nat → List UInt8) (K : KeyReg44GW w2 s key addr dir)
    (I : List Nat) (v : Nat) (po mo so co : Nat) (msg sig ctx : Bytes)
    (A : Abi4 (topG X w2 s I v) po mo so co msg.length sig.length ctx.length)
    (hsl : sig.length = 2420) (hcl : ctx.length ≤ 255)
    (hm : SigAt (cdOfL I) (4 + mo + 32) msg) (hs : SigAt (cdOfL I) (4 + so + 32) sig)
    (hc' : SigAt (cdOfL I) (4 + co + 32) ctx) :
    ((WRet X w2 s I v (wordBytes 1) → FIPS204.Verdict .l44 pk msg sig ctx true) ∧
      (FIPS204.Verdict .l44 pk msg sig ctx true → WRet X w2 s I v (wordBytes 1) ∨ WOut X w2 s I v)) ∧
    ((WRet X w2 s I v (wordBytes 1) → L7.AVerify .l44 pk msg sig ctx = some true) ∧
      (L7.AVerify .l44 pk msg sig ctx = some true → WRet X w2 s I v (wordBytes 1) ∨ WOut X w2 s I v)) :=
  L21a.G2.dfq44g2_correct_ctx_world tailRt44G2 pk key hkey hpk X w0 creator init hinit s w1 hd w2 hk addr dir K I v po
    mo so co msg sig ctx A hsl hcl hm hs hc'

end L21a

namespace L21a.W2
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Evm5 MLDSA.KS.Q
open MLDSA.KS.Host (Abi3 PermEnv verdict keccakF)
open L3c (selfOfG)

/-- **The host environment of DFQ44G2 holds, without hypothesis**, in the transaction frame of L19e's witness
    world (ACVP-44 key), jointly with the raw permutation, the forward kernel and the self-call code. -/
theorem hostEnvS_nonvacuous :
    ∃ (E : Env3) (xs : Nat → Nat) (s : Nat) (callee : List Nat → Env3) (addr : Nat → Nat) (dir : Nat → List UInt8),
      L21a.G2.HostEnv44G2S E xs L5j.K.keyLit L16i.hS s s s s L20a.KC44G2 callee addr dir ∧ PermEnv E s keccakF ∧
      L19e.FwdSpec44G L20a.KC44G2 ∧ L21a.G2.FwdRaw44G L20a.KC44G2 ∧ (∀ K, L20a.KC44G2 (callee K)) :=
  L21a.G2.W.hostEnvS_nonvacuous tailRt44G2

/-- **`dfq44g2_correct_closed` fires on the closed witness** (ACVP key, zero 2,420-byte signature). -/
theorem dfq44g2_closed_fires :
    ∃ (E : Env3) (xs : Nat → Nat) (msg : Bytes),
      (Ends5 E xs (.ret (verdict true)) ↔ FIPS204.Verdict .l44 L5j.K.pkLit msg L5j.K.sig0 [] true) ∧
      (Ends5 E xs (.ret (verdict true)) ↔ L7.AVerify .l44 L5j.K.pkLit msg L5j.K.sig0 [] = some true) :=
  L21a.G2.W.dfq44g2_closed_fires tailRt44G2

/-- **The world headline fires on the closed world witness.** -/
theorem dfq44g2_world_closed_fires :
    ∃ (X : L15.Ext) (w : L15.World) (s : Nat) (I : List Nat) (v : Nat) (msg : Bytes),
      L19e.WorldIff44 X w s I v L5j.K.pkLit msg L5j.K.sig0 [] (verdict true) :=
  L21a.G2.W.dfq44g2_world_closed_fires tailRt44G2

/-- **The closed sides fire** on the witness. -/
theorem dfq44g2_sides_fires :
    ∃ (pk : Bytes) (E : Env3) (xs : Nat → Nat) (msg sig : Bytes),
      (∀ b, FIPS204.Verdict .l44 pk msg sig [] b → RunEnd5 E xs ⟨0, [], fun _ => 0, 0⟩ [] (.ret (verdict b))) ∧
      (Ends5 E xs (.ret (verdict true)) ↔ FIPS204.Verdict .l44 pk msg sig [] true) :=
  L21a.G2.W.dfq44g2_sides_fires tailRt44G2

/-- **`dfq44g2_correct_ctx_closed` fires on the closed witness** (ACVP key). -/
theorem dfq44g2_ctx_closed_fires :
    ∃ (E : Env3) (xs : Nat → Nat),
      (Ends5 E xs (.ret (wordBytes 1)) ↔ FIPS204.Verdict .l44 L5j.K.pkLit [] L5j.K.sig0 [] true) ∧
      (Ends5 E xs (.ret (wordBytes 1)) ↔ L7.AVerify .l44 L5j.K.pkLit [] L5j.K.sig0 [] = some true) :=
  L21a.G2.dfq44g2_ctx_closed_fires tailRt44G2

/-- **The context world headline fires on the closed world witness.** -/
theorem dfq44g2_ctx_world_closed_fires :
    ∃ (X : L15.Ext) (w : L15.World) (s : Nat) (I : List Nat) (v : Nat),
      L19e.WorldIff44 X w s I v L5j.K.pkLit [] L5j.K.sig0 [] (wordBytes 1) :=
  L21a.G2.dfq44g2_ctx_world_closed_fires tailRt44G2

/-- **Every hypothesis of `dfq44g2_correct_closed`, `_closed_sides` (and the ctx form) holds together with
    `hkey`, `hpk`** (ACVP key; L19e's witness, re-exported). -/
theorem dfq44g2_closed_nonvacuous :
    ∃ (pk : Bytes) (key : Key), (∃ a c, expandNoble .l44 (fips a c) pk = some key) ∧ pk.length = 1312 ∧
      L19e.W.Hyps44G L19e.G2.initCode key ∧ L19e.W.Hyps44Gctx L19e.G2.initCode key :=
  L21a.G2.W.dfq44g2_closed_nonvacuous

end L21a.W2
