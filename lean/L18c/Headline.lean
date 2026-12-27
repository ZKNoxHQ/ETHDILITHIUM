/- SPDX-License-Identifier: MIT
   L18c: **the headline theorems of DFQ87G3 (and DFQ87G2) from their deployment, generic in the verify theorem.**

   The host proof of the deployed runtime (lots L18a/L18b: forward kernel G3, terminal, slab contracts, hint
   decoder, challenge stage with its refill path, tail) is a theorem about one frame. It enters here as a
   parameter of the shape that the deployment delivers:

   * `VerifyIff87G TOP N ps pk key P`: in every frame E that runs the deployed runtime `rtO TOP N ps s` in the
     environment `Env87G` (L18c/Env.lean: code, JUMPDEST analysis, `CallModelG`, `ExtCodeOf`, `ExtSizeOf`,
     `KeyReg87G`, `hcdz`), on the calldata of `verify(bytes,bytes32,bytes)` (`Abi3`, 32-byte message) and with
     the side condition `P sig`, the frame ends with the success word (Evm5: EXTCODESIZE is executed) iff FIPS 204
     ML-DSA-87.Verify accepts. With no side condition, `P := fun _ => True`; with L14b's one-block condition,
     `P := L14b.OneBlock87`.
   * `VerifyIff87GCtx TOP N ps pk key`: the same for `verify(bytes,bytes,bytes,bytes)` (`Abi4`, |sig| = 4627,
     |ctx| ≤ 255, the word 1).

   Headlines (the success word ⇔ `FIPS204.Verdict .l87 pk msg sig ctx true` ⇔ `L7.AVerify .l87 … = some true`):
   * `dfq87g3_correct_of`, `dfq87g3_correct_ctx_of` (DFQ87G3) and `dfq87g2_correct_of`, `dfq87g2_correct_ctx_of`
     (DFQ87G2). Hypotheses: the verify theorem `hV`; the deployment (`D : CtorCtxG`, `hret : Returns`); the world
     (`hW : Installed`, `hE : RunsCode`, `CM : CallModelG`, `hX : ExtCodeOf`, `hXS : ExtSizeOf`); the key
     registration (`K : KeyReg87G`); the calldata (`A`, `hml`, `hm`, `hs` resp. `hsl`, `hcl`, `hm`, `hs`, `hc'`,
     and `hcdz`). The L7 half is `L7.verdict_iff`.

   Once the host theorem is proved (say `L18b.dfq87g3_verify_iff_full : … → VerifyIff87G G3.TOP G3.N G3.ps pk key
   (fun _ => True)`), the closed headline is `dfq87g3_correct_of pk key _ (L18b.… hkey hpk) …`. -/
import L18c.Env

set_option autoImplicit false
set_option relaxedAutoImplicit false
set_option linter.deprecated false

namespace L18c
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Evm5 MLDSA.KS.Q
open MLDSA.KS.Host (Abi3 Abi4 SigAt verdict)
open MLDSA.KS.Deploy (Codes Installed RunsCode ExtCodeOf Ctx Returns)
open L5j (ExtSizeOf)
open L3c (CallModelG CtorCtxG)

/-- **A verify theorem for the deployed runtime** `rtO TOP N ps s` at key `pk`/`key`, with side condition `P sig`:
    in every environment `Env87G`, for calldata of `verify(bytes,bytes32,bytes)`, the success word is returned iff
    FIPS 204 accepts. -/
def VerifyIff87G (TOP N : Nat) (ps : List Nat) (pk : Bytes) (key : Key) (P : Bytes → Prop) : Prop :=
  ∀ (E : Env3) (xs : Nat → Nat) (W : Codes) (s : Nat) (addr : Nat → Nat) (dir : Nat → List UInt8),
    Env87G TOP N ps E xs W s key addr dir →
  ∀ (po so : Nat) (msg sig : Bytes), Abi3 E po so sig.length → msg.length = 32 →
    (∀ i, i < 32 → E.toEnv.cd (36 + i) = msg.getD i 0) → SigAt E.toEnv.cd (4 + so + 32) sig → P sig →
    (Ends5 E xs (.ret (verdict true)) ↔ FIPS204.Verdict .l87 pk msg sig [] true)

/-- **A verify theorem for the context entry** `verify(bytes,bytes,bytes,bytes)` of the deployed runtime: the word 1
    is returned iff FIPS 204 accepts, for a 4627-byte signature and |ctx| ≤ 255. -/
def VerifyIff87GCtx (TOP N : Nat) (ps : List Nat) (pk : Bytes) (key : Key) : Prop :=
  ∀ (E : Env3) (xs : Nat → Nat) (W : Codes) (s : Nat) (addr : Nat → Nat) (dir : Nat → List UInt8),
    Env87G TOP N ps E xs W s key addr dir →
  ∀ (po mo so co : Nat) (msg sig ctx : Bytes), Abi4 E po mo so co msg.length sig.length ctx.length →
    sig.length = 4627 → ctx.length ≤ 255 →
    SigAt E.toEnv.cd (4 + mo + 32) msg → SigAt E.toEnv.cd (4 + so + 32) sig → SigAt E.toEnv.cd (4 + co + 32) ctx →
    (Ends5 E xs (.ret (wordBytes 1)) ↔ FIPS204.Verdict .l87 pk msg sig ctx true)

/-- The verify theorem weakens with its side condition. -/
theorem VerifyIff87G.mono {TOP N : Nat} {ps : List Nat} {pk : Bytes} {key : Key} {P Q : Bytes → Prop}
    (hV : VerifyIff87G TOP N ps pk key P) (hQP : ∀ sig, Q sig → P sig) : VerifyIff87G TOP N ps pk key Q :=
  fun E xs W s addr dir V po so msg sig A hml hm hs hq => hV E xs W s addr dir V po so msg sig A hml hm hs (hQP _ hq)

/-! The generic composition. -/

/-- Generic: an `Env87G` frame and a verify theorem give both halves of the headline. -/
theorem correct_of_env (TOP N : Nat) (ps : List Nat) (pk : Bytes) (key : Key) (P : Bytes → Prop)
    (hV : VerifyIff87G TOP N ps pk key P) (E : Env3) (xs : Nat → Nat) (W : Codes) (s : Nat) (addr : Nat → Nat)
    (dir : Nat → List UInt8) (V : Env87G TOP N ps E xs W s key addr dir)
    (po so : Nat) (msg sig : Bytes) (A : Abi3 E po so sig.length)
    (hml : msg.length = 32) (hm : ∀ i, i < 32 → E.toEnv.cd (36 + i) = msg.getD i 0)
    (hs : SigAt E.toEnv.cd (4 + so + 32) sig) (hP : P sig) :
    (Ends5 E xs (.ret (verdict true)) ↔ FIPS204.Verdict .l87 pk msg sig [] true) ∧
    (Ends5 E xs (.ret (verdict true)) ↔ L7.AVerify .l87 pk msg sig [] = some true) := by
  have I := hV E xs W s addr dir V po so msg sig A hml hm hs hP
  exact ⟨I, I.trans (L7.verdict_iff .l87 pk msg sig [] (Nat.zero_le _) true)⟩

theorem correct_ctx_of_env (TOP N : Nat) (ps : List Nat) (pk : Bytes) (key : Key)
    (hV : VerifyIff87GCtx TOP N ps pk key) (E : Env3) (xs : Nat → Nat) (W : Codes) (s : Nat) (addr : Nat → Nat)
    (dir : Nat → List UInt8) (V : Env87G TOP N ps E xs W s key addr dir)
    (po mo so co : Nat) (msg sig ctx : Bytes) (A : Abi4 E po mo so co msg.length sig.length ctx.length)
    (hsl : sig.length = 4627) (hcl : ctx.length ≤ 255)
    (hm : SigAt E.toEnv.cd (4 + mo + 32) msg) (hs : SigAt E.toEnv.cd (4 + so + 32) sig)
    (hc' : SigAt E.toEnv.cd (4 + co + 32) ctx) :
    (Ends5 E xs (.ret (wordBytes 1)) ↔ FIPS204.Verdict .l87 pk msg sig ctx true) ∧
    (Ends5 E xs (.ret (wordBytes 1)) ↔ L7.AVerify .l87 pk msg sig ctx = some true) := by
  have I := hV E xs W s addr dir V po mo so co msg sig ctx A hsl hcl hm hs hc'
  exact ⟨I, I.trans (L7.verdict_iff .l87 pk msg sig ctx hcl true)⟩

/-! DFQ87G3. -/

/-- **DFQ87G3 is correct, generic in the verify theorem**: `verify(bytes,bytes32,bytes)` of the deployed
    contract returns the success word ⇔ FIPS 204 ML-DSA-87.Verify accepts ⇔ Anthropic's ML_DSA.Verify accepts
    (message `msg`, signature `sig`, empty context, public key `pk` registered as `key`). -/
theorem dfq87g3_correct_of (pk : Bytes) (key : Key) (P : Bytes → Prop)
    (hV : VerifyIff87G G3.TOP G3.N G3.ps pk key P)
    (C : Ctx) (D : CtorCtxG C G3.initCode) (out : List Nat) (made : List (Nat × List Nat))
    (hret : Returns C out made) (W : Codes) (hW : Installed W C out made)
    (E : Env3) (xs : Nat → Nat) (hE : RunsCode E (W C.self)) (CM : CallModelG E W C.self)
    (hX : ExtCodeOf E W) (hXS : ExtSizeOf xs W)
    (addr : Nat → Nat) (dir : Nat → List UInt8) (K : KeyReg87G E W key addr dir)
    (po so : Nat) (msg sig : Bytes) (A : Abi3 E po so sig.length)
    (hml : msg.length = 32) (hm : ∀ i, i < 32 → E.toEnv.cd (36 + i) = msg.getD i 0)
    (hs : SigAt E.toEnv.cd (4 + so + 32) sig) (hcdz : ∀ i, E.cdsize ≤ i → E.toEnv.cd i = 0) (hP : P sig) :
    (Ends5 E xs (.ret (verdict true)) ↔ FIPS204.Verdict .l87 pk msg sig [] true) ∧
    (Ends5 E xs (.ret (verdict true)) ↔ L7.AVerify .l87 pk msg sig [] = some true) :=
  correct_of_env _ _ _ pk key P hV E xs W C.self addr dir
    (deployed_env87g3 key C D out made hret W hW E xs hE CM hX hXS addr dir K hcdz) po so msg sig A hml hm hs hP

/-- **DFQ87G3, context entry, generic in the verify theorem**: `verify(bytes,bytes,bytes,bytes)` returns the word 1
    ⇔ FIPS 204 accepts (with context) ⇔ Anthropic's ML_DSA.Verify accepts, for |sig| = 4627 and |ctx| ≤ 255. -/
theorem dfq87g3_correct_ctx_of (pk : Bytes) (key : Key) (hV : VerifyIff87GCtx G3.TOP G3.N G3.ps pk key)
    (C : Ctx) (D : CtorCtxG C G3.initCode) (out : List Nat) (made : List (Nat × List Nat))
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
  correct_ctx_of_env _ _ _ pk key hV E xs W C.self addr dir
    (deployed_env87g3 key C D out made hret W hW E xs hE CM hX hXS addr dir K hcdz) po mo so co msg sig ctx A hsl hcl
    hm hs hc'

/-! DFQ87G2. -/

/-- **DFQ87G2 is correct, generic in the verify theorem** (same statement as `dfq87g3_correct_of`). -/
theorem dfq87g2_correct_of (pk : Bytes) (key : Key) (P : Bytes → Prop)
    (hV : VerifyIff87G G2.TOP G2.N G2.ps pk key P)
    (C : Ctx) (D : CtorCtxG C G2.initCode) (out : List Nat) (made : List (Nat × List Nat))
    (hret : Returns C out made) (W : Codes) (hW : Installed W C out made)
    (E : Env3) (xs : Nat → Nat) (hE : RunsCode E (W C.self)) (CM : CallModelG E W C.self)
    (hX : ExtCodeOf E W) (hXS : ExtSizeOf xs W)
    (addr : Nat → Nat) (dir : Nat → List UInt8) (K : KeyReg87G E W key addr dir)
    (po so : Nat) (msg sig : Bytes) (A : Abi3 E po so sig.length)
    (hml : msg.length = 32) (hm : ∀ i, i < 32 → E.toEnv.cd (36 + i) = msg.getD i 0)
    (hs : SigAt E.toEnv.cd (4 + so + 32) sig) (hcdz : ∀ i, E.cdsize ≤ i → E.toEnv.cd i = 0) (hP : P sig) :
    (Ends5 E xs (.ret (verdict true)) ↔ FIPS204.Verdict .l87 pk msg sig [] true) ∧
    (Ends5 E xs (.ret (verdict true)) ↔ L7.AVerify .l87 pk msg sig [] = some true) :=
  correct_of_env _ _ _ pk key P hV E xs W C.self addr dir
    (deployed_env87g2 key C D out made hret W hW E xs hE CM hX hXS addr dir K hcdz) po so msg sig A hml hm hs hP

/-- **DFQ87G2, context entry, generic in the verify theorem.** -/
theorem dfq87g2_correct_ctx_of (pk : Bytes) (key : Key) (hV : VerifyIff87GCtx G2.TOP G2.N G2.ps pk key)
    (C : Ctx) (D : CtorCtxG C G2.initCode) (out : List Nat) (made : List (Nat × List Nat))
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
  correct_ctx_of_env _ _ _ pk key hV E xs W C.self addr dir
    (deployed_env87g2 key C D out made hret W hW E xs hE CM hX hXS addr dir K hcdz) po mo so co msg sig ctx A hsl hcl
    hm hs hc'

end L18c
