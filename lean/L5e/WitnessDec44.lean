/- SPDX-License-Identifier: MIT
   Non-vacuity of the hypotheses of the 44 response decoder (L5e).

   resp44_world_nonvacuous: one Env3 that satisfies all the hypotheses of
   dfq44x2_response together: the runtime pieces of DFQ44X2 (Disp44, Kern44
   of L5c, every pc a jump destination), the selector 0xface6501, 582
   bytes of calldata and zeros after them; with the calldata `cdIn` every
   field is 2^17 (ZRange44 holds, the accepting branch is reachable), with
   `cdOut` every field is 0 (ZRange44 fails, the rejecting branch is
   reachable). polyOf44_nonvacuous: PolyOf44 holds for the calldata built
   from any byte string. -/
import L5e.Link44
import L5c.Witness44

set_option autoImplicit false

namespace MLDSA.KS.L5e
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3
open MLDSA.KS.L5c (codeRt44 env3Rt44 disp44_kern44_nonvacuous Disp44 Kern44)

/-- 582 bytes of calldata: the selector, two bytes, then the response bytes `f`. -/
def cd44 (f : Nat → Nat) : Nat → UInt8 := fun i =>
  if i = 0 then 0xfa else if i = 1 then 0xce else if i = 2 then 0x65 else if i = 3 then 0x01
  else if i < 6 then 0 else if i < 582 then (f (i - 6)).toUInt8 else 0

/-- Every field 2^17: bit 18k + 17 of the response. -/
def bytesIn (j : Nat) : Nat := (List.range 8).foldl (fun a b => if (8 * j + b) % 18 = 17 then a + 2^b else a) 0

def cdIn : Nat → UInt8 := cd44 bytesIn
def cdOut : Nat → UInt8 := cd44 (fun _ => 0)

def env3Resp44 (s : Nat) (cd : Nat → UInt8) : Env3 where
  toEnv := { code := codeRt44 s, jd := fun _ => true, cd := cd, gas := 0, call := fun _ _ => none }
  cdsize := 582
  self := s

set_option maxRecDepth 100000 in
theorem cdIn_range : ZRange44 cdIn := by
  unfold ZRange44 InR
  decide +kernel

theorem cdOut_range : ¬ ZRange44 cdOut := by
  intro h
  have := (h 0 (by decide)).1
  revert this
  decide +kernel

theorem sel_cdIn : Dec.selector cdIn = 0xface6501 := by decide +kernel
theorem sel_cdOut : Dec.selector cdOut = 0xface6501 := by decide +kernel

theorem resp44_world_nonvacuous (s : Nat) (hs : s < 2^256) (cd : Nat → UInt8) (hcd : cd = cdIn ∨ cd = cdOut) :
    Disp44 (env3Resp44 s cd) ∧ Kern44 (env3Resp44 s cd).toEnv ∧ (env3Resp44 s cd).toEnv.jd 11399 = true ∧
    Dec.selector (env3Resp44 s cd).toEnv.cd = 0xface6501 ∧ (env3Resp44 s cd).cdsize = 582 ∧
    (∀ i, 582 ≤ i → (env3Resp44 s cd).toEnv.cd i = 0) := by
  obtain ⟨D, K⟩ := disp44_kern44_nonvacuous s hs
  refine ⟨⟨D.self, D.head, D.headJ, D.sel, D.selD, D.kerD⟩, ⟨K.kernA, K.body, K.kernB, rfl, rfl, rfl⟩, rfl, ?_, rfl, ?_⟩
  · show Dec.selector cd = 0xface6501
    rcases hcd with rfl | rfl
    · exact sel_cdIn
    · exact sel_cdOut
  · intro i hi
    show cd i = 0
    rcases hcd with rfl | rfl <;>
    · show cd44 _ i = 0
      unfold cd44
      rw [if_neg (by omega), if_neg (by omega), if_neg (by omega), if_neg (by omega), if_neg (by omega),
        if_neg (by omega)]

/-- Both branches of dfq44x2_response are inhabited. -/
theorem resp44_branches : ZRange44 cdIn ∧ ¬ ZRange44 cdOut := ⟨cdIn_range, cdOut_range⟩

theorem polyOf44_nonvacuous (bs : Bytes) (j : Nat) :
    PolyOf44 (fun i => if 6 ≤ i then bs.getD (576 * j + (i - 6)) 0 else 0) bs j := by
  intro i _
  simp only [show 6 ≤ 6 + i by omega, if_true, Nat.add_sub_cancel_left]

end MLDSA.KS.L5e
