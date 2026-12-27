/- SPDX-License-Identifier: MIT
   L16m: non-vacuity of the closed context-entry headlines of DFS44G3 / DFS44G3C, with the ACVP ML-DSA-44 key and a
   calldata of `verify(bytes,bytes,bytes,bytes)`.

   The world of L16k/L16l's witness (`L16k.W.Wk`: the deployed runtime at 1, the ACVP key contract followed by tr at
   2, every call answered by the unique Evm4 return of a fresh frame of the callee's code) with L14a's context
   calldata `cdB44` (selector 0x067874cf, empty key, message and context, a zero signature of 2,420 bytes, 2,680
   bytes of calldata): every hypothesis of `dfs44g3(c)_correct_ctx_closed` holds together, `hkey` and `hpk`
   included, and the headlines fire. -/
import L16m.Closed
import L16l.Witness
import L14a.Witness

set_option autoImplicit false
set_option linter.deprecated false

namespace L16m.W
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Evm5 MLDSA.KS.Deploy L3c
open MLDSA.KS.Q
open MLDSA.KS.Host (Abi4 SigAt)
open L16i (CallModelM CallModelR hS)
open L16k (CallModelH KeyEnv keyEnv_of)
open L16k.W (Wk envK xsK callModelM_K callModelH_K callModel_K exec_rtS exec_rtC acvpC_len bytes_of_all acvp_bytes
  acvpC_bytes acvp_tr hkeyLit)
open L16l.W (callModelR_K)

/-- The hypotheses of `dfs44g3_correct_ctx_closed` after `hkey`/`hpk`. -/
def ClosedCtxHypsS (key : Key) : Prop :=
  ∃ (C : Ctx) (out : List Nat) (made : List (Nat × List Nat)) (W : Codes) (E : Env3) (xs : Nat → Nat)
    (po mo so co : Nat) (msg sig ctx : Bytes),
    CtorCtxG C L16d.S.initCode ∧ Returns C out made ∧ Installed W C out made ∧ RunsCode E (W C.self) ∧
    CallModelM E W C.self ∧ CallModelH E W C.self ∧ CallModelR E W C.self ∧ KeyEnv E xs key 53110 53046 ∧
    Abi4 E po mo so co msg.length sig.length ctx.length ∧ sig.length = 2420 ∧ ctx.length ≤ 255 ∧
    SigAt E.toEnv.cd (4 + mo + 32) msg ∧ SigAt E.toEnv.cd (4 + so + 32) sig ∧ SigAt E.toEnv.cd (4 + co + 32) ctx ∧
    (∀ i, E.cdsize ≤ i → E.toEnv.cd i = 0)

/-- The hypotheses of `dfs44g3c_correct_ctx_closed` after `hkey`/`hpk`. -/
def ClosedCtxHypsC (key : Key) : Prop :=
  ∃ (C : Ctx) (out : List Nat) (made : List (Nat × List Nat)) (W : Codes) (E : Env3) (xs : Nat → Nat)
    (po mo so co : Nat) (msg sig ctx : Bytes),
    CtorCtxG C L16d.C.initCode ∧ Returns C out made ∧ Installed W C out made ∧ RunsCode E (W C.self) ∧
    CallModelM E W C.self ∧ CallModelH E W C.self ∧ CallModelR E W C.self ∧ KeyEnv E xs key 47723 47659 ∧
    Abi4 E po mo so co msg.length sig.length ctx.length ∧ sig.length = 2420 ∧ ctx.length ≤ 255 ∧
    SigAt E.toEnv.cd (4 + mo + 32) msg ∧ SigAt E.toEnv.cd (4 + so + 32) sig ∧ SigAt E.toEnv.cd (4 + co + 32) ctx ∧
    (∀ i, E.cdsize ≤ i → E.toEnv.cd i = 0)

/-- **Every hypothesis of `dfs44g3_correct_ctx_closed` holds together, for the ACVP ML-DSA-44 key.** -/
theorem dfs44g3_ctx_closed_nonvacuous :
    ∃ (pk : Bytes) (key : Key), (∃ a c, expandNoble .l44 (fips a c) pk = some key) ∧ pk.length = 1312 ∧
      ClosedCtxHypsS key := by
  let rt := rtO L16d.TOP L16d.S.N L16d.ps 1
  let kc := L16c.acvpCode ++ L16c.acvpTr
  let E := envK rt kc L14a.cdB44 2680
  have D : CtorCtxG (L3c.W.ctx0 L16d.S.initCode) L16d.S.initCode := L3c.W.ctx0_ctor _
  have hret : Returns (L3c.W.ctx0 L16d.S.initCode) rt [] := L16d.deployS_exists _ D rfl
  have CMk : CallModel E (Wk rt kc) := callModel_K rt kc L14a.cdB44 2680 exec_rtS (bytes_of_all _ acvp_bytes)
  have KC : L16h.KeyCall E (E.sload 0) L5j.K.keyLit := L16h.keyCall_acvp E (Wk rt kc) CMk 2 (by decide) rfl
  have hX : ExtCodeOf E (Wk rt kc) := fun _ _ => rfl
  have hXS : L5j.ExtSizeOf (xsK rt kc) (Wk rt kc) := fun _ => rfl
  have K := keyEnv_of E (Wk rt kc) (xsK rt kc) L5j.K.keyLit L16c.acvpCode hX hXS
    (by show kc = _; rw [← acvp_tr]) (fun v hv => bytes_of_all _ acvp_bytes v (List.mem_append_left _ hv))
    L5j.trLit_length KC
  rw [L16c.acvp_len] at K
  obtain ⟨A, hm, hs, hc, hz⟩ := L14a.abi4_44 E rfl rfl rfl
  exact ⟨_, _, hkeyLit, L5j.K.pkLit_length, L3c.W.ctx0 L16d.S.initCode, rt, [], Wk rt kc, E, xsK rt kc, 128, 160,
    224, 192, [], L5j.K.sig0, [], D, hret, ⟨rfl, fun _ h => by cases h⟩, ⟨fun _ => rfl, fun _ _ => rfl⟩,
    callModelM_K rt kc _ _, callModelH_K rt kc _ _, callModelR_K rt kc _ _, K, A, rfl, by decide, hm, hs, hc, hz⟩

/-- **Every hypothesis of `dfs44g3c_correct_ctx_closed` holds together, for the ACVP ML-DSA-44 key.** -/
theorem dfs44g3c_ctx_closed_nonvacuous :
    ∃ (pk : Bytes) (key : Key), (∃ a c, expandNoble .l44 (fips a c) pk = some key) ∧ pk.length = 1312 ∧
      ClosedCtxHypsC key := by
  let rt := rtO L16d.TOP L16d.C.N L16d.ps 1
  let kc := L16f.acvpCodeC ++ L16f.acvpTrC
  let E := envK rt kc L14a.cdB44 2680
  have D : CtorCtxG (L3c.W.ctx0 L16d.C.initCode) L16d.C.initCode := L3c.W.ctx0_ctor _
  have hret : Returns (L3c.W.ctx0 L16d.C.initCode) rt [] := L16d.deployC_exists _ D rfl
  have CMk : CallModel E (Wk rt kc) := callModel_K rt kc L14a.cdB44 2680 exec_rtC (bytes_of_all _ acvpC_bytes)
  have KC : L16h.KeyCall E (E.sload 0) L5j.K.keyLit := L16h.keyCall_acvpC E (Wk rt kc) CMk 2 (by decide) rfl
  have hX : ExtCodeOf E (Wk rt kc) := fun _ _ => rfl
  have hXS : L5j.ExtSizeOf (xsK rt kc) (Wk rt kc) := fun _ => rfl
  have K := keyEnv_of E (Wk rt kc) (xsK rt kc) L5j.K.keyLit L16f.acvpCodeC hX hXS
    (by show kc = _; rw [← acvp_tr, ← L16f.acvpC_root.2])
    (fun v hv => bytes_of_all _ acvpC_bytes v (List.mem_append_left _ hv)) L5j.trLit_length KC
  rw [acvpC_len] at K
  obtain ⟨A, hm, hs, hc, hz⟩ := L14a.abi4_44 E rfl rfl rfl
  exact ⟨_, _, hkeyLit, L5j.K.pkLit_length, L3c.W.ctx0 L16d.C.initCode, rt, [], Wk rt kc, E, xsK rt kc, 128, 160,
    224, 192, [], L5j.K.sig0, [], D, hret, ⟨rfl, fun _ h => by cases h⟩, ⟨fun _ => rfl, fun _ _ => rfl⟩,
    callModelM_K rt kc _ _, callModelH_K rt kc _ _, callModelR_K rt kc _ _, K, A, rfl, by decide, hm, hs, hc, hz⟩

/-- **The closed context headline fires** (DFS44G3). -/
theorem dfs44g3_ctx_closed_fires : ∃ (pk msg sig ctx : Bytes) (E : Env3) (xs : Nat → Nat),
    ((Ends5 E xs (.ret (wordBytes 1)) ↔ FIPS204.Verdict .l44 pk msg sig ctx true) ∧
      (Ends5 E xs (.ret (wordBytes 1)) ↔ L7.AVerify .l44 pk msg sig ctx = some true)) ∧
    (FIPS204.Verdict .l44 pk msg sig ctx true →
      Ends5 E xs (.ret (wordBytes 1)) ∧ ∀ r, Halted5 r → Ends5 E xs r → r = .ret (wordBytes 1)) := by
  obtain ⟨pk, key, hkey, hpk, C, out, made, W, E, xs, po, mo, so, co, msg, sig, ctx, D, hret, hW, hE, CM, CH, CR, K,
    A, hsl, hcl, hm, hs, hc, hz⟩ := dfs44g3_ctx_closed_nonvacuous
  exact ⟨pk, msg, sig, ctx, E, xs,
    dfs44g3_correct_ctx_closed pk key hkey hpk C D out made hret W hW E xs hE CM CH CR K po mo so co msg sig ctx A hsl
      hcl hm hs hc hz,
    (dfs44g3_ctx_closed_sides pk key hkey hpk C D out made hret W hW E xs hE CM CH CR K po mo so co msg sig ctx A hsl
      hcl hm hs hc hz).1⟩

/-- **The closed context headline fires** (DFS44G3C). -/
theorem dfs44g3c_ctx_closed_fires : ∃ (pk msg sig ctx : Bytes) (E : Env3) (xs : Nat → Nat),
    ((Ends5 E xs (.ret (wordBytes 1)) ↔ FIPS204.Verdict .l44 pk msg sig ctx true) ∧
      (Ends5 E xs (.ret (wordBytes 1)) ↔ L7.AVerify .l44 pk msg sig ctx = some true)) ∧
    (FIPS204.Verdict .l44 pk msg sig ctx true →
      Ends5 E xs (.ret (wordBytes 1)) ∧ ∀ r, Halted5 r → Ends5 E xs r → r = .ret (wordBytes 1)) := by
  obtain ⟨pk, key, hkey, hpk, C, out, made, W, E, xs, po, mo, so, co, msg, sig, ctx, D, hret, hW, hE, CM, CH, CR, K,
    A, hsl, hcl, hm, hs, hc, hz⟩ := dfs44g3c_ctx_closed_nonvacuous
  exact ⟨pk, msg, sig, ctx, E, xs,
    dfs44g3c_correct_ctx_closed pk key hkey hpk C D out made hret W hW E xs hE CM CH CR K po mo so co msg sig ctx A
      hsl hcl hm hs hc hz,
    (dfs44g3c_ctx_closed_sides pk key hkey hpk C D out made hret W hW E xs hE CM CH CR K po mo so co msg sig ctx A
      hsl hcl hm hs hc hz).1⟩

/-- `Env4` holds in the witness world (non-vacuity of the structure, both contracts). -/
theorem env4_nonvacuous : ∃ (key : Key) (E : Env3) (xs : Nat → Nat) (impl helper fw ksz kof : Nat),
    Env4 E xs key hS impl helper fw ksz kof := by
  obtain ⟨pk, key, hkey, hpk, C, out, made, W, E, xs, po, mo, so, co, msg, sig, ctx, D, hret, hW, hE, CM, CH, CR, K,
    A, hsl, hcl, hm, hs, hc, hz⟩ := dfs44g3_ctx_closed_nonvacuous
  exact ⟨key, E, xs, _, _, _, _, _, env4_S key C D out made hret W hW E xs hE CM CH CR hz K⟩

end L16m.W
