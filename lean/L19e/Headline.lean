/- SPDX-License-Identifier: MIT
   L19e: **the headline theorems of DFQ44G3 (and DFQ44G2) from their deployment, generic in the verify theorem.**

   The host proof of the deployed runtime (L19e: forward kernel G3, terminal, slab contracts, hint
   decoder, challenge stage with its refill path, tail) is a theorem about one frame. It enters here as a
   parameter of the shape that the deployment delivers:

   * `VerifyIff44G TOP N ps pk key P`: in every frame E that runs the deployed runtime `rtO TOP N ps s` in the
     environment `Env44G` (L19e/Env.lean: code, JUMPDEST analysis, `CallModelG`, `ExtCodeOf`, `ExtSizeOf`,
     `KeyReg44G`, `hcdz`), on the calldata of `verify(bytes,bytes32,bytes)` (`Abi3`, 32-byte message) and with
     the side condition `P sig`, the frame ends with the success word (Evm5: EXTCODESIZE is executed) iff FIPS 204
     ML-DSA-44.Verify accepts. With no side condition, `P := fun _ => True`; 
   * `VerifyIff44GCtx TOP N ps pk key`: the same for `verify(bytes,bytes,bytes,bytes)` (`Abi4`, |sig| = 2420,
     |ctx| ≤ 255, the word 1).

   Headlines (the success word ⇔ `FIPS204.Verdict .l44 pk msg sig ctx true` ⇔ `L7.AVerify .l44 … = some true`):
   * `dfq44g3_correct_of`, `dfq44g3_correct_ctx_of` (DFQ44G3) and `dfq44g2_correct_of`, `dfq44g2_correct_ctx_of`
     (DFQ44G2). Hypotheses: the verify theorem `hV`; the deployment (`D : CtorCtxG`, `hret : Returns`); the world
     (`hW : Installed`, `hE : RunsCode`, `CM : CallModelG`, `hX : ExtCodeOf`, `hXS : ExtSizeOf`); the key
     registration (`K : KeyReg44G`); the calldata (`A`, `hml`, `hm`, `hs` resp. `hsl`, `hcl`, `hm`, `hs`, `hc'`,
     and `hcdz`). The L7 half is `L7.verdict_iff`.

   Once the host theorem is proved (say `dfq44g3_verify_iff_full : … → VerifyIff44G G3.TOP G3.N G3.ps pk key
   (fun _ => True)`), the closed headline is `dfq44g3_correct_of pk key _ (… hkey hpk) …`. -/
import L19e.Env

set_option autoImplicit false
set_option relaxedAutoImplicit false
set_option linter.deprecated false

namespace L19e
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Evm5 MLDSA.KS.Q
open MLDSA.KS.Host (Abi3 Abi4 SigAt verdict)
open MLDSA.KS.Deploy (Codes Installed RunsCode ExtCodeOf Ctx Returns)
open L5j (ExtSizeOf)
open L3c (CallModelG CtorCtxG)

/-- **A verify theorem for the deployed runtime** `rtO TOP N ps s` at key `pk`/`key`, with side condition `P sig`:
    in every environment `Env44G`, for calldata of `verify(bytes,bytes32,bytes)`, the success word is returned iff
    FIPS 204 accepts. -/
def VerifyIff44G (TOP N : Nat) (ps : List Nat) (pk : Bytes) (key : Key) (P : Bytes → Prop) : Prop :=
  ∀ (E : Env3) (xs : Nat → Nat) (W : Codes) (s : Nat) (addr : Nat → Nat) (dir : Nat → List UInt8),
    Env44G TOP N ps E xs W s key addr dir →
  ∀ (po so : Nat) (msg sig : Bytes), Abi3 E po so sig.length → msg.length = 32 →
    (∀ i, i < 32 → E.toEnv.cd (36 + i) = msg.getD i 0) → SigAt E.toEnv.cd (4 + so + 32) sig → P sig →
    (Ends5 E xs (.ret (verdict true)) ↔ FIPS204.Verdict .l44 pk msg sig [] true)

/-- **A verify theorem for the context entry** `verify(bytes,bytes,bytes,bytes)` of the deployed runtime: the word 1
    is returned iff FIPS 204 accepts, for a 2420-byte signature and |ctx| ≤ 255. -/
def VerifyIff44GCtx (TOP N : Nat) (ps : List Nat) (pk : Bytes) (key : Key) : Prop :=
  ∀ (E : Env3) (xs : Nat → Nat) (W : Codes) (s : Nat) (addr : Nat → Nat) (dir : Nat → List UInt8),
    Env44G TOP N ps E xs W s key addr dir →
  ∀ (po mo so co : Nat) (msg sig ctx : Bytes), Abi4 E po mo so co msg.length sig.length ctx.length →
    sig.length = 2420 → ctx.length ≤ 255 →
    SigAt E.toEnv.cd (4 + mo + 32) msg → SigAt E.toEnv.cd (4 + so + 32) sig → SigAt E.toEnv.cd (4 + co + 32) ctx →
    (Ends5 E xs (.ret (wordBytes 1)) ↔ FIPS204.Verdict .l44 pk msg sig ctx true)

/-- The verify theorem weakens with its side condition. -/
theorem VerifyIff44G.mono {TOP N : Nat} {ps : List Nat} {pk : Bytes} {key : Key} {P Q : Bytes → Prop}
    (hV : VerifyIff44G TOP N ps pk key P) (hQP : ∀ sig, Q sig → P sig) : VerifyIff44G TOP N ps pk key Q :=
  fun E xs W s addr dir V po so msg sig A hml hm hs hq => hV E xs W s addr dir V po so msg sig A hml hm hs (hQP _ hq)

/-! The generic composition. -/

/-- Generic: an `Env44G` frame and a verify theorem give both halves of the headline. -/
theorem correct_of_env (TOP N : Nat) (ps : List Nat) (pk : Bytes) (key : Key) (P : Bytes → Prop)
    (hV : VerifyIff44G TOP N ps pk key P) (E : Env3) (xs : Nat → Nat) (W : Codes) (s : Nat) (addr : Nat → Nat)
    (dir : Nat → List UInt8) (V : Env44G TOP N ps E xs W s key addr dir)
    (po so : Nat) (msg sig : Bytes) (A : Abi3 E po so sig.length)
    (hml : msg.length = 32) (hm : ∀ i, i < 32 → E.toEnv.cd (36 + i) = msg.getD i 0)
    (hs : SigAt E.toEnv.cd (4 + so + 32) sig) (hP : P sig) :
    (Ends5 E xs (.ret (verdict true)) ↔ FIPS204.Verdict .l44 pk msg sig [] true) ∧
    (Ends5 E xs (.ret (verdict true)) ↔ L7.AVerify .l44 pk msg sig [] = some true) := by
  have I := hV E xs W s addr dir V po so msg sig A hml hm hs hP
  exact ⟨I, I.trans (L7.verdict_iff .l44 pk msg sig [] (Nat.zero_le _) true)⟩

theorem correct_ctx_of_env (TOP N : Nat) (ps : List Nat) (pk : Bytes) (key : Key)
    (hV : VerifyIff44GCtx TOP N ps pk key) (E : Env3) (xs : Nat → Nat) (W : Codes) (s : Nat) (addr : Nat → Nat)
    (dir : Nat → List UInt8) (V : Env44G TOP N ps E xs W s key addr dir)
    (po mo so co : Nat) (msg sig ctx : Bytes) (A : Abi4 E po mo so co msg.length sig.length ctx.length)
    (hsl : sig.length = 2420) (hcl : ctx.length ≤ 255)
    (hm : SigAt E.toEnv.cd (4 + mo + 32) msg) (hs : SigAt E.toEnv.cd (4 + so + 32) sig)
    (hc' : SigAt E.toEnv.cd (4 + co + 32) ctx) :
    (Ends5 E xs (.ret (wordBytes 1)) ↔ FIPS204.Verdict .l44 pk msg sig ctx true) ∧
    (Ends5 E xs (.ret (wordBytes 1)) ↔ L7.AVerify .l44 pk msg sig ctx = some true) := by
  have I := hV E xs W s addr dir V po mo so co msg sig ctx A hsl hcl hm hs hc'
  exact ⟨I, I.trans (L7.verdict_iff .l44 pk msg sig ctx hcl true)⟩

/-! DFQ44G3. -/

/-- **DFQ44G3 is correct, generic in the verify theorem**: `verify(bytes,bytes32,bytes)` of the deployed
    contract returns the success word ⇔ FIPS 204 ML-DSA-44.Verify accepts ⇔ Anthropic's ML_DSA.Verify accepts
    (message `msg`, signature `sig`, empty context, public key `pk` registered as `key`). -/
theorem dfq44g3_correct_of (pk : Bytes) (key : Key) (P : Bytes → Prop)
    (hV : VerifyIff44G G3.TOP G3.N G3.ps pk key P)
    (C : Ctx) (D : CtorCtxG C G3.initCode) (out : List Nat) (made : List (Nat × List Nat))
    (hret : Returns C out made) (W : Codes) (hW : Installed W C out made)
    (E : Env3) (xs : Nat → Nat) (hE : RunsCode E (W C.self)) (CM : CallModelG E W C.self)
    (hX : ExtCodeOf E W) (hXS : ExtSizeOf xs W)
    (addr : Nat → Nat) (dir : Nat → List UInt8) (K : KeyReg44G E W key addr dir)
    (po so : Nat) (msg sig : Bytes) (A : Abi3 E po so sig.length)
    (hml : msg.length = 32) (hm : ∀ i, i < 32 → E.toEnv.cd (36 + i) = msg.getD i 0)
    (hs : SigAt E.toEnv.cd (4 + so + 32) sig) (hcdz : ∀ i, E.cdsize ≤ i → E.toEnv.cd i = 0) (hP : P sig) :
    (Ends5 E xs (.ret (verdict true)) ↔ FIPS204.Verdict .l44 pk msg sig [] true) ∧
    (Ends5 E xs (.ret (verdict true)) ↔ L7.AVerify .l44 pk msg sig [] = some true) :=
  correct_of_env _ _ _ pk key P hV E xs W C.self addr dir
    (deployed_env44g3 key C D out made hret W hW E xs hE CM hX hXS addr dir K hcdz) po so msg sig A hml hm hs hP

/-- **DFQ44G3, context entry, generic in the verify theorem**: `verify(bytes,bytes,bytes,bytes)` returns the word 1
    ⇔ FIPS 204 accepts (with context) ⇔ Anthropic's ML_DSA.Verify accepts, for |sig| = 2420 and |ctx| ≤ 255. -/
theorem dfq44g3_correct_ctx_of (pk : Bytes) (key : Key) (hV : VerifyIff44GCtx G3.TOP G3.N G3.ps pk key)
    (C : Ctx) (D : CtorCtxG C G3.initCode) (out : List Nat) (made : List (Nat × List Nat))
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
  correct_ctx_of_env _ _ _ pk key hV E xs W C.self addr dir
    (deployed_env44g3 key C D out made hret W hW E xs hE CM hX hXS addr dir K hcdz) po mo so co msg sig ctx A hsl hcl
    hm hs hc'

/-! DFQ44G2. -/

/-- **DFQ44G2 is correct, generic in the verify theorem** (same statement as `dfq44g3_correct_of`). -/
theorem dfq44g2_correct_of (pk : Bytes) (key : Key) (P : Bytes → Prop)
    (hV : VerifyIff44G G2.TOP G2.N G2.ps pk key P)
    (C : Ctx) (D : CtorCtxG C G2.initCode) (out : List Nat) (made : List (Nat × List Nat))
    (hret : Returns C out made) (W : Codes) (hW : Installed W C out made)
    (E : Env3) (xs : Nat → Nat) (hE : RunsCode E (W C.self)) (CM : CallModelG E W C.self)
    (hX : ExtCodeOf E W) (hXS : ExtSizeOf xs W)
    (addr : Nat → Nat) (dir : Nat → List UInt8) (K : KeyReg44G E W key addr dir)
    (po so : Nat) (msg sig : Bytes) (A : Abi3 E po so sig.length)
    (hml : msg.length = 32) (hm : ∀ i, i < 32 → E.toEnv.cd (36 + i) = msg.getD i 0)
    (hs : SigAt E.toEnv.cd (4 + so + 32) sig) (hcdz : ∀ i, E.cdsize ≤ i → E.toEnv.cd i = 0) (hP : P sig) :
    (Ends5 E xs (.ret (verdict true)) ↔ FIPS204.Verdict .l44 pk msg sig [] true) ∧
    (Ends5 E xs (.ret (verdict true)) ↔ L7.AVerify .l44 pk msg sig [] = some true) :=
  correct_of_env _ _ _ pk key P hV E xs W C.self addr dir
    (deployed_env44g2 key C D out made hret W hW E xs hE CM hX hXS addr dir K hcdz) po so msg sig A hml hm hs hP

/-- **DFQ44G2, context entry, generic in the verify theorem.** -/
theorem dfq44g2_correct_ctx_of (pk : Bytes) (key : Key) (hV : VerifyIff44GCtx G2.TOP G2.N G2.ps pk key)
    (C : Ctx) (D : CtorCtxG C G2.initCode) (out : List Nat) (made : List (Nat × List Nat))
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
  correct_ctx_of_env _ _ _ pk key hV E xs W C.self addr dir
    (deployed_env44g2 key C D out made hret W hW E xs hE CM hX hXS addr dir K hcdz) po mo so co msg sig ctx A hsl hcl
    hm hs hc'

end L19e
