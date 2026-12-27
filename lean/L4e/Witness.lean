/- SPDX-License-Identifier: MIT
   L4e: the new hypotheses of `dfq65g{2,3}_correct` are not vacuous.

   `HelperCallG`, `hhuge` and the calldata/dispatch facts on the self-call frames (`cd`, `size`, `DispG`, the
   fields of `SelfCallG` that `shake_of_code` and `permEnv_of_code` read) hold together in one world:
   * every self-call frame runs `codeG self`: the dispatch, the routes of L4d, the raw route at 856, the bytes
     [870, 18307) of DFQ65G2/G3 (`gByte`, so the image of the SHAKE helper is the real one), the terminal kernel;
   * the calling frame answers a call of `helper` on K by the (unique) Evm4 return of the frame on K, except on
     marked inputs of at least 2^256 − 168 bytes (`HugeG`), where it answers `shakeM J`.
   In that world the conclusions of `shake_of_code` and `perm_of_code` hold (`helper_world_nonvacuous`).

   `noRet3_marked`: a frame holding the dispatch, the SHAKE route and the image never returns in Evm3 on a marked
   input (the SHAKE helper's MSTORE8 at 1383 is not an Evm3 instruction). So `SelfCallG.ret` (Evm3, every K)
   says nothing on marked inputs and cannot conflict with `hhuge`. -/
import L4e.World
import L4d.TermWitness

set_option autoImplicit false

namespace MLDSA.KS.L4e
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Q MLDSA.KS.Dec MLDSA.KS.Host
open MLDSA.KS.L4d (TermRouteG ShakeRouteG routeA routeB routeC codeOfL codeOfL_head codeOfL_tail termImage_len
  ShakeImgG)
open MLDSA.KS.Host.M (shakeM)

/-- The regions outside [870, 18307), with the byte lists as parameters. -/
def layoutR (D S A B C R T : List Nat) : List (Nat × List Nat) :=
  [(0, D), (39, [0x57]), (802, [0x5b]), (803, S), (818, [0x57]), (819, A), (829, [0x57]), (830, B),
   (838, [0x57]), (844, [0x5b]), (845, C), (855, [0x57]), (856, R), (864, [0x57]),
   (18307, [0x5b]), (18308, T), (40161, [0x5b])]

theorem layoutR_at (D S A B C R T : List Nat) (hD : D.length = 39) (hS : S.length = 15) (hA : A.length = 10)
    (hB : B.length = 8) (hC : C.length = 10) (hR : R.length = 8) (hT : T.length = 21853) :
    let c := codeOfL (layoutR D S A B C R T)
    CodeAt c 0 D ∧ CodeAt c 39 [0x57] ∧ CodeAt c 802 [0x5b] ∧ CodeAt c 803 S ∧ CodeAt c 818 [0x57] ∧
    CodeAt c 819 A ∧ CodeAt c 829 [0x57] ∧ CodeAt c 830 B ∧ CodeAt c 838 [0x57] ∧ CodeAt c 844 [0x5b] ∧
    CodeAt c 845 C ∧ CodeAt c 855 [0x57] ∧ CodeAt c 856 R ∧ CodeAt c 864 [0x57] ∧
    CodeAt c 18307 [0x5b] ∧ CodeAt c 18308 T ∧ CodeAt c 40161 [0x5b] := by
  intro c
  refine ⟨?_, ?_, ?_, ?_, ?_, ?_, ?_, ?_, ?_, ?_, ?_, ?_, ?_, ?_, ?_, ?_, ?_⟩ <;> unfold c layoutR <;>
  · repeat (first | exact codeOfL_head _ _ _ |
      (apply codeOfL_tail _ _ _ _ _ (by simp only [hD, hS, hA, hB, hC, hR, hT, List.length_cons, List.length_nil]; omega)))

def layoutRW (self : Nat) : List (Nat × List Nat) :=
  layoutR ((assemble (dispG self)).map UInt8.toNat) ((assemble selG).map UInt8.toNat)
    ((assemble routeA).map UInt8.toNat) ((assemble routeB).map UInt8.toNat) ((assemble routeC).map UInt8.toNat)
    ((assemble routeR).map UInt8.toNat) (QTerm.termImage.map UInt8.toNat)

/-- The code of the witness frames: the runtime bytes [870, 18307) of DFQ65G2/G3, the regions of `layoutRW` around. -/
def codeG (self : Nat) (p : Nat) : Nat :=
  if 870 ≤ p ∧ p < 18307 then Helper.G.gByte p else codeOfL (layoutRW self) p

theorem codeG_out (self a : Nat) (M : List Nat) (h : a + M.length ≤ 870 ∨ 18307 ≤ a)
    (hc : CodeAt (codeOfL (layoutRW self)) a M) : CodeAt (codeG self) a M := by
  intro i hi
  unfold codeG
  rw [if_neg (by omega)]
  exact hc i hi

theorem codeG_at (self : Nat) :
    let c := codeG self
    CodeAt c 0 ((assemble (dispG self)).map UInt8.toNat) ∧ CodeAt c 39 [0x57] ∧ CodeAt c 802 [0x5b] ∧
    CodeAt c 803 ((assemble selG).map UInt8.toNat) ∧ CodeAt c 818 [0x57] ∧
    CodeAt c 819 ((assemble routeA).map UInt8.toNat) ∧ CodeAt c 829 [0x57] ∧
    CodeAt c 830 ((assemble routeB).map UInt8.toNat) ∧ CodeAt c 838 [0x57] ∧ CodeAt c 844 [0x5b] ∧
    CodeAt c 845 ((assemble routeC).map UInt8.toNat) ∧ CodeAt c 855 [0x57] ∧
    CodeAt c 856 ((assemble routeR).map UInt8.toNat) ∧ CodeAt c 864 [0x57] ∧ CodeAt c 18307 [0x5b] ∧
    CodeAt c 18308 (QTerm.termImage.map UInt8.toNat) ∧ CodeAt c 40161 [0x5b] := by
  have hd : ((assemble (dispG self)).map UInt8.toNat).length = 39 := by rw [List.length_map]; exact dispG_len self
  obtain ⟨h0, h39, h802, h803, h818, h819, h829, h830, h838, h844, h845, h855, h856, h864, h18307, h18308, h40161⟩ :=
    layoutR_at ((assemble (dispG self)).map UInt8.toNat) ((assemble selG).map UInt8.toNat)
      ((assemble routeA).map UInt8.toNat) ((assemble routeB).map UInt8.toNat) ((assemble routeC).map UInt8.toNat)
      ((assemble routeR).map UInt8.toNat) (QTerm.termImage.map UInt8.toNat) hd rfl rfl rfl rfl rfl termImage_len
  exact ⟨codeG_out _ _ _ (by rw [hd]; omega) h0, codeG_out _ _ _ (by simp) h39, codeG_out _ _ _ (by simp) h802,
    codeG_out _ _ _ (by left; decide) h803, codeG_out _ _ _ (by simp) h818, codeG_out _ _ _ (by left; decide) h819,
    codeG_out _ _ _ (by simp) h829, codeG_out _ _ _ (by left; decide) h830, codeG_out _ _ _ (by simp) h838,
    codeG_out _ _ _ (by simp) h844, codeG_out _ _ _ (by left; decide) h845, codeG_out _ _ _ (by simp) h855,
    codeG_out _ _ _ (by left; decide) h856, codeG_out _ _ _ (by simp) h864, codeG_out _ _ _ (by simp) h18307,
    codeG_out _ _ _ (by simp) h18308, codeG_out _ _ _ (by simp) h40161⟩

theorem codeG_one (self pc b : Nat) (h : CodeAt (codeG self) pc [b]) : codeG self pc = b := h 0 (by simp)

theorem gByte_1129 : Helper.G.gByte 1129 = 0x5b := by decide +kernel

/-- A self-call frame on K running `codeG self` at address `self`; every pc is a jump destination. -/
def frameG (self : Nat) (call : Nat → List Nat → Option (List Nat)) (K : List Nat) : Env3 :=
  { toEnv := Env.mk (codeG self) (fun _ => true) (cdOfL K) 0 call, cdsize := K.length, self := self }

theorem frameG_code (self : Nat) (call : Nat → List Nat → Option (List Nat)) (K : List Nat) :
    (frameG self call K).toEnv.code = codeG self := rfl

theorem frameG_disp (self : Nat) (hs : self < 2^256) (call : Nat → List Nat → Option (List Nat)) (K : List Nat) :
    DispG (frameG self call K) := by
  obtain ⟨h0, h39, h802, h803, h818, -, -, -, -, -, -, -, -, -, -, -, h40161⟩ := codeG_at self
  have hc := frameG_code self call K
  refine { self := hs, head := ?_, headJ := ?_, selD := rfl, selJ := ?_, sel := ?_, selI := ?_, kerD := rfl,
           kerJ := ?_ }
  · rw [hc]; exact h0
  · rw [hc]; exact codeG_one _ _ _ h39
  · rw [hc]; exact codeG_one _ _ _ h802
  · rw [hc]; exact h803
  · rw [hc]; exact codeG_one _ _ _ h818
  · rw [hc]; exact codeG_one _ _ _ h40161

theorem frameG_term (self : Nat) (call : Nat → List Nat → Option (List Nat)) (K : List Nat) :
    TermRouteG (frameG self call K) := by
  obtain ⟨-, -, -, -, -, a, aJ, b, bJ, cJ, c, cI, -, -, tJ, t, -⟩ := codeG_at self
  have hc := frameG_code self call K
  refine { a := ?_, aJ := ?_, b := ?_, bJ := ?_, cD := rfl, cJ := ?_, c := ?_, cI := ?_, tD := rfl, tJ := ?_,
           term := ?_ }
  · rw [hc]; exact a
  · rw [hc]; exact codeG_one _ _ _ aJ
  · rw [hc]; exact b
  · rw [hc]; exact codeG_one _ _ _ bJ
  · rw [hc]; exact codeG_one _ _ _ cJ
  · rw [hc]; exact c
  · rw [hc]; exact codeG_one _ _ _ cI
  · rw [hc]; exact codeG_one _ _ _ tJ
  · rw [hc]; exact t

theorem frameG_shake (self : Nat) (call : Nat → List Nat → Option (List Nat)) (K : List Nat) :
    ShakeRouteG (frameG self call K) := by
  obtain ⟨-, -, -, -, -, a, aJ, -, -, -, -, -, -, -, -, -, -⟩ := codeG_at self
  have hc := frameG_code self call K
  refine { a := ?_, aJ := ?_, sD := rfl, sJ := ?_ }
  · rw [hc]; exact a
  · rw [hc]; exact codeG_one _ _ _ aJ
  · rw [hc]; unfold codeG; rw [if_pos (by decide)]; exact gByte_1129

theorem frameG_raw (self : Nat) (call : Nat → List Nat → Option (List Nat)) (K : List Nat) :
    RawRouteG (frameG self call K) := by
  obtain ⟨-, -, -, -, -, -, -, -, -, -, -, -, r, rJ, -, -, -⟩ := codeG_at self
  have hc := frameG_code self call K
  refine { r := ?_, rJ := ?_, rD := rfl }
  · rw [hc]; exact r
  · rw [hc]; exact codeG_one _ _ _ rJ

theorem frameG_img (self : Nat) (call : Nat → List Nat → Option (List Nat)) (K : List Nat) :
    Helper.G.HCode (frameG self call K) Helper.G.sJds := by
  refine { code := fun p h1 h2 => ?_, jd := fun _ _ => rfl }
  rw [frameG_code]
  unfold codeG
  rw [if_pos ⟨h1, by simp only [Helper.G.gBase, Helper.G.gLen] at h2; omega⟩]

theorem frameG_frame (self : Nat) (call : Nat → List Nat → Option (List Nat)) (K : List Nat) :
    HelperFrameG (frameG self call K) :=
  ⟨frameG_term self call K, frameG_shake self call K, frameG_raw self call K, frameG_img self call K⟩

/-- The answer of the frame on K in Evm4 (which also covers the Evm3 runs), when it returns. -/
noncomputable def ansG (self : Nat) (K : List Nat) : Option (List Nat) :=
  open Classical in
  if h : ∃ B m' buf', Reach4 (frameG self (fun _ _ => none) K) ((.run ⟨0, [], fun _ => 0, 0⟩, 0), [])
    ((.ret B, m'), buf')
  then some (Classical.choose h) else none

/-- The answers of the helper: `shakeM` on huge marked inputs, the frame's return otherwise. -/
noncomputable def callG (self : Nat) (K : List Nat) : Option (List Nat) :=
  open Classical in
  if K.take 32 = wordBytes markG ∧ HugeG (K.length - 32) then some (shakeM (K.drop 32)) else ansG self K

/-- The calling frame: `helper` answers `callG`; the rest of the frame is arbitrary. -/
noncomputable def envG (helper : Nat) (cd : Nat → UInt8) (n : Nat) : Env3 :=
  { toEnv := Env.mk (fun _ => 0) (fun _ => true) cd 0 (fun a K => if a = helper then callG helper K else none),
    cdsize := n, self := 0 }

theorem envG_call (helper : Nat) (cd : Nat → UInt8) (n : Nat) (K : List Nat) :
    (envG helper cd n).toEnv.call helper K = callG helper K := by
  show (if helper = helper then callG helper K else none) = _
  rw [if_pos rfl]

theorem helperCallG_world (helper : Nat) (cd : Nat → UInt8) (n : Nat) :
    HelperCallG (envG helper cd n) helper (frameG helper (fun _ _ => none)) := by
  refine ⟨frameG_frame helper _, fun K B m' buf' hK hB => ?_⟩
  rw [envG_call]
  unfold callG
  rw [if_neg (fun ⟨_, h⟩ => by unfold HugeG at h; omega)]
  unfold ansG
  have h : ∃ B m' buf', Reach4 (frameG helper (fun _ _ => none) K) ((.run ⟨0, [], fun _ => 0, 0⟩, 0), [])
      ((.ret B, m'), buf') := ⟨B, m', buf', hB⟩
  rw [dif_pos h]
  obtain ⟨m2, b2, h2⟩ := Classical.choose_spec h
  exact congrArg some (L9.reach4_ret_unique _ _ _ _ _ _ _ _ h2 hB)

theorem hhuge_world (helper : Nat) (cd : Nat → UInt8) (n : Nat) :
    ∀ J, HugeG J.length → (envG helper cd n).toEnv.call helper (wordBytes markG ++ J) = some (shakeM J) := by
  intro J hJ
  have hl : (wordBytes markG).length = 32 := Helper.G.markG_len
  rw [envG_call]
  unfold callG
  rw [if_pos ⟨List.take_left' hl, by rw [List.length_append, hl, Nat.add_sub_cancel_left]; exact hJ⟩,
    List.drop_left' hl]

/-- **Non-vacuity of the helper hypotheses of `dfq65g{2,3}_correct`**: in the world `envG`, with the self-call
    frames `frameG` (the real bytes [870, 18307) of DFQ65G2/G3), the calldata and size of the frames, their
    dispatch, `HelperCallG` and `hhuge` hold together, and so do the conclusions `shake_of_code` (every marked
    input answers `shakeM`) and `perm_of_code` (every encoded state answers its Keccak-f[1600] image). -/
theorem helper_world_nonvacuous (helper : Nat) (hs : helper < 2^256) (cd : Nat → UInt8) (n : Nat) :
    let callee := frameG helper (fun _ _ => none)
    let E := envG helper cd n
    (∀ K, (callee K).toEnv.cd = cdOfL K) ∧ (∀ K, (callee K).cdsize = K.length) ∧ (∀ K, DispG (callee K)) ∧
      HelperCallG E helper callee ∧
      (∀ J, HugeG J.length → E.toEnv.call helper (wordBytes markG ++ J) = some (shakeM J)) ∧
      (∀ J, E.toEnv.call helper (wordBytes markG ++ J) = some (shakeM J)) ∧
      (∀ S : Nat → Nat, (∀ i, S i < 2 ^ 64) → E.toEnv.call helper (encState S) = some (encState (keccakF S))) := by
  intro callee E
  have hcd : ∀ K, (callee K).toEnv.cd = cdOfL K := fun _ => rfl
  have hsz : ∀ K, (callee K).cdsize = K.length := fun _ => rfl
  have hD : ∀ K, DispG (callee K) := frameG_disp helper hs _
  have C := helperCallG_world helper cd n
  have hh := hhuge_world helper cd n
  exact ⟨hcd, hsz, hD, C, hh, shake_of_code E helper callee hcd hsz hD C hh,
    perm_of_code E helper callee hcd hsz hD C⟩

/-- With calldata padded by zeros, `hcdz` holds as well, and `permEnv_of_code` gives `PermEnv`. -/
theorem permEnv_world (helper : Nat) (hs : helper < 2^256) (L : List Nat) :
    PermEnv (envG helper (cdOfL L) L.length) helper keccakF :=
  permEnv_of_code _ helper (frameG helper (fun _ _ => none)) (fun _ => rfl) (fun _ => rfl) (frameG_disp helper hs _)
    (helperCallG_world helper _ _) (fun i hi => by
      show (cdOfL L) i = 0
      unfold cdOfL
      rw [List.getD_eq_getElem?_getD, List.getElem?_eq_none hi]
      rfl)

/-! `SelfCallG.ret` and `hhuge` do not conflict: no Evm3 run of a marked input returns. -/

/-- The 11 constant PUSHes of the SHAKE helper at 1130 (before its MSTORE8 at 1383). -/
def pre1130 : List Op :=
  [.push 9 0x40000000000000004, .push 24 0xffffffffffffffff00000000000000000000000000000000,
   .push 32 0xff00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff00,
   .push 25 0x1000000000000000100000000000000010000000000000001,
   .push 30 0xffff0000ffff0000ffff0000ffff0000ffff0000ffff0000ffff0000ffff,
   .push 32 0xffffffffffffffff000000000000000000000000000000000000000000000000,
   .push 32 0xfffffffffffffffefffffffffffffffefffffffffffffffefffffffffffffffe,
   .push 32 0xfffffffffffffffdfffffffffffffffdffffffffffffffffffffffffffffffff,
   .push 24 0xffffffffffffffff0000000000000000ffffffffffffffff, .push 1 0x80, .push 1 0x40]

theorem pre1130_code : Helper.G.codeOK 1130 ((assemble pre1130).map UInt8.toNat ++ [0x53]) = true := by
  decide +kernel

theorem runN3_fail (E : Env3) (m : Nat) : ∀ n, runN3 E n (.fail, m) = (.fail, m)
  | 0 => rfl
  | n + 1 => runN3_fail E m n

/-- A run through a state whose next step fails never returns. -/
theorem noRet3_of_fail (E : Env3) (r : Res × Nat) (s : St) (m : Nat) (h1 : Reach3 E r (.run s, m))
    (hf : (step3 E (.run s, m)).1 = .fail) (B : List Nat) (m' : Nat) : ¬ Reach3 E r (.ret B, m') := by
  rintro ⟨b, hb⟩
  obtain ⟨a, ha⟩ := h1
  rcases Nat.lt_or_ge a b with hab | hab
  · obtain ⟨k, rfl⟩ := Nat.exists_eq_add_of_lt hab
    rw [show a + k + 1 = a + (k + 1) by omega, runN3_add, ha, runN3] at hb
    have e : step3 E (.run s, m) = (.fail, (step3 E (.run s, m)).2) := by
      rw [← hf]
    rw [e, runN3_fail] at hb
    cases hb
  · obtain ⟨k, rfl⟩ := Nat.exists_eq_add_of_le hab
    rw [runN3_add, hb, L9.runN3_ret] at ha
    cases ha

/-- **No Evm3 run of a marked input returns**, in a frame with the dispatch, the SHAKE route and the bytes of the
    SHAKE helper: the run reaches the MSTORE8 at 1383, which Evm3 does not execute. Hence `SelfCallG.ret` constrains
    no answer of `helper` on a marked input (in particular none that `hhuge` fixes). -/
theorem noRet3_marked (F : Env3) (D : DispG F) (S : ShakeRouteG F) (hF : Helper.G.HCode F Helper.G.sJds)
    (J : List Nat) (hcd : F.toEnv.cd = cdOfL (wordBytes markG ++ J)) (B : List Nat) (m' : Nat) :
    ¬ Reach3 F (.run ⟨0, [], fun _ => 0, 0⟩, 0) (.ret B, m') := by
  have d := L4d.shake_dispatch F D S (by rw [hcd]; exact L4d.selector_mark J) (fun _ => 0) 0
  have hc := Helper.G.codeOK_at _ hF.code _ _ pre1130_code
  have hc1 : CodeAt F.toEnv.code 1130 ((assemble pre1130).map UInt8.toNat) := fun i hi => by
    rw [hc i (by simp only [List.length_append] at hi ⊢; omega), List.getD_eq_getElem?_getD,
      List.getD_eq_getElem?_getD, List.getElem?_append_left hi]
  have hm : F.toEnv.code (1130 + (assemble pre1130).length) = 0x53 := by
    have := hc ((assemble pre1130).map UInt8.toNat).length (by simp)
    rw [List.getD_eq_getElem?_getD, List.getElem?_append_right (Nat.le_refl _), Nat.sub_self,
      List.length_map] at this
    exact this
  have s1 := reach3_seg F pre1130 (seg3OK_sound _ (by decide)) 1130 [0xface6504, F.self] (fun _ => 0) 0 0 _ _ _
    hc1 rfl
  exact noRet3_of_fail F _ _ _ (reach3_trans d s1) (step3_mstore8 F _ _ hm) B m'

end MLDSA.KS.L4e
