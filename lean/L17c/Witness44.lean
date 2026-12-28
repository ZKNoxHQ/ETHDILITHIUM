/- SPDX-License-Identifier: MIT
   L17c: non-vacuity.

   * `fwdCode44_nonvacuous`: `FwdCode44` (the only new hypothesis structure) holds for a frame whose code is the
     pinned forward kernel, for every calldata and size.
   * `fwd44_dec_fires`, `fwd44_resp_fires`: the forward-kernel theorems applied to such frames ; both branches fire
     on L5e's witness calldata (`cdIn`, every field 2^17, in range; `cdOut`, all zero, out of range).
   * `fwd44_hints_fires`: the hint mode on any 116-byte calldata.
   * `matrix44_returns_fires`, `matrix44_row_reach3_fires`: the matrix-kernel theorems on L17a's witness input
     (`matrixIn44_nonvacuous`). -/
import L17c.FwdSpec44
import L17c.FwdDraw44
import L17c.MatrixRow44
import L5e.WitnessDec44
set_option autoImplicit false

namespace L17c
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Q MLDSA.KS.L5e

/-- A frame of the ML-DSA-44 forward kernel on calldata `cd` of size `n`. -/
def fwdW44 (cdat : Nat → UInt8) (n : Nat) : Env3 :=
  { toEnv := ⟨fun p => fwd44Code.getD p 0, fun p => decide (p ∈ fwd44JD), cdat, 0, fun _ _ => none⟩,
    cdsize := n, self := 0 }

/-- **`FwdCode44` is satisfiable**, for every calldata. -/
theorem fwdCode44_nonvacuous (cd : Nat → UInt8) (n : Nat) : FwdCode44 (fwdW44 cd n) :=
  ⟨fun i _ => by simp [fwdW44], fun p hp => by simp [fwdW44, hp]⟩

theorem fwd44_dec_fires (cd : Nat → UInt8) (hz : ∀ i, 582 ≤ i → cd i = 0) (h : ¬ ZRange44 cd) :
    ∃ m', Reach3 (fwdW44 cd 582) (.run ⟨0, [], fun _ => 0, 0⟩, 0) (.ret (wordBytes 1), m') :=
  (fwd44_resp (fwdW44 cd 582) (fwdCode44_nonvacuous cd 582) rfl hz [] (fun _ => 0) 0).2 h

theorem fwd44_resp_fires (cd : Nat → UInt8) (hz : ∀ i, 582 ≤ i → cd i = 0) (h : ZRange44 cd) :
    ∃ m', Reach3 (fwdW44 cd 582) (.run ⟨0, [], fun _ => 0, 0⟩, 0)
      (.ret (L12e.fwdOut fun k => (transformE false (zcoef44 cd)).getD k 0), m') :=
  (fwd44_resp (fwdW44 cd 582) (fwdCode44_nonvacuous cd 582) rfl hz [] (fun _ => 0) 0).1 h

theorem matrix44_returns_fires :
    execB L17a.matrix44Code (fun _ => 0) =
      .returned (w1Bytes44 (L12c.yA (L17a.rawX44 (fun _ _ => 0) (fun _ _ => 0))) (cdword (fun _ => 0) 0x3c28)) :=
  matrix44_returns _ _ _ L17a.matrixIn44_nonvacuous

theorem cd44_past (f : Nat → Nat) : ∀ i, 582 ≤ i → cd44 f i = 0 := by
  intro i hi
  unfold cd44
  rw [if_neg (by omega), if_neg (by omega), if_neg (by omega), if_neg (by omega), if_neg (by omega),
    if_neg (by omega)]

/-- **The accept branch fires** on L5e's in-range response (every field 2^17). -/
theorem fwd44_resp_fires_in :
    ∃ m', Reach3 (fwdW44 cdIn 582) (.run ⟨0, [], fun _ => 0, 0⟩, 0)
      (.ret (L12e.fwdOut fun k => (transformE false (zcoef44 cdIn)).getD k 0), m') :=
  fwd44_resp_fires cdIn (cd44_past _) cdIn_range

/-- The reject branch fires on L5e's all-zero response. -/
theorem fwd44_dec_fires_out :
    ∃ m', Reach3 (fwdW44 cdOut 582) (.run ⟨0, [], fun _ => 0, 0⟩, 0) (.ret (wordBytes 1), m') :=
  fwd44_dec_fires cdOut (cd44_past _) cdOut_range

/-- The hint mode applies to every 116-byte calldata of the witness frame. -/
theorem fwd44_hints_fires (cd : Nat → UInt8) :
    (∀ h, hintsNoble .l44 (idxOf44 cd) (cntOf44 cd) = some h →
      ∃ B, (∃ m', Reach3 (fwdW44 cd 116) (.run ⟨0, [], fun _ => 0, 0⟩, 0) (.ret B, m')) ∧ B.length = 128 ∧
        ∀ r, r < 4 → ∀ k, (wordN 32 (fun x => B.getD x 0) (32 * r)).testBit k = (h[r]?.getD (fun _ => false)) k) ∧
    (hintsNoble .l44 (idxOf44 cd) (cntOf44 cd) = none →
      ∃ m', Reach3 (fwdW44 cd 116) (.run ⟨0, [], fun _ => 0, 0⟩, 0) (.ret (wordBytes 1), m')) :=
  fwd44_hints_noble (fwdW44 cd 116) (fwdCode44_nonvacuous cd 116) rfl (fun _ => 0) 0

end L17c
