/- SPDX-License-Identifier: MIT
   L12d: non-vacuity.
   * `fwdCode65_nonvacuous`: `FwdCode65` (the only new hypothesis structure) holds for a frame whose code is the
     pinned forward kernel and whose jump destinations are exactly its JUMPDESTs, for every calldata.
   * `fwd65_hints_fires`, `fwd65_dec_fires`: the forward-kernel theorems applied to such frames.
   * `matrix65_returns_fires`: the matrix-kernel theorem on L12b's witness input. -/
import L12d.FwdRaw65
import L12d.MatrixRow65
set_option autoImplicit false

namespace L12d
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Q MLDSA.KS.Hint

/-- A frame of the forward kernel on calldata `cd` of size `n`. -/
def fwdW (cdat : Nat → UInt8) (n : Nat) : Env3 :=
  { toEnv := ⟨fun p => fwd65Code.getD p 0, fun p => decide (p ∈ fwd65JD), cdat, 0, fun _ _ => none⟩,
    cdsize := n, self := 0 }

/-- **`FwdCode65` is satisfiable**, for every calldata. -/
theorem fwdCode65_nonvacuous (cd : Nat → UInt8) (n : Nat) : FwdCode65 (fwdW cd n) :=
  ⟨fun i _ => by simp [fwdW], fun p hp => by simp [fwdW, hp]⟩

theorem fwd65_hints_fires (cd : Nat → UInt8) :
    (∀ h, hintsNoble .l65 (idxOf cd) (cntOf cd) = some h →
      ∃ B, (∃ m', Reach3 (fwdW cd 93) (.run ⟨0, [], fun _ => 0, 0⟩, 0) (.ret B, m')) ∧ B.length = 192 ∧
        ∀ r, r < 6 → ∀ k, (wordN 32 (fun x => B.getD x 0) (32 * r)).testBit k = (h[r]?.getD (fun _ => false)) k) ∧
    (hintsNoble .l65 (idxOf cd) (cntOf cd) = none →
      ∃ m', Reach3 (fwdW cd 93) (.run ⟨0, [], fun _ => 0, 0⟩, 0) (.ret (wordBytes 1), m')) :=
  fwd65_hints_noble (fwdW cd 93) (fwdCode65_nonvacuous cd 93) rfl [] (fun _ => 0) 0

theorem fwd65_dec_fires (cd : Nat → UInt8) (hz : ∀ i, 644 ≤ i → cd i = 0) (h : ¬ Dec.ZRange cd) :
    ∃ m', Reach3 (fwdW cd 644) (.run ⟨0, [], fun _ => 0, 0⟩, 0) (.ret (wordBytes 1), m') :=
  (fwd65_dec (fwdW cd 644) (fwdCode65_nonvacuous cd 644) rfl hz [] (fun _ => 0) 0).2 h

theorem matrix65_returns_fires :
    exec L12.matrix65Code (fun _ => 0) =
      .returned ((List.range 128).map fun b => Inv.w1Byte (L12c.yA (L12b.rawX (fun _ _ => 0) (fun _ _ => 0)))
        (cdword (fun _ => 0) 0x4830) b) :=
  matrix65_returns _ _ _ L12b.matrixIn65_nonvacuous

end L12d
