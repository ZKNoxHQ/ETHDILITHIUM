/- SPDX-License-Identifier: MIT
   L16m: **the closed headlines of the context entry `verify(bytes,bytes,bytes,bytes)` of DFS44G3 / DFS44G3C**, with
   no hypothesis on the code of the contract (the context-entry analogue of L16l/Closed.lean and of L14a's
   `dfq44x2_correct_ctx`).

   * `env4_S` / `env4_C`: `Env4` of the deployed contract from the deployment and the world (the same hypotheses
     as L16l's headlines: `CtorCtxG`, `Returns`, `Installed`, `RunsCode`, `CallModelM/H/R`, `KeyEnv`, `hcdz`).
   * `dfs44g3_correct_ctx_closed` / `dfs44g3c_correct_ctx_closed`: success word ⇔ FIPS204.Verdict with ctx ⇔
     L7.AVerify with ctx, for a signature of 2,420 bytes and a context of at most 255 bytes (`Abi4` calldata).
   * `_ctx_closed_sides`: FIPS accepts ⇒ the frame ends with the success word as its only result; FIPS rejects ⇒ no
     run ends with it; FIPS rejects and some n-block tape supplies the challenge ⇒ the frame returns the word 0.
   * `_ctx_closed_G`: with L3c's `CallModelG`.
   * `_ctx_len_reverts` / `_ctx_long_reverts`: a signature whose length is not 2,420, or a context longer than 255
     bytes, makes the frame revert (`InvalidSignatureLength`, `ContextTooLong`): it never returns the success word.
     (`L7.ctx_long`: for |ctx| > 255 FIPS 204 returns ⊥ and L7 returns false.) -/
import L16m.Verify4
import L16l.Closed

set_option autoImplicit false
set_option linter.deprecated false

namespace L16m
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Evm5 MLDSA.KS.Deploy L3c
open MLDSA.KS.Q
open MLDSA.KS.Host (Abi4 SigAt xofN keccakF verdictC)
open L16d.H (hOf)
open L16i (CallModelM CallModelR hS)
open L16k (CallModelH KeyEnv)

/-- **`Env4` of the deployed DFS44G3** from the deployment and the world. -/
theorem env4_S (key : Key) (C : Ctx) (D : CtorCtxG C L16d.S.initCode) (out : List Nat)
    (made : List (Nat × List Nat)) (hret : Returns C out made) (W : Codes) (hW : Installed W C out made) (E : Env3)
    (xs : Nat → Nat) (hE : RunsCode E (W C.self)) (CM : CallModelM E W C.self) (CH : CallModelH E W C.self)
    (CR : CallModelR E W C.self) (hcdz : ∀ i, E.cdsize ≤ i → E.toEnv.cd i = 0) (K : KeyEnv E xs key 53110 53046) :
    Env4 E xs key hS C.self C.self C.self 53110 53046 := by
  obtain ⟨-, -, hout⟩ := L16d.deployS_returns C D out made hret
  have hself : C.self < 2 ^ 256 := by have := D.self; omega
  obtain ⟨TC, C44, CI⟩ := L16g.RtS.tail_code E C.self (fun p => by rw [hE.code, hW.self, hout]) hE.jd
  have HC := L16d.deployed_hcodeS C D out made hret W hW E hE
  have HM := L16i.helperCallM_of E C.self (L16i.call_shakeS_M C D out made hret W hW E CM)
  have PE := L16i.permEnvS C D out made hret W hW E CR hcdz
  have R := L16k.hostEnvRM_S key C D out made hret W hW E xs hE CM CH K
  exact ⟨HC, R.hint, HM, link800_hS, PE, hself, R.rootSize, R.codeBytes, TC, C44, CI, K.keyCall, K.trLen, K.dirTr⟩

/-- **`Env4` of the deployed DFS44G3C** from the deployment and the world. -/
theorem env4_C (key : Key) (C : Ctx) (D : CtorCtxG C L16d.C.initCode) (out : List Nat)
    (made : List (Nat × List Nat)) (hret : Returns C out made) (W : Codes) (hW : Installed W C out made) (E : Env3)
    (xs : Nat → Nat) (hE : RunsCode E (W C.self)) (CM : CallModelM E W C.self) (CH : CallModelH E W C.self)
    (CR : CallModelR E W C.self) (hcdz : ∀ i, E.cdsize ≤ i → E.toEnv.cd i = 0) (K : KeyEnv E xs key 47723 47659) :
    Env4 E xs key hS C.self C.self C.self 47723 47659 := by
  obtain ⟨-, -, hout⟩ := L16d.deployC_returns C D out made hret
  have hself : C.self < 2 ^ 256 := by have := D.self; omega
  obtain ⟨TC, C44, CI⟩ := L16g.RtC.tail_code E C.self (fun p => by rw [hE.code, hW.self, hout]) hE.jd
  have HC := L16d.deployed_hcodeC C D out made hret W hW E hE
  have HM := L16i.helperCallM_of E C.self (L16i.call_shakeC_M C D out made hret W hW E CM)
  have PE := L16i.permEnvC C D out made hret W hW E CR hcdz
  have R := L16k.hostEnvRM_C key C D out made hret W hW E xs hE CM CH K
  exact ⟨HC, R.hint, HM, link800_hS, PE, hself, R.rootSize, R.codeBytes, TC, C44, CI, K.keyCall, K.trLen, K.dirTr⟩

/-! Generic consequences, for any frame with `Env4` for the helper of the code. -/

section Generic
variable (pk : Bytes) (key : Key) (hkey : ∃ a c, expandNoble .l44 (fips a c) pk = some key)
  (hpk : pk.length = 1312) (E : Env3) (xs : Nat → Nat) (impl helper fw ksz kof : Nat)
  (X : Env4 E xs key hS impl helper fw ksz kof)
  (po mo so co : Nat) (msg sig ctx : Bytes) (A : Abi4 E po mo so co msg.length sig.length ctx.length)
  (hsl : sig.length = 2420) (hcl : ctx.length ≤ 255)
  (hm : SigAt E.toEnv.cd (4 + mo + 32) msg) (hs : SigAt E.toEnv.cd (4 + so + 32) sig)
  (hc : SigAt E.toEnv.cd (4 + co + 32) ctx)

include hkey hpk X A hsl hcl hm hs hc

/-- Success word ⇔ FIPS ⇔ L7. -/
theorem correct4_gen :
    (Ends5 E xs (.ret (wordBytes 1)) ↔ FIPS204.Verdict .l44 pk msg sig ctx true) ∧
    (Ends5 E xs (.ret (wordBytes 1)) ↔ L7.AVerify .l44 pk msg sig ctx = some true) := by
  have I := verify4_iff pk key hkey hpk E xs impl helper fw ksz kof X po mo so co msg sig ctx A hsl hcl hm hs hc
  exact ⟨I, I.trans (L7.verdict_iff .l44 pk msg sig ctx hcl true)⟩

/-- FIPS accepts: the frame ends, and every halted result it reaches is the success word. -/
theorem accept4_gen (hb : FIPS204.Verdict .l44 pk msg sig ctx true) :
    Ends5 E xs (.ret (wordBytes 1)) ∧ ∀ r, Halted5 r → Ends5 E xs r → r = .ret (wordBytes 1) := by
  have h := (verify4_iff pk key hkey hpk E xs impl helper fw ksz kof X po mo so co msg sig ctx A hsl hcl hm hs hc).2 hb
  exact ⟨h, fun r hr hE => ends5_unique E xs r _ hE h hr trivial⟩

/-- FIPS rejects: no run of the frame ends with the success word. -/
theorem reject4_gen (hb : ¬ FIPS204.Verdict .l44 pk msg sig ctx true) :
    ∀ m' buf', ¬ Reach5 E xs ((.run ⟨0, [], fun _ => 0, 0⟩, 0), []) ((.ret (wordBytes 1), m'), buf') :=
  fun m' buf' h => hb
    ((verify4_iff pk key hkey hpk E xs impl helper fw ksz kof X po mo so co msg sig ctx A hsl hcl hm hs hc).1
      ⟨m', buf', h⟩)

/-- FIPS rejects and some n-block tape supplies the challenge: the frame returns the word 0. -/
theorem reject4_halts_gen (hb : ¬ FIPS204.Verdict .l44 pk msg sig ctx true) (n : Nat) (c : Nat → Nat)
    (hcs : sampleNoble .l44 (signs ((xofN (hOf hS) keccakF n).ball (sig.take 32)))
      (draws ((xofN (hOf hS) keccakF n).ball (sig.take 32))) = some c) :
    RunEnd5 E xs ⟨0, [], fun _ => 0, 0⟩ [] (.ret (wordBytes 0)) := by
  obtain ⟨b, hcb⟩ := core_some_of_sample_ctx _ key msg sig ctx c hcs
  cases b with
  | true =>
    exfalso
    apply hb
    obtain ⟨a, c0, hk⟩ := hkey
    have hk' := MLDSA.KS.Host.key_at .l44 a c0 pk key hk a (n + 1) (Nat.le_refl _)
    have hcr := hcb
    rw [← MLDSA.KS.H44.core_xofN44 (fips a (n + 1)) (hOf hS) keccakF n (L16i.xofN44_hS a n)] at hcr
    have hv := MLDSA.KS.H44.verify_of_core44 _ pk msg sig ctx key hk' hpk hcl true hcr
    refine ⟨a, n + 1, ?_⟩
    rw [← fips_standard]
    exact (FIPS204.accept_iff _ _ _ _ _ _).mpr hv
  | false =>
    exact verify4_n key hS E xs impl helper fw ksz kof X po mo so co msg sig ctx A hsl hcl hm hs hc n false hcb ⟨c, hcs⟩

end Generic

/-! The headlines. -/

/-- **The context entry of DFS44G3 is correct, with no hypothesis on the code**: for the contract deployed by its
    constructor, `verify(bytes,bytes,bytes,bytes)` returns the word 1 iff FIPS 204 ML-DSA-44.Verify with context
    accepts, iff Anthropic's ML_DSA.Verify (L7) with context accepts (signature of 2,420 bytes, context of at most
    255 bytes, every message length; transcripts of exactly 800 bytes go through the host's own sponge). -/
theorem dfs44g3_correct_ctx_closed (pk : Bytes) (key : Key)
    (hkey : ∃ a c, expandNoble .l44 (fips a c) pk = some key) (hpk : pk.length = 1312)
    (C : Ctx) (D : CtorCtxG C L16d.S.initCode) (out : List Nat) (made : List (Nat × List Nat))
    (hret : Returns C out made)
    (W : Codes) (hW : Installed W C out made) (E : Env3) (xs : Nat → Nat) (hE : RunsCode E (W C.self))
    (CM : CallModelM E W C.self) (CH : CallModelH E W C.self) (CR : CallModelR E W C.self)
    (K : KeyEnv E xs key 53110 53046)
    (po mo so co : Nat) (msg sig ctx : Bytes) (A : Abi4 E po mo so co msg.length sig.length ctx.length)
    (hsl : sig.length = 2420) (hcl : ctx.length ≤ 255)
    (hm : SigAt E.toEnv.cd (4 + mo + 32) msg) (hs : SigAt E.toEnv.cd (4 + so + 32) sig)
    (hc' : SigAt E.toEnv.cd (4 + co + 32) ctx) (hcdz : ∀ i, E.cdsize ≤ i → E.toEnv.cd i = 0) :
    (Ends5 E xs (.ret (wordBytes 1)) ↔ FIPS204.Verdict .l44 pk msg sig ctx true) ∧
    (Ends5 E xs (.ret (wordBytes 1)) ↔ L7.AVerify .l44 pk msg sig ctx = some true) :=
  correct4_gen pk key hkey hpk E xs _ _ _ _ _ (env4_S key C D out made hret W hW E xs hE CM CH CR hcdz K)
    po mo so co msg sig ctx A hsl hcl hm hs hc'

/-- **The context entry of DFS44G3C is correct, with no hypothesis on the code**, same statement. -/
theorem dfs44g3c_correct_ctx_closed (pk : Bytes) (key : Key)
    (hkey : ∃ a c, expandNoble .l44 (fips a c) pk = some key) (hpk : pk.length = 1312)
    (C : Ctx) (D : CtorCtxG C L16d.C.initCode) (out : List Nat) (made : List (Nat × List Nat))
    (hret : Returns C out made)
    (W : Codes) (hW : Installed W C out made) (E : Env3) (xs : Nat → Nat) (hE : RunsCode E (W C.self))
    (CM : CallModelM E W C.self) (CH : CallModelH E W C.self) (CR : CallModelR E W C.self)
    (K : KeyEnv E xs key 47723 47659)
    (po mo so co : Nat) (msg sig ctx : Bytes) (A : Abi4 E po mo so co msg.length sig.length ctx.length)
    (hsl : sig.length = 2420) (hcl : ctx.length ≤ 255)
    (hm : SigAt E.toEnv.cd (4 + mo + 32) msg) (hs : SigAt E.toEnv.cd (4 + so + 32) sig)
    (hc' : SigAt E.toEnv.cd (4 + co + 32) ctx) (hcdz : ∀ i, E.cdsize ≤ i → E.toEnv.cd i = 0) :
    (Ends5 E xs (.ret (wordBytes 1)) ↔ FIPS204.Verdict .l44 pk msg sig ctx true) ∧
    (Ends5 E xs (.ret (wordBytes 1)) ↔ L7.AVerify .l44 pk msg sig ctx = some true) :=
  correct4_gen pk key hkey hpk E xs _ _ _ _ _ (env4_C key C D out made hret W hW E xs hE CM CH CR hcdz K)
    po mo so co msg sig ctx A hsl hcl hm hs hc'

/-- **DFS44G3, context entry, the two sides stated apart.** -/
theorem dfs44g3_ctx_closed_sides (pk : Bytes) (key : Key)
    (hkey : ∃ a c, expandNoble .l44 (fips a c) pk = some key) (hpk : pk.length = 1312)
    (C : Ctx) (D : CtorCtxG C L16d.S.initCode) (out : List Nat) (made : List (Nat × List Nat))
    (hret : Returns C out made)
    (W : Codes) (hW : Installed W C out made) (E : Env3) (xs : Nat → Nat) (hE : RunsCode E (W C.self))
    (CM : CallModelM E W C.self) (CH : CallModelH E W C.self) (CR : CallModelR E W C.self)
    (K : KeyEnv E xs key 53110 53046)
    (po mo so co : Nat) (msg sig ctx : Bytes) (A : Abi4 E po mo so co msg.length sig.length ctx.length)
    (hsl : sig.length = 2420) (hcl : ctx.length ≤ 255)
    (hm : SigAt E.toEnv.cd (4 + mo + 32) msg) (hs : SigAt E.toEnv.cd (4 + so + 32) sig)
    (hc' : SigAt E.toEnv.cd (4 + co + 32) ctx) (hcdz : ∀ i, E.cdsize ≤ i → E.toEnv.cd i = 0) :
    (FIPS204.Verdict .l44 pk msg sig ctx true →
      Ends5 E xs (.ret (wordBytes 1)) ∧ ∀ r, Halted5 r → Ends5 E xs r → r = .ret (wordBytes 1)) ∧
    (¬ FIPS204.Verdict .l44 pk msg sig ctx true →
      ∀ m' buf', ¬ Reach5 E xs ((.run ⟨0, [], fun _ => 0, 0⟩, 0), []) ((.ret (wordBytes 1), m'), buf')) ∧
    (¬ FIPS204.Verdict .l44 pk msg sig ctx true → ∀ (n : Nat) (c : Nat → Nat),
      sampleNoble .l44 (signs ((xofN (hOf hS) keccakF n).ball (sig.take 32)))
        (draws ((xofN (hOf hS) keccakF n).ball (sig.take 32))) = some c →
      RunEnd5 E xs ⟨0, [], fun _ => 0, 0⟩ [] (.ret (wordBytes 0))) := by
  have X := env4_S key C D out made hret W hW E xs hE CM CH CR hcdz K
  exact ⟨accept4_gen pk key hkey hpk E xs _ _ _ _ _ X po mo so co msg sig ctx A hsl hcl hm hs hc',
    reject4_gen pk key hkey hpk E xs _ _ _ _ _ X po mo so co msg sig ctx A hsl hcl hm hs hc',
    reject4_halts_gen pk key hkey hpk E xs _ _ _ _ _ X po mo so co msg sig ctx A hsl hcl hm hs hc'⟩

/-- **DFS44G3C, context entry, the two sides stated apart.** -/
theorem dfs44g3c_ctx_closed_sides (pk : Bytes) (key : Key)
    (hkey : ∃ a c, expandNoble .l44 (fips a c) pk = some key) (hpk : pk.length = 1312)
    (C : Ctx) (D : CtorCtxG C L16d.C.initCode) (out : List Nat) (made : List (Nat × List Nat))
    (hret : Returns C out made)
    (W : Codes) (hW : Installed W C out made) (E : Env3) (xs : Nat → Nat) (hE : RunsCode E (W C.self))
    (CM : CallModelM E W C.self) (CH : CallModelH E W C.self) (CR : CallModelR E W C.self)
    (K : KeyEnv E xs key 47723 47659)
    (po mo so co : Nat) (msg sig ctx : Bytes) (A : Abi4 E po mo so co msg.length sig.length ctx.length)
    (hsl : sig.length = 2420) (hcl : ctx.length ≤ 255)
    (hm : SigAt E.toEnv.cd (4 + mo + 32) msg) (hs : SigAt E.toEnv.cd (4 + so + 32) sig)
    (hc' : SigAt E.toEnv.cd (4 + co + 32) ctx) (hcdz : ∀ i, E.cdsize ≤ i → E.toEnv.cd i = 0) :
    (FIPS204.Verdict .l44 pk msg sig ctx true →
      Ends5 E xs (.ret (wordBytes 1)) ∧ ∀ r, Halted5 r → Ends5 E xs r → r = .ret (wordBytes 1)) ∧
    (¬ FIPS204.Verdict .l44 pk msg sig ctx true →
      ∀ m' buf', ¬ Reach5 E xs ((.run ⟨0, [], fun _ => 0, 0⟩, 0), []) ((.ret (wordBytes 1), m'), buf')) ∧
    (¬ FIPS204.Verdict .l44 pk msg sig ctx true → ∀ (n : Nat) (c : Nat → Nat),
      sampleNoble .l44 (signs ((xofN (hOf hS) keccakF n).ball (sig.take 32)))
        (draws ((xofN (hOf hS) keccakF n).ball (sig.take 32))) = some c →
      RunEnd5 E xs ⟨0, [], fun _ => 0, 0⟩ [] (.ret (wordBytes 0))) := by
  have X := env4_C key C D out made hret W hW E xs hE CM CH CR hcdz K
  exact ⟨accept4_gen pk key hkey hpk E xs _ _ _ _ _ X po mo so co msg sig ctx A hsl hcl hm hs hc',
    reject4_gen pk key hkey hpk E xs _ _ _ _ _ X po mo so co msg sig ctx A hsl hcl hm hs hc',
    reject4_halts_gen pk key hkey hpk E xs _ _ _ _ _ X po mo so co msg sig ctx A hsl hcl hm hs hc'⟩

/-- **With L3c's self-call model `CallModelG`.** -/
theorem dfs44g3_correct_ctx_closed_G (pk : Bytes) (key : Key)
    (hkey : ∃ a c, expandNoble .l44 (fips a c) pk = some key) (hpk : pk.length = 1312)
    (C : Ctx) (D : CtorCtxG C L16d.S.initCode) (out : List Nat) (made : List (Nat × List Nat))
    (hret : Returns C out made)
    (W : Codes) (hW : Installed W C out made) (E : Env3) (xs : Nat → Nat) (hE : RunsCode E (W C.self))
    (CM : CallModelG E W C.self) (K : KeyEnv E xs key 53110 53046)
    (po mo so co : Nat) (msg sig ctx : Bytes) (A : Abi4 E po mo so co msg.length sig.length ctx.length)
    (hsl : sig.length = 2420) (hcl : ctx.length ≤ 255)
    (hm : SigAt E.toEnv.cd (4 + mo + 32) msg) (hs : SigAt E.toEnv.cd (4 + so + 32) sig)
    (hc' : SigAt E.toEnv.cd (4 + co + 32) ctx) (hcdz : ∀ i, E.cdsize ≤ i → E.toEnv.cd i = 0) :
    (Ends5 E xs (.ret (wordBytes 1)) ↔ FIPS204.Verdict .l44 pk msg sig ctx true) ∧
    (Ends5 E xs (.ret (wordBytes 1)) ↔ L7.AVerify .l44 pk msg sig ctx = some true) :=
  dfs44g3_correct_ctx_closed pk key hkey hpk C D out made hret W hW E xs hE (CallModelM.of_G CM)
    (CallModelH.of_G CM) (CallModelR.of_G CM) K po mo so co msg sig ctx A hsl hcl hm hs hc' hcdz

/-- **DFS44G3C with `CallModelG`.** -/
theorem dfs44g3c_correct_ctx_closed_G (pk : Bytes) (key : Key)
    (hkey : ∃ a c, expandNoble .l44 (fips a c) pk = some key) (hpk : pk.length = 1312)
    (C : Ctx) (D : CtorCtxG C L16d.C.initCode) (out : List Nat) (made : List (Nat × List Nat))
    (hret : Returns C out made)
    (W : Codes) (hW : Installed W C out made) (E : Env3) (xs : Nat → Nat) (hE : RunsCode E (W C.self))
    (CM : CallModelG E W C.self) (K : KeyEnv E xs key 47723 47659)
    (po mo so co : Nat) (msg sig ctx : Bytes) (A : Abi4 E po mo so co msg.length sig.length ctx.length)
    (hsl : sig.length = 2420) (hcl : ctx.length ≤ 255)
    (hm : SigAt E.toEnv.cd (4 + mo + 32) msg) (hs : SigAt E.toEnv.cd (4 + so + 32) sig)
    (hc' : SigAt E.toEnv.cd (4 + co + 32) ctx) (hcdz : ∀ i, E.cdsize ≤ i → E.toEnv.cd i = 0) :
    (Ends5 E xs (.ret (wordBytes 1)) ↔ FIPS204.Verdict .l44 pk msg sig ctx true) ∧
    (Ends5 E xs (.ret (wordBytes 1)) ↔ L7.AVerify .l44 pk msg sig ctx = some true) :=
  dfs44g3c_correct_ctx_closed pk key hkey hpk C D out made hret W hW E xs hE (CallModelM.of_G CM)
    (CallModelH.of_G CM) (CallModelR.of_G CM) K po mo so co msg sig ctx A hsl hcl hm hs hc' hcdz

/-! The rejections of the context entry before the verification. -/

/-- A revert is not the success word. -/
theorem not_ok_of_rev (E : Env3) (xs : Nat → Nat) (b : List Nat)
    (R : RunEnd5 E xs ⟨0, [], fun _ => 0, 0⟩ [] (.rev b)) : ¬ Ends5 E xs (.ret (wordBytes 1)) := by
  intro h
  have e := ends5_unique E xs _ _ h (ends5_of E xs _ R) trivial trivial
  cases e

/-- **A signature whose length is not 2,420 makes the context entry revert** (any code with `HCode`). -/
theorem ctx_len_reverts (E : Env3) (xs : Nat → Nat) (impl helper fw ksz kof : Nat)
    (HC : L16d.H.HCode E impl helper fw ksz kof)
    (po mo so co ml sl cl : Nat) (A : Abi4 E po mo so co ml sl cl) (hsl : sl ≠ 2420) :
    ∃ b, RunEnd5 E xs ⟨0, [], fun _ => 0, 0⟩ [] (.rev b) ∧ ¬ Ends5 E xs (.ret (wordBytes 1)) := by
  obtain ⟨b, R⟩ := entry_len4 E impl helper fw ksz kof HC po mo so co ml sl cl A hsl [] (fun _ => 0) 0 []
  have R5 := end5_of_end E xs (by intro e; cases e) R
  exact ⟨b, R5, not_ok_of_rev E xs b R5⟩

/-- **A context longer than 255 bytes makes the context entry revert** (any code with `HCode`). -/
theorem ctx_long_reverts (E : Env3) (xs : Nat → Nat) (impl helper fw ksz kof : Nat)
    (HC : L16d.H.HCode E impl helper fw ksz kof)
    (po mo so co ml cl : Nat) (A : Abi4 E po mo so co ml 2420 cl) (hcl : 255 < cl) :
    ∃ b, RunEnd5 E xs ⟨0, [], fun _ => 0, 0⟩ [] (.rev b) ∧ ¬ Ends5 E xs (.ret (wordBytes 1)) := by
  obtain ⟨b, R⟩ := entry_ctx4 E impl helper fw ksz kof HC po mo so co ml cl A hcl [] (fun _ => 0) 0 []
  have R5 := end5_of_end E xs (by intro e; cases e) R
  exact ⟨b, R5, not_ok_of_rev E xs b R5⟩

/-- **Deployed DFS44G3: the rejections of the context entry.** -/
theorem dfs44g3_ctx_rejects (C : Ctx) (D : CtorCtxG C L16d.S.initCode) (out : List Nat)
    (made : List (Nat × List Nat)) (hret : Returns C out made) (W : Codes) (hW : Installed W C out made) (E : Env3)
    (xs : Nat → Nat) (hE : RunsCode E (W C.self)) (po mo so co ml sl cl : Nat) (A : Abi4 E po mo so co ml sl cl) :
    (sl ≠ 2420 → ∃ b, RunEnd5 E xs ⟨0, [], fun _ => 0, 0⟩ [] (.rev b) ∧ ¬ Ends5 E xs (.ret (wordBytes 1))) ∧
    (sl = 2420 → 255 < cl →
      ∃ b, RunEnd5 E xs ⟨0, [], fun _ => 0, 0⟩ [] (.rev b) ∧ ¬ Ends5 E xs (.ret (wordBytes 1))) := by
  have HC := L16d.deployed_hcodeS C D out made hret W hW E hE
  exact ⟨fun h => ctx_len_reverts E xs _ _ _ _ _ HC po mo so co ml sl cl A h,
    fun h1 h2 => ctx_long_reverts E xs _ _ _ _ _ HC po mo so co ml cl (h1 ▸ A) h2⟩

/-- **Deployed DFS44G3C: the rejections of the context entry.** -/
theorem dfs44g3c_ctx_rejects (C : Ctx) (D : CtorCtxG C L16d.C.initCode) (out : List Nat)
    (made : List (Nat × List Nat)) (hret : Returns C out made) (W : Codes) (hW : Installed W C out made) (E : Env3)
    (xs : Nat → Nat) (hE : RunsCode E (W C.self)) (po mo so co ml sl cl : Nat) (A : Abi4 E po mo so co ml sl cl) :
    (sl ≠ 2420 → ∃ b, RunEnd5 E xs ⟨0, [], fun _ => 0, 0⟩ [] (.rev b) ∧ ¬ Ends5 E xs (.ret (wordBytes 1))) ∧
    (sl = 2420 → 255 < cl →
      ∃ b, RunEnd5 E xs ⟨0, [], fun _ => 0, 0⟩ [] (.rev b) ∧ ¬ Ends5 E xs (.ret (wordBytes 1))) := by
  have HC := L16d.deployed_hcodeC C D out made hret W hW E hE
  exact ⟨fun h => ctx_len_reverts E xs _ _ _ _ _ HC po mo so co ml sl cl A h,
    fun h1 h2 => ctx_long_reverts E xs _ _ _ _ _ HC po mo so co ml cl (h1 ▸ A) h2⟩

end L16m
