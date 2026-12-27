/- SPDX-License-Identifier: MIT
   Non-vacuity of the hypotheses of the 87 hint decoder (L5i).

   hint87_world_nonvacuous: one Env3 that satisfies all the hypotheses of
   dfq87x2_hints / dfq87x2_hints_noble together (the runtime pieces of
   DFQ87X2 of L5g.codeRt87, every pc a jump destination, the selector
   0xface6501, 115 bytes of calldata), for each of the calldatas below.
   hint87_branches: both branches are inhabited, and both paths of the
   decoder are taken by an accepted section:
     cdHS  counts 2, 2, 5, 5, 5, 5, 6, 6: every row has fewer than 32
           indices (the short rows, computed jumps into the inline tables);
     cdHW  counts 2, 2, 42, 42, 42, 42, 42, 42: a row of 40 indices (the
           wide path and its loop over windows);
     cdHR  last count 76: rejected by the header;
     cdHO  counts 2, ..., 2 with the indices 5, 3: rejected by the order test
           of a short row. -/
import L5i.Hint87Spec
import L5g.Witness87

set_option autoImplicit false

namespace MLDSA.KS.L5i
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.HintRows
open MLDSA.KS.L5g (codeRt87 disp87_kern87_nonvacuous Disp87 Kern87)

/-- 115 bytes of calldata: the selector, 28 zeros, 75 index bytes `ix`, eight counts `cn`. -/
def cdH (ix cn : Nat → Nat) : Nat → UInt8 := fun i =>
  if i = 0 then 0xfa else if i = 1 then 0xce else if i = 2 then 0x65 else if i = 3 then 0x01
  else if i < 32 then 0 else if i < 107 then (ix (i - 32)).toUInt8 else if i < 115 then (cn (i - 107)).toUInt8 else 0

/-- Short rows: row 0 = {1, 5}, row 2 = {0, 7, 200}, row 6 = {9}. -/
def ixS (j : Nat) : Nat :=
  if j = 0 then 1 else if j = 1 then 5 else if j = 2 then 0 else if j = 3 then 7 else if j = 4 then 200
  else if j = 5 then 9 else 0
def cnS (j : Nat) : Nat := if j < 2 then 2 else if j < 6 then 5 else 6

/-- A wide row: row 0 = {1, 5}, row 2 = {0, ..., 39}. -/
def ixW (j : Nat) : Nat := if j = 0 then 1 else if j = 1 then 5 else if j < 42 then j - 2 else 0
def cnW (j : Nat) : Nat := if j < 2 then 2 else 42

def cdHS : Nat → UInt8 := cdH ixS cnS
def cdHW : Nat → UInt8 := cdH ixW cnW
def cdHR : Nat → UInt8 := cdH (fun _ => 0) (fun j => if j = 7 then 76 else 0)
def cdHO : Nat → UInt8 := cdH (fun j => if j = 0 then 5 else if j = 1 then 3 else 0) (fun _ => 2)

def env3Hint87 (s : Nat) (cd : Nat → UInt8) : Env3 where
  toEnv := { code := codeRt87 s, jd := fun _ => true, cd := cd, gas := 0, call := fun _ _ => none }
  cdsize := 115
  self := s

theorem cdHS_noble : (hintsNoble .l87 (idxOf87 cdHS) (cntOf87 cdHS)).isSome = true := by decide +kernel
theorem cdHW_noble : (hintsNoble .l87 (idxOf87 cdHW) (cntOf87 cdHW)).isSome = true := by decide +kernel
theorem cdHR_noble : (hintsNoble .l87 (idxOf87 cdHR) (cntOf87 cdHR)).isSome = false := by decide +kernel
theorem cdHO_noble : (hintsNoble .l87 (idxOf87 cdHO) (cntOf87 cdHO)).isSome = false := by decide +kernel

theorem acc_of_noble (cd : Nat → UInt8) (h : (hintsNoble .l87 (idxOf87 cd) (cntOf87 cd)).isSome = true) :
    HintAcc87 cd := by
  apply Classical.byContradiction
  intro hn
  rw [(hints87_noble cd).2 hn] at h
  exact absurd h (by decide)

theorem rej_of_noble (cd : Nat → UInt8) (h : (hintsNoble .l87 (idxOf87 cd) (cntOf87 cd)).isSome = false) :
    ¬ HintAcc87 cd := by
  intro ha
  rw [(hints87_noble cd).1 ha] at h
  simp at h

/-- The accepted section cdHS takes the short rows; cdHW has a row of 32 indices or more (the wide path);
    cdHO passes the header (it is rejected by the order test of row 0). -/
theorem cdHS_short : ∀ i, i < 8 → dlt87 cdHS i < 32 := by decide +kernel
theorem cdHW_wide : 32 ≤ dlt87 cdHW 2 := by decide +kernel
theorem cdHO_head : CountsOK87 cdHO ∧ PadOK87 cdHO ∧ ¬ RowOK87 cdHO 0 := by
  have c7 : cnt87 cdHO 7 = 2 := by decide +kernel
  have pz : ∀ t, t < 107 → 34 ≤ t → (cdHO t).toNat = 0 := by decide +kernel
  refine ⟨by unfold CountsOK87; decide +kernel, fun t h1 h2 => pz t h2 (by omega), ?_⟩
  intro h
  have := h 32 (by decide) (by decide)
  exact absurd this (by decide +kernel)

theorem sel_cdHS : Dec.selector cdHS = 0xface6501 := by decide +kernel
theorem sel_cdHW : Dec.selector cdHW = 0xface6501 := by decide +kernel
theorem sel_cdHR : Dec.selector cdHR = 0xface6501 := by decide +kernel
theorem sel_cdHO : Dec.selector cdHO = 0xface6501 := by decide +kernel

/-- Every hypothesis of dfq87x2_hints / dfq87x2_hints_noble holds in one environment, for each of the
    four calldatas. -/
theorem hint87_world_nonvacuous (s : Nat) (hs : s < 2^256) (cd : Nat → UInt8)
    (hcd : cd = cdHS ∨ cd = cdHW ∨ cd = cdHR ∨ cd = cdHO) :
    Disp87 (env3Hint87 s cd) ∧ Kern87 (env3Hint87 s cd).toEnv ∧
    (∀ p, p ∈ hint87Dests → (env3Hint87 s cd).toEnv.jd p = true) ∧
    Dec.selector (env3Hint87 s cd).toEnv.cd = 0xface6501 ∧ (env3Hint87 s cd).cdsize = 115 := by
  obtain ⟨D, K⟩ := disp87_kern87_nonvacuous s hs cd 115
  refine ⟨⟨D.self, D.head, D.headJ, D.sel, D.selD, D.kerD⟩, ⟨K.kernA, K.body, K.kernB, rfl, rfl, rfl⟩,
    fun _ _ => rfl, ?_, rfl⟩
  show Dec.selector cd = 0xface6501
  rcases hcd with rfl | rfl | rfl | rfl
  · exact sel_cdHS
  · exact sel_cdHW
  · exact sel_cdHR
  · exact sel_cdHO

/-- Both branches of dfq87x2_hints are inhabited, and an accepted section takes each path. -/
theorem hint87_branches : HintAcc87 cdHS ∧ HintAcc87 cdHW ∧ ¬ HintAcc87 cdHR ∧ ¬ HintAcc87 cdHO ∧
    (∀ i, i < 8 → dlt87 cdHS i < 32) ∧ 32 ≤ dlt87 cdHW 2 :=
  ⟨acc_of_noble _ cdHS_noble, acc_of_noble _ cdHW_noble, rej_of_noble _ cdHR_noble, rej_of_noble _ cdHO_noble,
    cdHS_short, cdHW_wide⟩

/-- The jump destinations of the hypothesis `hd` are JUMPDEST bytes of the runtime of DFQ87X2. -/
theorem hint87Dests_jumpdest (s : Nat) : ∀ p, p ∈ hint87Dests → codeRt87 s p = 0x5b := by
  have h : ∀ p, p ∈ hint87Dests → 12514 ≤ p ∧ L5g.kern87B.getD (p - 11002) 0 = 0x5b := by decide +kernel
  intro p hp
  obtain ⟨h1, h2⟩ := h p hp
  unfold codeRt87
  rw [if_neg (by omega), if_neg (by omega), if_neg (by omega), if_neg (by omega), if_neg (by omega)]
  exact h2

end MLDSA.KS.L5i
