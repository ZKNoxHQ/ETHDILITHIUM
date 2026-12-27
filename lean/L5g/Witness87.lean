/- SPDX-License-Identifier: MIT
   Non-vacuity of the hypotheses introduced by L5g (forward kernel of DFQ87X2).

   - disp87_kern87_nonvacuous: Disp87 and Kern87 hold together, for the runtime pieces of DFQ87X2
     (head, selector test, kern87A, the NTT body bodyB, kern87B) at any address below 2^256.
   - raw87_world_nonvacuous: all the hypotheses of dfq87x2_raw hold together (empty calldata padded
     with zeros, so the selector test is replaced by the calldata `cdRaw`: selector, size 2080, zero
     coefficients).
   - resp87_world_nonvacuous, resp87_branches: all the hypotheses of dfq87x2_response hold together,
     with the calldata `cdIn87` (every field 2^19, ZRange87 holds) or `cdOut87` (every field 0,
     ZRange87 fails): both branches are inhabited.
   - draw87_world_nonvacuous: all the hypotheses of dfq87x2_draw hold together, with a record of 60
     draws (DrawOK87 with j = 0 and sign 0 for every draw) and the zero memory.
   - polyOf87_nonvacuous: Dec.PolyOf holds for the calldata built from any byte string. -/
import L5g.Draw87
import L5g.Link87

set_option autoImplicit false

namespace MLDSA.KS.L5g
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Fwd

/-- The runtime pieces of DFQ87X2 that the forward-kernel lemmas read, placed at their pcs. -/
def codeRt87 (s : Nat) : Nat → Nat := fun x =>
  if x < 38 then ((assemble (dispX87 s)).map UInt8.toNat).getD x 0
  else if x = 38 then 0x57
  else if x < 1009 then sel87.getD (x - 989) 0
  else if x < 4831 then kern87A.getD (x - 1009) 0
  else if x < 11002 then bodyB.getD (x - 4831) 0
  else kern87B.getD (x - 11002) 0

def env3Rt87 (s : Nat) (cd : Nat → UInt8) (n : Nat) : Env3 where
  toEnv := { code := codeRt87 s, jd := fun _ => true, cd := cd, gas := 0, call := fun _ _ => none }
  cdsize := n
  self := s

/-- Disp87 and Kern87 hold together: the runtime of DFQ87X2 at any address below 2^256 (any calldata). -/
theorem disp87_kern87_nonvacuous (s : Nat) (hs : s < 2^256) (cd : Nat → UInt8) (n : Nat) :
    Disp87 (env3Rt87 s cd n) ∧ Kern87 (env3Rt87 s cd n).toEnv := by
  have hl : ((assemble (dispX87 s)).map UInt8.toNat).length = 38 := by rw [List.length_map, dispX87_len]
  have lA : kern87A.length = 3822 := kern87A_ok.1
  have lB : kern87B.length = 4505 := kern87B_ok.1
  have lb : bodyB.length = 6171 := body_code.2.2
  have l9 : sel87.length = 20 := by rw [sel87_ok]; simp [selX87, assemble, enc, be_length]
  refine ⟨⟨hs, ?_, rfl, ?_, rfl, rfl⟩, ⟨?_, ?_, ?_, rfl, rfl, rfl⟩⟩
  · intro i hi
    change i < ((assemble (dispX87 s)).map UInt8.toNat).length at hi
    rw [hl] at hi
    show codeRt87 s (0 + i) = _
    unfold codeRt87; rw [if_pos (by omega), Nat.zero_add]; rfl
  · intro i hi
    rw [l9] at hi
    show codeRt87 s (989 + i) = _
    unfold codeRt87; rw [if_neg (by omega), if_neg (by omega), if_pos (by omega)]; congr 1; omega
  · intro i hi
    rw [lA] at hi
    show codeRt87 s (1009 + i) = _
    unfold codeRt87
    rw [if_neg (by omega), if_neg (by omega), if_neg (by omega), if_pos (by omega)]; congr 1; omega
  · intro i hi
    rw [lb] at hi
    show codeRt87 s (4831 + i) = _
    unfold codeRt87
    rw [if_neg (by omega), if_neg (by omega), if_neg (by omega), if_neg (by omega), if_pos (by omega)]; congr 1; omega
  · intro i hi
    show codeRt87 s (11002 + i) = _
    unfold codeRt87
    rw [if_neg (by omega), if_neg (by omega), if_neg (by omega), if_neg (by omega), if_neg (by omega)]; congr 1; omega

/-! ## The raw path -/

/-- The selector, then zeros. -/
def cdRaw : Nat → UInt8 := fun i =>
  if i = 0 then 0xfa else if i = 1 then 0xce else if i = 2 then 0x65 else if i = 3 then 0x01 else 0

theorem sel_cdRaw : Dec.selector cdRaw = 0xface6501 := by decide +kernel

set_option maxRecDepth 100000 in
theorem cdRaw_words : ∀ n, n < 64 → cdword cdRaw (32 * (n + 1)) = Inv.pk 0 0 0 0 := by decide +kernel

theorem raw87_world_nonvacuous (s : Nat) (hs : s < 2^256) :
    Disp87 (env3Rt87 s cdRaw 2080) ∧ Kern87 (env3Rt87 s cdRaw 2080).toEnv ∧
    Dec.selector (env3Rt87 s cdRaw 2080).toEnv.cd = 0xface6501 ∧ (env3Rt87 s cdRaw 2080).cdsize ≠ 644 ∧
    (env3Rt87 s cdRaw 2080).cdsize ≠ 115 ∧ (env3Rt87 s cdRaw 2080).cdsize ≠ 160 ∧
    (∀ k, k < 256 → (fun _ => 0 : Nat → Nat) k < 8380417) ∧
    (∀ n, n < 64 → cdword (env3Rt87 s cdRaw 2080).toEnv.cd (32 * (n + 1)) = Inv.pk 0 0 0 0) :=
  ⟨(disp87_kern87_nonvacuous s hs _ _).1, (disp87_kern87_nonvacuous s hs _ _).2, sel_cdRaw,
    show (2080 : Nat) ≠ 644 by decide, show (2080 : Nat) ≠ 115 by decide, show (2080 : Nat) ≠ 160 by decide,
    fun _ _ => show (0 : Nat) < 8380417 by decide, cdRaw_words⟩

/-! ## The response path -/

/-- 644 bytes of calldata: the selector, then the response bytes `f`. -/
def cd87 (f : Nat → Nat) : Nat → UInt8 := fun i =>
  if i = 0 then 0xfa else if i = 1 then 0xce else if i = 2 then 0x65 else if i = 3 then 0x01
  else if i < 644 then (f (i - 4)).toUInt8 else 0

/-- Every field 2^19: bit 20k + 19 of the response. -/
def bytesIn87 (j : Nat) : Nat := (List.range 8).foldl (fun a b => if (8 * j + b) % 20 = 19 then a + 2^b else a) 0

def cdIn87 : Nat → UInt8 := cd87 bytesIn87
def cdOut87 : Nat → UInt8 := cd87 (fun _ => 0)

set_option maxRecDepth 100000 in
theorem cdIn87_range : ZRange87 cdIn87 := by
  unfold ZRange87
  decide +kernel

theorem cdOut87_range : ¬ ZRange87 cdOut87 := by
  intro h
  have := (h 0 (by decide)).1
  revert this
  decide +kernel

theorem sel_cdIn87 : Dec.selector cdIn87 = 0xface6501 := by decide +kernel
theorem sel_cdOut87 : Dec.selector cdOut87 = 0xface6501 := by decide +kernel

theorem resp87_world_nonvacuous (s : Nat) (hs : s < 2^256) (cd : Nat → UInt8) (hcd : cd = cdIn87 ∨ cd = cdOut87) :
    Disp87 (env3Rt87 s cd 644) ∧ Kern87 (env3Rt87 s cd 644).toEnv ∧ (env3Rt87 s cd 644).toEnv.jd 11003 = true ∧
    Dec.selector (env3Rt87 s cd 644).toEnv.cd = 0xface6501 ∧ (env3Rt87 s cd 644).cdsize = 644 ∧
    (∀ i, 644 ≤ i → (env3Rt87 s cd 644).toEnv.cd i = 0) := by
  obtain ⟨D, K⟩ := disp87_kern87_nonvacuous s hs cd 644
  refine ⟨D, K, rfl, ?_, rfl, ?_⟩
  · show Dec.selector cd = 0xface6501
    rcases hcd with rfl | rfl
    · exact sel_cdIn87
    · exact sel_cdOut87
  · intro i hi
    show cd i = 0
    rcases hcd with rfl | rfl <;>
    · show cd87 _ i = 0
      unfold cd87
      rw [if_neg (by omega), if_neg (by omega), if_neg (by omega), if_neg (by omega), if_neg (by omega)]

/-- Both branches of dfq87x2_response are inhabited. -/
theorem resp87_branches : ZRange87 cdIn87 ∧ ¬ ZRange87 cdOut87 := ⟨cdIn87_range, cdOut87_range⟩

theorem polyOf87_nonvacuous (bs : Bytes) (j : Nat) :
    Dec.PolyOf (fun i => if 4 ≤ i then bs.getD (640 * j + (i - 4)) 0 else 0) bs j := by
  intro i _
  simp only [show 4 ≤ 4 + i by omega, if_true, Nat.add_sub_cancel_left]

/-! ## The draw-record path -/

/-- 160 bytes: the selector, then the lane bytes of 60 draws of j = 0 (lane 3, plus 4 on the first
    56) and sign bytes 0. -/
def cdD87 : Nat → UInt8 := fun i =>
  if i = 0 then 0xfa else if i = 1 then 0xce else if i = 2 then 0x65 else if i = 3 then 0x01
  else if 32 ≤ i ∧ i < 64 then 7 else if 96 ≤ i ∧ i < 120 then 7 else if 120 ≤ i ∧ i < 124 then 3 else 0

theorem cdD87_idx : ∀ i, i < 60 →
    (cdD87 (if i < 32 then 32 + i else 64 + i)).toNat = if i < 56 then Ball.lane 0 + 4 else Ball.lane 0 := by
  decide +kernel

theorem cdD87_sgn : ∀ i, i < 60 → (cdD87 (if i < 32 then 64 + i else 96 + i)).toNat = 8 * 0 := by
  decide +kernel

theorem cdD87_rec : ∀ i, i < 60 → DrawOK87 cdD87 i 0 0 :=
  fun i hi => ⟨cdD87_idx i hi, Nat.zero_le _, cdD87_sgn i hi, Nat.zero_le _⟩

theorem sel_cdD87 : Dec.selector cdD87 = 0xface6501 := by decide +kernel

theorem draw87_world_nonvacuous (s : Nat) (hs : s < 2^256) :
    Disp87 (env3Rt87 s cdD87 160) ∧ Kern87 (env3Rt87 s cdD87 160).toEnv ∧
    (env3Rt87 s cdD87 160).toEnv.jd 11041 = true ∧
    Dec.selector (env3Rt87 s cdD87 160).toEnv.cd = 0xface6501 ∧ (env3Rt87 s cdD87 160).cdsize = 160 ∧
    (∀ i, i < 60 → DrawOK87 (env3Rt87 s cdD87 160).toEnv.cd i 0 0) ∧
    (∀ a, 32 ≤ a → a < 2080 → (fun _ => 0 : Nat → Nat) a = 0) :=
  ⟨(disp87_kern87_nonvacuous s hs _ _).1, (disp87_kern87_nonvacuous s hs _ _).2, rfl, sel_cdD87, rfl, cdD87_rec,
    fun _ _ _ => rfl⟩

end MLDSA.KS.L5g
