/- SPDX-License-Identifier: MIT
   L20b: **the context entry `verify(bytes,bytes,bytes,bytes)` of DFQ44G3**, refill and 800-byte transcripts proved
   from the bytes, and its headlines, closed but for the tail (`TailRt44G3`, L20a's `tailSpec44G3S_rt`).

   * `dfq44g3_verify_iff_fullR_ctx`: L20b's `dfq44g3_verify_iff_full_ctx` without `RefillSpec44G` (`refillSpec44G_of`)
     and `Mu800Spec44G` (`mu800Spec44G_of`, L16m's `link800_hS`).
   * `verifyIff44G3Ctx`: L19e's `VerifyIff44GCtx G3.TOP G3.N G3.ps pk key`.
   * `dfq44g3_correct_ctx_closed`, `dfq44g3_correct_ctx_world`: L19e's `dfq44g3_correct_ctx_of` /
     `_ctx_world_of` instantiated.
   * `dfq44g3_ctx_closed_fires`, `dfq44g3_ctx_world_closed_fires`: on L19e's closed witness (ACVP key). -/
import L20b.Closed
import L20b.Mu800
import L20b.Witness

set_option autoImplicit false
set_option relaxedAutoImplicit false
set_option linter.deprecated false

namespace L20b
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Evm5 MLDSA.KS.Q
open MLDSA.KS.Host (Abi4 SigAt verdictC keccakF PermEnv)
open MLDSA.KS.Deploy (Codes Installed RunsCode ExtCodeOf Ctx Returns codeOf)
open L5j (ExtSizeOf)
open L3c (CallModelG CtorCtxG selfOfG)
open L19e (Env44G VerifyIff44GCtx KeyReg44G KeyReg44GW)
open L15 (Ext World topG Deployed CodeKept WRet WOut)

/-- **`verify(bytes,bytes,bytes,bytes)` of DFQ44G3 returns 1 iff FIPS 204 ML-DSA-44.Verify with the context
    accepts** (any budget, every message length), refill and 800-byte transcripts proved on the bytes. -/
theorem dfq44g3_verify_iff_fullR_ctx (KC : Env3 → Prop) (FS : L19e.FwdSpec44G KC) (FR : FwdRaw44G KC) (pk : Bytes)
    (key : Key) (hkey : ∃ a c, expandNoble .l44 (fips a c) pk = some key) (hpk : pk.length = 1312)
    (E : Env3) (xs : Nat → Nat) (impl helper fw T : Nat) (callee : List Nat → Env3) (addr : Nat → Nat)
    (dir : Nat → List UInt8) (X : HostEnv44G3S E xs key L16i.hS impl helper fw T KC callee addr dir)
    (PE : PermEnv E helper keccakF)
    (po mo so co : Nat) (msg sig ctx : Bytes) (A : Abi4 E po mo so co msg.length sig.length ctx.length)
    (hsl : sig.length = 2420) (hcl : ctx.length ≤ 255)
    (hm : SigAt E.toEnv.cd (4 + mo + 32) msg) (hs : SigAt E.toEnv.cd (4 + so + 32) sig)
    (hc : SigAt E.toEnv.cd (4 + co + 32) ctx) :
    Ends5 E xs (.ret (verdictC true)) ↔ FIPS204.Verdict .l44 pk msg sig ctx true :=
  dfq44g3_verify_iff_full_ctx KC FS pk key hkey hpk E xs impl helper fw T callee addr dir X
    (refillSpec44G_of KC FR key L16i.hS E xs impl helper fw T callee addr dir X keccakF PE)
    (mu800Spec44G_of key L16i.hS E xs impl helper fw T KC callee addr dir X PE L16m.link800_hS)
    po mo so co msg sig ctx A hsl hcl hm hs hc

/-- **The verify theorem of the context entry of the deployed DFQ44G3**, given the tail. -/
theorem verifyIff44G3Ctx (TR : TailRt44G3) (pk : Bytes) (key : Key)
    (hkey : ∃ a c, expandNoble .l44 (fips a c) pk = some key) (hpk : pk.length = 1312) :
    VerifyIff44GCtx L19e.G3.TOP L19e.G3.N L19e.G3.ps pk key :=
  fun E xs _ s addr dir V po mo so co msg sig ctx A hsl hcl hm hs hc =>
    dfq44g3_verify_iff_fullR_ctx L19e.KC44 L19e.fwdSpec44G3 fwdRaw44G3_of pk key hkey hpk E xs s s s s (selfOfG V.cm)
      addr dir (hostEnvS_env V TR) (L19e.permEnv_env V) po mo so co msg sig ctx A hsl hcl hm hs hc

/-- **DFQ44G3 is correct, context entry** (`verify(bytes,bytes,bytes,bytes)`, closed but for the tail): the word
    1 ⇔ FIPS 204 (with context) ⇔ Anthropic's ML_DSA.Verify, for |sig| = 2420, |ctx| ≤ 255, every message length. -/
theorem dfq44g3_correct_ctx_closed (TR : TailRt44G3) (pk : Bytes) (key : Key)
    (hkey : ∃ a c, expandNoble .l44 (fips a c) pk = some key) (hpk : pk.length = 1312)
    (C : Ctx) (D : CtorCtxG C L19e.G3.initCode) (out : List Nat) (made : List (Nat × List Nat))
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
  L19e.dfq44g3_correct_ctx_of pk key (verifyIff44G3Ctx TR pk key hkey hpk) C D out made hret W hW E xs hE CM hX hXS
    addr dir K po mo so co msg sig ctx A hsl hcl hm hs hc' hcdz

/-- **DFQ44G3 in the world model, context entry** (closed but for the tail). -/
theorem dfq44g3_correct_ctx_world (TR : TailRt44G3) (pk : Bytes) (key : Key)
    (hkey : ∃ a c, expandNoble .l44 (fips a c) pk = some key) (hpk : pk.length = 1312)
    (X : Ext) (w0 : World) (creator : Nat) (init : List Nat) (hinit : codeOf init = L19e.G3.initCode)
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
  L19e.dfq44g3_correct_ctx_world_of pk key (verifyIff44G3Ctx TR pk key hkey hpk) X w0 creator init hinit s w1 hd w2
    hk addr dir K I v po mo so co msg sig ctx A hsl hcl hm hs hc'

/-- **`dfq44g3_correct_ctx_closed` fires on the closed witness** (ACVP key), given the tail. -/
theorem dfq44g3_ctx_closed_fires (TR : TailRt44G3) :
    ∃ (E : Env3) (xs : Nat → Nat),
      (Ends5 E xs (.ret (wordBytes 1)) ↔ FIPS204.Verdict .l44 L5j.K.pkLit [] L5j.K.sig0 [] true) ∧
      (Ends5 E xs (.ret (wordBytes 1)) ↔ L7.AVerify .l44 L5j.K.pkLit [] L5j.K.sig0 [] = some true) :=
  L19e.W.dfq44g3_correct_ctx_fires (verifyIff44G3Ctx TR _ _ L5j.K.hkey_pkLit44.1 L5j.K.hkey_pkLit44.2)

/-- **The context world headline fires on the closed world witness**, given the tail. -/
theorem dfq44g3_ctx_world_closed_fires (TR : TailRt44G3) :
    ∃ (X : L15.Ext) (w : L15.World) (s : Nat) (I : List Nat) (v : Nat),
      L19e.WorldIff44 X w s I v L5j.K.pkLit [] L5j.K.sig0 [] (wordBytes 1) :=
  L19e.W.dfq44g3_ctx_world_fires (verifyIff44G3Ctx TR _ _ L5j.K.hkey_pkLit44.1 L5j.K.hkey_pkLit44.2)

end L20b
