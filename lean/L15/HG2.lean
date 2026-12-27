/- SPDX-License-Identifier: MIT
   L15: DFQ65G2 (ML-DSA-65, generic key, two slabs) in the world model.

   `patchG`: the ideal oracle, patched on the self-calls `wordBytes markG ++ J` with `HugeG |J|` (≥ 2^256 - 168
   bytes, which no world frame can make: such a frame leaves the model, `WOut`); there it answers `shakeM J`.
   L3c's `hhuge` holds for the patched frame by definition, `CallModelG` is derived from the world (the marked
   self-calls never return in the frame: L4e's `noRet3_marked`).

   `rtG2_noExt`: no instruction start of the runtime holds EXTCODESIZE, whatever the immutables (`wcheck`).

   `dfq65g2_world`, `dfq65g2_world_ctx`: L3c's `dfq65g2_correct_deployed(_ctx)` in the world model. Of L3c's
   hypotheses, `D`, `hret`, `hW`, `hE`, `CM`, `hX`, `hcdz` and `hhuge` are derived. -/
import L15.H65
import L3c.Witness
set_option autoImplicit false
set_option relaxedAutoImplicit false
set_option linter.deprecated false
set_option maxRecDepth 100000

namespace L15
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Evm5 MLDSA.KS.Q
open MLDSA.KS.Host (Abi3 Abi4 SigAt Ends)
open MLDSA.KS.Deploy (Codes Installed Ctx Returns codeOf FrameOf RunsCode)
open MLDSA.KS.L4e (HugeG)
open MLDSA.KS.Host.M (shakeM)
open L3c (rtO imgB inP CtorCtxG KeyRegG CallModelG)

/-! The patched oracle (generic in the runtime). -/

/-- Marked huge self-calls. -/
def MarkedHuge (J : List Nat) : Prop := ∃ J', J = wordBytes markG ++ J' ∧ HugeG J'.length

open Classical in
/-- The ideal oracle, answering `shakeM` on the marked huge self-calls of s. -/
noncomputable def patchG (s : Nat) (Q : Nat → List Nat → Option (List Nat)) : Nat → List Nat → Option (List Nat) :=
  fun b J => if b = s ∧ MarkedHuge J then some (shakeM (J.drop 32)) else Q b J

theorem markedHuge_len (J : List Nat) (h : MarkedHuge J) : ¬ J.length + 136 < 2 ^ 256 := by
  obtain ⟨J', rfl, hJ⟩ := h
  unfold HugeG at hJ
  rw [List.length_append, Host.wordBytes_length]
  omega

theorem patchG_unmarked (s : Nat) (Q : Nat → List Nat → Option (List Nat)) (b : Nat) (J : List Nat)
    (h : ¬ MarkedHuge J) : patchG s Q b J = Q b J := by
  unfold patchG; rw [if_neg (fun e => h e.2)]

theorem patchG_other (s : Nat) (Q : Nat → List Nat → Option (List Nat)) (b : Nat) (J : List Nat)
    (h : b ≠ s) : patchG s Q b J = Q b J := by
  unfold patchG; rw [if_neg (fun e => h e.1)]

theorem patchG_small (s : Nat) (Q : Nat → List Nat → Option (List Nat)) :
    ∀ b J, J.length < MAXCD → patchG s Q b J = Q b J := fun b J h =>
  patchG_unmarked s Q b J (fun hm => markedHuge_len J hm (by
    unfold MAXCD at h; have : (2 : Nat) ^ 32 + 136 < 2 ^ 256 := by decide
    omega))

/-- The frame of a transaction to a G-contract (ideal calls, patched on the marked huge self-calls). -/
noncomputable def topHG (X : Ext) (w : World) (a : Nat) (I : List Nat) (v : Nat) : Env3 :=
  frame X w (patchG a (callI X w 1024)) a I v

theorem topHG_hhuge (X : Ext) (w : World) (s : Nat) (I : List Nat) (v : Nat) :
    ∀ J, HugeG J.length → (topHG X w s I v).toEnv.call s (wordBytes markG ++ J) = some (shakeM J) :=
  fun J hJ => by
    show patchG s _ s _ = _
    unfold patchG
    rw [if_pos ⟨rfl, J, rfl, hJ⟩, List.drop_left' (Host.wordBytes_length markG)]

/-- `CallModelG` of the patched frame, for a runtime whose straight-line runs fail and whose marked self-calls
    never return. -/
theorem callModelG_world (X : Ext) (w : World) (s : Nat) (I : List Nat) (v : Nat)
    (hex : ∀ cd, exec ((codesOf w s).map UInt8.ofNat) cd = .failed)
    (hmk : ∀ J B m', ¬ Reach3 (frame X w (callI X w 1023) s (wordBytes markG ++ J) 0)
      (.run ⟨0, [], fun _ => 0, 0⟩, 0) (.ret B, m')) :
    CallModelG (topHG X w s I v) (codesOf w) s where
  straight a J o h := by
    show patchG s (callI X w (1023 + 1)) a J = some o
    by_cases ha : a = s
    · subst ha; rw [hex] at h; cases h
    · rw [patchG_other s _ a J ha]; exact callI_of_exec X w 1023 a J o h
  self J := ⟨frame X w (callI X w 1023) s J 0, frame_frameOf X w _ s J 0, fun B m' h => by
      show patchG s (callI X w (1023 + 1)) s J = some B ∧ _
      by_cases hm : MarkedHuge J
      · obtain ⟨J', rfl, -⟩ := hm; exact absurd h (hmk J' B m')
      · rw [patchG_unmarked s _ s J hm]; exact callI_of_reach3 X w 1023 s J B m' h,
    fun hl B m' b' h => by
      show patchG s (callI X w (1023 + 1)) s J = some B
      rw [patchG_unmarked s _ s J (fun hm => markedHuge_len J hm hl)]
      exact callI_of_reach4 X w 1023 s J B m' b' h⟩

theorem keyRegG_frame (X : Ext) (w : World) (Q Q' : Nat → List Nat → Option (List Nat)) (a : Nat) (I : List Nat)
    (v : Nat) (W : Codes) (key : Key) (addr : Nat → Nat) (dir : Nat → List UInt8)
    (K : KeyRegG (frame X w Q a I v) W key addr dir) : KeyRegG (frame X w Q' a I v) W key addr dir :=
  ⟨K.root, K.addrLt, K.code, K.dirAddr, K.dirTr, K.trLen⟩

/-- The frame of a transaction runs Evm4 when no start of the code holds EXTCODESIZE (any oracle that agrees
    with the ideal one below `MAXCD`). -/
theorem world_iff4Q (X : Ext) (w : World) (Q : Nat → List Nat → Option (List Nat))
    (hQ : ∀ b J, J.length < MAXCD → Q b J = callI X w 1024 b J) (s : Nat) (I : List Nat) (v : Nat)
    (B : List Nat) (P : Prop)
    (h3b : ∀ p, Start (fun q => (codesOf w s).getD q 0) p → (codesOf w s).getD p 0 ≠ 0x3b)
    (h : Ends (frame X w Q s I v) (.ret B) ↔ P) :
    (WRet X w s I v B → P) ∧ (P → WRet X w s I v B ∨ WOut X w s I v) := by
  have hcf : (frame X w Q s I v).toEnv.code = fun q => (codesOf w s).getD q 0 := funext fun p => codeFn_eq _ p
  have hJ : JdStart (frame X w Q s I v) := fun d hd => isJD_start _ d hd
  have h3 : ∀ p, Start (frame X w Q s I v).toEnv.code p → (frame X w Q s I v).toEnv.code p ≠ 0x3b := by
    rw [hcf]; exact h3b
  refine ⟨fun hw => h.1 ?_, fun hp => ?_⟩
  · obtain ⟨m, b, hr⟩ := wret_ideal X w s I v _ hQ B hw
    exact ⟨m, b, reach4_of_reach5 _ (xsW w) hJ h3 _ hr⟩
  · obtain ⟨m, b, hr⟩ := h.2 hp
    exact ideal_wret X w s I v _ hQ B m b (reach5_of_reach4' _ (xsW w) B m b hr)

/-- The deployment facts of a G-contract (`TOP`, `N`, `ps`, init code `ic`) in the world model. -/
structure DeployG (X : Ext) (w0 : World) (s : Nat) (init : List Nat) (w2 : World) (ic : Nat → Nat)
    (TOP N : Nat) (ps : List Nat) : Prop where
  ctor : CtorCtxG (ctxD X w0 s init 0) ic
  ret : Returns (ctxD X w0 s init 0) (rtO TOP N ps s) []
  inst : Installed (codesOf w2) (ctxD X w0 s init 0) (rtO TOP N ps s) []
  code : codesOf w2 s = rtO TOP N ps s

/-- A G-contract created in the world model (given the deployment theorem of its constructor). -/
theorem worldG (X : Ext) (w0 : World) (creator : Nat) (init : List Nat) (ic : Nat → Nat) (TOP N : Nat)
    (ps : List Nat) (hinit : codeOf init = ic)
    (hdep : ∀ (C : Ctx), CtorCtxG C ic → ∀ out made, Returns C out made →
      C.value = 0 ∧ made = [] ∧ out = rtO TOP N ps C.self)
    (hne : 0 < TOP)
    (s : Nat) (w1 : World) (hd : Deployed X w0 creator init 0 s w1) (w2 : World) (hk : CodeKept w1 w2) :
    DeployG X w0 s init w2 ic TOP N ps := by
  have D : CtorCtxG (ctxD X w0 s init 0) ic :=
    ⟨hinit, by rw [hd.addr]; exact X.newLt creator init⟩
  obtain ⟨out, made, hret, hw1⟩ := hd.ran
  obtain ⟨-, hmade, hout⟩ := hdep _ D out made hret
  subst hmade
  have hout' : out = rtO TOP N ps s := hout
  subst hout'
  have hob : ByteList (rtO TOP N ps s) := by
    intro x hx
    unfold rtO at hx
    obtain ⟨i, _, rfl⟩ := List.mem_map.1 hx
    unfold L3c.outV
    split
    · exact Nat.mod_lt _ (by decide)
    · unfold MLDSA.KS.Deploy.getB; exact Nat.mod_lt _ (by decide)
  have hone : rtO TOP N ps s ≠ [] := by
    intro e; have h2 := congrArg List.length e
    rw [L3c.rtO_length] at h2; simp at h2; omega
  have c1s : codesOf w1 s = rtO TOP N ps s := by
    unfold codesOf; rw [hw1, install_self]; exact map_toNat_ofNat _ hob
  have c2s : codesOf w2 s = rtO TOP N ps s := by
    rw [kept_code w1 w2 hk s (ne_nil_of_codes w1 s _ c1s hone), c1s]
  exact ⟨D, hret, ⟨c2s, fun _ h => by cases h⟩, c2s⟩

end L15
