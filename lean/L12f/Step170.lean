/- SPDX-License-Identifier: MIT
   L12f: the two symbolic legs of the sponge path as runs on concrete memories.

   * `absorb_step`: from ABSORB (22300) with the lanes `T` as clean words 0..24 and a block in [864, 1000), the
     run reaches the exit dispatch (22234) with the lanes `keccakF (xorBlock T block)`; the offset word at 1024 is
     kept;
   * `squeeze_run`: from SQUEEZE (22868) with any word on the stack, the frame returns the first 136 bytes of the
     lanes;
   * `pad170`: the memory of the last block (`padM`) holds `padBlock` of the rest of the input. -/
import L12f.Hand170
import L12f.MemS170
import L12f.Paths170

set_option autoImplicit false

namespace L12f
open MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Helper MLDSA.KS.Host MLDSA.KS.Q

/-- The valuation of the lanes for a memory: lanes 0..24 are `T`, 25..44 the chunks of [864, 1024), 60..63 the
    chunks of the offset word. -/
def absA (T : Nat → Nat) (M : Nat → Nat) : Nat → Nat := fun L =>
  if L < 25 then T L else if L < 45 then chunkAt M (864 + 8 * (L - 25)) else chunkAt M (1024 + 8 * (L - 60))

theorem absA_buf (T : Nat → Nat) (M : Nat → Nat) : BufOf (absA T M) M := by
  intro i hi
  unfold absA
  rw [if_neg (by omega), if_pos (by omega), show 25 + i - 25 = i by omega]

theorem absA_off (T : Nat → Nat) (M : Nat → Nat) : OffOf (absA T M) M := by
  intro j hj
  unfold absA
  rw [if_neg (by omega), if_neg (by omega), show 60 + j - 60 = j by omega]

theorem absA_lo (T : Nat → Nat) (M : Nat → Nat) (l : Nat) (hl : l < 25) : absA T M l = T l := by
  unfold absA; rw [if_pos hl]

theorem keccakF_congr (S S' : Nat → Nat) (h : ∀ l, l < 25 → S l = S' l) : keccakF S = keccakF S' := by
  unfold keccakF fnOf
  have : (List.range 25).map S = (List.range 25).map S' :=
    List.map_congr_left (fun l hl => h l (List.mem_range.1 hl))
  rw [this]

/-- **ABSORB then the rounds.** -/
theorem absorb_step (E : Env3) (hE : HCode E jds170) (hz : ∀ i, E.cdsize ≤ i → E.toEnv.cd i = 0)
    (rds : Nat) (buf : List Nat) (M0 : Nat → Nat) (hM0 : ∀ a, M0 a < 256) (T : Nat → Nat)
    (hT : ∀ l, l < 25 → wordAt M0 (32 * l) = T l ∧ T l < 2 ^ 64) :
    ∃ M2, (∀ a, M2 a < 256) ∧
      (∀ l, l < 25 → wordAt M2 (32 * l) = keccakF (xorBlock T (readMem M0 864 136)) l) ∧
      (∀ x, 1024 ≤ x → x < 1056 → M2 x = M0 x) ∧ Run E ⟨22300, [], M0, rds⟩ buf ⟨22234, [], M2, rds⟩ buf := by
  have hl : ∀ l, l < 25 → wordAt M0 (32 * l) = absA T M0 l ∧ absA T M0 l < 2 ^ 64 := by
    intro l hl; rw [absA_lo T M0 l hl]; exact hT l hl
  have hin := memAbsIn_of (absA T M0) M0 hM0 hl (absA_buf T M0) (absA_off T M0)
  obtain ⟨st1, M1, h1, r1⟩ := stepCheck170_ok (ρA (absA T M0)) E C0 hE (C0_ok _ E) _ _ _ _ _ _ absorb170_ok
    [] M0 rds buf ⟨trivial, hin⟩
  obtain ⟨hw1, hm1⟩ := h1
  match st1, hw1 with
  | [], _ =>
  obtain ⟨hx, hoff⟩ := memAbsOut_out (absA T M0) M1 M0 hM0 (fun l h => (hl l h).2) (absA_buf T M0) (absA_off T M0) hm1
  have hS'w : ∀ l, l < 25 → wordAt M1 (32 * l) = xorBlock T (readMem M0 864 136) l := by
    intro l hl
    rw [hx l hl, absA_lo T M0 l hl]
    unfold xorBlock
    split
    · next h17 => rw [laneOf_mem M0 864 l h17]
    · rfl
  have hS'lt : ∀ l, l < 25 → xorBlock T (readMem M0 864 136) l < 2 ^ 64 := by
    intro l hl
    unfold xorBlock
    split
    · next h17 => rw [laneOf_mem M0 864 l h17]; exact Nat.xor_lt_two_pow (hT l hl).2 (le64_lt M0 _ hM0)
    · exact (hT l hl).2
  let G : Nat → Nat := fun L => chunkAt M1 (1024 + 8 * (L - 60))
  have ho : ∀ a : Array UInt64, OffOf (extL a G) M1 := by
    intro a j hj
    rw [extL_hi _ _ _ (by omega)]
    show chunkAt M1 (1024 + 8 * (60 + j - 60)) = _
    rw [show 60 + j - 60 = j by omega]
  have hm1c : MemOK (ρA (extL (a0Of (xorBlock T (readMem M0 864 136))) G)) M1 memClean := by
    refine memClean_of _ M1 hm1.1 (fun l hl => ⟨?_, ?_⟩) (ho _)
    · rw [hS'w l hl, extL_lo _ _ _ hl]
      exact (lanes_a0 _ hS'lt l hl).symm
    · rw [extL_lo _ _ _ hl]; exact UInt64.toNat_lt _
  obtain ⟨M2, hm2, r2⟩ := core170 _ G E hE hz rds buf M1 hm1c
  obtain ⟨hl2, ho2⟩ := memClean_out _ M2 M1 hm1.1 (fun l hl => by rw [extL_lo _ _ _ hl]; exact UInt64.toNat_lt _)
    (ho _) hm2
  refine ⟨M2, hm2.1, fun l hl => ?_, fun x h1 h2 => by rw [ho2 x h1 h2, hoff x h1 h2], run_trans r1 r2⟩
  rw [hl2 l hl, extL_lo _ _ _ hl]
  exact lanes_fin _ l

theorem top2 (ρ : Nat → Bool) (st : List Nat) (ws : List Word) (h : WordsOK ρ st ws)
    (hv : (ws.take 2).map Word.val? = [some 864, some 136]) : ∃ r, st = 864 :: 136 :: r := by
  match ws, st, h, hv with
  | [], _, _, hv => simp at hv
  | [_], _, _, hv => simp at hv
  | _ :: _ :: _, [], h, _ => simp [WordsOK] at h
  | _ :: _ :: _, [_], h, _ => simp [WordsOK] at h
  | a :: b :: _, x :: y :: r, h, hv =>
    simp only [List.take, List.map, List.cons.injEq, and_true] at hv
    exact ⟨r, by rw [val_eq ρ x 864 a h.1 hv.1, val_eq ρ y 136 b h.2.1 hv.2]⟩

theorem kret : codeOK 23298 [0xf3] = true := by decide +kernel

/-- **SQUEEZE**: the frame returns the first 136 bytes of the lanes. -/
theorem squeeze_run (E : Env3) (hE : HCode E jds170) (M : Nat → Nat) (hM : ∀ a, M a < 256) (T : Nat → Nat)
    (hT : ∀ l, l < 25 → wordAt M (32 * l) = T l ∧ T l < 2 ^ 64) (x : Nat) (hx : x < 2 ^ 256) (rds : Nat)
    (buf : List Nat) : RunEnd E ⟨22868, [x], M, rds⟩ buf (.ret (squeeze T 136)) := by
  have hl : ∀ l, l < 25 → wordAt M (32 * l) = absA T M l ∧ absA T M l < 2 ^ 64 := by
    intro l hl; rw [absA_lo T M l hl]; exact hT l hl
  have hc := memClean_of (absA T M) M hM hl (absA_off T M)
  have h := squeeze170_ok
  unfold squeeze170OK at h
  split at h
  · next q s hr =>
    simp only [Bool.and_eq_true, beq_iff_eq] at h
    obtain ⟨⟨hq, hv⟩, hm⟩ := h
    subst hq
    have hw : WordsOK (ρA (absA T M)) [x] [[(256, none)]] :=
      ⟨⟨hx, rfl, by simp [SegsOK, cellOK]⟩, trivial⟩
    obtain ⟨st', M', hs', r⟩ := pRun_ok (ρA (absA T M)) E C0 jds170 hE (C0_ok _ E) _ _ _ _ _ [x] M rds buf
      ⟨hw, hc⟩ hr
    obtain ⟨rest, rfl⟩ := top2 _ st' _ hs'.1 hv
    have hmo : MemOK (ρA (absA T M)) M' memSqOut := ⟨hs'.2.1, leS_ok _ _ 8192 _ _ 0 hm hs'.2.2⟩
    have e := memSqOut_out (absA T M) M' (fun l h => (hl l (by omega)).2) hmo
    have e2 : squeeze (absA T M) 136 = squeeze T 136 := by
      unfold squeeze
      apply List.map_congr_left
      intro j hj
      rw [List.mem_range] at hj
      rw [absA_lo T M _ (by omega)]
    rw [← e2, ← e]
    exact run_end r (end_return E 23298 864 136 rest M' rds buf (codeOK_byte E jds170 hE 23298 _ kret))
  · cases h

/-- **The last block in memory.** -/
theorem pad170 (E : Env3) (I : List Nat) (hI : ∀ v ∈ I, v < 256) (hcd : E.toEnv.cd = cdOfL I)
    (M : Nat → Nat) (hM : ∀ a, M a < 256) (off : Nat) (hr : I.length - off < 136) :
    readMem (padM (writeMem M 864 (cdBytes E off 136)) (I.length - off)) 864 136 = padBlock (I.drop off) ∧
    (∀ x, padM (writeMem M 864 (cdBytes E off 136)) (I.length - off) x < 256) ∧
    (∀ x, x < 864 ∨ 1000 ≤ x → padM (writeMem M 864 (cdBytes E off 136)) (I.length - off) x = M x) := by
  have hcb : ∀ j, (cdBytes E off 136).getD j 0 = if j < 136 then I.getD (off + j) 0 else 0 := by
    intro j
    split
    · next hj =>
      unfold cdBytes
      rw [getD_range_map 136 _ j hj, hcd]
      unfold cdOfL
      rw [UInt8.toNat_ofNat']
      apply Nat.mod_eq_of_lt
      rw [List.getD_eq_getElem?_getD]
      cases hh : I[off + j]? with
      | none => simp
      | some v => exact hI v (List.mem_of_getElem? hh)
    · next hj =>
      rw [List.getD_eq_getElem?_getD, List.getElem?_eq_none (by simp [cdBytes]; omega)]
      rfl
  have hcl : (cdBytes E off 136).length = 136 := by simp [cdBytes]
  have hcv : ∀ v ∈ cdBytes E off 136, v < 256 := by
    intro v hv
    unfold cdBytes at hv
    obtain ⟨i, -, rfl⟩ := List.mem_map.1 hv
    exact UInt8.toNat_lt _
  generalize hrr : I.length - off = r at hr ⊢
  unfold padM
  generalize eF : writeMem (writeMem M 864 (cdBytes E off 136)) (864 + r) [31] = F
  have bF : ∀ x, F x < 256 := by
    rw [← eF]
    refine writeMem_lt _ (writeMem_lt M hM 864 _ hcv) _ _ ?_
    intro v hv
    simp only [List.mem_singleton] at hv
    omega
  have vF : ∀ j, j < 136 → F (864 + j) = if j < r then I.getD (off + j) 0 else if j = r then 31 else 0 := by
    intro j hj
    rw [← eF]
    by_cases h1 : j = r
    · subst h1
      rw [if_neg (Nat.lt_irrefl _), if_pos rfl, wm_in _ _ _ _ (Nat.le_refl _) (by simp), Nat.sub_self]
      rfl
    · rw [wm_out _ _ _ _ (by simp only [List.length_singleton]; omega), wm_in _ _ _ _ (by omega) (by rw [hcl]; omega),
        Nat.add_sub_cancel_left, hcb j, if_pos hj]
      by_cases h2 : j < r
      · rw [if_pos h2]
      · rw [if_neg h2, if_neg h1, List.getD_eq_getElem?_getD, List.getElem?_eq_none (by omega)]
        rfl
  have oF : ∀ x, x < 864 ∨ 1000 ≤ x → F x = M x := by
    intro x hx
    rw [← eF, wm_out _ _ _ _ (by simp only [List.length_singleton]; omega), wm_out _ _ _ _ (by rw [hcl]; omega)]
  have wc : wxor 128 (wordAt F 968) = wxor (wordAt F 968) 128 := by unfold wxor; exact Nat.xor_comm _ _
  rw [wc]
  refine ⟨?_, Rec.mstore_lt _ _ _ bF, fun x hx => by rw [Rec.mstore_out _ _ _ _ (by omega)]; exact oF x hx⟩
  apply rm_of_getD _ _ _ _ (by simp [padBlock])
  intro j hj
  unfold padBlock
  rw [getD_range_map 136 _ j hj, List.length_drop, hrr]
  have hB : (I.drop off).getD j 0 = I.getD (off + j) 0 := by
    rw [List.getD_eq_getElem?_getD, List.getElem?_drop, ← List.getD_eq_getElem?_getD]
  rw [hB]
  by_cases h104 : 104 ≤ j
  · rw [show 864 + j = 968 + (j - 104) by omega, Rec.mstore_in _ _ _ _ (by omega), bt_xor128 _ _ (by omega),
      Rec.bt_wordAt F _ _ bF (by omega), show 968 + (j - 104) = 864 + j by omega, vF j hj]
    by_cases h135 : j = 135
    · rw [if_pos (show j - 104 = 31 by omega), if_pos h135]
    · rw [if_neg (show ¬ j - 104 = 31 by omega), if_neg h135]
  · rw [Rec.mstore_out _ _ _ _ (by omega), vF j hj, if_neg (show ¬ j = 135 by omega), Nat.xor_zero]

end L12f
