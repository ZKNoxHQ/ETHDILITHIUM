/- SPDX-License-Identifier: MIT
   L19e: **the selector routes of DFQ44G3 / DFQ44G2** (port of L18f/Route.lean). The routing bytes [819, 870) are
   DFQ87G3's except the terminal size (10240) and the jumps to the rejecting tail:
   * `pre819`, `shake_dispatch44`, `term_dispatch44`, `raw_dispatch44`: from pc 0 to the SHAKE helper (1130),
     the terminal (18308) or the raw helper entry (870);
   * `term_body44` / `term_route44`: from 18308 the ML-DSA-44 terminal `QT44.termImage` (19,037 bytes, ends
     RETURN(0, 8704)) returns `QT44.termOut cd`, which is what `runCode QT44.termImage` returns. -/
import L19e.Fwd3
import L4e.World
import L5.Term44

set_option autoImplicit false
set_option relaxedAutoImplicit false

namespace L19e
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Q MLDSA.KS.Dec
open MLDSA.KS.QTerm (md kP)
open MLDSA.KS.L4d (ShakeRouteG routeA routeB routeA_run routeB_run)
open MLDSA.KS.L4e (RawRouteG routeR routeR_run)

/-- At 845: POP, CALLDATASIZE = 10240, PUSH2 18307. -/
def routeC44 : List Op := [.pop, .other 0x36, .dup 1, .push 2 10240, .other 0x14, .push 2 18307]

theorem routeC44_run (E : Env3) (s a : Nat) (mem : Nat → Nat) :
    run1 E routeC44 (.running ⟨[s, a], mem⟩, 0) =
      (.running ⟨[18307, if 10240 = E.cdsize then 1 else 0, E.cdsize, a], mem⟩, 0) := rfl

/-- **The terminal route of DFQ44G3 / DFQ44G2** in a call frame (after `Disp44G`). -/
structure TermRoute44 (E : Env3) : Prop where
  a : CodeAt E.toEnv.code 819 ((assemble routeA).map UInt8.toNat)
  aJ : E.toEnv.code 829 = 0x57
  b : CodeAt E.toEnv.code 830 ((assemble routeB).map UInt8.toNat)
  bJ : E.toEnv.code 838 = 0x57
  cD : E.toEnv.jd 844 = true
  cJ : E.toEnv.code 844 = 0x5b
  c : CodeAt E.toEnv.code 845 ((assemble routeC44).map UInt8.toNat)
  cI : E.toEnv.code 855 = 0x57
  tD : E.toEnv.jd 18307 = true
  tJ : E.toEnv.code 18307 = 0x5b
  term : CodeAt E.toEnv.code 18308 (QT44.termImage.map UInt8.toNat)

/-- From pc 0 to 819 for any selector other than the kernel's: stack [selector, self]. -/
theorem pre819 (E : Env3) (D : Disp44G E) (hne : selector E.toEnv.cd ≠ 0xface6501) (mem : Nat → Nat) (rds : Nat) :
    Reach3 E (.run ⟨0, [], mem, rds⟩, 0) (.run ⟨819, [selector E.toEnv.cd, E.self], mem, rds⟩, 0) := by
  have s1 := reach3_seg E (dispG E.self) (dispG_ok _ D.self) 0 [] mem rds 0 _ _ 0 D.head (dispG_run E _ mem)
  rw [dispG_len, if_pos rfl] at s1
  have s2 := reach3_step (st3_jumpi_yes E (0 + 39) 802 1 [E.self] mem rds 0 D.headJ (by decide) D.selD)
  have s3 := reach3_step (st3_jumpdest E 802 [E.self] mem rds 0 D.selJ)
  have s4 := reach3_seg E selG44 (seg3OK_sound selG44 (by decide)) (802 + 1) [E.self] mem rds 0 _ _ 0 D.sel
    (selG44_run E _ mem)
  have h1 : (0xface6501 = selector E.toEnv.cd) = False := by
    apply propext; constructor
    · intro h; exact hne h.symm
    · intro h; exact h.elim
  rw [show 802 + 1 + (assemble selG44).length = 818 from rfl] at s4
  simp only [h1, if_false] at s4
  have s5 := reach3_step (st3_jumpi_no E 818 37345 [selector E.toEnv.cd, E.self] mem rds 0 D.selI)
  exact reach3_trans s1 (reach3_trans s2 (reach3_trans s3 (reach3_trans s4 s5)))

/-- **A marked input (SHAKE256)**: from pc 0 to the first byte of the inlined helper. -/
theorem shake_dispatch44 (E : Env3) (D : Disp44G E) (S : ShakeRouteG E) (hsel : selector E.toEnv.cd = 0xface6504)
    (mem : Nat → Nat) (rds : Nat) :
    Reach3 E (.run ⟨0, [], mem, rds⟩, 0) (.run ⟨1130, [0xface6504, E.self], mem, rds⟩, 0) := by
  have s1 := pre819 E D (by rw [hsel]; decide) mem rds
  rw [hsel] at s1
  have s6 := reach3_seg E routeA (seg3OK_sound routeA (by decide)) (818 + 1) _ mem rds 0 _ _ 0 S.a
    (routeA_run E 0xface6504 E.self mem)
  rw [show 818 + 1 + (assemble routeA).length = 829 from rfl, if_pos rfl] at s6
  have s7 := reach3_step (st3_jumpi_yes E 829 1129 1 [0xface6504, E.self] mem rds 0 S.aJ (by decide) S.sD)
  have s8 := reach3_step (st3_jumpdest E 1129 [0xface6504, E.self] mem rds 0 S.sJ)
  exact reach3_trans s1 (reach3_trans s6 (reach3_trans s7 s8))

/-- From 819 to 855 for a selector below 256: stack [CALLDATASIZE = 10240 ?, CALLDATASIZE, self] before the
    JUMPI at 855. -/
theorem mid855 (E : Env3) (T : TermRoute44 E) (hsel : selector E.toEnv.cd < 256) (mem : Nat → Nat) (rds : Nat) :
    Reach3 E (.run ⟨819, [selector E.toEnv.cd, E.self], mem, rds⟩, 0)
      (.run ⟨855, [18307, if 10240 = E.cdsize then 1 else 0, E.cdsize, E.self], mem, rds⟩, 0) := by
  have h2 : (0xface6504 = selector E.toEnv.cd) = False := by
    apply propext; constructor
    · intro h; rw [← h] at hsel; exact absurd hsel (by decide)
    · intro h; exact h.elim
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
  have s11 := reach3_seg E routeC44 (seg3OK_sound routeC44 (by decide)) (844 + 1) _ mem rds 0 _ _ 0 T.c
    (routeC44_run E (selector E.toEnv.cd) E.self mem)
  rw [show 844 + 1 + (assemble routeC44).length = 855 from rfl] at s11
  exact reach3_trans s6 (reach3_trans s7 (reach3_trans s8 (reach3_trans s9 (reach3_trans s10 s11))))

/-- **A terminal call** (selector below 256, 10,240 bytes): from pc 0 to the first byte of the terminal. -/
theorem term_dispatch44 (E : Env3) (D : Disp44G E) (T : TermRoute44 E) (hsel : selector E.toEnv.cd < 256)
    (hsz : E.cdsize = 10240) (mem : Nat → Nat) (rds : Nat) :
    Reach3 E (.run ⟨0, [], mem, rds⟩, 0) (.run ⟨18308, [10240, E.self], mem, rds⟩, 0) := by
  have s1 := pre819 E D (by intro h; rw [h] at hsel; exact absurd hsel (by decide)) mem rds
  have s2 := mid855 E T hsel mem rds
  rw [hsz, if_pos rfl] at s2
  have s12 := reach3_step (st3_jumpi_yes E 855 18307 1 [10240, E.self] mem rds 0 T.cI (by decide) T.tD)
  have s13 := reach3_step (st3_jumpdest E 18307 [10240, E.self] mem rds 0 T.tJ)
  exact reach3_trans s1 (reach3_trans s2 (reach3_trans s12 s13))

/-- **A raw call** (selector below 256, 800 bytes): from pc 0 to 870, stack [800, self]. -/
theorem raw_dispatch44 (E : Env3) (D : Disp44G E) (T : TermRoute44 E) (R : RawRouteG E)
    (hsel : selector E.toEnv.cd < 256) (hsz : E.cdsize = 800) (mem : Nat → Nat) (rds : Nat) :
    Reach3 E (.run ⟨0, [], mem, rds⟩, 0) (.run ⟨870, [800, E.self], mem, rds⟩, 0) := by
  have s1 := pre819 E D (by intro h; rw [h] at hsel; exact absurd hsel (by decide)) mem rds
  have s2 := mid855 E T hsel mem rds
  rw [hsz] at s2
  simp only [show ((10240 : Nat) = 800) = False from propext ⟨by decide, False.elim⟩, if_false] at s2
  have s12 := reach3_step (st3_jumpi_no E 855 18307 [800, E.self] mem rds 0 T.cI)
  have s13 := reach3_seg E routeR (seg3OK_sound routeR (by decide)) (855 + 1) _ mem rds 0 _ _ 0 R.r
    (routeR_run E 800 E.self mem)
  rw [show 855 + 1 + (assemble routeR).length = 864 from rfl, if_pos rfl] at s13
  have s14 := reach3_step (st3_jumpi_yes E 864 870 1 [800, E.self] mem rds 0 R.rJ (by decide) R.rD)
  exact reach3_trans s1 (reach3_trans s2 (reach3_trans s12 (reach3_trans s13 s14)))

/-! The ML-DSA-44 terminal from any stack: straight-line, then RETURN(0, 8704). -/

/-- The terminal without its final RETURN. -/
def termBody44 : List Op :=
  QT44.prefixOps ++ ((List.range 64).flatMap fun n => QT44.quartetOps n (kP n)) ++ [.push 2 8704, .push 1 0]

theorem termProg44_split : QT44.termProg = termBody44 ++ [.ret] := by
  simp [QT44.termProg, termBody44, QT44.footerOps, List.append_assoc]

theorem termBody44_run (cd : Nat → UInt8) (S : List Nat) :
    run cd termBody44 (.running ⟨S, fun _ => 0⟩) =
      .running ⟨0 :: 8704 :: md 0 :: md 1 :: md 2 :: md 3 :: md 4 :: S, QT44.termMem cd⟩ := by
  unfold termBody44
  rw [run_append, run_append]
  have hp : run cd QT44.prefixOps (.running ⟨S, fun _ => 0⟩) =
      .running ⟨md 0 :: md 1 :: md 2 :: md 3 :: md 4 :: S, fun _ => 0⟩ := rfl
  rw [hp, QT44.quartets_run]
  rfl

def evm1All44 : Bool :=
  QT44.prefixOps.all evm1B && ((List.range 64).all fun n => (QT44.quartetOps n (kP n)).all evm1B)

set_option maxRecDepth 100000 in
theorem evm1All44_true : evm1All44 = true := by decide +kernel

theorem termBody44_ok : ∀ op ∈ termBody44, Plain op ∧ evm1B op = true := by
  intro op hop
  have hP : Plain op := QT44.term_plain op (by rw [termProg44_split]; exact List.mem_append_left _ hop)
  refine ⟨hP, ?_⟩
  have hA := evm1All44_true
  unfold evm1All44 at hA
  simp only [Bool.and_eq_true, List.all_eq_true] at hA
  simp only [termBody44, List.mem_append, List.mem_flatMap, List.mem_range] at hop
  rcases hop with (h | ⟨n, hn, h⟩) | h
  · exact hA.1 op h
  · exact hA.2 n (List.mem_range.mpr hn) op h
  · simp only [List.mem_cons, List.mem_nil_iff, or_false] at h
    rcases h with rfl | rfl <;> rfl

theorem termImage44_split : (QT44.termImage.map UInt8.toNat) =
    (assemble termBody44).map UInt8.toNat ++ [0xf3] := by
  unfold QT44.termImage
  rw [termProg44_split]
  simp [assemble, enc]

set_option maxRecDepth 100000 in
theorem templateB44_length : QT44.templateB.length = 19037 := by decide +kernel

theorem termBody44_len : (assemble termBody44).length = 19036 := by
  have h := congrArg List.length QT44.template_eq
  rw [termImage44_split] at h
  simp only [List.length_append, List.length_map, List.length_cons, List.length_nil] at h
  have := templateB44_length
  omega

/-- The terminal from 18308 with any stack below it and zero memory returns `QT44.termOut cd`. -/
theorem term_body44 (E : Env3) (T : TermRoute44 E) (S : List Nat) (rds : Nat) :
    ∃ m', Reach3 E (.run ⟨18308, S, fun _ => 0, rds⟩, 0) (.ret (QT44.termOut E.toEnv.cd), m') := by
  have hc := T.term
  rw [termImage44_split] at hc
  have hb : CodeAt E.toEnv.code 18308 ((assemble termBody44).map UInt8.toNat) := by
    intro i hi
    rw [hc i (by simp at hi ⊢; omega)]
    rw [List.getD_eq_getElem?_getD, List.getD_eq_getElem?_getD, List.getElem?_append_left hi]
  have hr : E.toEnv.code (18308 + 19036) = 0xf3 := by
    have := hc 19036 (by simp [termBody44_len])
    rw [this, List.getD_eq_getElem?_getD, List.getElem?_append_right (by simp [termBody44_len])]
    simp [termBody44_len]
  have r1 := seg_run E.toEnv termBody44 termBody44_ok 18308 S (fun _ => 0) rds _ _ hb (termBody44_run E.toEnv.cd S)
  rw [termBody44_len] at r1
  have r2 : runN E.toEnv (termBody44.length + 1) (.run ⟨18308, S, fun _ => 0, rds⟩) =
      .ret (QT44.termOut E.toEnv.cd) := by
    rw [runN_add, r1, runN_one, st_return E.toEnv _ 0 8704 _ _ rds hr]
    rfl
  obtain ⟨m', hm⟩ := lift3 E _ _ 0 _ r2 (by intro h; cases h)
  exact ⟨m', _, hm⟩

/-- **A terminal call of DFQ44G3 / DFQ44G2**: the frame returns what `runCode QT44.termImage` returns. -/
theorem term_route44 (E : Env3) (D : Disp44G E) (T : TermRoute44 E) (I : List Nat) (hcd : E.toEnv.cd = cdOfL I)
    (hsel : selector (cdOfL I) < 256) (hsz : E.cdsize = 10240) :
    ∃ m', Reach3 E (.run ⟨0, [], fun _ => 0, 0⟩, 0) (.ret (QT44.termOut (cdOfL I)), m') ∧
      runCode QT44.termImage I = some (QT44.termOut (cdOfL I)) := by
  rw [← hcd] at hsel
  have d := term_dispatch44 E D T hsel hsz (fun _ => 0) 0
  obtain ⟨m', hb⟩ := term_body44 E T [10240, E.self] 0
  rw [hcd] at hb
  exact ⟨m', reach3_trans d hb, runCode_of _ _ _ (QT44.term_exec _)⟩

end L19e
