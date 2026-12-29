/- SPDX-License-Identifier: MIT
   L20b: **the headlines of DFQ44G3** (ML-DSA-44, `verify(bytes,bytes32,bytes)`), closed but for the tail
   (port of L18f/Closed.lean). **Conditional on `TailRt44G3`** (L20b/Env.lean), the statement of L20a's
   `tailSpec44G3S_rt`: at the merge with L20a each theorem below becomes closed by passing
   `fun E s hc hjd key Hm => L20a.tailSpec44G3S_rt E s hc hjd key Hm`.

   * `verifyIff44G3`: L19e's `VerifyIff44G G3.TOP G3.N G3.ps pk key (fun _ => True)` for every `pk`, `key` with
     `hkey`, `hpk`: in every frame with L19e's environment `Env44G`, the host environment (`hostEnvS_env`), the
     permutation (`L19e.permEnv_env`), the forward kernel (`L19e.fwdSpec44G3`, `fwdRaw44G3_of`) are derived and
     L20b's `dfq44g3_verify_iff_fullR` applies.
   * `dfq44g3_correct_closed`: L19e's `dfq44g3_correct_of` instantiated: the deployed contract returns the success
     word ⇔ `FIPS204.Verdict .l44 pk msg sig [] true` ⇔ `L7.AVerify .l44 pk msg sig [] = some true`.
   * `dfq44g3_closed_sides`: FIPS's verdict word whenever FIPS 204 has a verdict; no halt exactly in the case where
     the hints and the response pass and no n-block tape of the helper supplies the 39 draws.
   * `dfq44g3_correct_sel_closed`: from the selector 0x024ad318 alone (4 ≤ CALLDATASIZE < 2^64).
   * `dfq44g3_correct_world`: L15's world model (L19e's `dfq44g3_correct_world_of`). -/
import L20b.Env
import L20b.Spec
import L20b.Sel
import L19e.Headline
import L19e.World

set_option autoImplicit false
set_option relaxedAutoImplicit false
set_option linter.deprecated false

namespace L20b
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Evm5 MLDSA.KS.Q
open MLDSA.KS.Host (Abi3 Abi4 SigAt verdict keccakF tapeN cdBytes)
open MLDSA.KS.Deploy (Codes Installed RunsCode ExtCodeOf Ctx Returns codeOf)
open L5j (ExtSizeOf)
open L3c (CallModelG CtorCtxG selfOfG)
open L19e (Env44G VerifyIff44G VerifyIff44GCtx KeyReg44G KeyReg44GW)
open L15 (Ext World topG Deployed CodeKept WRet WOut)
open L16d.H (hOf)

/-- **The verify theorem of the deployed DFQ44G3** (`verify(bytes,bytes32,bytes)`, no side condition), given the
    tail (`TailRt44G3`, L20a). -/
theorem verifyIff44G3 (TR : TailRt44G3) (pk : Bytes) (key : Key)
    (hkey : ∃ a c, expandNoble .l44 (fips a c) pk = some key) (hpk : pk.length = 1312) :
    VerifyIff44G L19e.G3.TOP L19e.G3.N L19e.G3.ps pk key (fun _ => True) :=
  fun E xs _ s addr dir V po so msg sig A hml hm hs _ =>
    dfq44g3_verify_iff_fullR L19e.KC44 L19e.fwdSpec44G3 fwdRaw44G3_of pk key hkey hpk E xs s s s s (selfOfG V.cm)
      addr dir (hostEnvS_env V TR) (L19e.permEnv_env V) po so msg sig A hml hm hs

/-- **DFQ44G3 is correct** (`verify(bytes,bytes32,bytes)`, closed but for the tail `TR`): the deployed contract
    returns the success word ⇔ FIPS 204 ML-DSA-44.Verify accepts ⇔ Anthropic's ML_DSA.Verify accepts (empty
    context, 32-byte message). -/
theorem dfq44g3_correct_closed (TR : TailRt44G3) (pk : Bytes) (key : Key)
    (hkey : ∃ a c, expandNoble .l44 (fips a c) pk = some key) (hpk : pk.length = 1312)
    (C : Ctx) (D : CtorCtxG C L19e.G3.initCode) (out : List Nat) (made : List (Nat × List Nat))
    (hret : Returns C out made) (W : Codes) (hW : Installed W C out made)
    (E : Env3) (xs : Nat → Nat) (hE : RunsCode E (W C.self)) (CM : CallModelG E W C.self)
    (hX : ExtCodeOf E W) (hXS : ExtSizeOf xs W)
    (addr : Nat → Nat) (dir : Nat → List UInt8) (K : KeyReg44G E W key addr dir)
    (po so : Nat) (msg sig : Bytes) (A : Abi3 E po so sig.length)
    (hml : msg.length = 32) (hm : ∀ i, i < 32 → E.toEnv.cd (36 + i) = msg.getD i 0)
    (hs : SigAt E.toEnv.cd (4 + so + 32) sig) (hcdz : ∀ i, E.cdsize ≤ i → E.toEnv.cd i = 0) :
    (Ends5 E xs (.ret (verdict true)) ↔ FIPS204.Verdict .l44 pk msg sig [] true) ∧
    (Ends5 E xs (.ret (verdict true)) ↔ L7.AVerify .l44 pk msg sig [] = some true) :=
  L19e.dfq44g3_correct_of pk key (fun _ => True) (verifyIff44G3 TR pk key hkey hpk) C D out made hret W hW E xs hE CM
    hX hXS addr dir K po so msg sig A hml hm hs hcdz trivial

/-- **What the deployed DFQ44G3 does on every input of `verify(bytes,bytes32,bytes)`** (closed but for the tail):
    1. whenever FIPS 204 has a verdict b, the run from byte 0 returns the verdict word of b;
    2. the success word ⇔ FIPS 204 accepts;
    3. the only non-returning case: a 2,420-byte signature whose hints and response pass and whose challenge is
       supplied by no n-block tape `tapeN (hOf hS) keccakF n c̃`: then the frame does not halt (`NoHalt5`). -/
theorem dfq44g3_closed_sides (TR : TailRt44G3) (pk : Bytes) (key : Key)
    (hkey : ∃ a c, expandNoble .l44 (fips a c) pk = some key) (hpk : pk.length = 1312)
    (C : Ctx) (D : CtorCtxG C L19e.G3.initCode) (out : List Nat) (made : List (Nat × List Nat))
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
      MLDSA.KS.H44.NoHalt5 E xs ⟨0, [], fun _ => 0, 0⟩ []) := by
  have V := L19e.deployed_env44g3 key C D out made hret W hW E xs hE CM hX hXS addr dir K hcdz
  have X := hostEnvS_env V TR
  refine ⟨fun b hb => dfq44g3_verify_verdict_fullR L19e.KC44 L19e.fwdSpec44G3 fwdRaw44G3_of pk key hkey hpk E xs
      C.self C.self C.self C.self (selfOfG V.cm) addr dir X (L19e.permEnv_env V) po so msg sig A hml hm hs b hb,
    (dfq44g3_correct_closed TR pk key hkey hpk C D out made hret W hW E xs hE CM hX hXS addr dir K po so msg sig A
      hml hm hs hcdz).1, ?_⟩
  intro hl hr hn hg hnv
  exact verify3_div44G L19e.KC44 L19e.fwdSpec44G3 key L16i.hS E xs C.self C.self C.self C.self (selfOfG V.cm) addr dir
    X keccakF (refillSpec44G_of L19e.KC44 fwdRaw44G3_of key L16i.hS E xs C.self C.self C.self C.self (selfOfG V.cm)
      addr dir X keccakF (L19e.permEnv_env V)) po so msg sig A hml hm hs hl hr hn hg hnv

/-- **DFQ44G3 in the world model** (closed but for the tail): the contract created in world w0 by a transaction
    carrying the artifact's init code, called in a later world w2 with no code change and the key registered: a
    bounded return of the success word ⇒ FIPS 204 accepts; FIPS 204 accepts ⇒ the success word or a frame leaves
    the model (`WOut`); the same with Anthropic's ML_DSA.Verify. -/
theorem dfq44g3_correct_world (TR : TailRt44G3) (pk : Bytes) (key : Key)
    (hkey : ∃ a c, expandNoble .l44 (fips a c) pk = some key) (hpk : pk.length = 1312)
    (X : Ext) (w0 : World) (creator : Nat) (init : List Nat) (hinit : codeOf init = L19e.G3.initCode)
    (s : Nat) (w1 : World) (hd : Deployed X w0 creator init 0 s w1) (w2 : World) (hk : CodeKept w1 w2)
    (addr : Nat → Nat) (dir : Nat → List UInt8) (K : KeyReg44GW w2 s key addr dir)
    (I : List Nat) (v : Nat) (po so : Nat) (msg sig : Bytes) (A : Abi3 (topG X w2 s I v) po so sig.length)
    (hml : msg.length = 32) (hm : ∀ i, i < 32 → cdOfL I (36 + i) = msg.getD i 0)
    (hs : SigAt (cdOfL I) (4 + so + 32) sig) :
    ((WRet X w2 s I v (verdict true) → FIPS204.Verdict .l44 pk msg sig [] true) ∧
      (FIPS204.Verdict .l44 pk msg sig [] true → WRet X w2 s I v (verdict true) ∨ WOut X w2 s I v)) ∧
    ((WRet X w2 s I v (verdict true) → L7.AVerify .l44 pk msg sig [] = some true) ∧
      (L7.AVerify .l44 pk msg sig [] = some true → WRet X w2 s I v (verdict true) ∨ WOut X w2 s I v)) :=
  L19e.dfq44g3_correct_world_of pk key (fun _ => True) (verifyIff44G3 TR pk key hkey hpk) X w0 creator init hinit s
    w1 hd w2 hk addr dir K I v po so msg sig A hml hm hs trivial

/-- **DFQ44G3 from the selector of `verify(bytes,bytes32,bytes)` alone** (closed but for the tail): the success
    word ⇔ the calldata is that of verify3 with a 2,420-byte signature (`Abi3`) and FIPS 204 accepts (resp. L7). -/
theorem dfq44g3_correct_sel_closed (TR : TailRt44G3) (pk : Bytes) (key : Key)
    (hkey : ∃ a c, expandNoble .l44 (fips a c) pk = some key) (hpk : pk.length = 1312)
    (C : Ctx) (D : CtorCtxG C L19e.G3.initCode) (out : List Nat) (made : List (Nat × List Nat))
    (hret : Returns C out made) (W : Codes) (hW : Installed W C out made)
    (E : Env3) (xs : Nat → Nat) (hE : RunsCode E (W C.self)) (CM : CallModelG E W C.self)
    (hX : ExtCodeOf E W) (hXS : ExtSizeOf xs W)
    (addr : Nat → Nat) (dir : Nat → List UInt8) (K : KeyReg44G E W key addr dir)
    (hcdz : ∀ i, E.cdsize ≤ i → E.toEnv.cd i = 0)
    (hsel : Dec.selector E.toEnv.cd = 0x24ad318) (h4 : 4 ≤ E.cdsize) (hsz : E.cdsize < 2^64) :
    (Ends5 E xs (.ret (verdict true)) ↔ ∃ po so, Abi3 E po so 2420 ∧
      FIPS204.Verdict .l44 pk (cdBytes E 36 32) (cdBytes E (4 + so + 32) 2420) [] true) ∧
    (Ends5 E xs (.ret (verdict true)) ↔ ∃ po so, Abi3 E po so 2420 ∧
      L7.AVerify .l44 pk (cdBytes E 36 32) (cdBytes E (4 + so + 32) 2420) [] = some true) := by
  have V := L19e.deployed_env44g3 key C D out made hret W hW E xs hE CM hX hXS addr dir K hcdz
  have I := dfq44g3_verify_iff_fullR_sel L19e.KC44 L19e.fwdSpec44G3 fwdRaw44G3_of pk key hkey hpk E xs C.self C.self
    C.self C.self (selfOfG V.cm) addr dir (hostEnvS_env V TR) (L19e.permEnv_env V) hsel h4 hsz
  refine ⟨I, I.trans ?_⟩
  constructor
  · rintro ⟨po, so, A, h⟩
    exact ⟨po, so, A, (L7.verdict_iff .l44 pk _ _ [] (Nat.zero_le _) true).mp h⟩
  · rintro ⟨po, so, A, h⟩
    exact ⟨po, so, A, (L7.verdict_iff .l44 pk _ _ [] (Nat.zero_le _) true).mpr h⟩

end L20b
