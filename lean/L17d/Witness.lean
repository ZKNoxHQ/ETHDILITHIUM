/- SPDX-License-Identifier: MIT
   L17d: non-vacuity of the hypotheses of the L17d theorems.

   * `FwdCode87`: `fwdCode87_nonvacuous` (FwdCode87); `FwdSpec87` is the theorem `fwdSpec87`.
   * `HintCode87` (ported decoder): `hintCode87_nonvacuous`.
   * matrix87_row / matrix87_reach3: `matrix87_row_fires` (zero calldata, empty key, empty rows).
   * fwd87_hints_noble: `fwd87_hints_fires` (every calldata of size 115 on the forward87 code).
   * fwd87_draw: `fwd87_draw_fires` (the record of L5g's cdD87 shifted by 32: 60 draws of index 0). -/
import L17d.Row87
import L17d.FwdHint87
import L17d.FwdDraw87
import L5g.Witness87

set_option autoImplicit false

namespace L17d
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Q MLDSA.KS.Dec
open L12i (shCd)

theorem hintCode87_nonvacuous (cd : Nat → UInt8) : MLDSA.KS.L17dH.HintCode87 (fwdW87 cd 115) :=
  MLDSA.KS.L17dH.hintCode87_of _ (fwdCode87_nonvacuous cd 115)

theorem krow87_empty (tr : Bytes) (i : Nat) : Krow87 ⟨#[], #[], tr⟩ i = fun _ _ => 0 := by
  funext j m; unfold Krow87; split <;> rfl

theorem zrow87_empty : Zrow87 #[] #[] = fun _ _ => 0 := by
  funext j m; unfold Zrow87; split <;> rfl

/-- The hypotheses of `matrix87_row` hold together (zero calldata, empty key, response and rows). -/
theorem matrix87_row_fires (tr : Bytes) (err : PhaseError) (i : Nat) :
    L17b.MatrixIn87 (fun _ => 0) (Krow87 ⟨#[], #[], tr⟩ i) (Zrow87 #[] #[]) ∧
    (∀ k, k < 256 → (([] : Rows)[i]?.getD (fun _ => false)) k = (cdword (fun _ => 0) 24640).testBit k) ∧
    ∃ B : List Nat, execN L17b.matrix87Code (fun _ => 0) = .returned B ∧
      B.map UInt8.ofNat = evmRow .l87 ⟨#[], #[], tr⟩ #[] #[] [] err i := by
  have h : L17b.MatrixIn87 (fun _ => 0) (Krow87 ⟨#[], #[], tr⟩ i) (Zrow87 #[] #[]) := by
    rw [krow87_empty, zrow87_empty]; exact L17b.matrixIn87_nonvacuous
  have hb : ∀ k, k < 256 → (([] : Rows)[i]?.getD (fun _ => false)) k = (cdword (fun _ => 0) 24640).testBit k := by
    intro k _; rw [L17b.cdword_zero]; simp
  obtain ⟨B, h1, h2, -⟩ := matrix87_row (fun _ => 0) ⟨#[], #[], tr⟩ #[] #[] [] err i h hb
  exact ⟨h, hb, B, h1, h2⟩

/-- `fwd87_hints_noble` applies to every calldata of 115 bytes on the forward87 code. -/
theorem fwd87_hints_fires (cd : Nat → UInt8) :
    FwdCode87 (fwdW87 cd 115) ∧ (fwdW87 cd 115).cdsize = 115 :=
  ⟨fwdCode87_nonvacuous cd 115, rfl⟩

/-- The draw record of L5g (`cdD87`) moved down by the 32 bytes of the selector word. -/
def cdG87 : Nat → UInt8 := fun x => MLDSA.KS.L5g.cdD87 (x + 32)

theorem cdG87_idx : ∀ i, i < 60 →
    (shCd cdG87 (if i < 32 then 32 + i else 64 + i)).toNat = if i < 56 then Ball.lane 0 + 4 else Ball.lane 0 := by
  decide +kernel

theorem cdG87_sgn : ∀ i, i < 60 → (shCd cdG87 (if i < 32 then 64 + i else 96 + i)).toNat = 8 * 0 := by
  decide +kernel

/-- The hypotheses of `fwd87_draw` hold together. -/
theorem fwd87_draw_fires :
    FwdCode87 (fwdW87 cdG87 128) ∧ (fwdW87 cdG87 128).cdsize = 128 ∧
    (∀ i, i < 60 → MLDSA.KS.L5g.DrawOK87 (shCd (fwdW87 cdG87 128).toEnv.cd) i 0 0) ∧
    (∀ a, 32 ≤ a → a < 2080 → (fun _ => 0 : Nat → Nat) a = 0) :=
  ⟨fwdCode87_nonvacuous _ _, rfl, fun i hi => ⟨cdG87_idx i hi, Nat.zero_le _, cdG87_sgn i hi, Nat.zero_le _⟩,
    fun _ _ _ => rfl⟩

end L17d
