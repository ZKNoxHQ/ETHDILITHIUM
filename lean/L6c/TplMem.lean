/- SPDX-License-Identifier: MIT
   L6c: the template that `_expand` writes at 0x460 before the loops: 800 bytes copied from past the end
   of the calldata (zero), lanes 0..3 from rho and lane 20 = 2^63. It is the state `tplLanes rho`. -/
import L6c.Ser

set_option autoImplicit false
set_option linter.deprecated false

namespace L6c
open MLDSA MLDSA.KS MLDSA.KS.Wire MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Host
open MLDSA.KS.Dec (bt)

theorem cdBytes_getD (cd : Nat → UInt8) (a n x : Nat) (hx : x < n) : (Wire.cdBytes cd a n).getD x 0 = cd (a + x) := by
  unfold Wire.cdBytes
  rw [List.getD_eq_getElem?_getD, List.getElem?_map, List.getElem?_range hx]
  rfl

theorem tpl_lane (cd : Nat → UInt8) (a i : Nat) (hi : i < 4) :
    le64 (cdf cd a) (8 * i) = tplLanes (Wire.cdBytes cd a 32) i := by
  unfold tplLanes
  rw [if_pos hi]
  unfold le64
  apply wordN_congr
  intro t ht
  unfold cdf
  show _ = (List.getD (Wire.cdBytes cd a 32) _ 0).toNat
  rw [cdBytes_getD _ _ _ _ (by omega)]

/-- The memory of the template, as `_expand` leaves it before the loop over t1. -/
def tplMem (Mpre : Nat → Nat) (cd : Nat → UInt8) (cdsize a : Nat) : Nat → Nat :=
  mstore (mstore (mstore (mstore (mstore (writeMem Mpre 0x460 ((List.range 800).map fun i => (cd (cdsize + i)).toNat))
    0x460 (le64 (cdf cd a) 0)) 0x480 (le64 (cdf cd a) 8)) 0x4a0 (le64 (cdf cd a) 16)) 0x4c0 (le64 (cdf cd a) 24))
    0x6e0 0x8000000000000000

theorem tpl_stAt (Mpre : Nat → Nat) (cd : Nat → UInt8) (cdsize a : Nat)
    (hz : ∀ i, i < 800 → cd (cdsize + i) = 0) :
    StAt (tplMem Mpre cd cdsize a) 0x460 (tplLanes (Wire.cdBytes cd a 32)) := by
  have hf : ∀ x, cdf cd a x < 256 := fun x => UInt8.toNat_lt _
  have hl : ∀ o, le64 (cdf cd a) o % 2^256 = le64 (cdf cd a) o := fun o =>
    Nat.mod_eq_of_lt (Nat.lt_trans (le64_lt _ _ hf) (by decide))
  intro i hi
  unfold tplMem
  by_cases h0 : i = 0
  · subst h0
    rw [rd_ne _ _ _ _ (by omega), rd_ne _ _ _ _ (by omega), rd_ne _ _ _ _ (by omega), rd_ne _ _ _ _ (by omega),
      rd_same, hl, ← tpl_lane cd a 0 (by decide)]
  by_cases h1 : i = 1
  · subst h1
    rw [rd_ne _ _ _ _ (by omega), rd_ne _ _ _ _ (by omega), rd_ne _ _ _ _ (by omega),
      rd_same, hl, ← tpl_lane cd a 1 (by decide)]
  by_cases h2 : i = 2
  · subst h2
    rw [rd_ne _ _ _ _ (by omega), rd_ne _ _ _ _ (by omega), rd_same, hl, ← tpl_lane cd a 2 (by decide)]
  by_cases h3 : i = 3
  · subst h3
    rw [rd_ne _ _ _ _ (by omega), rd_same, hl, ← tpl_lane cd a 3 (by decide)]
  by_cases h20 : i = 20
  · subst h20
    rw [rd_same]
    unfold tplLanes
    rw [if_neg (by decide), if_pos rfl]
  rw [rd_ne _ _ _ _ (by omega), rd_ne _ _ _ _ (by omega), rd_ne _ _ _ _ (by omega), rd_ne _ _ _ _ (by omega),
    rd_ne _ _ _ _ (by omega)]
  have e : tplLanes (Wire.cdBytes cd a 32) i = 0 := by
    unfold tplLanes; rw [if_neg (by omega), if_neg h20]
  rw [e]
  apply Rec.wordAt_bytes _ _ _ (by decide)
  intro j hj
  rw [wm_in_map _ _ _ _ _ (by omega) (by omega), hz _ (by omega)]
  unfold bt
  rw [if_pos hj, Nat.zero_div, Nat.zero_mod]
  rfl

theorem tplMem_lt (Mpre : Nat → Nat) (cd : Nat → UInt8) (cdsize a : Nat) (h : ∀ x, Mpre x < 256) :
    ∀ x, tplMem Mpre cd cdsize a x < 256 := by
  unfold tplMem
  refine Rec.mstore_lt _ _ _ (Rec.mstore_lt _ _ _ (Rec.mstore_lt _ _ _ (Rec.mstore_lt _ _ _ (Rec.mstore_lt _ _ _ ?_))))
  intro x
  by_cases hx : 0x460 ≤ x ∧ x < 0x460 + 800
  · rw [wm_in_map _ _ _ _ _ hx.1 hx.2]; exact UInt8.toNat_lt _
  · rw [Q.wm_out _ _ _ _ (by rw [List.length_map, List.length_range]; omega)]; exact h x

theorem tplMem_out (Mpre : Nat → Nat) (cd : Nat → UInt8) (cdsize a x : Nat) (hx : x < 0x460 ∨ 0x780 ≤ x) :
    tplMem Mpre cd cdsize a x = Mpre x := by
  unfold tplMem
  rw [Rec.mstore_out _ _ _ _ (by omega), Rec.mstore_out _ _ _ _ (by omega), Rec.mstore_out _ _ _ _ (by omega),
    Rec.mstore_out _ _ _ _ (by omega), Rec.mstore_out _ _ _ _ (by omega),
    Q.wm_out _ _ _ _ (by rw [List.length_map, List.length_range]; omega)]

end L6c
