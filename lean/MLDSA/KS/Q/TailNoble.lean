/- SPDX-License-Identifier: MIT
   The w1 bytes the glue hands to the SHAKE helper, for rows coming from
   the slab contracts, are Noble's w1 bytes of the matrix rows.

   A slab writes row i, quartet n as pk o0 o2 o1 o3 with o = quartetOut
   (slab_word, slab_quartet), so lane l of word n is the DFX row output at
   position 4n + ρ(l). On such words the inlined kernel computes UseHint of
   Noble's scaled inverse NTT of the row (Inv.Row), which is nobleRow. -/
import MLDSA.KS.Q.GlueG2
import MLDSA.KS.Q.SlabSpec
import MLDSA.KS.Verify

namespace MLDSA.KS.Q
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Inv

/-- Lanes of a slab row word (o0, o2, o1, o3), zero outside the 64 words. -/
def dfxY (key : Key) (z : Vec) (c : Array Nat) (i : Nat) : Nat → Nat → Nat :=
  fun n l => if n < 64 ∧ l < 4 then pick (quartetOut key z c i n) (rho l) else 0

theorem dfxY_pos (key : Key) (z : Vec) (c : Array Nat) (i n l : Nat) (hn : n < 64) (hl : l < 4) :
    dfxY key z c i n l = rowOut key z c i (4 * n + rho l) := by
  unfold dfxY rowOut
  have hr : rho l < 4 := rho_lt' l hl
  rw [if_pos ⟨hn, hl⟩, show (4 * n + rho l) / 4 = n by omega, show (4 * n + rho l) % 4 = rho l by omega]

theorem res_lt' (y : Int) : res y < 8380417 := by
  unfold res
  have hq : (q : Int) = 8380417 := rfl
  rw [hq]
  have h1 := Int.emod_nonneg y (show (8380417 : Int) ≠ 0 by decide)
  have h2 := Int.emod_lt_of_pos y (show (0 : Int) < 8380417 by decide)
  have e := Int.toNat_of_nonneg h1
  omega

theorem rowOut_lt (key : Key) (z : Vec) (c : Array Nat) (i : Nat) (hz : ∀ j k, (z.getD j #[]).getD k 0 < q)
    (hc : Canonical c) (m : Nat) (hm : m < 256) : rowOut key z c i m < 8380417 := by
  have hs := (row_spec key z c i hz hc).quartet (m / 4) (by omega)
  simp only [] at hs
  rcases (show m % 4 = 0 ∨ m % 4 = 1 ∨ m % 4 = 2 ∨ m % 4 = 3 by omega) with h | h | h | h
  · rw [show m = 4 * (m / 4) by omega, hs.1]; exact res_lt' _
  · rw [show m = 4 * (m / 4) + 1 by omega, hs.2.1]; exact res_lt' _
  · rw [show m = 4 * (m / 4) + 2 by omega, hs.2.2.1]; exact res_lt' _
  · rw [show m = 4 * (m / 4) + 3 by omega, hs.2.2.2]; exact res_lt' _

theorem dfxY_lt (key : Key) (z : Vec) (c : Array Nat) (i : Nat) (hz : ∀ j k, (z.getD j #[]).getD k 0 < q)
    (hc : Canonical c) (n l : Nat) : dfxY key z c i n l < 8380417 := by
  by_cases h : n < 64 ∧ l < 4
  · rw [dfxY_pos key z c i n l h.1 h.2]
    have := rho_lt' l h.2
    exact rowOut_lt key z c i hz hc _ (by omega)
  · unfold dfxY; rw [if_neg h]; exact Nat.zero_lt_succ _

theorem pk_pick (o : Nat × Nat × Nat × Nat) :
    Inv.pk o.1 o.2.2.1 o.2.1 o.2.2.2 = Inv.pk (pick o (rho 0)) (pick o (rho 1)) (pick o (rho 2)) (pick o (rho 3)) := by
  have r0 : rho 0 = 0 := rfl
  have r1 : rho 1 = 2 := rfl
  have r2 : rho 2 = 1 := rfl
  have r3 : rho 3 = 3 := rfl
  rw [r0, r1, r2, r3]
  rfl

theorem dfxY_eq (key : Key) (z : Vec) (c : Array Nat) (i n l : Nat) (hn : n < 64) (hl : l < 4) :
    dfxY key z c i n l = pick (quartetOut key z c i n) (rho l) := by
  unfold dfxY; rw [if_pos ⟨hn, hl⟩]

/-- The slab word of row i, quartet n, in terms of dfxY. -/
theorem slab_pk (key : Key) (z : Vec) (c : Array Nat) (i n : Nat) (hn : n < 64) :
    Inv.pk (quartetOut key z c i n).1 (quartetOut key z c i n).2.2.1 (quartetOut key z c i n).2.1
      (quartetOut key z c i n).2.2.2 =
    Inv.pk (dfxY key z c i n 0) (dfxY key z c i n 1) (dfxY key z c i n 2) (dfxY key z c i n 3) := by
  rw [dfxY_eq key z c i n 0 hn (by decide), dfxY_eq key z c i n 1 hn (by decide), dfxY_eq key z c i n 2 hn (by decide),
    dfxY_eq key z c i n 3 hn (by decide)]
  exact pk_pick _

/-- The inverse kernel's model output on these words is the DFX inverse of the row. -/
theorem vOf_dfx (key : Key) (z : Vec) (c : Array Nat) (i : Nat) (hz : ∀ j k, (z.getD j #[]).getD k 0 < q)
    (hc : Canonical c) :
    vOf (dfxY key z c i) = transformN true (fun k => dotNoble (matrixInput .l65 key z i k)
      (c.getD k 0) ((key.t.getD i #[]).getD k 0)) := by
  have hs : start (oOf (dfxY key z c i)) = start (rowOut key z c i) := by
    unfold start
    refine congrArg Array.ofFn (funext fun m => ?_)
    have hm := m.isLt
    have hl : m.val % 4 < 4 := Nat.mod_lt _ (by decide)
    unfold oOf
    rw [dfxY_pos key z c i _ _ (by omega) (rho_lt' _ hl), rho_rho _ hl, show 4 * (m.val / 4) + m.val % 4 = m.val by omega]
  unfold vOf
  rw [hs, inverse_split _ _ (row_spec key z c i hz hc), transform_eq]
  exact congrArg (transformN true) (funext fun k => dot_eq _ _ _)

/-- The 128 bytes of w1 for row i, with mask bits equal to the hint bits. -/
theorem w1_dfx (key : Key) (z : Vec) (c : Array Nat) (h : Rows) (i : Nat)
    (hz : ∀ j k, (z.getD j #[]).getD k 0 < q) (hc : Canonical c) (mask : Nat)
    (hm : ∀ k, k < 256 → mask.testBit k = (h[i]?.getD (fun _ => false)) k) :
    w1Bytes (dfxY key z c i) mask = (nobleRow .l65 key z c h i).map UInt8.toNat := by
  unfold w1Bytes w1Coeffs nobleRow
  rw [vOf_dfx key z c i hz hc]
  have e : ((List.range 256).map fun k => hintNoble .l65 (invScaled (transformN true (fun k => dotNoble
      (matrixInput .l65 key z i k) (c.getD k 0) ((key.t.getD i #[]).getD k 0))) k) (mask.testBit k)) =
      (List.range 256).map fun k => hintNoble .l65 (invScaled (transformN true (fun k => dotNoble
      (matrixInput .l65 key z i k) (c.getD k 0) ((key.t.getD i #[]).getD k 0))) k) ((h[i]?.getD (fun _ => false)) k) := by
    apply List.map_congr_left
    intro k hk
    rw [hm k (List.mem_range.mp hk)]
  rw [e]
  rfl

end MLDSA.KS.Q
