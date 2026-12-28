/- SPDX-License-Identifier: MIT
   L16k: non-vacuity of the final headlines of DFS44G3 / DFS44G3C, closed with the ACVP ML-DSA-44 key.

   One world satisfies every hypothesis of `dfs44g3_correct_final1` (resp. `dfs44g3c_correct_final1`) together,
   `hkey` and `hpk` included:
   * the key: the ACVP ML-DSA-44 sigVer key of L5j (`K.pkLit`, `K.keyLit`, ExpandA evaluated in the kernel);
   * the creation frame `L3c.W.ctx0` runs the artifact's init code at address 1, and the constructor returns
     `rtO TOP N ps 1` (`L16d.deployS/C_exists`, the forward run);
   * accounts: 1 the runtime, 2 the ACVP key contract followed by tr (L16c `acvpCode ++ acvpTr`, resp. L16f's
     compact `acvpCodeC ++ acvpTrC`), every other account no code; SLOAD 0 is 2;
   * every call of the frame runs a fresh frame of the callee's code (`frameA`), and its answer is the unique Evm4
     return of that frame (`ans`). This gives `CallModelM`, `CallModelH` and L3b's `CallModel` (hence `KeyCall` by
     L16h's `keyCall_acvp(C)` and `KeyEnv` by `keyEnv_of`); `exec` fails on the runtime (PUSH32, DUP1, ADDRESS);
   * the calldata `cdA44` of L5j (empty key, zero message, zero signature of 2420 bytes), for which `hc` holds
     (`K.oneBlock_zero`).
   `RefillSpec` (hypothesis of `_final`) is the obligation of lot L16j; `L16i.refillSpec_sat` shows that it is
   satisfiable as a Prop (for a helper whose first block always suffices). -/
import L16k.Final
import L16k.WitnessData
import L16h.Witness
import L5j.Witness
import L3c.Witness
import L15.Sem
import L9.MemBytes

set_option autoImplicit false
set_option linter.deprecated false

namespace L16k.W
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Evm5 MLDSA.KS.Deploy L3c
open MLDSA.KS.Q
open MLDSA.KS.Host (Abi3 SigAt verdict)
open L16i (CallModelM hS)
open L16k (CallModelH KeyEnv keyEnv_of)

/-! Frames and answers. -/

/-- The frame of a call to a with calldata K: it runs the code `W a`; every pc is a jump destination. -/
def frameA (W : Codes) (a : Nat) (K : List Nat) : Env3 :=
  { toEnv := { code := fun p => (W a).getD p 0, jd := fun _ => true, cd := cdOfL K, gas := 0, call := fun _ _ => none },
    cdsize := K.length, self := a }

open Classical in
/-- What the frame returns in Evm4 (none if it does not return). -/
noncomputable def ans (W : Codes) (a : Nat) (K : List Nat) : Option (List Nat) :=
  if h : ∃ B m' buf', Reach4 (frameA W a K) L9.start4 ((.ret B, m'), buf') then some (Classical.choose h) else none

theorem ans_spec (W : Codes) (a : Nat) (K B : List Nat) (m' : Nat) (buf' : List Nat)
    (h : Reach4 (frameA W a K) L9.start4 ((.ret B, m'), buf')) : ans W a K = some B := by
  have hx : ∃ B m' buf', Reach4 (frameA W a K) L9.start4 ((.ret B, m'), buf') := ⟨B, m', buf', h⟩
  unfold ans
  rw [dif_pos hx]
  obtain ⟨m0, b0, h0⟩ := Classical.choose_spec hx
  rw [L9.reach4_ret_unique _ _ _ _ _ _ _ _ h0 h]

theorem frameOf (W : Codes) (a : Nat) (K : List Nat) : FrameOf (frameA W a K) (W a) a K :=
  ⟨⟨fun _ => rfl, fun _ _ => rfl⟩, rfl, rfl, rfl⟩

theorem frameA_byte (W : Codes) (a : Nat) (K : List Nat) : L9.ByteEnv (frameA W a K) :=
  ⟨fun _ _ _ h => by simp [frameA] at h, fun _ _ => by simp [frameA]⟩

theorem ans_of3 (W : Codes) (a : Nat) (K B : List Nat) (m' : Nat)
    (h : Reach3 (frameA W a K) (.run ⟨0, [], fun _ => 0, 0⟩, 0) (.ret B, m')) :
    ans W a K = some B ∧ ∀ v ∈ B, v < 256 := by
  refine ⟨?_, L9.reach3_ret_bytes _ (frameA_byte W a K) _ 0 (fun _ => (by decide : (0 : Nat) < 256)) B m' h⟩
  obtain ⟨buf', h4⟩ := reach4_of_reach3 _ _ _ [] h (by intro h; cases h)
  exact ans_spec W a K B m' buf' h4

/-! The world. -/

/-- The codes: 1 the runtime, 2 the key contract, every other account none. -/
def Wk (rt kc : List Nat) : Codes := fun a => if a = 1 then rt else if a = 2 then kc else []

/-- The frame of `verify`. -/
noncomputable def envK (rt kc : List Nat) (cd : Nat → UInt8) (n : Nat) : Env3 :=
  { toEnv := { code := fun p => rt.getD p 0, jd := fun _ => true, cd := cd, gas := 0, call := ans (Wk rt kc) },
    cdsize := n, self := 1, callvalue := 0, sload := fun _ => 2, extcode := fun a i => (Wk rt kc a).getD i 0 }

def xsK (rt kc : List Nat) : Nat → Nat := fun a => (Wk rt kc a).length

section
variable (rt kc : List Nat) (cd : Nat → UInt8) (n : Nat)

theorem callModelM_K : CallModelM (envK rt kc cd n) (Wk rt kc) 1 := fun J _ =>
  ⟨frameA (Wk rt kc) 1 _, frameOf _ _ _, fun B m' buf' h => ans_spec _ _ _ B m' buf' h⟩

theorem callModelH_K : CallModelH (envK rt kc cd n) (Wk rt kc) 1 := fun I _ =>
  ⟨frameA (Wk rt kc) 1 I, frameOf _ _ _, fun B m' h => ans_of3 _ _ _ B m' h⟩

theorem getD_map_ofNat (L : List Nat) (hb : ∀ v ∈ L, v < 256) (p : Nat) :
    L.getD p 0 = ((L.map UInt8.ofNat).getD p 0).toNat := by
  rw [List.getD_eq_getElem?_getD, List.getD_eq_getElem?_getD, List.getElem?_map]
  cases h : L[p]? with
  | none => rfl
  | some v =>
    have hv : v < 256 := hb v (List.mem_of_getElem? h)
    simp only [Option.map_some, Option.getD_some]
    rw [UInt8.toNat_ofNat', Nat.mod_eq_of_lt hv]

/-- L3b's call model in the witness frame, when `exec` fails on the runtime and the key contract has bytes. -/
theorem callModel_K (hx : ∀ c, exec (rt.map UInt8.ofNat) c = .failed) (hkb : ∀ v ∈ kc, v < 256) :
    CallModel (envK rt kc cd n) (Wk rt kc) where
  straight a I o h := by
    show ans (Wk rt kc) a I = some o
    by_cases h1 : a = 1
    · subst h1
      rw [show Wk rt kc 1 = rt from rfl, hx] at h
      cases h
    · have hb : ∀ v ∈ Wk rt kc a, v < 256 := by
        unfold Wk; rw [if_neg h1]; split
        · exact hkb
        · intro v hv; cases hv
      obtain ⟨m', h3⟩ := L15.exec_reach3 (frameA (Wk rt kc) a I) _ (getD_map_ofNat _ hb) o h
      exact (ans_of3 _ _ _ o m' h3).1
  frame a I := ⟨frameA (Wk rt kc) a I, frameOf _ _ _, fun B m' h => ans_of3 _ _ _ B m' h⟩

end

/-! The runtime: `exec` fails on it. -/

theorem getD_ne_lt (L : List Nat) (p : Nat) (h : L.getD p 0 ≠ 0) : p < L.length := by
  refine Classical.byContradiction fun hc => ?_
  exact h (by rw [List.getD_eq_getElem?_getD, List.getElem?_eq_none (by omega)]; rfl)

theorem exec_rtS (c : Nat → UInt8) : exec ((rtO L16d.TOP L16d.S.N L16d.ps 1).map UInt8.ofNat) c = .failed := by
  have h0 := codeAt_seg L16d.TOP L16d.S.N L16d.ps 1 _ (fun _ => rfl) 0 _ rtS_bytes.1 0 (by decide)
  have h3 := codeAt_seg L16d.TOP L16d.S.N L16d.ps 1 _ (fun _ => rfl) 33 _ rtS_bytes.2
  have h33 := h3 0 (by decide)
  have h34 := h3 1 (by decide)
  simp only [List.getD_cons_zero, List.getD_cons_succ, Nat.add_zero] at h0 h33 h34
  exact L3c.W.exec_rt_failed _ (getD_ne_lt _ 34 (by rw [h34]; decide)) h0 h33 h34 c

theorem exec_rtC (c : Nat → UInt8) : exec ((rtO L16d.TOP L16d.C.N L16d.ps 1).map UInt8.ofNat) c = .failed := by
  have h0 := codeAt_seg L16d.TOP L16d.C.N L16d.ps 1 _ (fun _ => rfl) 0 _ rtC_bytes.1 0 (by decide)
  have h3 := codeAt_seg L16d.TOP L16d.C.N L16d.ps 1 _ (fun _ => rfl) 33 _ rtC_bytes.2
  have h33 := h3 0 (by decide)
  have h34 := h3 1 (by decide)
  simp only [List.getD_cons_zero, List.getD_cons_succ, Nat.add_zero] at h0 h33 h34
  exact L3c.W.exec_rt_failed _ (getD_ne_lt _ 34 (by rw [h34]; decide)) h0 h33 h34 c

/-! The ACVP key contracts. -/

theorem acvpC_len : L16f.acvpCodeC.length = 47659 := by
  have := L16f.acvpC_root.1
  rw [List.length_append, L16f.acvpC_root.2] at this
  have h : L16c.acvpTr.length = 64 := by decide
  omega

theorem bytes_of_all (L : List Nat) (h : L.all (· < 256) = true) : ∀ v ∈ L, v < 256 := by
  intro v hv
  have := List.all_eq_true.mp h v hv
  simpa using this

/-! The hypotheses, as Props. -/

/-- The hypotheses of `dfs44g3_correct_final1` after `hkey`/`hpk`. -/
def Final1HypsS (key : Key) : Prop :=
  ∃ (C : Ctx) (out : List Nat) (made : List (Nat × List Nat)) (W : Codes) (E : Env3) (xs : Nat → Nat)
    (po so : Nat) (msg sig : Bytes),
    CtorCtxG C L16d.S.initCode ∧ Returns C out made ∧ Installed W C out made ∧ RunsCode E (W C.self) ∧
    CallModelM E W C.self ∧ CallModelH E W C.self ∧ KeyEnv E xs key 53110 53046 ∧
    Abi3 E po so sig.length ∧ msg.length = 32 ∧ (∀ i, i < 32 → E.toEnv.cd (36 + i) = msg.getD i 0) ∧
    SigAt E.toEnv.cd (4 + so + 32) sig ∧
    (FIPS204.SampleInBall .l44 (FIPS204.shake 0 1) (FIPS204.sigDecode .l44 sig).1).isSome ∧
    -- the world facts from which `KeyEnv` is derived
    CallModel E W ∧ ExtCodeOf E W ∧ L5j.ExtSizeOf xs W

/-- The hypotheses of `dfs44g3c_correct_final1` after `hkey`/`hpk`. -/
def Final1HypsC (key : Key) : Prop :=
  ∃ (C : Ctx) (out : List Nat) (made : List (Nat × List Nat)) (W : Codes) (E : Env3) (xs : Nat → Nat)
    (po so : Nat) (msg sig : Bytes),
    CtorCtxG C L16d.C.initCode ∧ Returns C out made ∧ Installed W C out made ∧ RunsCode E (W C.self) ∧
    CallModelM E W C.self ∧ CallModelH E W C.self ∧ KeyEnv E xs key 47723 47659 ∧
    Abi3 E po so sig.length ∧ msg.length = 32 ∧ (∀ i, i < 32 → E.toEnv.cd (36 + i) = msg.getD i 0) ∧
    SigAt E.toEnv.cd (4 + so + 32) sig ∧
    (FIPS204.SampleInBall .l44 (FIPS204.shake 0 1) (FIPS204.sigDecode .l44 sig).1).isSome ∧
    CallModel E W ∧ ExtCodeOf E W ∧ L5j.ExtSizeOf xs W

theorem hkeyLit : ∃ a c, expandNoble .l44 (fips a c) L5j.K.pkLit = some L5j.K.keyLit :=
  ⟨5, 0, L5j.K.expand_pkLit44 0⟩

/-- **Every hypothesis of `dfs44g3_correct_final1` holds together, for the ACVP ML-DSA-44 key.** -/
theorem dfs44g3_final1_nonvacuous_closed :
    ∃ (pk : Bytes) (key : Key), (∃ a c, expandNoble .l44 (fips a c) pk = some key) ∧ pk.length = 1312 ∧
      Final1HypsS key := by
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
  obtain ⟨A, hml, hm, hs, -⟩ := L5j.abi3_44 E rfl rfl rfl
  exact ⟨_, _, hkeyLit, L5j.K.pkLit_length, L3c.W.ctx0 L16d.S.initCode, rt, [], Wk rt kc, E, xsK rt kc, 96, 128,
    L5j.msgA, L5j.K.sig0, D, hret, ⟨rfl, fun _ h => by cases h⟩, ⟨fun _ => rfl, fun _ _ => rfl⟩,
    callModelM_K rt kc _ _, callModelH_K rt kc _ _, K, A, hml, hm, hs, L5j.K.oneBlock_zero, CMk, hX, hXS⟩

/-- **Every hypothesis of `dfs44g3c_correct_final1` holds together, for the ACVP ML-DSA-44 key** (compact key
    contract). -/
theorem dfs44g3c_final1_nonvacuous_closed :
    ∃ (pk : Bytes) (key : Key), (∃ a c, expandNoble .l44 (fips a c) pk = some key) ∧ pk.length = 1312 ∧
      Final1HypsC key := by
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
  obtain ⟨A, hml, hm, hs, -⟩ := L5j.abi3_44 E rfl rfl rfl
  exact ⟨_, _, hkeyLit, L5j.K.pkLit_length, L3c.W.ctx0 L16d.C.initCode, rt, [], Wk rt kc, E, xsK rt kc, 96, 128,
    L5j.msgA, L5j.K.sig0, D, hret, ⟨rfl, fun _ h => by cases h⟩, ⟨fun _ => rfl, fun _ _ => rfl⟩,
    callModelM_K rt kc _ _, callModelH_K rt kc _ _, K, A, hml, hm, hs, L5j.K.oneBlock_zero, CMk, hX, hXS⟩

/-- **The headline fires**: applied to the witness, `dfs44g3_correct_final1` gives its conclusion for the ACVP key. -/
theorem dfs44g3_final1_fires : ∃ (pk msg sig : Bytes) (E : Env3) (xs : Nat → Nat),
    (Ends5 E xs (.ret (verdict true)) ↔ FIPS204.Verdict .l44 pk msg sig [] true) ∧
    (Ends5 E xs (.ret (verdict true)) ↔ L7.AVerify .l44 pk msg sig [] = some true) := by
  obtain ⟨pk, key, hkey, hpk, C, out, made, W, E, xs, po, so, msg, sig, D, hret, hW, hE, CM, CH, K, A, hml, hm, hs,
    hc, -⟩ := dfs44g3_final1_nonvacuous_closed
  exact ⟨pk, msg, sig, E, xs, L16k.dfs44g3_correct_final1 pk key hkey hpk C D out made hret W hW E xs hE CM CH K po so
    msg sig A hml hm hs hc⟩

/-- **The headline fires** (DFS44G3C). -/
theorem dfs44g3c_final1_fires : ∃ (pk msg sig : Bytes) (E : Env3) (xs : Nat → Nat),
    (Ends5 E xs (.ret (verdict true)) ↔ FIPS204.Verdict .l44 pk msg sig [] true) ∧
    (Ends5 E xs (.ret (verdict true)) ↔ L7.AVerify .l44 pk msg sig [] = some true) := by
  obtain ⟨pk, key, hkey, hpk, C, out, made, W, E, xs, po, so, msg, sig, D, hret, hW, hE, CM, CH, K, A, hml, hm, hs,
    hc, -⟩ := dfs44g3c_final1_nonvacuous_closed
  exact ⟨pk, msg, sig, E, xs, L16k.dfs44g3c_correct_final1 pk key hkey hpk C D out made hret W hW E xs hE CM CH K po so
    msg sig A hml hm hs hc⟩

/-- The hypotheses of `dfs44g3_correct_final` other than `RefillSpec` hold together (the witness above), and
    `RefillSpec` is a satisfiable Prop (`L16i.refillSpec_sat`). -/
theorem dfs44g3_final_nonvacuous_but_refill :
    (∃ (pk : Bytes) (key : Key), (∃ a c, expandNoble .l44 (fips a c) pk = some key) ∧ pk.length = 1312 ∧
      Final1HypsS key) ∧
    ∀ (E : Env3) (xs : Nat → Nat) (impl helper fw kof : Nat) (key : Key),
      L16i.RefillSpec E xs impl helper fw kof (fun _ => List.replicate 136 0) key :=
  ⟨dfs44g3_final1_nonvacuous_closed, L16i.refillSpec_sat⟩

/-- Non-vacuity of `TailEnvM` (from L16h's witness of `TailEnv`). -/
theorem tailEnvM_nonvacuous : ∃ (E : Env3) (helper kof : Nat) (Hm : List Nat → List Nat) (key : Key),
    L16k.TailEnvM E helper kof Hm key := by
  obtain ⟨key, Hm, E, h⟩ := L16h.tailEnv_fires
  exact ⟨E, 1, 0, Hm, key, L16k.TailEnvM.of_T h⟩

/-- Non-vacuity of `DispCode` and `HintCode44`: a frame of the deployed runtime of DFS44G3 (resp. DFS44G3C). -/
theorem hintCode_nonvacuous (K : List Nat) :
    L16k.DispCode (frameA (Wk (rtO L16d.TOP L16d.S.N L16d.ps 1) []) 1 K) ∧
      L16k.H44.HintCode44 (frameA (Wk (rtO L16d.TOP L16d.S.N L16d.ps 1) []) 1 K) ∧
    L16k.DispCode (frameA (Wk (rtO L16d.TOP L16d.C.N L16d.ps 1) []) 1 K) ∧
      L16k.H44.HintCode44 (frameA (Wk (rtO L16d.TOP L16d.C.N L16d.ps 1) []) 1 K) :=
  ⟨L16k.RtS.dispCode_of_rt _ 1 (fun _ => rfl) (fun _ _ => rfl), L16k.RtS.hintCode_of_rt _ 1 (fun _ => rfl) (fun _ _ => rfl),
    L16k.RtC.dispCode_of_rt _ 1 (fun _ => rfl) (fun _ _ => rfl), L16k.RtC.hintCode_of_rt _ 1 (fun _ => rfl) (fun _ _ => rfl)⟩

end L16k.W
