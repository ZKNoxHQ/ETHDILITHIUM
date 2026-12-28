/- SPDX-License-Identifier: MIT
   L10: the account model of the headline theorem, and the environment of DFQ65X2 derived from it.

   `CallModelD E W s helper` keeps, of L3b's `CallModel` and `CallModel4`, exactly the clauses that the
   proofs use, each stated as "the call runs the callee's code":
   * `straight`: a call to an account other than the helper returns what the straight-line model `exec`
     of its code returns (L3b's `CallModel.straight`, without the helper; used for the terminal kernel T
     and the four key contracts);
   * `self`: a call of the verifier to itself returns what a frame of model Evm3 running its code
     returns (L3b's `CallModel.frame` at `s` only);
   * `helper`: a call to the helper on an input of fewer than 2^256 − 136 bytes returns what a frame of
     model Evm4 running its code returns (L3b's `CallModel4.frame` at `helper`, with the bound of L2d's
     `HelperCallB`).

   It is implied by `CallModel ∧ CallModel4` (`CallModelD.of_world`). The helper's frame clause is
   bounded because the unbounded one is inconsistent with any statement of the helper's answers on huge
   inputs (L2d, §3: on 2^256 + 800 bytes the dispatch computes 800 − cdsize mod 2^256 = 0, takes the
   800-byte path and returns cdsize bytes); the answers on the huge lengths are the separate hypothesis
   `hhuge`.

   `deployed_env`: from the deployment (`CtorCtx`, `Returns`, `Installed`), the frame running the
   installed code (`RunsCode`), `CallModelD`, EXTCODECOPY (`ExtCodeOf`), the helper's EXTCODEHASH, the
   helper's code (`W helper = helperImg`, L2's image), `hhuge`, `hcdz` and the key registration (`KeyReg`),
   the three environment hypotheses of the frame theorems hold: `HostEnv … shakeH …`, `PermEnv … keccakF`
   and `RawCode` of the self-call frames. -/
import Headline.IffH
import MLDSA.KS.Deploy.HelperW
set_option autoImplicit false
set_option relaxedAutoImplicit false
set_option linter.deprecated false

namespace L10
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Q MLDSA.KS.Deploy
open MLDSA.KS.Slab (slabCode_exec)

/-- The calls of frame E run the code of the callee (the clauses used by the proofs; see the header). -/
structure CallModelD (E : Env3) (W : Codes) (s helper : Nat) : Prop where
  straight : ∀ a, a ≠ helper → ∀ I o, exec ((W a).map UInt8.ofNat) (cdOfL I) = .returned o →
    E.toEnv.call a I = some o
  self : ∀ I, ∃ F : Env3, FrameOf F (W s) s I ∧
    ∀ B m', Reach3 F (.run ⟨0, [], fun _ => 0, 0⟩, 0) (.ret B, m') → E.toEnv.call s I = some B ∧ ∀ v ∈ B, v < 256
  helper : ∀ I, I.length + 136 < 2 ^ 256 → ∃ F : Env3, FrameOf F (W helper) helper I ∧
    ∀ B m' buf', Reach4 F ((.run ⟨0, [], fun _ => 0, 0⟩, 0), []) ((.ret B, m'), buf') →
      E.toEnv.call helper I = some B

/-- `CallModelD` is weaker than L3b's `CallModel` with `CallModel4`. -/
theorem CallModelD.of_world {E : Env3} {W : Codes} (s helper : Nat) (CM : CallModel E W) (CM4 : CallModel4 E W) :
    CallModelD E W s helper :=
  ⟨fun a _ => CM.straight a, fun I => CM.frame s I, fun I _ => CM4.frame helper I⟩

/-! The self-calls. -/

/-- The frame of a self-call with calldata K. -/
noncomputable def selfOf {E : Env3} {W : Codes} {s helper : Nat} (CM : CallModelD E W s helper) (K : List Nat) :
    Env3 :=
  Classical.choose (CM.self K)

theorem selfOf_spec {E : Env3} {W : Codes} {s helper : Nat} (CM : CallModelD E W s helper) (K : List Nat) :
    FrameOf (selfOf CM K) (W s) s K ∧
    ∀ B m', Reach3 (selfOf CM K) (.run ⟨0, [], fun _ => 0, 0⟩, 0) (.ret B, m') →
      E.toEnv.call s K = some B ∧ ∀ v ∈ B, v < 256 :=
  Classical.choose_spec (CM.self K)

theorem selfCall_of_D (E : Env3) (W : Codes) (s helper : Nat) (CM : CallModelD E W s helper) (h hs T : Nat)
    (hW : W s = rtOut h s hs T) (hsl : s < 2 ^ 256) : Host.SelfCall E s (selfOf CM) where
  cd K := (selfOf_spec CM K).1.cd
  size K := (selfOf_spec CM K).1.size
  code K := kernelCode_of_rt _ h s hs T (fun p => by rw [(selfOf_spec CM K).1.code p, hW])
    (selfOf_spec CM K).1.jd (selfOf_spec CM K).1.self hsl
  ret K := (selfOf_spec CM K).2

theorem rawCode_of_D (E : Env3) (W : Codes) (s helper : Nat) (CM : CallModelD E W s helper) (h hs T : Nat)
    (hW : W s = rtOut h s hs T) (K : List Nat) : Dec.RawCode (selfOf CM K) 1037 :=
  rawCode_of_rt _ h s hs T (fun p => by rw [(selfOf_spec CM K).1.code p, hW]) (selfOf_spec CM K).1.jd

/-! The helper. -/

/-- A frame running the image of L2 holds the jump destinations of the sponge paths. -/
theorem helper_jdS (F : Env3) (hR : RunsCode F helperImg) (d : Nat) (hd : d ∈ Helper.sJds) :
    F.toEnv.jd d = true := by
  have hlt : d < Helper.helperLen := by have := Helper.sJds_le d hd; unfold Helper.helperLen; omega
  obtain ⟨r, b⟩ := Helper.sJds_valid d hd
  have hc : ∀ p, p ≤ d → F.toEnv.code p = Helper.helperByte p := fun p hp => by
    rw [hR.code, helperImg_getD p (by omega)]
  apply hR.jd
  unfold isJD
  have w := walk_fuel _ _ _ _ (walk_of_reaches _ d hc _ 0 r)
  rw [Nat.sub_zero] at w
  rw [w, hc d (Nat.le_refl d), b]
  rfl

open Classical in
/-- The frame of a helper call with calldata K (L2d's `calleeW` on the lengths outside `CallModelD.helper`). -/
noncomputable def helperOf {E : Env3} {W : Codes} {s helper : Nat} (CM : CallModelD E W s helper) (K : List Nat) :
    Env3 :=
  if h : K.length + 136 < 2 ^ 256 then Classical.choose (CM.helper K h) else Helper.calleeW K

theorem helperOf_spec {E : Env3} {W : Codes} {s helper : Nat} (CM : CallModelD E W s helper) (K : List Nat)
    (h : K.length + 136 < 2 ^ 256) :
    FrameOf (helperOf CM K) (W helper) helper K ∧
    ∀ B m' buf', Reach4 (helperOf CM K) ((.run ⟨0, [], fun _ => 0, 0⟩, 0), []) ((.ret B, m'), buf') →
      E.toEnv.call helper K = some B := by
  unfold helperOf
  rw [dif_pos h]
  exact Classical.choose_spec (CM.helper K h)

/-- **L2d's `HelperCallB` from the account model**, when the helper's code is the image of L2. -/
theorem helperCallB_of_D (E : Env3) (W : Codes) (s helper : Nat) (CM : CallModelD E W s helper)
    (hH : W helper = helperImg) : Helper.HelperCallB E helper (helperOf CM) where
  cd K := by
    by_cases h : K.length + 136 < 2 ^ 256
    · exact (helperOf_spec CM K h).1.cd
    · unfold helperOf; rw [dif_neg h]; rfl
  size K := by
    by_cases h : K.length + 136 < 2 ^ 256
    · exact (helperOf_spec CM K h).1.size
    · unfold helperOf; rw [dif_neg h]; rfl
  code K p hp := by
    by_cases h : K.length + 136 < 2 ^ 256
    · rw [(helperOf_spec CM K h).1.code p, hH, helperImg_getD p hp]
    · unfold helperOf; rw [dif_neg h]; exact if_pos hp
  jd K d hd := by
    by_cases h : K.length + 136 < 2 ^ 256
    · exact helper_jd _ (hH ▸ (helperOf_spec CM K h).1.toRunsCode) d hd
    · unfold helperOf; rw [dif_neg h]; exact decide_eq_true (List.mem_append_left _ hd)
  jdS K d hd := by
    by_cases h : K.length + 136 < 2 ^ 256
    · exact helper_jdS _ (hH ▸ (helperOf_spec CM K h).1.toRunsCode) d hd
    · unfold helperOf; rw [dif_neg h]; exact decide_eq_true (List.mem_append_right _ hd)
  ret K B m' buf' hb hr := (helperOf_spec CM K hb).2 B m' buf' hr

/-- The answers of the helper, from its code and `hhuge`. -/
theorem helperRest_of_D (E : Env3) (W : Codes) (s helper : Nat) (CM : CallModelD E W s helper)
    (hH : W helper = helperImg)
    (hhuge : ∀ I, Helper.HugeLen I.length → E.toEnv.call helper I = some (Host.shakeK (I.map (· % 256)))) :
    HelperRest E Helper.shakeH helper where
  shake := Helper.helper_shake4 E helper _ (helperCallB_of_D E W s helper CM hH) hhuge
  shakeLen I := by unfold Helper.shakeH; split <;> exact Host.shakeK_length _
  shakeBytes I := by unfold Helper.shakeH; split <;> exact Host.shakeK_lt _

/-! The terminal kernel and the key contracts. -/

theorem helperImg_length : helperImg.length = 17175 := by
  unfold helperImg; rw [List.length_map, List.length_range]; rfl

theorem term_of_D (E : Env3) (W : Codes) (s helper : Nat) (CM : CallModelD E W s helper) (T : Nat)
    (hT : W T = imgLit) (hH : W helper = helperImg) :
    ∃ pad : List UInt8, ∀ I, E.toEnv.call T I = runCode (QTerm.termImage ++ pad) I := by
  have hne : T ≠ helper := by
    intro e; subst e
    have := congrArg List.length (hT.symm.trans hH)
    rw [imgLit_length, helperImg_length] at this
    exact absurd this (by decide)
  refine ⟨[], fun I => ?_⟩
  rw [List.append_nil, runCode_of _ _ _ (QTerm.term_exec (cdOfL I))]
  apply CM.straight T hne
  rw [hT, imgLit_image]
  exact QTerm.term_exec _

theorem keyHelperRest_of_D (E : Env3) (W : Codes) (s helper : Nat) (CM : CallModelD E W s helper)
    (hH : W helper = helperImg) (hX : ExtCodeOf E W) (key : Key)
    (H : List Nat → List Nat) (addr : Nat → Nat) (dir : Nat → List UInt8)
    (K : KeyReg E W key addr dir) (R : HelperRest E H helper) : KeyHelperRest E key H helper addr dir where
  shake := R.shake
  shakeLen := R.shakeLen
  shakeBytes := R.shakeBytes
  root := K.root
  addrLt := K.addrLt
  codeBytes i := by
    rw [hX, K.code 0 (by decide), getD_map_toNat]
    exact UInt8.toNat_lt _
  dirAddr cc hcc i hi := by
    rw [hX, K.code 0 (by decide), getD_map_toNat, List.getD_eq_getElem?_getD, List.getElem?_append_right
      (by rw [slabCode_length]; omega), slabCode_length, show 22074 + 32 * cc + i - 22074 = 32 * cc + i by omega,
      ← List.getD_eq_getElem?_getD]
    exact K.dirAddr cc hcc i hi
  dirTr i hi := by
    rw [hX, K.code 0 (by decide), getD_map_toNat, List.getD_eq_getElem?_getD, List.getElem?_append_right
      (by rw [slabCode_length]; omega), slabCode_length, show 22074 + 96 + i - 22074 = 96 + i by omega,
      ← List.getD_eq_getElem?_getD]
    exact K.dirTr i hi
  trLen := K.trLen
  slab cc hcc I := by
    have hne : addr cc ≠ helper := by
      intro e
      have := congrArg List.length ((K.code cc hcc).symm.trans (e ▸ hH))
      rw [List.length_map, List.length_append, slabCode_length, helperImg_length] at this
      omega
    rw [runCode_of _ _ _ (slabCode_exec key 1 cc (by decide) (by decide) (cdOfL I) (dir cc))]
    apply CM.straight _ hne
    rw [K.code cc hcc, map_ofNat_toNat]
    exact slabCode_exec key 1 cc (by decide) (by decide) _ _

/-! The environment of the frame theorems. -/

/-- **The environment of DFQ65X2 from its deployment and the account model.** -/
theorem deployed_env (key : Key) (C : Ctx) (helper : Nat) (D : CtorCtx C helper) (out : List Nat) (T : Nat)
    (hret : Returns C out [(T, imgLit)]) (W : Codes) (hW : Installed W C out [(T, imgLit)])
    (E : Env3) (hE : RunsCode E (W C.self)) (CM : CallModelD E W C.self helper) (hX : ExtCodeOf E W)
    (hhash : E.codehash helper = C.codehash helper) (hH : W helper = helperImg)
    (hhuge : ∀ I, Helper.HugeLen I.length → E.toEnv.call helper I = some (Host.shakeK (I.map (· % 256))))
    (hcdz : ∀ i, E.cdsize ≤ i → E.toEnv.cd i = 0)
    (addr : Nat → Nat) (dir : Nat → List UInt8) (K : KeyReg E W key addr dir) :
    Host.HostEnv E key Helper.shakeH C.self helper (C.codehash helper) C.self T (selfOf CM) addr dir ∧
      Host.PermEnv E helper Host.keccakF ∧ ∀ K, Dec.RawCode (selfOf CM K) 1037 := by
  obtain ⟨T', _, hT', hm', hout⟩ := deploy_returns C helper D out _ hret
  have hTT : T = T' := congrArg (fun l => (l.headD (0, [])).1) hm'
  subst hTT
  have hWs : W C.self = rtOut helper C.self (C.codehash helper) T := by rw [hW.self, hout]
  have hWT : W T = imgLit := hW.made (T, imgLit) (List.mem_singleton.mpr rfl)
  have R := keyHelperRest_of_D E W C.self helper CM hH hX key _ addr dir K
    (helperRest_of_D E W C.self helper CM hH hhuge)
  have hc : ∀ p, E.toEnv.code p = (rtOut helper C.self (C.codehash helper) T).getD p 0 := by
    intro p; rw [hE.code p, hWs]
  have g := jd_rt_all E _ _ _ _ hc hE.jd _ gjd_rt
  have hh : helper < 2 ^ 256 := by have := D.helperLt; omega
  refine ⟨?_, Helper.permEnv_of_codeB E helper _ (helperCallB_of_D E W C.self helper CM hH) hcdz,
    rawCode_of_D E W C.self helper CM helper (C.codehash helper) T hWs⟩
  exact
  { host := hostCode_of_rt E helper C.self (C.codehash helper) T hc hh D.self (D.codehash helper)
      (jd_rt_all E _ _ _ _ hc hE.jd _ hostJD_rt) (g 22241 (by decide)) (g 22289 (by decide))
    stage := recCode_of_rt E helper C.self (C.codehash helper) T hc (by omega)
      (jd_rt_all E _ _ _ _ hc hE.jd _ recJD_rt) (g 13182 (by decide))
    glue := (deployed_regions _ _ _ _ _ hc).2.2.2.2.2.2.2.2.2.2.2.2.2.2.2.2.2.2.2.2.2.2.2
    inv := deployed_inv _ _ _ _ _ hc
    gjd := fun t ht => g t (by simp only [List.mem_cons, List.mem_nil_iff, or_false] at ht ⊢; omega)
    tLt := by omega
    self := selfCall_of_D E W C.self helper CM helper (C.codehash helper) T hWs D.self
    helperHash := hhash
    shake := R.shake, shakeLen := R.shakeLen, shakeBytes := R.shakeBytes
    term := term_of_D E W C.self helper CM T hWT hH
    root := R.root, addrLt := R.addrLt, codeBytes := R.codeBytes, dirAddr := R.dirAddr, dirTr := R.dirTr,
    trLen := R.trLen, slab := R.slab }

end L10
