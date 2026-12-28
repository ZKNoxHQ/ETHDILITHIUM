/- SPDX-License-Identifier: MIT
   L3c: the account model of DFQ65G2/G3 and their environment derived from the deployment.

   * `CallModelG E W s`: a call of frame E runs the code of the callee:
     - `straight`: a call to any account returns what the straight-line model `exec` of its code returns (L3b's
       `CallModel.straight`; used for the two slab key contracts);
     - `self`: a call of the verifier to itself (the forward kernel, the inlined SHAKE helper, the raw
       permutation, the terminal) runs a frame F of the installed code at s with the call's calldata; a return of
       F in Evm3 is the call's result (bytes), and so is a return of F in Evm4 (MSTORE8) when the input has fewer
       than 2^256 − 136 bytes. One frame serves both clauses (the existential leaves its gas, calls and storage
       free). The Evm4 clause is bounded for the reason given in L10 (`CallModelD`); the answers on the huge
       marked inputs are the separate hypothesis `hhuge`.
   * `KeyRegG`: the registration of the key in two slab contracts (`slabCode key 2 k ++ dir k`, k < 2); slot 0
     holds the address of contract 0, whose directory holds the address of contract 1, then tr.

   `deployed_envG2`: from `CtorCtxG`, `Returns`, `Installed`, `RunsCode`, `CallModelG`, `ExtCodeOf` and
   `KeyRegG`, the hypotheses `HostEnvGS`, `HelperCallG` and `hraw` of L4e's `dfq65g2_correct` hold, with
   impl = helper = the address of deployment and the self-call frames of `CallModelG`. The same for G3. -/
import L3c.Deploy
import L3c.InvG2
import L3c.InvG3
import L3c.KerG2
import L3c.KerG3
import MLDSA.KS.Deploy.Keys

set_option autoImplicit false
set_option relaxedAutoImplicit false
set_option linter.deprecated false

namespace L3c
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Q MLDSA.KS.Deploy
open MLDSA.KS.Slab
open MLDSA.KS.L4e (HelperCallG HostEnvGS HostEnvG3S)

/-! The slab key contracts of two units. -/

theorem slabImage2_length (KK : Nat → Nat × Nat × Nat) (AA TT : Nat → Nat → Nat → Nat) :
    (slabImage 2 KK AA TT).length = 44026 := by
  have e : (slabProg 2 KK AA TT).map shp = (slabProg 2 zK zH zH).map shp := by
    simp only [slabProg, List.map_append]
    rw [quartetsOps_shp]
  have h0 : (slabImage 2 zK zH zH).length = 44026 := by
    have := congrArg List.length template_eq2
    rw [List.length_map] at this
    rw [this]; decide +kernel
  unfold slabImage at *
  rw [← assemble_len_shp, e, assemble_len_shp, h0]

theorem slabCode2_length (key : Key) (c : Nat) : (slabCode key 2 c).length = 44026 := slabImage2_length _ _ _

/-- The registration of the key: slot 0 holds the address of key contract 0; key contract k (k < 2) at `addr k`
    has the code `slabCode key 2 k ++ dir k`; the directory of contract 0 holds the address of contract 1 (a
    32-byte big-endian word), then tr. -/
structure KeyRegG (E : Env3) (W : Codes) (key : Key) (addr : Nat → Nat) (dir : Nat → List UInt8) : Prop where
  root : E.sload 0 = addr 0
  addrLt : ∀ k, addr k < 2^256
  code : ∀ k, k < 2 → W (addr k) = (slabCode key 2 k ++ dir k).map UInt8.toNat
  dirAddr : ∀ i, i < 32 → ((dir 0).getD i 0).toNat = Dec.bt i (addr 1)
  dirTr : ∀ i, i < 64 → ((dir 0).getD (32 + i) 0).toNat = (key.tr.getD i 0).toNat
  trLen : key.tr.length = 64

/-- The calls of frame E run the code of the callee (see the header). -/
structure CallModelG (E : Env3) (W : Codes) (s : Nat) : Prop where
  straight : ∀ a I o, exec ((W a).map UInt8.ofNat) (cdOfL I) = .returned o → E.toEnv.call a I = some o
  self : ∀ I, ∃ F : Env3, FrameOf F (W s) s I ∧
    (∀ B m', Reach3 F (.run ⟨0, [], fun _ => 0, 0⟩, 0) (.ret B, m') →
      E.toEnv.call s I = some B ∧ ∀ v ∈ B, v < 256) ∧
    (I.length + 136 < 2 ^ 256 → ∀ B m' buf', Reach4 F ((.run ⟨0, [], fun _ => 0, 0⟩, 0), []) ((.ret B, m'), buf') →
      E.toEnv.call s I = some B)

/-- The frame of a self-call with calldata K. -/
noncomputable def selfOfG {E : Env3} {W : Codes} {s : Nat} (CM : CallModelG E W s) (K : List Nat) : Env3 :=
  Classical.choose (CM.self K)

theorem selfOfG_spec {E : Env3} {W : Codes} {s : Nat} (CM : CallModelG E W s) (K : List Nat) :
    FrameOf (selfOfG CM K) (W s) s K ∧
    (∀ B m', Reach3 (selfOfG CM K) (.run ⟨0, [], fun _ => 0, 0⟩, 0) (.ret B, m') →
      E.toEnv.call s K = some B ∧ ∀ v ∈ B, v < 256) ∧
    (K.length + 136 < 2 ^ 256 → ∀ B m' buf', Reach4 (selfOfG CM K) ((.run ⟨0, [], fun _ => 0, 0⟩, 0), [])
      ((.ret B, m'), buf') → E.toEnv.call s K = some B) :=
  Classical.choose_spec (CM.self K)

/-- The slab fields of `HostEnvG(3)` from the account model. -/
theorem slab_of_world (E : Env3) (W : Codes) (s : Nat) (CM : CallModelG E W s) (key : Key) (addr : Nat → Nat)
    (dir : Nat → List UInt8) (K : KeyRegG E W key addr dir) :
    ∀ k, k < 2 → ∀ I, E.toEnv.call (addr k) I = runCode (Slab.slabCode key 2 k ++ dir k) I := by
  intro k hk I
  rw [runCode_of _ _ _ (slabCode_exec key 2 k (by decide) (by decide) (cdOfL I) (dir k))]
  apply CM.straight
  rw [K.code k hk, map_ofNat_toNat]
  exact slabCode_exec key 2 k (by decide) (by decide) _ _

theorem codeBytes_of_world (E : Env3) (W : Codes) (hX : ExtCodeOf E W) (key : Key) (addr : Nat → Nat)
    (dir : Nat → List UInt8) (K : KeyRegG E W key addr dir) (i : Nat) : E.extcode (addr 0) i < 256 := by
  rw [hX, K.code 0 (by decide), getD_map_toNat]
  exact UInt8.toNat_lt _

theorem dirAddr_of_world (E : Env3) (W : Codes) (hX : ExtCodeOf E W) (key : Key) (addr : Nat → Nat)
    (dir : Nat → List UInt8) (K : KeyRegG E W key addr dir) (i : Nat) (hi : i < 32) :
    E.extcode (addr 0) (44026 + i) = Dec.bt i (addr 1) := by
  rw [hX, K.code 0 (by decide), getD_map_toNat, List.getD_eq_getElem?_getD, List.getElem?_append_right
    (by rw [slabCode2_length]; omega), slabCode2_length, show 44026 + i - 44026 = i by omega,
    ← List.getD_eq_getElem?_getD]
  exact K.dirAddr i hi

theorem dirTr_of_world (E : Env3) (W : Codes) (hX : ExtCodeOf E W) (key : Key) (addr : Nat → Nat)
    (dir : Nat → List UInt8) (K : KeyRegG E W key addr dir) (i : Nat) (hi : i < 64) :
    E.extcode (addr 0) (44026 + 32 + i) = (key.tr.getD i 0).toNat := by
  rw [hX, K.code 0 (by decide), getD_map_toNat, List.getD_eq_getElem?_getD, List.getElem?_append_right
    (by rw [slabCode2_length]; omega), slabCode2_length, show 44026 + 32 + i - 44026 = 32 + i by omega,
    ← List.getD_eq_getElem?_getD]
  exact K.dirTr i hi

/-! DFQ65G2. -/

/-- The code of a frame of the installed runtime. -/
theorem code_rtG2 (C : Ctx) (out : List Nat) (W : Codes) (hW : W C.self = out)
    (hout : out = rtO G2.TOP G2.N G2.ps C.self) (F : Env3) (hF : RunsCode F (W C.self)) :
    ∀ p, F.toEnv.code p = (rtO G2.TOP G2.N G2.ps C.self).getD p 0 := by
  intro p; rw [hF.code, hW, hout]

/-- **The environment of DFQ65G2 from its deployment and the account model.** -/
theorem deployed_envG2 (key : Key) (C : Ctx) (D : CtorCtxG C G2.initCode) (out : List Nat)
    (made : List (Nat × List Nat)) (hret : Returns C out made) (W : Codes) (hW : Installed W C out made)
    (E : Env3) (hE : RunsCode E (W C.self)) (CM : CallModelG E W C.self) (hX : ExtCodeOf E W)
    (addr : Nat → Nat) (dir : Nat → List UInt8) (K : KeyRegG E W key addr dir) :
    HostEnvGS E key C.self C.self (selfOfG CM) addr dir ∧ HelperCallG E C.self (selfOfG CM) ∧
      (∀ K, Dec.RawCode (selfOfG CM K) 40162) := by
  obtain ⟨-, -, hout⟩ := deployG2_returns C D out made hret
  have hs : C.self < 2 ^ 256 := by have := D.self; omega
  have hc := code_rtG2 C out W hW.self hout E hE
  have hcK : ∀ K, ∀ p, (selfOfG CM K).toEnv.code p = (rtO G2.TOP G2.N G2.ps C.self).getD p 0 := fun K =>
    code_rtG2 C out W hW.self hout _ (selfOfG_spec CM K).1.toRunsCode
  have hjK : ∀ K, JdOK (selfOfG CM K) := fun K => (selfOfG_spec CM K).1.jd
  have g := G2.jdL E C.self hc hE.jd _ G2.jd_more
  refine ⟨?_, ⟨fun K => G2.helperFrame_of_rt _ C.self (hcK K) (hjK K),
    fun K B m' buf' hb hr => (selfOfG_spec CM K).2.2 hb B m' buf' hr⟩,
    fun K => G2.rawCode_of_rt _ C.self (hcK K) (hjK K)⟩
  exact
  { host := G2.hostCode_of_rt E C.self hc hE.jd hs
    jt := g _ (by decide)
    glue := G2.seg E C.self hc G2.r_glue
    inv := G2.deployed_invG2 C.self _ hc
    gjd := fun t ht => g t (List.mem_append_left _ (by simp only [List.mem_cons, List.mem_nil_iff, or_false] at ht ⊢; omega))
    self :=
    { cd := fun K => (selfOfG_spec CM K).1.cd
      size := fun K => (selfOfG_spec CM K).1.size
      code := fun K => G2.kernelCode_of_rt _ C.self (hcK K) (hjK K) (selfOfG_spec CM K).1.self hs
      ret := fun K => (selfOfG_spec CM K).2.1 }
    root := K.root
    addrLt := K.addrLt
    codeBytes := codeBytes_of_world E W hX key addr dir K
    dirAddr := dirAddr_of_world E W hX key addr dir K
    dirTr := dirTr_of_world E W hX key addr dir K
    trLen := K.trLen
    slab := slab_of_world E W C.self CM key addr dir K }

/-! DFQ65G3. -/

theorem code_rtG3 (C : Ctx) (out : List Nat) (W : Codes) (hW : W C.self = out)
    (hout : out = rtO G3.TOP G3.N G3.ps C.self) (F : Env3) (hF : RunsCode F (W C.self)) :
    ∀ p, F.toEnv.code p = (rtO G3.TOP G3.N G3.ps C.self).getD p 0 := by
  intro p; rw [hF.code, hW, hout]

/-- **The environment of DFQ65G3 from its deployment and the account model.** -/
theorem deployed_envG3 (key : Key) (C : Ctx) (D : CtorCtxG C G3.initCode) (out : List Nat)
    (made : List (Nat × List Nat)) (hret : Returns C out made) (W : Codes) (hW : Installed W C out made)
    (E : Env3) (hE : RunsCode E (W C.self)) (CM : CallModelG E W C.self) (hX : ExtCodeOf E W)
    (addr : Nat → Nat) (dir : Nat → List UInt8) (K : KeyRegG E W key addr dir) :
    HostEnvG3S E key C.self C.self (selfOfG CM) addr dir ∧ HelperCallG E C.self (selfOfG CM) ∧
      (∀ K, Deep.G3Code (selfOfG CM K) 40162) := by
  obtain ⟨-, -, hout⟩ := deployG3_returns C D out made hret
  have hs : C.self < 2 ^ 256 := by have := D.self; omega
  have hc := code_rtG3 C out W hW.self hout E hE
  have hcK : ∀ K, ∀ p, (selfOfG CM K).toEnv.code p = (rtO G3.TOP G3.N G3.ps C.self).getD p 0 := fun K =>
    code_rtG3 C out W hW.self hout _ (selfOfG_spec CM K).1.toRunsCode
  have hjK : ∀ K, JdOK (selfOfG CM K) := fun K => (selfOfG_spec CM K).1.jd
  have g := G3.jdL E C.self hc hE.jd _ G3.jd_more
  refine ⟨?_, ⟨fun K => G3.helperFrame_of_rt _ C.self (hcK K) (hjK K),
    fun K B m' buf' hb hr => (selfOfG_spec CM K).2.2 hb B m' buf' hr⟩,
    fun K => G3.g3Code_of_rt _ C.self (hcK K) (hjK K)⟩
  exact
  { host := G3.hostCode_of_rt E C.self hc hE.jd hs
    jt := g _ (by decide)
    glue := G3.seg E C.self hc G3.r_glue
    inv := G3.deployed_invG3 C.self _ hc
    gjd := fun t ht => g t (List.mem_append_left _ (by simp only [List.mem_cons, List.mem_nil_iff, or_false] at ht ⊢; omega))
    self :=
    { cd := fun K => (selfOfG_spec CM K).1.cd
      size := fun K => (selfOfG_spec CM K).1.size
      code := fun K => G3.kernelCode_of_rt _ C.self (hcK K) (hjK K) (selfOfG_spec CM K).1.self hs
      ret := fun K => (selfOfG_spec CM K).2.1 }
    root := K.root
    addrLt := K.addrLt
    codeBytes := codeBytes_of_world E W hX key addr dir K
    dirAddr := dirAddr_of_world E W hX key addr dir K
    dirTr := dirTr_of_world E W hX key addr dir K
    trLen := K.trLen
    slab := slab_of_world E W C.self CM key addr dir K }

end L3c
