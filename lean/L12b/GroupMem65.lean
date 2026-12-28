/- SPDX-License-Identifier: MIT
   L12b: the memory after the 64 dot-product groups of the generic ML-DSA-65 matrix kernel.

   `groups65_mem`: under `MatrixIn65 cd K Z`, L12's `groupsMem cd` (the memory from which the kernel's tail
   `mtail` runs, `matrix65_groups`) holds, at bytes [24 + 8s, 32 + 8s) (s < 256, big-endian), the value
   `slotV (rawX K Z) s`: Noble's first two inverse NTT layers of the row's dot product, at index
   4·(s/4) + σ(s % 4) with σ = (3, 1, 2, 0); all other bytes are zero. -/
import L12b.Group65
set_option autoImplicit false

namespace L12b
open MLDSA MLDSA.KS MLDSA.KS.Evm L12

/-- The slot order of a group: slot 4n + c holds index 4n + σ c. -/
def sigma4 (c : Nat) : Nat := match c with | 0 => 3 | 1 => 1 | 2 => 2 | _ => 0

def slotV (X : Nat → Nat) (s : Nat) : Nat := inv2 X (4 * (s / 4) + sigma4 (s % 4))

/-- The byte at a of the 64-bit big-endian slots V, from slot S on (bytes [24 + 8S, 2072)). -/
def lanesFrom (V : Nat → Nat) (S : Nat) (a : Nat) : Nat :=
  if 24 + 8 * S ≤ a ∧ a < 2072 then V ((a - 24) / 8) / 256 ^ (7 - (a - 24) % 8) % 256 else 0

/-- The memory of 256 slots at [24, 2072). -/
def lanesMem (V : Nat → Nat) : Nat → Nat := lanesFrom V 0

theorem div_big (v e : Nat) (hv : v < 2^64) (he : 8 ≤ e) : v / 256 ^ e = 0 := by
  apply Nat.div_eq_of_lt
  calc v < 2^64 := hv
    _ = 256^8 := by decide
    _ ≤ 256^e := Nat.pow_le_pow_right (by decide) he

theorem store_step (V : Nat → Nat) (S : Nat) (hS : S < 256) (hv : V S < 2^64) :
    mstore (lanesFrom V (S + 1)) (8 * S) (V S) = lanesFrom V S := by
  funext a
  unfold mstore lanesFrom
  by_cases h1 : 8 * S ≤ a ∧ a < 8 * S + 32
  · rw [if_pos h1]
    by_cases h2 : a < 8 * S + 24
    · rw [if_neg (by omega), div_big _ _ hv (by omega)]
    · rw [if_pos (by omega)]
      have e1 : (a - 24) / 8 = S := by omega
      have e2 : 7 - (a - 24) % 8 = 8 * S + 31 - a := by omega
      rw [e1, e2]
  · rw [if_neg h1]
    by_cases h3 : a < 8 * S
    · rw [if_neg (by omega), if_neg (by omega)]
    · have : 24 + 8 * (S + 1) ≤ a ↔ 24 + 8 * S ≤ a := by omega
      simp only [this]

/-- The four stores of group n. -/
def st4 (V : Nat → Nat) (n : Nat) (mem : Nat → Nat) : Nat → Nat :=
  mstore (mstore (mstore (mstore mem (32 * n + 24) (V (4*n+3))) (32 * n + 16) (V (4*n+2)))
    (32 * n + 8) (V (4*n+1))) (32 * n) (V (4*n))

theorem st4_step (V : Nat → Nat) (n : Nat) (hn : n < 64) (hv : ∀ s, s < 256 → V s < 2^64) :
    st4 V n (lanesFrom V (4 * (n + 1))) = lanesFrom V (4 * n) := by
  unfold st4
  rw [show 32 * n + 24 = 8 * (4*n+3) by omega, show 4 * (n + 1) = (4*n+3) + 1 by omega,
    store_step V _ (by omega) (hv _ (by omega)), show 32 * n + 16 = 8 * (4*n+2) by omega, show 4*n+3 = (4*n+2) + 1 by omega,
    store_step V _ (by omega) (hv _ (by omega)), show 32 * n + 8 = 8 * (4*n+1) by omega, show 4*n+2 = (4*n+1) + 1 by omega,
    store_step V _ (by omega) (hv _ (by omega)), show 32 * n = 8 * (4*n) by omega, show 4*n+1 = (4*n) + 1 by omega,
    store_step V _ (by omega) (hv _ (by omega))]

theorem fold_st4 (V : Nat → Nat) (hv : ∀ s, s < 256 → V s < 2^64) (N : Nat) (hN : N ≤ 64) :
    (List.range N).reverse.foldl (fun m n => st4 V n m) (lanesFrom V (4 * N)) = lanesFrom V 0 := by
  induction N with
  | zero => rfl
  | succ N ih =>
    rw [List.range_succ, List.reverse_append, List.reverse_singleton, List.singleton_append, List.foldl_cons,
      st4_step V N (by omega) hv, ih (by omega)]

theorem lanesFrom_256 (V : Nat → Nat) : lanesFrom V (4 * 64) = fun _ => 0 := by
  funext a; unfold lanesFrom; rw [if_neg (by omega)]

theorem inv2_lt (X : Nat → Nat) (m : Nat) : inv2 X m < 8380417 := by
  unfold inv2
  have hq : (0 : Int) < (q : Int) := by decide
  split <;> (rw [Int.toNat_lt (Int.emod_nonneg _ (by decide))]; exact Int.emod_lt_of_pos _ hq)

theorem gW_st4 (cd : Nat → UInt8) (K Z : Nat → Nat → Nat) (h : MatrixIn65 cd K Z) (n : Nat) (hn : n < 64)
    (mem : Nat → Nat) :
    gW cd 0xffffffff00000000ffffffff 0x3ff000800000000100000000000000003ff000800000 dln02 8380417
      0x44e62f00000000000000000000000000011f13 0x1ff800400000000000000000000000001ff8004000000 128 n mem =
      st4 (slotV (rawX K Z)) n mem := by
  have a24 := out24 cd K Z h n hn
  have a16 := out16 cd K Z h n hn
  have a8 := out8 cd K Z h n hn
  have a0 := out0 cd K Z h n hn
  unfold DME DOFFE at a24 a16 a8 a0
  unfold K0 at a24
  unfold DBIAS at a8 a0
  unfold gW st4 slotV
  simp only []
  rw [a24, a16, a8, a0]
  have e : ∀ c, c < 4 → (4 * n + c) / 4 = n := fun c hc => by omega
  have f : ∀ c, c < 4 → (4 * n + c) % 4 = c := fun c hc => by omega
  rw [e 3 (by decide), e 2 (by decide), e 1 (by decide), show 4 * n = 4 * n + 0 by rfl, e 0 (by decide),
    f 3 (by decide), f 2 (by decide), f 1 (by decide), f 0 (by decide)]
  rfl

theorem foldl_eq_of {α β : Type} (L : List α) (f g : β → α → β) (init : β)
    (h : ∀ x ∈ L, ∀ m, f m x = g m x) : L.foldl f init = L.foldl g init := by
  induction L generalizing init with
  | nil => rfl
  | cons x L ih =>
    rw [List.foldl_cons, List.foldl_cons, h x (by simp) init]
    exact ih _ (fun y hy m => h y (by simp [hy]) m)

/-- **The memory after the 64 groups** of the deployed ML-DSA-65 matrix kernel. -/
theorem groups65_mem (cd : Nat → UInt8) (K Z : Nat → Nat → Nat) (h : MatrixIn65 cd K Z) :
    groupsMem cd = lanesMem (slotV (rawX K Z)) := by
  have hv : ∀ s, s < 256 → slotV (rawX K Z) s < 2^64 := fun s _ =>
    Nat.lt_trans (inv2_lt _ _) (by decide)
  unfold groupsMem lanesMem
  rw [← lanesFrom_256 (slotV (rawX K Z)), ← fold_st4 _ hv 64 (Nat.le_refl _)]
  exact foldl_eq_of _ _ _ _ (fun n hn m => gW_st4 cd K Z h n (by simpa using hn) m)

end L12b
