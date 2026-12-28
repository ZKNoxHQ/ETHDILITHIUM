/- SPDX-License-Identifier: MIT
   L16l: non-vacuity of the closed headlines of DFS44G3 / DFS44G3C, with the ACVP ML-DSA-44 key.

   The world of L16k's witness (`L16k.W`: the deployed runtime at 1, the ACVP key contract followed by tr at 2,
   every call answered by the unique Evm4 return of a fresh frame of the callee's code, the calldata `cdA44`)
   also satisfies `CallModelR` (`callModelR_K`) and `hcdz` (L5j's `abi3_44`); so every hypothesis of
   `dfs44g3(c)_correct_closed` holds together, `hkey` and `hpk` included, and the headlines fire. -/
import L16l.Closed
import L16k.Witness

set_option autoImplicit false
set_option linter.deprecated false

namespace L16l.W
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Evm5 MLDSA.KS.Deploy L3c
open MLDSA.KS.Q
open MLDSA.KS.Host (Abi3 SigAt verdict encState)
open L16i (CallModelM CallModelR hS)
open L16k (CallModelH KeyEnv keyEnv_of)
open L16k.W (frameA frameOf ans_spec Wk envK xsK callModelM_K callModelH_K callModel_K exec_rtS exec_rtC acvpC_len
  bytes_of_all acvp_bytes acvpC_bytes acvp_tr hkeyLit)

/-- The self-calls on encoded states in the witness world. -/
theorem callModelR_K (rt kc : List Nat) (cd : Nat → UInt8) (n : Nat) : CallModelR (envK rt kc cd n) (Wk rt kc) 1 :=
  fun S _ => ⟨frameA (Wk rt kc) 1 (encState S), frameOf _ _ _, fun B m' buf' h => ans_spec _ _ _ B m' buf' h⟩

/-- The hypotheses of `dfs44g3_correct_closed` after `hkey`/`hpk`. -/
def ClosedHypsS (key : Key) : Prop :=
  ∃ (C : Ctx) (out : List Nat) (made : List (Nat × List Nat)) (W : Codes) (E : Env3) (xs : Nat → Nat)
    (po so : Nat) (msg sig : Bytes),
    CtorCtxG C L16d.S.initCode ∧ Returns C out made ∧ Installed W C out made ∧ RunsCode E (W C.self) ∧
    CallModelM E W C.self ∧ CallModelH E W C.self ∧ CallModelR E W C.self ∧ KeyEnv E xs key 53110 53046 ∧
    Abi3 E po so sig.length ∧ msg.length = 32 ∧ (∀ i, i < 32 → E.toEnv.cd (36 + i) = msg.getD i 0) ∧
    SigAt E.toEnv.cd (4 + so + 32) sig ∧ (∀ i, E.cdsize ≤ i → E.toEnv.cd i = 0) ∧
    -- the world facts from which `KeyEnv` is derived
    CallModel E W ∧ ExtCodeOf E W ∧ L5j.ExtSizeOf xs W

/-- The hypotheses of `dfs44g3c_correct_closed` after `hkey`/`hpk`. -/
def ClosedHypsC (key : Key) : Prop :=
  ∃ (C : Ctx) (out : List Nat) (made : List (Nat × List Nat)) (W : Codes) (E : Env3) (xs : Nat → Nat)
    (po so : Nat) (msg sig : Bytes),
    CtorCtxG C L16d.C.initCode ∧ Returns C out made ∧ Installed W C out made ∧ RunsCode E (W C.self) ∧
    CallModelM E W C.self ∧ CallModelH E W C.self ∧ CallModelR E W C.self ∧ KeyEnv E xs key 47723 47659 ∧
    Abi3 E po so sig.length ∧ msg.length = 32 ∧ (∀ i, i < 32 → E.toEnv.cd (36 + i) = msg.getD i 0) ∧
    SigAt E.toEnv.cd (4 + so + 32) sig ∧ (∀ i, E.cdsize ≤ i → E.toEnv.cd i = 0) ∧
    CallModel E W ∧ ExtCodeOf E W ∧ L5j.ExtSizeOf xs W

/-- **Every hypothesis of `dfs44g3_correct_closed` holds together, for the ACVP ML-DSA-44 key.** -/
theorem dfs44g3_closed_nonvacuous :
    ∃ (pk : Bytes) (key : Key), (∃ a c, expandNoble .l44 (fips a c) pk = some key) ∧ pk.length = 1312 ∧
      ClosedHypsS key := by
  let rt := rtO L16d.TOP L16d.S.N L16d.ps 1
  let kc := L16c.acvpCode ++ L16c.acvpTr
  let E := envK rt kc L5j.cdA44 2584
  have D : CtorCtxG (L3c.W.ctx0 L16d.S.initCode) L16d.S.initCode := L3c.W.ctx0_ctor _
  have hret : Returns (L3c.W.ctx0 L16d.S.initCode) rt [] := L16d.deployS_exists _ D rfl
  have CMk : CallModel E (Wk rt kc) := callModel_K rt kc L5j.cdA44 2584 exec_rtS (bytes_of_all _ acvp_bytes)
  have KC : L16h.KeyCall E (E.sload 0) L5j.K.keyLit := L16h.keyCall_acvp E (Wk rt kc) CMk 2 (by decide) rfl
  have hX : ExtCodeOf E (Wk rt kc) := fun _ _ => rfl
  have hXS : L5j.ExtSizeOf (xsK rt kc) (Wk rt kc) := fun _ => rfl
  have K := keyEnv_of E (Wk rt kc) (xsK rt kc) L5j.K.keyLit L16c.acvpCode hX hXS
    (by show kc = _; rw [← acvp_tr]) (fun v hv => bytes_of_all _ acvp_bytes v (List.mem_append_left _ hv))
    L5j.trLit_length KC
  rw [L16c.acvp_len] at K
  obtain ⟨A, hml, hm, hs, hz⟩ := L5j.abi3_44 E rfl rfl rfl
  exact ⟨_, _, hkeyLit, L5j.K.pkLit_length, L3c.W.ctx0 L16d.S.initCode, rt, [], Wk rt kc, E, xsK rt kc, 96, 128,
    L5j.msgA, L5j.K.sig0, D, hret, ⟨rfl, fun _ h => by cases h⟩, ⟨fun _ => rfl, fun _ _ => rfl⟩,
    callModelM_K rt kc _ _, callModelH_K rt kc _ _, callModelR_K rt kc _ _, K, A, hml, hm, hs, hz, CMk, hX, hXS⟩

/-- **Every hypothesis of `dfs44g3c_correct_closed` holds together, for the ACVP ML-DSA-44 key** (compact key
    contract). -/
theorem dfs44g3c_closed_nonvacuous :
    ∃ (pk : Bytes) (key : Key), (∃ a c, expandNoble .l44 (fips a c) pk = some key) ∧ pk.length = 1312 ∧
      ClosedHypsC key := by
  let rt := rtO L16d.TOP L16d.C.N L16d.ps 1
  let kc := L16f.acvpCodeC ++ L16f.acvpTrC
  let E := envK rt kc L5j.cdA44 2584
  have D : CtorCtxG (L3c.W.ctx0 L16d.C.initCode) L16d.C.initCode := L3c.W.ctx0_ctor _
  have hret : Returns (L3c.W.ctx0 L16d.C.initCode) rt [] := L16d.deployC_exists _ D rfl
  have CMk : CallModel E (Wk rt kc) := callModel_K rt kc L5j.cdA44 2584 exec_rtC (bytes_of_all _ acvpC_bytes)
  have KC : L16h.KeyCall E (E.sload 0) L5j.K.keyLit := L16h.keyCall_acvpC E (Wk rt kc) CMk 2 (by decide) rfl
  have hX : ExtCodeOf E (Wk rt kc) := fun _ _ => rfl
  have hXS : L5j.ExtSizeOf (xsK rt kc) (Wk rt kc) := fun _ => rfl
  have K := keyEnv_of E (Wk rt kc) (xsK rt kc) L5j.K.keyLit L16f.acvpCodeC hX hXS
    (by show kc = _; rw [← acvp_tr, ← L16f.acvpC_root.2])
    (fun v hv => bytes_of_all _ acvpC_bytes v (List.mem_append_left _ hv)) L5j.trLit_length KC
  rw [acvpC_len] at K
  obtain ⟨A, hml, hm, hs, hz⟩ := L5j.abi3_44 E rfl rfl rfl
  exact ⟨_, _, hkeyLit, L5j.K.pkLit_length, L3c.W.ctx0 L16d.C.initCode, rt, [], Wk rt kc, E, xsK rt kc, 96, 128,
    L5j.msgA, L5j.K.sig0, D, hret, ⟨rfl, fun _ h => by cases h⟩, ⟨fun _ => rfl, fun _ _ => rfl⟩,
    callModelM_K rt kc _ _, callModelH_K rt kc _ _, callModelR_K rt kc _ _, K, A, hml, hm, hs, hz, CMk, hX, hXS⟩

/-- **The closed headline fires**: applied to the witness, `dfs44g3_correct_closed` and `dfs44g3_closed_sides`
    give their conclusions for the ACVP key. -/
theorem dfs44g3_closed_fires : ∃ (pk msg sig : Bytes) (E : Env3) (xs : Nat → Nat),
    ((Ends5 E xs (.ret (verdict true)) ↔ FIPS204.Verdict .l44 pk msg sig [] true) ∧
      (Ends5 E xs (.ret (verdict true)) ↔ L7.AVerify .l44 pk msg sig [] = some true)) ∧
    (FIPS204.Verdict .l44 pk msg sig [] true →
      Ends5 E xs (.ret (verdict true)) ∧ ∀ r, Halted5 r → Ends5 E xs r → r = .ret (verdict true)) := by
  obtain ⟨pk, key, hkey, hpk, C, out, made, W, E, xs, po, so, msg, sig, D, hret, hW, hE, CM, CH, CR, K, A, hml, hm,
    hs, hz, -⟩ := dfs44g3_closed_nonvacuous
  exact ⟨pk, msg, sig, E, xs,
    L16l.dfs44g3_correct_closed pk key hkey hpk C D out made hret W hW E xs hE CM CH CR K po so msg sig A hml hm hs hz,
    (L16l.dfs44g3_closed_sides pk key hkey hpk C D out made hret W hW E xs hE CM CH CR K po so msg sig A hml hm hs
      hz).1⟩

/-- **The closed headline fires** (DFS44G3C). -/
theorem dfs44g3c_closed_fires : ∃ (pk msg sig : Bytes) (E : Env3) (xs : Nat → Nat),
    ((Ends5 E xs (.ret (verdict true)) ↔ FIPS204.Verdict .l44 pk msg sig [] true) ∧
      (Ends5 E xs (.ret (verdict true)) ↔ L7.AVerify .l44 pk msg sig [] = some true)) ∧
    (FIPS204.Verdict .l44 pk msg sig [] true →
      Ends5 E xs (.ret (verdict true)) ∧ ∀ r, Halted5 r → Ends5 E xs r → r = .ret (verdict true)) := by
  obtain ⟨pk, key, hkey, hpk, C, out, made, W, E, xs, po, so, msg, sig, D, hret, hW, hE, CM, CH, CR, K, A, hml, hm,
    hs, hz, -⟩ := dfs44g3c_closed_nonvacuous
  exact ⟨pk, msg, sig, E, xs,
    L16l.dfs44g3c_correct_closed pk key hkey hpk C D out made hret W hW E xs hE CM CH CR K po so msg sig A hml hm hs hz,
    (L16l.dfs44g3c_closed_sides pk key hkey hpk C D out made hret W hW E xs hE CM CH CR K po so msg sig A hml hm hs
      hz).1⟩

end L16l.W
