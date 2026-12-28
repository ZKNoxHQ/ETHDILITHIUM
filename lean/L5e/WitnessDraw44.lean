/- SPDX-License-Identifier: MIT
   Non-vacuity of the hypotheses of the 44 draw-record path (L5e).

   draw44_world_nonvacuous: one Env3 that satisfies all the hypotheses of
   dfq44x2_draw together: the runtime pieces of DFQ44X2, every pc a jump
   destination, the selector 0xface6501, 160 bytes of calldata holding a
   well-formed record of 39 draws (DrawOK44 with j = 0 and sign 0 for every
   draw), and the zero memory. -/
import L5e.Draw44
import L5c.Witness44

set_option autoImplicit false

namespace MLDSA.KS.L5e
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3
open MLDSA.KS.L5c (codeRt44 disp44_kern44_nonvacuous Disp44 Kern44)

/-- 160 bytes: the selector, then the lane bytes of 39 draws of j = 0 (lane 3, plus 4 on the first 35)
    and sign bytes 0. -/
def cdD : Nat → UInt8 := fun i =>
  if i = 0 then 0xfa else if i = 1 then 0xce else if i = 2 then 0x65 else if i = 3 then 0x01
  else if 32 ≤ i ∧ i < 56 then 7 else if 96 ≤ i ∧ i < 107 then 7 else if 107 ≤ i ∧ i < 111 then 3 else 0

def env3Draw44 (s : Nat) : Env3 where
  toEnv := { code := codeRt44 s, jd := fun _ => true, cd := cdD, gas := 0, call := fun _ _ => none }
  cdsize := 160
  self := s

theorem cdD_idx : ∀ i, i < 39 →
    (cdD (if i < 24 then 32 + i else 72 + i)).toNat = if i < 35 then Ball.lane 0 + 4 else Ball.lane 0 := by
  decide +kernel

theorem cdD_sgn : ∀ i, i < 39 → (cdD (if i < 24 then 64 + i else 104 + i)).toNat = 8 * 0 := by
  decide +kernel

theorem cdD_rec : ∀ i, i < 39 → DrawOK44 cdD i 0 0 :=
  fun i hi => ⟨cdD_idx i hi, Nat.zero_le _, cdD_sgn i hi, Nat.zero_le _⟩

theorem sel_cdD : Dec.selector cdD = 0xface6501 := by decide +kernel

theorem draw44_world_nonvacuous (s : Nat) (hs : s < 2^256) :
    Disp44 (env3Draw44 s) ∧ Kern44 (env3Draw44 s).toEnv ∧ (env3Draw44 s).toEnv.jd 11437 = true ∧
    Dec.selector (env3Draw44 s).toEnv.cd = 0xface6501 ∧ (env3Draw44 s).cdsize = 160 ∧
    (∀ i, i < 39 → DrawOK44 (env3Draw44 s).toEnv.cd i 0 0) ∧
    (∀ a, 32 ≤ a → a < 2080 → (fun _ => 0 : Nat → Nat) a = 0) := by
  obtain ⟨D, K⟩ := disp44_kern44_nonvacuous s hs
  exact ⟨⟨D.self, D.head, D.headJ, D.sel, D.selD, D.kerD⟩, ⟨K.kernA, K.body, K.kernB, rfl, rfl, rfl⟩, rfl,
    sel_cdD, rfl, cdD_rec, fun _ _ _ => rfl⟩

end MLDSA.KS.L5e
