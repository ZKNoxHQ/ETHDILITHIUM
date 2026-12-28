/- SPDX-License-Identifier: MIT
   L22e: **`L22e.arith_inv`** — from the tables (`TabM`) and an accumulator meeting `AccM` (the row of the first two
   inverse layers of v, `arith_matvec`), the lanes that `nttInvPhaseTailTb` (`ivOut`, read off the bytecode by L21d)
   leaves in the row are the phases of NTT⁻¹(v)·256⁻¹ (`invScaled (transformN true v)`), the conclusion of L21d's
   `ArithOK`. With `arith_matvec`: `mvIvOK` (lot L22d's conjunct `MvIvOK`, here with L22e's copies of `TabM` /
   `SplitM` / `AccRM`), and `arithOK_of` / `kernelSpecs_of`: L21d's `ArithOK` and `KernelSpecs` from the two
   conjuncts of lot L22d (tables, forward NTT). -/
import L22e.IvLoop
import L22e.IvRes
import L22e.MvAcc
set_option autoImplicit false

namespace L22e
open MLDSA MLDSA.KS MLDSA.KS.Inv MLDSA.KS.Evm L21d L19f L21d.K
open MLDSA.KS.Evm3 (Env3)

theorem TW_lt : ∀ i, i < 144 → TW.getD i 0 < 2 ^ 256 := by decide

theorem pk_lanes (w : Nat) (h : w < 2 ^ 256) : pk (lane w 0) (lane w 1) (lane w 2) (lane w 3) = w := by
  unfold lane pk; simp only [Nat.mul_zero, Nat.pow_zero, Nat.div_one, Nat.mul_one]; omega

theorem rowSpec_lt (v : Poly) (o : Nat → Nat) (h : RowSpec v o) (n l : Nat) (hn : n < 64) (hl : l < 4) :
    o (4 * n + l) < 8380417 := by
  have hq := h.quartet n hn
  simp only [] at hq
  have r (y : Int) : KS.res y < 8380417 := by
    unfold KS.res
    have h1 := Int.emod_nonneg y (show (q : Int) ≠ 0 by unfold q; decide)
    have h2 := Int.emod_lt_of_pos y (show (0 : Int) < q by unfold q; decide)
    unfold q at *; omega
  rcases (show l = 0 ∨ l = 1 ∨ l = 2 ∨ l = 3 by omega) with rfl | rfl | rfl | rfl
  · rw [Nat.add_zero, hq.1]; exact r _
  · rw [hq.2.1]; exact r _
  · rw [hq.2.2.1]; exact r _
  · rw [hq.2.2.2]; exact r _

/-- The inputs of the inverse routine from the tables and the accumulator. -/
theorem ivIn_of (mem : Nat → Nat) (F row : Nat) (v : Poly) (hT : TabM mem F) (hA : AccM mem row v)
    (h96 : 96 ≤ row) (h1 : row + 2080 < 2 ^ 32) (hF : F + tabSize < 2 ^ 32) (hD : K.Disj row 2080 F tabSize) :
    IvIn mem row (F + 0xb20) (fun n l => lane (wordAt mem (row + 32 + 32 * n)) l) := by
  unfold tabSize at hF hD; unfold K.Disj at hD
  have tw (k : Nat) (hk : k < 8) := ivROK_all k hk
  refine ⟨by omega, h1, by omega, by omega, by omega, fun n l hn hl => ?_, fun n hn => ?_, fun k hk => ?_,
    fun k hk => ?_, fun k i hk hi => ?_⟩
  · have := rowSpec_lt v _ hA.1 n l hn hl
    rwa [show (4 * n + l) / 4 = n by omega, show (4 * n + l) % 4 = l by omega] at this
  · exact (pk_lanes _ (hA.2 n hn)).symm
  · have e := tw k hk
    unfold ivROK at e
    simp only [Bool.and_eq_true] at e
    obtain ⟨⟨⟨⟨⟨_, e0⟩, e1⟩, e2⟩, e3⟩, _⟩ := e
    have e0 := of_decide_eq_true e0; have e1 := of_decide_eq_true e1; have e2 := of_decide_eq_true e2
    have e3 := of_decide_eq_true e3
    rw [show F + 0xb20 - 256 + 64 * k = F + 32 + 32 * (80 + 2 * k) by omega, hT.2 _ (by omega),
      ← e0, ← e1, ← e2]
    unfold lw at *
    unfold pk; omega
  · have e := tw k hk
    unfold ivROK at e
    simp only [Bool.and_eq_true] at e
    obtain ⟨⟨⟨⟨⟨eA, _⟩, _⟩, _⟩, _⟩, _⟩ := e
    have e0 (i : Nat) (hi : i < 4) := of_decide_eq_true (List.all_eq_true.mp eA i (List.mem_range.mpr hi))
    have hw := TW_lt (81 + 2 * k) (by omega)
    rw [show F + 0xb20 - 256 + 64 * k + 32 = F + 32 + 32 * (81 + 2 * k) by omega, hT.2 _ (by omega),
      ← e0 0 (by decide), ← e0 1 (by decide), ← e0 2 (by decide), ← e0 3 (by decide)]
    exact (pk_lanes _ hw).symm
  · have e := tw k hk
    unfold ivROK at e
    simp only [Bool.and_eq_true] at e
    exact of_decide_eq_true (List.all_eq_true.mp e.2 i (List.mem_range.mpr hi))

/-- The octet of column c after the first loop is the value of its linear expressions. -/
theorem colOct_vcol (y : Nat → Nat → Nat) (hy : ∀ n l, n < 64 → l < 4 → y n l < 8380417) (c l : Nat)
    (hc : c < 8) (hl : l < 4) : colOct (vcol y c) l = zcolV y c l := by
  funext jj
  have hj := jj.isLt
  have h := zN_eval (ivR jj.val) (fun k => 8 * jj.val + k) (fun i => y (8 * jj.val + i) l) (fun n => (y n l : Int))
    (fun i hi => hy _ l (by omega) hl) (fun i _ => rfl)
  unfold colOct vcol blkV zcolV zblkE
  rcases (show c = 0 ∨ c = 1 ∨ c = 2 ∨ c = 3 ∨ c = 4 ∨ c = 5 ∨ c = 6 ∨ c = 7 by omega) with
    rfl | rfl | rfl | rfl | rfl | rfl | rfl | rfl
  · rw [zNc_0]; exact h.1
  · rw [zNc_1]; exact h.2.1
  · rw [zNc_2]; exact h.2.2.1
  · rw [zNc_3]; exact h.2.2.2.1
  · rw [zNc_4]; exact h.2.2.2.2.1
  · rw [zNc_5]; exact h.2.2.2.2.2.1
  · rw [zNc_6]; exact h.2.2.2.2.2.2.1
  · rw [zNc_7]; exact h.2.2.2.2.2.2.2

/-- **`L22e.arith_inv`**: the conclusion of L21d's `ArithOK` from the tables and the accumulator meaning `AccM`. -/
theorem arith_inv (E : Env3) (mem : Nat → Nat) (F row : Nat) (v : Poly) (hT : TabM mem F) (hA : AccM mem row v)
    (h96 : 96 ≤ row) (h1 : row + 2080 < 2 ^ 32) (hF : F + tabSize < 2 ^ 32) (hD : K.Disj row 2080 F tabSize) :
    ∀ k, k < 256 → PhaseLane (lane (wordAt (ivOut E row (F + 0xb20) mem) (row + 32 + 32 * (k / 4))) (k % 4))
      (invScaled (transformN true v) k) := by
  intro k hk
  have I := ivIn_of mem F row v hT hA h96 h1 hF hD
  generalize hy : (fun n l => lane (wordAt mem (row + 32 + 32 * n)) l) = y at I
  have hw := ivOut_spec E row (F + 0xb20) mem y I (k % 32 / 4) (k / 32) (by omega) (by omega)
  rw [show row + 32 + 32 * (k % 32 / 4) + 256 * (k / 32) = row + 32 + 32 * (k / 4) by omega] at hw
  rw [hw]
  have hp := colW_lane (outOf (k / 32)) (vcol y (k % 32 / 4)) (vcol_le y I.ylt _ (by omega)) (k % 4) (by omega)
  rw [colOct_vcol y I.ylt _ _ (by omega) (by omega), ivResid_eq y _ _ _ (by omega) (by omega) (by omega),
    show 32 * (k / 32) + 4 * (k % 32 / 4) + k % 4 = k by omega] at hp
  have hv : zvOf y = transformN true v := by
    rw [← transform_eq, ← inverse_split v _ hA.1, ← hy]
    rfl
  rw [hv] at hp
  exact hp

/-! ## The conjunct of lot L22d and L21d's arithmetic obligation -/

/-- Lot L22d's `MvIvOK` (text of `L22d.MvIvOK`, with L22e's `TabM` / `AccRM`). -/
def MvIvOK (E : Env3) : Prop :=
  ∀ (mem : Nat → Nat) (F row : Nat) (v : Poly), TabM mem F → AccRM E mem row v → wordAt mem row = 64 →
    96 ≤ row → row + 2080 < 2 ^ 32 → F + tabSize < 2 ^ 32 → K.Disj row 2080 F tabSize →
    ∀ k, k < 256 → PhaseLane (lane (wordAt (ivOut E row (F + 0xb20) mem) (row + 32 + 32 * (k / 4))) (k % 4))
      (invScaled (transformN true v) k)

/-- **`_matvecRowDotMem` then `nttInvPhaseTailTb`**: the conjunct `MvIvOK` holds for every environment. -/
theorem mvIvOK (E : Env3) : MvIvOK E := by
  intro mem F row v hT hA _ h96 h1 hF hD
  exact arith_inv E mem F row v hT (arith_matvec E mem row v hA) h96 h1 hF hD

/-- L21d's `AccR` gives `AccRM` once the tables and the forward NTT have their mathematical meaning. -/
theorem accRM_of (E : Env3) (hT : ∀ mem F, TabR E mem F → TabM mem F)
    (hF : ∀ mem d v, SplitR E mem d v → SplitM mem d v) (mem : Nat → Nat) (p : Nat) (v : Poly)
    (h : AccR E mem p v) : AccRM E mem p v := by
  obtain ⟨mem0, F, aRow, zs, t1, key, i, z, cHat, h1, h2, h3, h4, h5, h6, h7, h8, h9, h10, h11, h12, h13, h14,
    h15, h16, h17, h18, h19, h20⟩ := h
  exact ⟨mem0, F, aRow, zs, t1, key, i, z, cHat, hT _ _ h1, fun j hj => hF _ _ _ (h2 j hj), hF _ _ _ h3, h4, h5,
    h6, h7, h8, h9, h10, h11, h12, h13, h14, h15, h16, h17, h18, h19, h20⟩

/-- **L21d's arithmetic obligation from the tables and the forward NTT** (the two conjuncts of lot L22d). -/
theorem arithOK_of (E : Env3) (hT : ∀ mem F, TabR E mem F → TabM mem F)
    (hF : ∀ mem d v, SplitR E mem d v → SplitM mem d v) : ArithOK E := by
  intro mem F row v hTab hAcc hrow h96 h1 hF' hD
  exact mvIvOK E mem F row v (hT mem F hTab) (accRM_of E hT hF mem row v hAcc) hrow h96 h1 hF' hD

/-- The kernel obligations of L21c's interface (L21d's version) from the tables and the forward NTT. -/
theorem kernelSpecs_of (E : Env3) (C : ECode E) (hT : ∀ mem F, TabR E mem F → TabM mem F)
    (hF : ∀ mem d v, SplitR E mem d v → SplitM mem d v) : KernelSpecs E :=
  kernelSpecs E C (arithOK_of E hT hF)

end L22e
