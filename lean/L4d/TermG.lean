/- SPDX-License-Identifier: MIT
   L4d: the terminal of DFQ65G2 and DFQ65G3 from the code.

   Both runtimes route a self-call whose first three bytes are zero (selector < 256) and whose
   calldata is 12,288 bytes long to the JUMPDEST at 18307, and the 21,853 bytes from 18308 on are
   the slab terminal `QTerm.termImage` byte for byte (tools/ks_termg_gen.py --check compares them
   with artifacts/DFQ65G2.bin and DFQ65G3.bin). The route, from pc 0:

     0     PUSH32 self, DUP1, ADDRESS, EQ, PUSH2 802, JUMPI        (`Dec.DispG`)
     802   JUMPDEST, selector, DUP1, PUSH4 0xface6501, EQ, PUSH2 40161, JUMPI   (not taken)
     819   DUP1, PUSH4 0xface6504, EQ, PUSH2 1129, JUMPI                        (not taken)
     830   DUP1, PUSH2 256, GT, PUSH2 844, JUMPI                                (taken)
     844   JUMPDEST, POP, CALLDATASIZE, DUP1, PUSH2 12288, EQ, PUSH2 18307, JUMPI (taken)
     18307 JUMPDEST, then termImage (straight-line, ends with RETURN(0, 13248))

   `term_route`: that frame returns `termOut cd`, which is what `runCode termImage` returns. With the
   self-call model of L4b (`SelfCallG(3).ret`), `HostEnvG(3).term` follows (`term_of_route`). -/
import MLDSA.KS.HostG2.Decode
import MLDSA.KS.HostG3.Decode

set_option autoImplicit false

namespace MLDSA.KS.L4d
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Q MLDSA.KS.Dec

/-- At 819: the selector against 0xface6504 (the SHAKE256 marker), PUSH2 1129. -/
def routeA : List Op := [.dup 1, .push 4 0xface6504, .other 0x14, .push 2 1129]

/-- At 830: 256 > selector, PUSH2 844. -/
def routeB : List Op := [.dup 1, .push 2 256, .other 0x11, .push 2 844]

/-- At 845: POP, CALLDATASIZE = 12288, PUSH2 18307. -/
def routeC : List Op := [.pop, .other 0x36, .dup 1, .push 2 12288, .other 0x14, .push 2 18307]

/-- The code of the terminal route of DFQ65G2 and DFQ65G3 in a call frame (after `Dec.DispG`). -/
structure TermRouteG (E : Env3) : Prop where
  a : CodeAt E.toEnv.code 819 ((assemble routeA).map UInt8.toNat)
  aJ : E.toEnv.code 829 = 0x57
  b : CodeAt E.toEnv.code 830 ((assemble routeB).map UInt8.toNat)
  bJ : E.toEnv.code 838 = 0x57
  cD : E.toEnv.jd 844 = true
  cJ : E.toEnv.code 844 = 0x5b
  c : CodeAt E.toEnv.code 845 ((assemble routeC).map UInt8.toNat)
  cI : E.toEnv.code 855 = 0x57
  tD : E.toEnv.jd 18307 = true
  tJ : E.toEnv.code 18307 = 0x5b
  term : CodeAt E.toEnv.code 18308 (QTerm.termImage.map UInt8.toNat)

theorem routeA_run (E : Env3) (s a : Nat) (mem : Nat → Nat) :
    run1 E routeA (.running ⟨[s, a], mem⟩, 0) =
      (.running ⟨[1129, if 0xface6504 = s then 1 else 0, s, a], mem⟩, 0) := rfl

theorem routeB_run (E : Env3) (s a : Nat) (mem : Nat → Nat) :
    run1 E routeB (.running ⟨[s, a], mem⟩, 0) =
      (.running ⟨[844, if 256 > s then 1 else 0, s, a], mem⟩, 0) := rfl

theorem routeC_run (E : Env3) (s a : Nat) (mem : Nat → Nat) :
    run1 E routeC (.running ⟨[s, a], mem⟩, 0) =
      (.running ⟨[18307, if 12288 = E.cdsize then 1 else 0, E.cdsize, a], mem⟩, 0) := rfl

/-- The dispatch of a terminal call: from pc 0 to the first byte of the terminal, stack
    [12288, self], memory untouched. -/
theorem term_dispatch (E : Env3) (D : DispG E) (T : TermRouteG E) (hsel : selector E.toEnv.cd < 256)
    (hsz : E.cdsize = 12288) (mem : Nat → Nat) (rds : Nat) :
    Reach3 E (.run ⟨0, [], mem, rds⟩, 0) (.run ⟨18308, [12288, E.self], mem, rds⟩, 0) := by
  have s1 := reach3_seg E (dispG E.self) (dispG_ok _ D.self) 0 [] mem rds 0 _ _ 0 D.head (dispG_run E _ mem)
  rw [dispG_len, if_pos rfl] at s1
  have s2 := reach3_step (st3_jumpi_yes E (0 + 39) 802 1 [E.self] mem rds 0 D.headJ (by decide) D.selD)
  have s3 := reach3_step (st3_jumpdest E 802 [E.self] mem rds 0 D.selJ)
  have s4 := reach3_seg E selG (seg3OK_sound selG (by decide)) (802 + 1) [E.self] mem rds 0 _ _ 0 D.sel
    (selG_run E _ mem)
  have h1 : (0xface6501 = selector E.toEnv.cd) = False := by
    apply propext; constructor
    · intro h; rw [← h] at hsel; exact absurd hsel (by decide)
    · intro h; exact h.elim
  have h2 : (0xface6504 = selector E.toEnv.cd) = False := by
    apply propext; constructor
    · intro h; rw [← h] at hsel; exact absurd hsel (by decide)
    · intro h; exact h.elim
  rw [show 802 + 1 + (assemble selG).length = 818 from rfl] at s4
  simp only [h1, if_false] at s4
  have s5 := reach3_step (st3_jumpi_no E 818 40161 [selector E.toEnv.cd, E.self] mem rds 0 D.selI)
  have s6 := reach3_seg E routeA (seg3OK_sound routeA (by decide)) (818 + 1) _ mem rds 0 _ _ 0 T.a
    (routeA_run E (selector E.toEnv.cd) E.self mem)
  rw [show 818 + 1 + (assemble routeA).length = 829 from rfl] at s6
  simp only [h2, if_false] at s6
  have s7 := reach3_step (st3_jumpi_no E 829 1129 [selector E.toEnv.cd, E.self] mem rds 0 T.aJ)
  have s8 := reach3_seg E routeB (seg3OK_sound routeB (by decide)) (829 + 1) _ mem rds 0 _ _ 0 T.b
    (routeB_run E (selector E.toEnv.cd) E.self mem)
  rw [show 829 + 1 + (assemble routeB).length = 838 from rfl, if_pos hsel] at s8
  have s9 := reach3_step (st3_jumpi_yes E 838 844 1 [selector E.toEnv.cd, E.self] mem rds 0 T.bJ (by decide) T.cD)
  have s10 := reach3_step (st3_jumpdest E 844 [selector E.toEnv.cd, E.self] mem rds 0 T.cJ)
  have s11 := reach3_seg E routeC (seg3OK_sound routeC (by decide)) (844 + 1) _ mem rds 0 _ _ 0 T.c
    (routeC_run E (selector E.toEnv.cd) E.self mem)
  rw [show 844 + 1 + (assemble routeC).length = 855 from rfl, hsz, if_pos rfl] at s11
  have s12 := reach3_step (st3_jumpi_yes E 855 18307 1 [12288, E.self] mem rds 0 T.cI (by decide) T.tD)
  have s13 := reach3_step (st3_jumpdest E 18307 [12288, E.self] mem rds 0 T.tJ)
  exact reach3_trans s1 (reach3_trans s2 (reach3_trans s3 (reach3_trans s4 (reach3_trans s5
    (reach3_trans s6 (reach3_trans s7 (reach3_trans s8 (reach3_trans s9 (reach3_trans s10
    (reach3_trans s11 (reach3_trans s12 s13)))))))))))

/-! The terminal from any stack: its body is straight-line, then RETURN(0, 13248). -/

/-- The terminal without its final RETURN. -/
def termBody : List Op :=
  QTerm.prefixOps ++ ((List.range 64).flatMap fun n => QTerm.quartetOps n (QTerm.kP n)) ++
    [.push 2 13248, .push 1 0]

theorem termProg_split : QTerm.termProg = termBody ++ [.ret] := by
  simp [QTerm.termProg, termBody, QTerm.footerOps, List.append_assoc]

theorem termBody_run (cd : Nat → UInt8) (S : List Nat) :
    run cd termBody (.running ⟨S, fun _ => 0⟩) =
      .running ⟨0 :: 13248 :: QTerm.md 0 :: QTerm.md 1 :: QTerm.md 2 :: QTerm.md 3 :: QTerm.md 4 :: S,
        QTerm.termMem cd⟩ := by
  unfold termBody
  rw [run_append, run_append]
  have hp : run cd QTerm.prefixOps (.running ⟨S, fun _ => 0⟩) =
      .running ⟨QTerm.md 0 :: QTerm.md 1 :: QTerm.md 2 :: QTerm.md 3 :: QTerm.md 4 :: S, fun _ => 0⟩ := rfl
  rw [hp, QTerm.quartets_run]
  rfl

def evm1All : Bool :=
  QTerm.prefixOps.all evm1B && ((List.range 64).all fun n => (QTerm.quartetOps n (QTerm.kP n)).all evm1B)

set_option maxRecDepth 100000 in
theorem evm1All_true : evm1All = true := by decide +kernel

theorem termBody_ok : ∀ op ∈ termBody, Plain op ∧ evm1B op = true := by
  intro op hop
  have hP : Plain op := QTerm.term_plain op (by rw [termProg_split]; exact List.mem_append_left _ hop)
  refine ⟨hP, ?_⟩
  have hA := evm1All_true
  unfold evm1All at hA
  simp only [Bool.and_eq_true, List.all_eq_true] at hA
  simp only [termBody, List.mem_append, List.mem_flatMap, List.mem_range] at hop
  rcases hop with (h | ⟨n, hn, h⟩) | h
  · exact hA.1 op h
  · exact hA.2 n (List.mem_range.mpr hn) op h
  · simp only [List.mem_cons, List.mem_nil_iff, or_false] at h
    rcases h with rfl | rfl <;> rfl

theorem termImage_split : (QTerm.termImage.map UInt8.toNat) =
    (assemble termBody).map UInt8.toNat ++ [0xf3] := by
  unfold QTerm.termImage
  rw [termProg_split]
  simp [assemble, enc]

theorem termBody_len : (assemble termBody).length = 21852 := by
  have h := congrArg List.length QTerm.template_eq
  rw [termImage_split] at h
  simp only [List.length_append, List.length_map, List.length_cons, List.length_nil] at h
  have : QTerm.templateB.length = 21853 := by decide +kernel
  omega

/-- The terminal from 18308 with any stack below it and zero memory returns `termOut cd`. -/
theorem term_body (E : Env3) (T : TermRouteG E) (S : List Nat) (rds : Nat) :
    ∃ m', Reach3 E (.run ⟨18308, S, fun _ => 0, rds⟩, 0) (.ret (QTerm.termOut E.toEnv.cd), m') := by
  have hc := T.term
  rw [termImage_split] at hc
  have hb : CodeAt E.toEnv.code 18308 ((assemble termBody).map UInt8.toNat) := by
    intro i hi
    rw [hc i (by simp at hi ⊢; omega)]
    rw [List.getD_eq_getElem?_getD, List.getD_eq_getElem?_getD, List.getElem?_append_left hi]
  have hr : E.toEnv.code (18308 + 21852) = 0xf3 := by
    have := hc 21852 (by simp [termBody_len])
    rw [this, List.getD_eq_getElem?_getD, List.getElem?_append_right (by simp [termBody_len])]
    simp [termBody_len]
  have r1 := seg_run E.toEnv termBody termBody_ok 18308 S (fun _ => 0) rds _ _ hb (termBody_run E.toEnv.cd S)
  rw [termBody_len] at r1
  have r2 : runN E.toEnv (termBody.length + 1) (.run ⟨18308, S, fun _ => 0, rds⟩) =
      .ret (QTerm.termOut E.toEnv.cd) := by
    rw [runN_add, r1, runN_one, st_return E.toEnv _ 0 13248 _ _ rds hr]
    rfl
  obtain ⟨m', hm⟩ := lift3 E _ _ 0 _ r2 (by intro h; cases h)
  exact ⟨m', _, hm⟩

/-- A terminal call: the frame returns what `runCode termImage` returns on the same input. -/
theorem term_route (E : Env3) (D : DispG E) (T : TermRouteG E) (I : List Nat) (hcd : E.toEnv.cd = cdOfL I)
    (hsel : selector (cdOfL I) < 256) (hsz : E.cdsize = 12288) :
    ∃ m', Reach3 E (.run ⟨0, [], fun _ => 0, 0⟩, 0) (.ret (QTerm.termOut (cdOfL I)), m') ∧
      runCode QTerm.termImage I = some (QTerm.termOut (cdOfL I)) := by
  rw [← hcd] at hsel
  have d := term_dispatch E D T hsel hsz (fun _ => 0) 0
  obtain ⟨m', hb⟩ := term_body E T [12288, E.self] 0
  rw [hcd] at hb
  exact ⟨m', reach3_trans d hb, runCode_of _ _ _ (QTerm.term_exec _)⟩

/-- `HostEnvG.term` / `HostEnvG3.term` from the code: if every self-call frame carries the dispatch and
    the terminal route, and a call returns what its frame returns (`SelfCallG(3).ret`), the terminal calls
    answer `runCode termImage`. -/
theorem term_of_route (E : Env3) (helper : Nat) (callee : List Nat → Env3)
    (hcd : ∀ K, (callee K).toEnv.cd = cdOfL K) (hsz : ∀ K, (callee K).cdsize = K.length)
    (hD : ∀ K, DispG (callee K)) (hT : ∀ K, TermRouteG (callee K))
    (hret : ∀ K B m', Reach3 (callee K) (.run ⟨0, [], fun _ => 0, 0⟩, 0) (.ret B, m') →
      E.toEnv.call helper K = some B) :
    ∀ I, I.length = 12288 → selector (cdOfL I) < 256 → E.toEnv.call helper I = runCode QTerm.termImage I := by
  intro I hl hs
  obtain ⟨m', hr, hc⟩ := term_route (callee I) (hD I) (hT I) I (hcd I) hs (by rw [hsz I, hl])
  rw [hret I _ m' hr, hc]

theorem term_of_selfG (E : Env3) (helper : Nat) (callee : List Nat → Env3) (SC : Host.SelfCallG E helper callee)
    (hT : ∀ K, TermRouteG (callee K)) :
    ∀ I, I.length = 12288 → selector (cdOfL I) < 256 → E.toEnv.call helper I = runCode QTerm.termImage I :=
  term_of_route E helper callee SC.cd SC.size (fun K => (SC.code K).disp) hT (fun K B m' h => (SC.ret K B m' h).1)

theorem term_of_selfG3 (E : Env3) (helper : Nat) (callee : List Nat → Env3) (SC : Host.SelfCallG3 E helper callee)
    (hT : ∀ K, TermRouteG (callee K)) :
    ∀ I, I.length = 12288 → selector (cdOfL I) < 256 → E.toEnv.call helper I = runCode QTerm.termImage I :=
  term_of_route E helper callee SC.cd SC.size (fun K => (SC.code K).disp) hT (fun K B m' h => (SC.ret K B m' h).1)

end MLDSA.KS.L4d
