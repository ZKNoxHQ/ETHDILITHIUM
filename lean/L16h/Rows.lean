/- SPDX-License-Identifier: MIT
   L16h: the memory of the four row calls of the tail (L16g `rowW`): row i of the key contract's output is at ZS
   when s_inv runs on it, the hint words and the host data below 2496 stay, the bytes of row i' < i are at
   2496 + 192 i'. -/
import L16h.Frame
import L16e.Row

set_option autoImplicit false

namespace L16h
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2
open L16g.T (rowW invMem mcopyM mcopyM_in mcopyM_out)

/-- The mask of row i. -/
abbrev maskW (W0 : Nat → Nat) (i : Nat) : Nat := wordAt (rowW W0 i) (3136 + 32 * i)

/-- Byte d of the w1 row i that s_inv leaves at 0. -/
abbrev rowB (W0 : Nat → Nat) (i d : Nat) : Nat := invMem (rowW W0 i) (maskW W0 i) d

theorem invMem_hi (m : Nat → Nat) (M x : Nat) (hx : 218 ≤ x) : invMem m M x = m x :=
  L16e.lastSto_frame _ M m x hx

theorem rowW_succ (W0 : Nat → Nat) (i : Nat) : rowW W0 (i + 1) =
    mcopyM (mcopyM (invMem (rowW W0 i) (maskW W0 i)) (2496 + 192 * i) 0 192) 3264 (3264 + 2048 * (i + 1)) 2048 := rfl

/-- Above ZS + 2048 the rows do not change the memory. -/
theorem rowW_hi (W0 : Nat → Nat) (i x : Nat) (hi : i ≤ 4) (hx : 5312 ≤ x) : rowW W0 i x = W0 x := by
  induction i with
  | zero => rfl
  | succ i ih =>
    rw [rowW_succ, mcopyM_out _ _ _ _ _ (Or.inr (by omega)), mcopyM_out _ _ _ _ _ (Or.inr (by omega)),
      invMem_hi _ _ _ (by omega), ih (by omega)]

/-- Row i of the key output is at ZS for s_inv on row i. -/
theorem rowW_zs (W0 : Nat → Nat) (i x : Nat) (hi : i ≤ 4) (hx : x < 2048) : rowW W0 i (3264 + x) = W0 (3264 + 2048 * i + x) := by
  cases i with
  | zero => rfl
  | succ i =>
    rw [rowW_succ, mcopyM_in _ _ _ _ _ hx, mcopyM_out _ _ _ _ _ (Or.inr (by omega)), invMem_hi _ _ _ (by omega),
      rowW_hi _ _ _ (by omega) (by omega)]

/-- Between 218 and 2496 and from 3072 to ZS the rows (up to row 3) do not change the memory. -/
theorem rowW_mid (W0 : Nat → Nat) (i x : Nat) (hi : i ≤ 3) (hx : (218 ≤ x ∧ x < 2496) ∨ (3072 ≤ x ∧ x < 3264)) :
    rowW W0 i x = W0 x := by
  induction i with
  | zero => rfl
  | succ i ih =>
    rw [rowW_succ, mcopyM_out _ _ _ _ _ (Or.inl (by omega)), mcopyM_out _ _ _ _ _ (by omega),
      invMem_hi _ _ _ (by omega), ih (by omega)]

/-- The bytes of the earlier rows. -/
theorem rowW_rows (W0 : Nat → Nat) (i : Nat) (hi : i ≤ 3) :
    ∀ i' d, i' < i → d < 192 → rowW W0 i (2496 + 192 * i' + d) = rowB W0 i' d := by
  induction i with
  | zero => intro i' d h; omega
  | succ i ih =>
    intro i' d hi' hd
    rw [rowW_succ, mcopyM_out _ _ _ _ _ (Or.inl (by omega))]
    by_cases e : i' = i
    · subst e
      rw [mcopyM_in _ _ _ _ _ hd, Nat.zero_add]
    · rw [mcopyM_out _ _ _ _ _ (by omega), invMem_hi _ _ _ (by omega), ih (by omega) i' d (by omega) hd]

theorem rowW_lt (W0 : Nat → Nat) (hW : ∀ x, W0 x < 256) (i : Nat) : ∀ x, rowW W0 i x < 256 := by
  induction i with
  | zero => exact hW
  | succ i ih =>
    intro x
    rw [rowW_succ]
    apply L16g.T.mcopyM_lt _ (L16g.T.mcopyM_lt _ (fun y => mstoreAll_lt _ _ ih y) _ _ _) _ _ _ x

theorem rowB_lt (W0 : Nat → Nat) (hW : ∀ x, W0 x < 256) (i d : Nat) : rowB W0 i d < 256 :=
  mstoreAll_lt _ _ (rowW_lt W0 hW i) d

end L16h
