/- SPDX-License-Identifier: MIT
   Non-vacuity of the hypotheses introduced by L18a.

   - disp_kern87G3_nonvacuous / disp_kern87G2_nonvacuous: `Disp87G` and `Kern87G3` (resp. `Kern87G2`)
     hold together, for a code made of the dispatch bytes and the kernel bytes at their pcs, at any
     address below 2^256, any calldata, every pc a jump destination.
   - resp87g3_world_nonvacuous, raw87g3_world_nonvacuous, draw87g3_world_nonvacuous,
     hints87g3_world_nonvacuous (and the same for G2): all hypotheses of fwd87g3_resp / _raw / _draw /
     _hints / _hints_noble hold together, with the calldatas of L5g's and L5i's witnesses
     (`cdIn87` in range, `cdOut87` out of range, `cdRaw`, the 60-draw record `cdD87`, the hint sections
     `cdHS` (short rows), `cdHW` (wide row), `cdHR`, `cdHO` (rejected)): both branches of every
     path are inhabited (L5g.resp87_branches, L5i.hint87_branches). -/
import L18a.G2
import L5g.Witness87
import L5i.WitnessHint87

set_option autoImplicit false

namespace MLDSA.KS.L18a
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Dec
open MLDSA.KS.L5g (cdIn87 cdOut87 cdRaw cdD87 sel_cdIn87 sel_cdOut87 sel_cdRaw sel_cdD87 cdRaw_words cdD87_rec
  cd87 DrawOK87)

/-- The dispatch of DFQ87G2/G3 and a kernel image K at 35778. -/
def codeG87 (K : List Nat) (s : Nat) : Nat → Nat := fun x =>
  if x < 39 then ((assemble (dispG s)).map UInt8.toNat).getD x 0
  else if x = 39 then 0x57
  else if x = 802 then 0x5b
  else if x < 818 then ((assemble selG87).map UInt8.toNat).getD (x - 803) 0
  else if x = 818 then 0x57
  else if x < 35778 then 0
  else K.getD (x - 35778) 0

def envG87 (K : List Nat) (s : Nat) (cd : Nat → UInt8) (n : Nat) : Env3 where
  toEnv := { code := codeG87 K s, jd := fun _ => true, cd := cd, gas := 0, call := fun _ _ => none }
  cdsize := n
  self := s

theorem disp87G_of (K : List Nat) (hK : K.getD 0 0 = 0x5b) (s : Nat) (hs : s < 2^256) (cd : Nat → UInt8) (n : Nat) :
    Disp87G (envG87 K s cd n) := by
  have hl : ((assemble (dispG s)).map UInt8.toNat).length = 39 := by rw [List.length_map, dispG_len]
  have l9 : ((assemble selG87).map UInt8.toNat).length = 15 := by decide
  refine ⟨hs, ?_, rfl, rfl, rfl, ?_, rfl, rfl, ?_⟩
  · intro i hi
    change i < ((assemble (dispG s)).map UInt8.toNat).length at hi
    rw [hl] at hi
    show codeG87 K s (0 + i) = _
    unfold codeG87; rw [if_pos (by omega), Nat.zero_add]; rfl
  · intro i hi
    rw [l9] at hi
    show codeG87 K s (803 + i) = _
    unfold codeG87
    rw [if_neg (by omega), if_neg (by omega), if_neg (by omega), if_pos (by omega)]; congr 1; omega
  · show codeG87 K s 35778 = 0x5b
    unfold codeG87
    rw [if_neg (by omega), if_neg (by omega), if_neg (by omega), if_neg (by omega), if_neg (by omega),
      if_neg (by omega)]
    exact hK

theorem codeAt_G87 (K : List Nat) (s : Nat) (cd : Nat → UInt8) (n : Nat) :
    CodeAt (envG87 K s cd n).toEnv.code 35778 K := by
  intro i _
  show codeG87 K s (35778 + i) = _
  unfold codeG87
  rw [if_neg (by omega), if_neg (by omega), if_neg (by omega), if_neg (by omega), if_neg (by omega),
    if_neg (by omega)]
  congr 1; omega

set_option maxRecDepth 200000 in
theorem kern87G3_head : kern87G3.getD 0 0 = 0x5b := by decide +kernel
set_option maxRecDepth 200000 in
theorem kern87G2_head : kern87G2.getD 0 0 = 0x5b := by decide +kernel

/-- `Disp87G` and `Kern87G3` hold together. -/
theorem disp_kern87G3_nonvacuous (s : Nat) (hs : s < 2^256) (cd : Nat → UInt8) (n : Nat) :
    Disp87G (envG87 kern87G3 s cd n) ∧ Kern87G3 (envG87 kern87G3 s cd n).toEnv :=
  ⟨disp87G_of _ kern87G3_head s hs cd n, ⟨codeAt_G87 _ s cd n, fun _ _ => rfl⟩⟩

/-- `Disp87G` and `Kern87G2` hold together. -/
theorem disp_kern87G2_nonvacuous (s : Nat) (hs : s < 2^256) (cd : Nat → UInt8) (n : Nat) :
    Disp87G (envG87 kern87G2 s cd n) ∧ Kern87G2 (envG87 kern87G2 s cd n).toEnv :=
  ⟨disp87G_of _ kern87G2_head s hs cd n, ⟨codeAt_G87 _ s cd n, fun _ _ => rfl⟩⟩

theorem cd87_zero (f : Nat → Nat) (i : Nat) (hi : 644 ≤ i) : cd87 f i = 0 := by
  unfold cd87
  rw [if_neg (by omega), if_neg (by omega), if_neg (by omega), if_neg (by omega), if_neg (by omega)]

/-- All hypotheses of fwd87g3_resp / fwd87g2_resp hold together, in range (`cdIn87`) and out of range
    (`cdOut87`). -/
theorem resp87g_world_nonvacuous (K : List Nat) (s : Nat) (cd : Nat → UInt8) (hcd : cd = cdIn87 ∨ cd = cdOut87) :
    selector (envG87 K s cd 644).toEnv.cd = 0xface6501 ∧ (envG87 K s cd 644).cdsize = 644 ∧
    (∀ i, 644 ≤ i → (envG87 K s cd 644).toEnv.cd i = 0) := by
  refine ⟨?_, rfl, ?_⟩
  · show selector cd = 0xface6501
    rcases hcd with rfl | rfl
    · exact sel_cdIn87
    · exact sel_cdOut87
  · intro i hi
    show cd i = 0
    rcases hcd with rfl | rfl
    · exact cd87_zero _ i hi
    · exact cd87_zero _ i hi

theorem raw87g_world_nonvacuous (K : List Nat) (s : Nat) :
    selector (envG87 K s cdRaw 2080).toEnv.cd = 0xface6501 ∧ (envG87 K s cdRaw 2080).cdsize ≠ 644 ∧
    (envG87 K s cdRaw 2080).cdsize ≠ 115 ∧ (envG87 K s cdRaw 2080).cdsize ≠ 160 ∧
    (∀ k, k < 256 → (fun _ => 0 : Nat → Nat) k < 8380417) ∧
    (∀ n, n < 64 → cdword (envG87 K s cdRaw 2080).toEnv.cd (32 * (n + 1)) = Inv.pk 0 0 0 0) :=
  ⟨sel_cdRaw, show (2080 : Nat) ≠ 644 by decide, show (2080 : Nat) ≠ 115 by decide,
    show (2080 : Nat) ≠ 160 by decide, fun _ _ => show (0 : Nat) < 8380417 by decide, cdRaw_words⟩

theorem draw87g_world_nonvacuous (K : List Nat) (s : Nat) :
    selector (envG87 K s cdD87 160).toEnv.cd = 0xface6501 ∧ (envG87 K s cdD87 160).cdsize = 160 ∧
    (∀ i, i < 60 → DrawOK87 (envG87 K s cdD87 160).toEnv.cd i 0 0) ∧
    (∀ a, 32 ≤ a → a < 2080 → (fun _ => 0 : Nat → Nat) a = 0) :=
  ⟨sel_cdD87, rfl, cdD87_rec, fun _ _ _ => rfl⟩

theorem hints87g_world_nonvacuous (K : List Nat) (s : Nat) (cd : Nat → UInt8)
    (hcd : cd = L5i.cdHS ∨ cd = L5i.cdHW ∨ cd = L5i.cdHR ∨ cd = L5i.cdHO) :
    selector (envG87 K s cd 115).toEnv.cd = 0xface6501 ∧ (envG87 K s cd 115).cdsize = 115 := by
  refine ⟨?_, rfl⟩
  show selector cd = 0xface6501
  rcases hcd with rfl | rfl | rfl | rfl
  · exact L5i.sel_cdHS
  · exact L5i.sel_cdHW
  · exact L5i.sel_cdHR
  · exact L5i.sel_cdHO

/-- Every hypothesis of the five DFQ87G3 theorems is satisfiable together with `Disp87G` and
    `Kern87G3`, on both branches of each path. -/
theorem fwd87g3_nonvacuous (s : Nat) (hs : s < 2^256) :
    (∀ cd, (cd = cdIn87 ∨ cd = cdOut87) → Disp87G (envG87 kern87G3 s cd 644) ∧
      Kern87G3 (envG87 kern87G3 s cd 644).toEnv ∧ selector (envG87 kern87G3 s cd 644).toEnv.cd = 0xface6501 ∧
      (envG87 kern87G3 s cd 644).cdsize = 644 ∧ (∀ i, 644 ≤ i → (envG87 kern87G3 s cd 644).toEnv.cd i = 0)) ∧
    (L5g.ZRange87 cdIn87 ∧ ¬ L5g.ZRange87 cdOut87) ∧
    (Disp87G (envG87 kern87G3 s cdD87 160) ∧ Kern87G3 (envG87 kern87G3 s cdD87 160).toEnv) ∧
    (Disp87G (envG87 kern87G3 s cdRaw 2080) ∧ Kern87G3 (envG87 kern87G3 s cdRaw 2080).toEnv) ∧
    (∀ cd, Disp87G (envG87 kern87G3 s cd 115) ∧ Kern87G3 (envG87 kern87G3 s cd 115).toEnv) ∧
    (L5i.HintAcc87 L5i.cdHS ∧ L5i.HintAcc87 L5i.cdHW ∧ ¬ L5i.HintAcc87 L5i.cdHR ∧ ¬ L5i.HintAcc87 L5i.cdHO) :=
  ⟨fun cd hcd => ⟨(disp_kern87G3_nonvacuous s hs cd 644).1, (disp_kern87G3_nonvacuous s hs cd 644).2,
      resp87g_world_nonvacuous _ s cd hcd⟩,
    L5g.resp87_branches, disp_kern87G3_nonvacuous s hs _ _, disp_kern87G3_nonvacuous s hs _ _,
    fun cd => disp_kern87G3_nonvacuous s hs cd 115,
    ⟨L5i.hint87_branches.1, L5i.hint87_branches.2.1, L5i.hint87_branches.2.2.1, L5i.hint87_branches.2.2.2.1⟩⟩

/-- The same for DFQ87G2. -/
theorem fwd87g2_nonvacuous (s : Nat) (hs : s < 2^256) :
    (∀ cd, (cd = cdIn87 ∨ cd = cdOut87) → Disp87G (envG87 kern87G2 s cd 644) ∧
      Kern87G2 (envG87 kern87G2 s cd 644).toEnv ∧ selector (envG87 kern87G2 s cd 644).toEnv.cd = 0xface6501 ∧
      (envG87 kern87G2 s cd 644).cdsize = 644 ∧ (∀ i, 644 ≤ i → (envG87 kern87G2 s cd 644).toEnv.cd i = 0)) ∧
    (Disp87G (envG87 kern87G2 s cdD87 160) ∧ Kern87G2 (envG87 kern87G2 s cdD87 160).toEnv) ∧
    (Disp87G (envG87 kern87G2 s cdRaw 2080) ∧ Kern87G2 (envG87 kern87G2 s cdRaw 2080).toEnv) ∧
    (∀ cd, Disp87G (envG87 kern87G2 s cd 115) ∧ Kern87G2 (envG87 kern87G2 s cd 115).toEnv) :=
  ⟨fun cd hcd => ⟨(disp_kern87G2_nonvacuous s hs cd 644).1, (disp_kern87G2_nonvacuous s hs cd 644).2,
      resp87g_world_nonvacuous _ s cd hcd⟩,
    disp_kern87G2_nonvacuous s hs _ _, disp_kern87G2_nonvacuous s hs _ _,
    fun cd => disp_kern87G2_nonvacuous s hs cd 115⟩

/-- The conclusions hold in the witness world: the response path of DFQ87G3 on `cdIn87` returns a
    block (a use of fwd87g3_resp with all its hypotheses discharged). -/
theorem fwd87g3_resp_witness (s : Nat) (hs : s < 2^256) :
    ∃ B m', Reach3 (envG87 kern87G3 s cdIn87 644) (.run ⟨0, [], fun _ => 0, 0⟩, 0) (.ret B, m') ∧
      Fwd.BlockOK (zcoef cdIn87) B := by
  obtain ⟨D, K, hsel, hsz, hz⟩ := (fwd87g3_nonvacuous s hs).1 cdIn87 (Or.inl rfl)
  exact (fwd87g3_resp _ D K hsel hsz hz _ 0).1 L5g.resp87_branches.1

end MLDSA.KS.L18a
