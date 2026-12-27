/- SPDX-License-Identifier: MIT
   Non-vacuity of the hypotheses of the 44 hint decoder (L5e).

   hint44_world_nonvacuous: one Env3 that satisfies all the hypotheses of
   dfq44x2_hints / dfq44x2_hints_noble together (the runtime pieces of
   DFQ44X2, every pc a jump destination, the selector 0xface6501, 116 bytes
   of calldata). hint44_branches: with the calldata `cdHA` (counts 2, 2,
   40, 40: a row of 38 indices, which takes the loop over windows) the
   section is accepted; with `cdHR` (last count 81) it is rejected. -/
import L5e.Hint44Spec
import L5c.Witness44

set_option autoImplicit false

namespace MLDSA.KS.L5e
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.HintRows
open MLDSA.KS.L5c (codeRt44 disp44_kern44_nonvacuous Disp44 Kern44)

/-- 116 bytes of calldata: the selector, 28 zeros, 80 index bytes `ix`, four counts `cn`. -/
def cdH (ix cn : Nat → Nat) : Nat → UInt8 := fun i =>
  if i = 0 then 0xfa else if i = 1 then 0xce else if i = 2 then 0x65 else if i = 3 then 0x01
  else if i < 32 then 0 else if i < 112 then (ix (i - 32)).toUInt8 else if i < 116 then (cn (i - 112)).toUInt8 else 0

/-- Row 0: indices 1, 5; row 1: empty; row 2: indices 0 to 37; row 3: empty. -/
def ixA (j : Nat) : Nat := if j = 0 then 1 else if j = 1 then 5 else if j < 40 then j - 2 else 0
def cnA (j : Nat) : Nat := if j = 0 then 2 else if j = 1 then 2 else 40

def cdHA : Nat → UInt8 := cdH ixA cnA
def cdHR : Nat → UInt8 := cdH (fun _ => 0) (fun j => if j = 3 then 81 else 0)

def env3Hint44 (s : Nat) (cd : Nat → UInt8) : Env3 where
  toEnv := { code := codeRt44 s, jd := fun _ => true, cd := cd, gas := 0, call := fun _ _ => none }
  cdsize := 116
  self := s

theorem cdHA_noble : (hintsNoble .l44 (idxOf44 cdHA) (cntOf44 cdHA)).isSome = true := by decide +kernel

theorem cdHR_noble : (hintsNoble .l44 (idxOf44 cdHR) (cntOf44 cdHR)).isSome = false := by decide +kernel

theorem cdHA_acc : HintAcc44 cdHA := by
  apply Classical.byContradiction
  intro h
  have e := (hints44_noble cdHA).2 h
  have := cdHA_noble
  rw [e] at this
  exact absurd this (by decide)

theorem cdHR_rej : ¬ HintAcc44 cdHR := by
  intro h
  have e := (hints44_noble cdHR).1 h
  have := cdHR_noble
  rw [e] at this
  exact absurd this (by decide)

/-- The accepted section has a row of 32 indices or more: the decoder takes the loop over windows. -/
theorem cdHA_slow : 32 ≤ dlt44 cdHA 2 := by decide +kernel

theorem sel_cdHA : Dec.selector cdHA = 0xface6501 := by decide +kernel
theorem sel_cdHR : Dec.selector cdHR = 0xface6501 := by decide +kernel

theorem hint44_world_nonvacuous (s : Nat) (hs : s < 2^256) (cd : Nat → UInt8) (hcd : cd = cdHA ∨ cd = cdHR) :
    Disp44 (env3Hint44 s cd) ∧ Kern44 (env3Hint44 s cd).toEnv ∧
    (∀ p, p ∈ hint44Dests → (env3Hint44 s cd).toEnv.jd p = true) ∧
    Dec.selector (env3Hint44 s cd).toEnv.cd = 0xface6501 ∧ (env3Hint44 s cd).cdsize = 116 := by
  obtain ⟨D, K⟩ := disp44_kern44_nonvacuous s hs
  refine ⟨⟨D.self, D.head, D.headJ, D.sel, D.selD, D.kerD⟩, ⟨K.kernA, K.body, K.kernB, rfl, rfl, rfl⟩,
    fun _ _ => rfl, ?_, rfl⟩
  show Dec.selector cd = 0xface6501
  rcases hcd with rfl | rfl
  · exact sel_cdHA
  · exact sel_cdHR

/-- Both branches of dfq44x2_hints are inhabited. -/
theorem hint44_branches : HintAcc44 cdHA ∧ ¬ HintAcc44 cdHR := ⟨cdHA_acc, cdHR_rej⟩

end MLDSA.KS.L5e
