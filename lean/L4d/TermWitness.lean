/- SPDX-License-Identifier: MIT
   L4d: non-vacuity of the terminal route. `codeW self` lays out the bytes that `Dec.DispG` and
   `TermRouteG` fix (each region once, at its pc, as in DFQ65G2/G3: tools/ks_routeg_gen.py) and zero
   elsewhere. `frameW self K` is a call frame on K running that code. The outer frame `envW` answers a
   call of `helper` with the unique return of `frameW helper K` (classical choice, made unique by
   `reach3_ret_unique`). All hypotheses of `term_of_route` hold together there
   (`term_of_route_nonvacuous`), and so does its conclusion (`termW_call`). -/
import L4d.ShakeG
import L9.MemBytes
import L9.Witness

set_option autoImplicit false

namespace MLDSA.KS.L4d
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Q MLDSA.KS.Dec

/-- The code given by a list of disjoint regions, zero outside. -/
def codeOfL : List (Nat × List Nat) → Nat → Nat
  | [], _ => 0
  | (a, L) :: r, p => if a ≤ p ∧ p < a + L.length then L.getD (p - a) 0 else codeOfL r p

theorem codeOfL_head (a : Nat) (L : List Nat) (r : List (Nat × List Nat)) : CodeAt (codeOfL ((a, L) :: r)) a L := by
  intro i hi
  simp only [codeOfL]
  rw [if_pos ⟨by omega, by omega⟩, Nat.add_sub_cancel_left]

theorem codeOfL_tail (a : Nat) (L : List Nat) (r : List (Nat × List Nat)) (b : Nat) (M : List Nat)
    (hd : b + M.length ≤ a ∨ a + L.length ≤ b) (h : CodeAt (codeOfL r) b M) : CodeAt (codeOfL ((a, L) :: r)) b M := by
  intro i hi
  simp only [codeOfL]
  rw [if_neg (by omega)]
  exact h i hi

/-- The regions, with the byte lists as parameters (so that no proof unfolds the 21,853 bytes). -/
def layoutL (D S A B C T : List Nat) : List (Nat × List Nat) :=
  [(0, D), (39, [0x57]), (802, [0x5b]), (803, S), (818, [0x57]), (819, A), (829, [0x57]), (830, B),
   (838, [0x57]), (844, [0x5b]), (845, C), (855, [0x57]), (1129, [0x5b]), (1130, [0x5f, 0x5f, 0xf3]),
   (18307, [0x5b]), (18308, T), (40161, [0x5b])]

theorem layoutL_at (D S A B C T : List Nat) (hD : D.length = 39) (hS : S.length = 15) (hA : A.length = 10)
    (hB : B.length = 8) (hC : C.length = 10) (hT : T.length = 21853) :
    let c := codeOfL (layoutL D S A B C T)
    CodeAt c 0 D ∧ CodeAt c 39 [0x57] ∧ CodeAt c 802 [0x5b] ∧ CodeAt c 803 S ∧ CodeAt c 818 [0x57] ∧
    CodeAt c 819 A ∧ CodeAt c 829 [0x57] ∧ CodeAt c 830 B ∧ CodeAt c 838 [0x57] ∧ CodeAt c 844 [0x5b] ∧
    CodeAt c 845 C ∧ CodeAt c 855 [0x57] ∧ CodeAt c 1129 [0x5b] ∧
    CodeAt c 1130 [0x5f, 0x5f, 0xf3] ∧ CodeAt c 18307 [0x5b] ∧ CodeAt c 18308 T ∧ CodeAt c 40161 [0x5b] := by
  intro c
  refine ⟨?_, ?_, ?_, ?_, ?_, ?_, ?_, ?_, ?_, ?_, ?_, ?_, ?_, ?_, ?_, ?_, ?_⟩ <;> unfold c layoutL <;>
  · repeat (first | exact codeOfL_head _ _ _ |
      (apply codeOfL_tail _ _ _ _ _ (by simp only [hD, hS, hA, hB, hC, hT, List.length_cons, List.length_nil]; omega)))

def layoutW (self : Nat) : List (Nat × List Nat) :=
  layoutL ((assemble (dispG self)).map UInt8.toNat) ((assemble selG).map UInt8.toNat)
    ((assemble routeA).map UInt8.toNat) ((assemble routeB).map UInt8.toNat) ((assemble routeC).map UInt8.toNat)
    (QTerm.termImage.map UInt8.toNat)

def codeW (self : Nat) : Nat → Nat := codeOfL (layoutW self)

theorem termImage_len : (QTerm.termImage.map UInt8.toNat).length = 21853 := by
  rw [QTerm.template_eq]; decide +kernel

theorem codeW_one (self pc b : Nat) (h : CodeAt (codeW self) pc [b]) : codeW self pc = b := h 0 (by simp)

theorem codeW_at (self : Nat) :
    let c := codeW self
    CodeAt c 0 ((assemble (dispG self)).map UInt8.toNat) ∧ CodeAt c 39 [0x57] ∧ CodeAt c 802 [0x5b] ∧
    CodeAt c 803 ((assemble selG).map UInt8.toNat) ∧ CodeAt c 818 [0x57] ∧
    CodeAt c 819 ((assemble routeA).map UInt8.toNat) ∧ CodeAt c 829 [0x57] ∧
    CodeAt c 830 ((assemble routeB).map UInt8.toNat) ∧ CodeAt c 838 [0x57] ∧ CodeAt c 844 [0x5b] ∧
    CodeAt c 845 ((assemble routeC).map UInt8.toNat) ∧ CodeAt c 855 [0x57] ∧ CodeAt c 1129 [0x5b] ∧
    CodeAt c 1130 [0x5f, 0x5f, 0xf3] ∧ CodeAt c 18307 [0x5b] ∧
    CodeAt c 18308 (QTerm.termImage.map UInt8.toNat) ∧ CodeAt c 40161 [0x5b] :=
  layoutL_at _ _ _ _ _ _ (by rw [List.length_map]; exact dispG_len self) rfl rfl rfl rfl termImage_len

/-- A call frame on K running `codeW self` at address `self`; every pc is a jump destination. -/
def frameW (self : Nat) (call : Nat → List Nat → Option (List Nat)) (K : List Nat) : Env3 :=
  { toEnv := Env.mk (codeW self) (fun _ => true) (cdOfL K) 0 call, cdsize := K.length, self := self }

theorem frameW_code (self : Nat) (call : Nat → List Nat → Option (List Nat)) (K : List Nat) :
    (frameW self call K).toEnv.code = codeW self := rfl

theorem disp_of_codeW (F : Env3) (hc : F.toEnv.code = codeW F.self) (hj : ∀ p, F.toEnv.jd p = true)
    (hs : F.self < 2^256) : DispG F := by
  obtain ⟨h0, h39, h802, h803, h818, -, -, -, -, -, -, -, -, -, -, -, h40161⟩ := codeW_at F.self
  refine { self := hs, head := ?_, headJ := ?_, selD := hj _, selJ := ?_, sel := ?_, selI := ?_, kerD := hj _,
           kerJ := ?_ }
  · rw [hc]; exact h0
  · rw [hc]; exact codeW_one _ _ _ h39
  · rw [hc]; exact codeW_one _ _ _ h802
  · rw [hc]; exact h803
  · rw [hc]; exact codeW_one _ _ _ h818
  · rw [hc]; exact codeW_one _ _ _ h40161

theorem route_of_codeW (F : Env3) (hc : F.toEnv.code = codeW F.self) (hj : ∀ p, F.toEnv.jd p = true) :
    TermRouteG F := by
  obtain ⟨-, -, -, -, -, a, aJ, b, bJ, cJ, c, cI, -, -, tJ, t, -⟩ := codeW_at F.self
  refine { a := ?_, aJ := ?_, b := ?_, bJ := ?_, cD := hj _, cJ := ?_, c := ?_, cI := ?_, tD := hj _, tJ := ?_,
           term := ?_ }
  · rw [hc]; exact a
  · rw [hc]; exact codeW_one _ _ _ aJ
  · rw [hc]; exact b
  · rw [hc]; exact codeW_one _ _ _ bJ
  · rw [hc]; exact codeW_one _ _ _ cJ
  · rw [hc]; exact c
  · rw [hc]; exact codeW_one _ _ _ cI
  · rw [hc]; exact codeW_one _ _ _ tJ
  · rw [hc]; exact t

theorem frameW_disp (self : Nat) (hs : self < 2^256) (call : Nat → List Nat → Option (List Nat)) (K : List Nat) :
    DispG (frameW self call K) :=
  disp_of_codeW _ (frameW_code self call K) (fun _ => rfl) hs

theorem frameW_route (self : Nat) (call : Nat → List Nat → Option (List Nat)) (K : List Nat) :
    TermRouteG (frameW self call K) :=
  route_of_codeW _ (frameW_code self call K) (fun _ => rfl)

/-- The answer of the frame on K (in Evm4, which also covers the Evm3 runs), when it returns. -/
noncomputable def ansW (self : Nat) (K : List Nat) : Option (List Nat) :=
  open Classical in
  if h : ∃ B m' buf', Reach4 (frameW self (fun _ _ => none) K) ((.run ⟨0, [], fun _ => 0, 0⟩, 0), [])
    ((.ret B, m'), buf')
  then some (Classical.choose h) else none

/-- The calling frame: `helper` answers as its frame; the rest of the frame is arbitrary. -/
noncomputable def envW (helper : Nat) (cd : Nat → UInt8) (n : Nat) : Env3 :=
  { toEnv := Env.mk (fun _ => 0) (fun _ => true) cd 0 (fun a K => if a = helper then ansW helper K else none),
    cdsize := n, self := 0 }

theorem envW_ret4 (helper : Nat) (cd : Nat → UInt8) (n : Nat) (K B : List Nat) (m' : Nat) (buf' : List Nat)
    (hB : Reach4 (frameW helper (fun _ _ => none) K) ((.run ⟨0, [], fun _ => 0, 0⟩, 0), []) ((.ret B, m'), buf')) :
    (envW helper cd n).toEnv.call helper K = some B := by
  show (if helper = helper then ansW helper K else none) = some B
  rw [if_pos rfl]
  unfold ansW
  have h : ∃ B m' buf', Reach4 (frameW helper (fun _ _ => none) K) ((.run ⟨0, [], fun _ => 0, 0⟩, 0), [])
      ((.ret B, m'), buf') := ⟨B, m', buf', hB⟩
  rw [dif_pos h]
  obtain ⟨m2, b2, h2⟩ := Classical.choose_spec h
  exact congrArg some (L9.reach4_ret_unique _ _ _ _ _ _ _ _ h2 hB)

/-- The Evm4 self-call model holds in that world. -/
theorem envW_selfCall4 (helper : Nat) (cd : Nat → UInt8) (n : Nat) :
    SelfCallG4 (envW helper cd n) helper (frameW helper (fun _ _ => none)) :=
  ⟨fun K B m' buf' h => envW_ret4 helper cd n K B m' buf' h⟩

theorem term_of_route_nonvacuous (helper : Nat) (hs : helper < 2^256) (cd : Nat → UInt8) (n : Nat) :
    let callee := frameW helper (fun _ _ => none)
    (∀ K, (callee K).toEnv.cd = cdOfL K) ∧ (∀ K, (callee K).cdsize = K.length) ∧ (∀ K, DispG (callee K)) ∧
      (∀ K, TermRouteG (callee K)) ∧
      (∀ K B m', Reach3 (callee K) (.run ⟨0, [], fun _ => 0, 0⟩, 0) (.ret B, m') →
        (envW helper cd n).toEnv.call helper K = some B) := by
  refine ⟨fun _ => rfl, fun _ => rfl, frameW_disp helper hs _, frameW_route helper _, ?_⟩
  intro K B m' hB
  obtain ⟨buf', h4⟩ := reach4_of_reach3 _ _ _ [] hB (by intro h; cases h)
  exact envW_ret4 helper cd n K B m' buf' h4

/-- In that world the terminal calls answer `runCode termImage` (the conclusion of `term_of_route`). -/
theorem termW_call (helper : Nat) (hs : helper < 2^256) (cd : Nat → UInt8) (n : Nat) :
    ∀ I, I.length = 12288 → selector (cdOfL I) < 256 →
      (envW helper cd n).toEnv.call helper I = runCode QTerm.termImage I := by
  obtain ⟨a, b, c, d, e⟩ := term_of_route_nonvacuous helper hs cd n
  exact term_of_route _ helper _ a b c d e

theorem frameW_shakeRoute (self : Nat) (call : Nat → List Nat → Option (List Nat)) (K : List Nat) :
    ShakeRouteG (frameW self call K) := by
  obtain ⟨-, -, -, -, -, a, aJ, -, -, -, -, -, sJ, -, -, -, -⟩ := codeW_at self
  have hc := frameW_code self call K
  refine { a := ?_, aJ := ?_, sD := rfl, sJ := ?_ }
  · rw [hc]; exact a
  · rw [hc]; exact codeW_one _ _ _ aJ
  · rw [hc]; exact codeW_one _ _ _ sJ

/-- In `frameW` the bytes at 1130 are PUSH0 PUSH0 RETURN: `ShakeImgG` holds with the empty output. -/
theorem frameW_shakeImg (self : Nat) (call : Nat → List Nat → Option (List Nat)) (K : List Nat) :
    ShakeImgG (frameW self call K) [] := by
  intro buf
  obtain ⟨-, -, -, -, -, -, -, -, -, -, -, -, -, i, -, -, -⟩ := codeW_at self
  have hc := frameW_code self call K
  have i' : CodeAt (frameW self call K).toEnv.code 1130 ((assemble [.push 0 0, .push 0 0]).map UInt8.toNat) := by
    rw [hc]; intro j hj
    have hl : (List.map UInt8.toNat (assemble [Op.push 0 0, Op.push 0 0])).length = 2 := rfl
    have hj' : j < 2 := by rw [hl] at hj; exact hj
    rw [i j (by simp; omega)]
    rcases (show j = 0 ∨ j = 1 by omega) with rfl | rfl <;> rfl
  have r1 := reach3_seg (frameW self call K) [.push 0 0, .push 0 0] (seg3OK_sound _ (by decide)) 1130
    [0xface6504, self] (fun _ => 0) 0 0 [0, 0, 0xface6504, self] (fun _ => 0) 0 i' rfl
  have hr : (frameW self call K).toEnv.code (1130 + (assemble [Op.push 0 0, .push 0 0]).length) = 0xf3 := by
    rw [hc]; exact i 2 (by simp)
  have r2 := reach3_step (st3_return (frameW self call K) _ 0 0 [0xface6504, self] (fun _ => 0) 0 0 hr)
  obtain ⟨buf', h4⟩ := reach4_of_reach3 _ _ _ buf (reach3_trans r1 r2) (by intro h; cases h)
  exact ⟨_, buf', h4⟩

/-- `shake_of_route` is not vacuous: all its hypotheses hold together in `envW` with H = fun _ => [],
    and so does its conclusion. -/
theorem shake_of_route_nonvacuous (helper : Nat) (hs : helper < 2^256) (cd : Nat → UInt8) (n : Nat) :
    ∀ J, (envW helper cd n).toEnv.call helper (wordBytes markG ++ J) = some [] :=
  shake_of_route (envW helper cd n) helper (frameW helper (fun _ _ => none)) (fun _ => [])
    (fun _ => rfl) (frameW_disp helper hs _) (frameW_shakeRoute helper _) (envW_selfCall4 helper cd n)
    (fun J => frameW_shakeImg helper _ _)

/-- The instruction lists of the route are the bytes that tools/ks_routeg_gen.py checks in the artifacts. -/
theorem route_bytes :
    (assemble routeA).map UInt8.toNat = [0x80, 0x63, 0xfa, 0xce, 0x65, 0x04, 0x14, 0x61, 0x04, 0x69] ∧
    (assemble routeB).map UInt8.toNat = [0x80, 0x61, 0x01, 0x00, 0x11, 0x61, 0x03, 0x4c] ∧
    (assemble routeC).map UInt8.toNat = [0x50, 0x36, 0x80, 0x61, 0x30, 0x00, 0x14, 0x61, 0x47, 0x83] := by
  decide

end MLDSA.KS.L4d
