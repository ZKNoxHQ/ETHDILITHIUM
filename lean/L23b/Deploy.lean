/- SPDX-License-Identifier: MIT
   L23b: **DFQ65G3 deployed with a tag after its init code** (HegotaDevnet's `Tagged._createBig`: the creation
   carries DFQ65G3.bin ++ "ZKNOXHegotaPocv24").

   `deployT_returns`: for every tag, if the constructor of `initT tag` returns, then CALLVALUE was 0, nothing was
   created and the output is the runtime of L3c (`rtO TOP N ps self`, both immutables = the address of deployment):
   the constructor copies the 64,127 bytes after its 45 bytes and never reads the tag (`codeBytes_initT`; no
   CODESIZE, no argument). `deployT_exists`: with CALLVALUE 0 it returns.

   `dfq65g3T_correct_deployed(_ctx)`: L3c's `dfq65g3_correct_deployed(_ctx)` for the tagged init code (the deployed
   runtime is the same, so L3c's theorem applies to the untagged creation frame with the same address). -/
import L23b.CtorT
import L3c.Headline
set_option autoImplicit false
set_option relaxedAutoImplicit false
set_option linter.deprecated false

namespace L23b
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Q MLDSA.KS.Deploy MLDSA.KS.Host
open MLDSA.KS.L4e (HugeG)
open MLDSA.KS.Host.M (shakeM)
open L3c (CtorCtxG rtO KeyRegG CallModelG)

/-- **The deployment of DFQ65G3 with a tag**: same outcome as without it. -/
theorem deployT_returns (tag : List Nat) (C : Ctx) (D : CtorCtxG C (initT tag)) (out : List Nat)
    (made : List (Nat × List Nat)) (hret : Returns C out made) :
    C.value = 0 ∧ made = [] ∧ out = rtO L3c.G3.TOP L3c.G3.N L3c.G3.ps C.self := by
  obtain ⟨code, size, self, value, ch, kec, cr⟩ := C
  obtain ⟨hc, -⟩ := D
  simp only at hc
  subst hc
  by_cases hv : value = 0
  · subst hv
    have h := L3c.returns_of_reach _ out made _ (T.run_ret tag size self ch kec cr) trivial hret
    rw [L3c.rd_eq] at h
    injection h with h1 h2
    refine ⟨rfl, h2.symm, ?_⟩
    rw [← h1]
    exact L3c.out_eq L3c.G3.TOP L3c.G3.off L3c.G3.N self (by decide)
  · have h := L3c.returns_of_reach _ out made _ (T.run_rev tag size self value hv ch kec cr) trivial hret
    cases h

theorem deployT_exists (tag : List Nat) (C : Ctx) (D : CtorCtxG C (initT tag)) (hv : C.value = 0) :
    Returns C (rtO L3c.G3.TOP L3c.G3.N L3c.G3.ps C.self) [] := by
  obtain ⟨code, size, self, value, ch, kec, cr⟩ := C
  obtain ⟨hc, -⟩ := D
  simp only at hc hv
  subst hc hv
  obtain ⟨n, hn⟩ := T.run_ret tag size self ch kec cr
  refine ⟨n, ?_⟩
  rw [hn, L3c.rd_eq]
  show Res.ret (readMem (L3c.mm5 L3c.G3.TOP L3c.G3.off L3c.G3.N self) 0xa0 L3c.G3.TOP) [] = _
  rw [L3c.out_eq L3c.G3.TOP L3c.G3.off L3c.G3.N self (by decide)]
  rfl

/-- The untagged creation frame at the same address. -/
def untag (C : Ctx) : Ctx := { C with code := L3c.G3.initCode }

theorem untag_facts (tag : List Nat) (C : Ctx) (D : CtorCtxG C (initT tag)) (out : List Nat)
    (made : List (Nat × List Nat)) (hret : Returns C out made) (W : Codes) (hW : Installed W C out made) :
    CtorCtxG (untag C) L3c.G3.initCode ∧
      Returns (untag C) (rtO L3c.G3.TOP L3c.G3.N L3c.G3.ps (untag C).self) [] ∧
      Installed W (untag C) (rtO L3c.G3.TOP L3c.G3.N L3c.G3.ps (untag C).self) [] := by
  obtain ⟨hv, -, hout⟩ := deployT_returns tag C D out made hret
  have D' : CtorCtxG (untag C) L3c.G3.initCode := ⟨rfl, D.self⟩
  refine ⟨D', L3c.deployG3_exists _ D' hv, ⟨?_, fun _ h => by cases h⟩⟩
  show W C.self = _
  rw [hW.self, hout]
  rfl

/-- **DFQ65G3 deployed with a tag: `verify(bytes,bytes32,bytes)`** returns the success word ⇔ FIPS 204 ⇔
    Anthropic. -/
theorem dfq65g3T_correct_deployed (pk : Bytes) (key : Key)
    (hkey : ∃ a c, expandNoble .l65 (fips a c) pk = some key) (hpk : pk.length = 1952)
    (tag : List Nat) (C : Ctx) (D : CtorCtxG C (initT tag)) (out : List Nat) (made : List (Nat × List Nat))
    (hret : Returns C out made) (W : Codes) (hW : Installed W C out made)
    (E : Env3) (hE : RunsCode E (W C.self)) (CM : CallModelG E W C.self) (hX : ExtCodeOf E W)
    (hcdz : ∀ i, E.cdsize ≤ i → E.toEnv.cd i = 0)
    (hhuge : ∀ J, HugeG J.length → E.toEnv.call C.self (wordBytes markG ++ J) = some (shakeM J))
    (addr : Nat → Nat) (dir : Nat → List UInt8) (K : KeyRegG E W key addr dir)
    (po so : Nat) (msg sig : Bytes) (A : Abi3 E po so sig.length)
    (hml : msg.length = 32) (hm : ∀ i, i < 32 → E.toEnv.cd (36 + i) = msg.getD i 0)
    (hs : SigAt E.toEnv.cd (4 + so + 32) sig) :
    (Ends E (.ret (wordBytes OKW)) ↔ FIPS204.Verdict .l65 pk msg sig [] true) ∧
    (Ends E (.ret (wordBytes OKW)) ↔ L7.AVerify .l65 pk msg sig [] = some true) := by
  obtain ⟨D', hret', hW'⟩ := untag_facts tag C D out made hret W hW
  exact L3c.dfq65g3_correct_deployed pk key hkey hpk (untag C) D' _ _ hret' W hW' E hE CM hX hcdz hhuge addr dir K
    po so msg sig A hml hm hs

/-- **DFQ65G3 deployed with a tag, context entry** `verify(bytes,bytes,bytes,bytes)`. -/
theorem dfq65g3T_correct_deployed_ctx (pk : Bytes) (key : Key)
    (hkey : ∃ a c, expandNoble .l65 (fips a c) pk = some key) (hpk : pk.length = 1952)
    (tag : List Nat) (C : Ctx) (D : CtorCtxG C (initT tag)) (out : List Nat) (made : List (Nat × List Nat))
    (hret : Returns C out made) (W : Codes) (hW : Installed W C out made)
    (E : Env3) (hE : RunsCode E (W C.self)) (CM : CallModelG E W C.self) (hX : ExtCodeOf E W)
    (hcdz : ∀ i, E.cdsize ≤ i → E.toEnv.cd i = 0)
    (hhuge : ∀ J, HugeG J.length → E.toEnv.call C.self (wordBytes markG ++ J) = some (shakeM J))
    (addr : Nat → Nat) (dir : Nat → List UInt8) (K : KeyRegG E W key addr dir)
    (po mo so co : Nat) (msg sig ctx : Bytes) (A : Abi4 E po mo so co msg.length sig.length ctx.length)
    (hm : SigAt E.toEnv.cd (4 + mo + 32) msg) (hs : SigAt E.toEnv.cd (4 + so + 32) sig)
    (hc' : SigAt E.toEnv.cd (4 + co + 32) ctx) :
    (Ends E (.ret (wordBytes 1)) ↔ FIPS204.Verdict .l65 pk msg sig ctx true) ∧
    (Ends E (.ret (wordBytes 1)) ↔ L7.AVerify .l65 pk msg sig ctx = some true) := by
  obtain ⟨D', hret', hW'⟩ := untag_facts tag C D out made hret W hW
  exact L3c.dfq65g3_correct_deployed_ctx pk key hkey hpk (untag C) D' _ _ hret' W hW' E hE CM hX hcdz hhuge addr
    dir K po mo so co msg sig ctx A hm hs hc'

end L23b
