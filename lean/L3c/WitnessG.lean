/- SPDX-License-Identifier: MIT
   L3c: the joint non-vacuity witnesses of `dfq65g2_correct_deployed`, `dfq65g3_correct_deployed` and their
   context forms: the world of `Witness.lean` instantiated with the runtime that the artifact's constructor
   returns at address 1, and L10's ABI calldata. Only `hkey` (with `hpk`) is not constructed (see Witness.lean). -/
import L3c.Witness

set_option autoImplicit false
set_option relaxedAutoImplicit false
set_option linter.deprecated false

namespace L3c.W
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Q MLDSA.KS.Deploy MLDSA.KS.Host
open MLDSA.KS.L4e (HugeG)
open MLDSA.KS.Host.M (shakeM)

/-! DFQ65G2. -/

def rtG2 : List Nat := rtO G2.TOP G2.N G2.ps 1

theorem rtG2_returns : Returns (ctx0 G2.initCode) rtG2 [] := deployG2_exists _ (ctx0_ctor _) rfl

theorem rtW_G2 : RtW rtG2 where
  exec cd := by
    have hc : ∀ p, (fun p => rtG2.getD p 0) p = (rtO G2.TOP G2.N G2.ps 1).getD p 0 := fun _ => rfl
    have p0 := codeAt_push G2.TOP G2.N G2.ps 1 _ hc 1 G2.r_push1 0 (by simp [assemble, enc, Evm.be_length])
    have d := codeAt_seg G2.TOP G2.N G2.ps 1 _ hc 33 _ G2.r_disp
    exact exec_rt_failed rtG2 (by unfold rtG2; rw [rtO_length]; decide) p0 (d 0 (by decide)) (d 1 (by decide)) cd
  marked J B m' := by
    have hc : ∀ p, (frameW rtG2 (wordBytes markG ++ J)).toEnv.code p = (rtO G2.TOP G2.N G2.ps 1).getD p 0 :=
      fun _ => rfl
    have hj : JdOK (frameW rtG2 (wordBytes markG ++ J)) := fun _ _ => rfl
    exact L4e.noRet3_marked _ (G2.dispG_of_rt _ 1 hc hj rfl (by decide)) (G2.shakeRoute_of_rt _ 1 hc hj)
      (G2.hcode_of_rt _ 1 hc hj) J rfl B m'

/-- **Non-vacuity of `dfq65g2_correct_deployed`**: for every `pk` and `key` with `hkey`, all the other hypotheses
    hold together for some deployment, world, frame and calldata. -/
theorem dfq65g2_correct_deployed_nonvacuous (pk : Bytes) (key : Key)
    (hkey : ∃ a c, expandNoble .l65 (fips a c) pk = some key) :
    ∃ (C : Ctx) (out : List Nat) (made : List (Nat × List Nat)) (W : Codes) (E : Env3) (addr : Nat → Nat)
      (dir : Nat → List UInt8) (po so : Nat) (msg sig : Bytes),
      CtorCtxG C G2.initCode ∧ Returns C out made ∧ Installed W C out made ∧ RunsCode E (W C.self) ∧
      CallModelG E W C.self ∧ ExtCodeOf E W ∧ (∀ i, E.cdsize ≤ i → E.toEnv.cd i = 0) ∧
      (∀ J, HugeG J.length → E.toEnv.call C.self (wordBytes markG ++ J) = some (shakeM J)) ∧
      KeyRegG E W key addr dir ∧
      Abi3 E po so sig.length ∧ msg.length = 32 ∧ (∀ i, i < 32 → E.toEnv.cd (36 + i) = msg.getD i 0) ∧
      SigAt E.toEnv.cd (4 + so + 32) sig := by
  obtain ⟨a, c, hk⟩ := hkey
  have htr := L10.tr_length a c pk key hk
  obtain ⟨C, out, made, W, E, addr, dir, hcd, hn, hv, D, hret, hW, hE, CM, hX, hcdz, hhuge, K⟩ :=
    hyps_nonvacuous G2.initCode rtG2 rtW_G2 rtG2_returns key htr L10.cdA 3473 0
      (fun i hi => L10.cdA_zero i (Or.inl (by omega)))
  obtain ⟨A, hml, hm, hs, -⟩ := L10.abi3_example E hcd hn hv
  exact ⟨C, out, made, W, E, addr, dir, 96, 128, L10.msgA, L10.sigA, D, hret, hW, hE, CM, hX, hcdz, hhuge, K, A,
    hml, hm, hs⟩

/-- **Non-vacuity of `dfq65g2_correct_deployed_ctx`.** -/
theorem dfq65g2_correct_deployed_ctx_nonvacuous (pk : Bytes) (key : Key)
    (hkey : ∃ a c, expandNoble .l65 (fips a c) pk = some key) :
    ∃ (C : Ctx) (out : List Nat) (made : List (Nat × List Nat)) (W : Codes) (E : Env3) (addr : Nat → Nat)
      (dir : Nat → List UInt8) (po mo so co : Nat) (msg sig ctx : Bytes),
      CtorCtxG C G2.initCode ∧ Returns C out made ∧ Installed W C out made ∧ RunsCode E (W C.self) ∧
      CallModelG E W C.self ∧ ExtCodeOf E W ∧ (∀ i, E.cdsize ≤ i → E.toEnv.cd i = 0) ∧
      (∀ J, HugeG J.length → E.toEnv.call C.self (wordBytes markG ++ J) = some (shakeM J)) ∧
      KeyRegG E W key addr dir ∧
      Abi4 E po mo so co msg.length sig.length ctx.length ∧ SigAt E.toEnv.cd (4 + mo + 32) msg ∧
      SigAt E.toEnv.cd (4 + so + 32) sig ∧ SigAt E.toEnv.cd (4 + co + 32) ctx := by
  obtain ⟨a, c, hk⟩ := hkey
  have htr := L10.tr_length a c pk key hk
  obtain ⟨C, out, made, W, E, addr, dir, hcd, hn, hv, D, hret, hW, hE, CM, hX, hcdz, hhuge, K⟩ :=
    hyps_nonvacuous G2.initCode rtG2 rtW_G2 rtG2_returns key htr L10.cdB 3569 0
      (fun i hi => L10.cdB_zero i (by omega))
  obtain ⟨A, hm, hs, hc, -⟩ := L10.abi4_example E hcd hn hv
  exact ⟨C, out, made, W, E, addr, dir, 128, 160, 224, 192, [], L10.sigA, [], D, hret, hW, hE, CM, hX, hcdz, hhuge,
    K, A, hm, hs, hc⟩

/-! DFQ65G3. -/

def rtG3 : List Nat := rtO G3.TOP G3.N G3.ps 1

theorem rtG3_returns : Returns (ctx0 G3.initCode) rtG3 [] := deployG3_exists _ (ctx0_ctor _) rfl

theorem rtW_G3 : RtW rtG3 where
  exec cd := by
    have hc : ∀ p, (fun p => rtG3.getD p 0) p = (rtO G3.TOP G3.N G3.ps 1).getD p 0 := fun _ => rfl
    have p0 := codeAt_push G3.TOP G3.N G3.ps 1 _ hc 1 G3.r_push1 0 (by simp [assemble, enc, Evm.be_length])
    have d := codeAt_seg G3.TOP G3.N G3.ps 1 _ hc 33 _ G3.r_disp
    exact exec_rt_failed rtG3 (by unfold rtG3; rw [rtO_length]; decide) p0 (d 0 (by decide)) (d 1 (by decide)) cd
  marked J B m' := by
    have hc : ∀ p, (frameW rtG3 (wordBytes markG ++ J)).toEnv.code p = (rtO G3.TOP G3.N G3.ps 1).getD p 0 :=
      fun _ => rfl
    have hj : JdOK (frameW rtG3 (wordBytes markG ++ J)) := fun _ _ => rfl
    exact L4e.noRet3_marked _ (G3.dispG_of_rt _ 1 hc hj rfl (by decide)) (G3.shakeRoute_of_rt _ 1 hc hj)
      (G3.hcode_of_rt _ 1 hc hj) J rfl B m'

/-- **Non-vacuity of `dfq65g3_correct_deployed`.** -/
theorem dfq65g3_correct_deployed_nonvacuous (pk : Bytes) (key : Key)
    (hkey : ∃ a c, expandNoble .l65 (fips a c) pk = some key) :
    ∃ (C : Ctx) (out : List Nat) (made : List (Nat × List Nat)) (W : Codes) (E : Env3) (addr : Nat → Nat)
      (dir : Nat → List UInt8) (po so : Nat) (msg sig : Bytes),
      CtorCtxG C G3.initCode ∧ Returns C out made ∧ Installed W C out made ∧ RunsCode E (W C.self) ∧
      CallModelG E W C.self ∧ ExtCodeOf E W ∧ (∀ i, E.cdsize ≤ i → E.toEnv.cd i = 0) ∧
      (∀ J, HugeG J.length → E.toEnv.call C.self (wordBytes markG ++ J) = some (shakeM J)) ∧
      KeyRegG E W key addr dir ∧
      Abi3 E po so sig.length ∧ msg.length = 32 ∧ (∀ i, i < 32 → E.toEnv.cd (36 + i) = msg.getD i 0) ∧
      SigAt E.toEnv.cd (4 + so + 32) sig := by
  obtain ⟨a, c, hk⟩ := hkey
  have htr := L10.tr_length a c pk key hk
  obtain ⟨C, out, made, W, E, addr, dir, hcd, hn, hv, D, hret, hW, hE, CM, hX, hcdz, hhuge, K⟩ :=
    hyps_nonvacuous G3.initCode rtG3 rtW_G3 rtG3_returns key htr L10.cdA 3473 0
      (fun i hi => L10.cdA_zero i (Or.inl (by omega)))
  obtain ⟨A, hml, hm, hs, -⟩ := L10.abi3_example E hcd hn hv
  exact ⟨C, out, made, W, E, addr, dir, 96, 128, L10.msgA, L10.sigA, D, hret, hW, hE, CM, hX, hcdz, hhuge, K, A,
    hml, hm, hs⟩

/-- **Non-vacuity of `dfq65g3_correct_deployed_ctx`.** -/
theorem dfq65g3_correct_deployed_ctx_nonvacuous (pk : Bytes) (key : Key)
    (hkey : ∃ a c, expandNoble .l65 (fips a c) pk = some key) :
    ∃ (C : Ctx) (out : List Nat) (made : List (Nat × List Nat)) (W : Codes) (E : Env3) (addr : Nat → Nat)
      (dir : Nat → List UInt8) (po mo so co : Nat) (msg sig ctx : Bytes),
      CtorCtxG C G3.initCode ∧ Returns C out made ∧ Installed W C out made ∧ RunsCode E (W C.self) ∧
      CallModelG E W C.self ∧ ExtCodeOf E W ∧ (∀ i, E.cdsize ≤ i → E.toEnv.cd i = 0) ∧
      (∀ J, HugeG J.length → E.toEnv.call C.self (wordBytes markG ++ J) = some (shakeM J)) ∧
      KeyRegG E W key addr dir ∧
      Abi4 E po mo so co msg.length sig.length ctx.length ∧ SigAt E.toEnv.cd (4 + mo + 32) msg ∧
      SigAt E.toEnv.cd (4 + so + 32) sig ∧ SigAt E.toEnv.cd (4 + co + 32) ctx := by
  obtain ⟨a, c, hk⟩ := hkey
  have htr := L10.tr_length a c pk key hk
  obtain ⟨C, out, made, W, E, addr, dir, hcd, hn, hv, D, hret, hW, hE, CM, hX, hcdz, hhuge, K⟩ :=
    hyps_nonvacuous G3.initCode rtG3 rtW_G3 rtG3_returns key htr L10.cdB 3569 0
      (fun i hi => L10.cdB_zero i (by omega))
  obtain ⟨A, hm, hs, hc, -⟩ := L10.abi4_example E hcd hn hv
  exact ⟨C, out, made, W, E, addr, dir, 128, 160, 224, 192, [], L10.sigA, [], D, hret, hW, hE, CM, hX, hcdz, hhuge,
    K, A, hm, hs, hc⟩

end L3c.W
