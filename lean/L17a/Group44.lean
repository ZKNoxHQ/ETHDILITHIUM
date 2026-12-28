/- SPDX-License-Identifier: MIT
   L17a: the 64 dot-product groups of the generic ML-DSA-44 matrix kernel compute Noble's first two inverse NTT
   layers of the row's dot product (the ML-DSA-44 instance of L12b/GroupMem65.lean and L12b/Noble2.lean, through
   the level-generic group outputs of GroupGen.lean).

   * `groups44_mem`: under `MatrixIn44 cd K Z`, the memory after the 64 groups is `lanesMem (slotV (rawX44 K Z))`.
   * `groups44_noble`: its slots are `nttRead (A2 (rawX44 K Z))` (nist-lean's inverse-NTT state after two layers).
   * `Krow44`, `Zrow44`, `rawX44_dot`, `transformE_rawX44`: the raw lanes are, modulo q, the `dotEvm` terms of
     nist-lean's `evmRow .l44` (the input of its inverse transform). -/
import L17a.Lanes44
import L17a.GroupGen
import L12b.Noble2
set_option autoImplicit false

namespace L17a
open MLDSA MLDSA.KS MLDSA.KS.Evm
open L12b (DME DOFFE OFFW K0 DBIAS inv2 slotV lanesMem lanesFrom st4 fold_st4 lanesFrom_256 inv2_lt foldl_eq_of
  sigma4 A2 inv2_read transformE_congr)
open L12 (dln02)

/-- The raw lanes of a quartet are bounded (by 5·OFFW ≤ 6·OFFW). -/
theorem quartet_le44 (cd : Nat → UInt8) (K Z : Nat → Nat → Nat) (h : MatrixIn44 cd K Z) (n : Nat) (hn : n < 64) :
    ∀ c, c < 4 → rawX44 K Z (4*n+c) ≤ 6 * OFFW := fun c hc =>
  Nat.le_trans (rawX44_le K Z _ (fun j hj => ⟨h.zb j _ hj (by omega), h.kb j _ hj (by omega)⟩)) (by unfold OFFW; omega)

theorem gW_st4_44 (cd : Nat → UInt8) (K Z : Nat → Nat → Nat) (h : MatrixIn44 cd K Z) (n : Nat) (hn : n < 64)
    (mem : Nat → Nat) :
    gW cd 0xffffffff00000000ffffffff 0x3ff000800000000100000000000000003ff000800000 dln02 8380417
      0x44e62f00000000000000000000000000011f13 0x1ff800400000000000000000000000001ff8004000000 128 n mem =
      st4 (slotV (rawX44 K Z)) n mem := by
  have hx := quartet_le44 cd K Z h n hn
  have l0 := acc_lanes44 cd K Z h n 0 hn (by decide)
  have l1 := acc_lanes44 cd K Z h n 1 hn (by decide)
  simp only [Nat.add_zero, show 4*n+2+1 = 4*n+3 by omega] at l0 l1
  have a24 := out24G (rawX44 K Z) n hn hx
  have a16 := out16G (rawX44 K Z) n hn hx
  have a8 := out8G (rawX44 K Z) n hn hx
  have a0 := out0G (rawX44 K Z) n hn hx
  rw [← l0, ← l1] at a24 a16 a8 a0
  unfold DME DOFFE at a24 a16 a8 a0
  unfold K0 at a24
  unfold DBIAS at a8 a0
  unfold gW st4 slotV
  simp only []
  rw [twTab_eq, a24, a16, a8, a0]
  have e : ∀ c, c < 4 → (4 * n + c) / 4 = n := fun c hc => by omega
  have f : ∀ c, c < 4 → (4 * n + c) % 4 = c := fun c hc => by omega
  rw [e 3 (by decide), e 2 (by decide), e 1 (by decide), show 4 * n = 4 * n + 0 by rfl, e 0 (by decide),
    f 3 (by decide), f 2 (by decide), f 1 (by decide), f 0 (by decide)]
  rfl

/-- **The memory after the 64 groups** of the deployed ML-DSA-44 matrix kernel. -/
theorem groups44_mem (cd : Nat → UInt8) (K Z : Nat → Nat → Nat) (h : MatrixIn44 cd K Z) :
    groupsMem cd = lanesMem (slotV (rawX44 K Z)) := by
  have hv : ∀ s, s < 256 → slotV (rawX44 K Z) s < 2^64 := fun s _ =>
    Nat.lt_trans (inv2_lt _ _) (by decide)
  unfold groupsMem lanesMem
  rw [← lanesFrom_256 (slotV (rawX44 K Z)), ← fold_st4 _ hv 64 (Nat.le_refl _)]
  exact foldl_eq_of _ _ _ _ (fun n hn m => gW_st4_44 cd K Z h n (by simpa using hn) m)

/-- **The kernel's memory after the 64 groups holds nist-lean's inverse-NTT state after two layers.** -/
theorem groups44_noble (cd : Nat → UInt8) (K Z : Nat → Nat → Nat) (h : MatrixIn44 cd K Z) :
    groupsMem cd = lanesMem (fun s => nttRead (A2 (rawX44 K Z)) (4 * (s / 4) + sigma4 (s % 4))) := by
  rw [groups44_mem cd K Z h]
  unfold lanesMem lanesFrom slotV
  funext a
  split
  · rename_i ha
    rw [inv2_read _ _ (by
      have : (a - 24) / 8 < 256 := by omega
      have : sigma4 ((a - 24) / 8 % 4) < 4 := by unfold sigma4; split <;> decide
      omega)]
  · rfl

/-! ### The raw lanes and `dotEvm` (the input of `evmRow .l44`) -/

/-- The key fields of row i of a key: A[i][j] for j < 4, t[i] for j = 4. -/
def Krow44 (key : Key) (i : Nat) (j m : Nat) : Nat :=
  if j < 4 then ((key.a.getD i #[]).getD j #[]).getD m 0 else (key.t.getD i #[]).getD m 0

/-- The NTT values: ẑ[j] for j < 4, ĉ for j = 4. -/
def Zrow44 (z : Vec) (c : Array Nat) (j m : Nat) : Nat :=
  if j < 4 then (z.getD j #[]).getD m 0 else c.getD m 0

theorem dotEvm44 (key : Key) (z : Vec) (i m c t : Nat) :
    dotEvm (matrixInput .l44 key z i m) c t =
      ((((q * 2^23 : Nat) : Int) - ((c * t : Nat) : Int) +
        ((Krow44 key i 0 m * Zrow44 z (#[]) 0 m + (Krow44 key i 1 m * Zrow44 z (#[]) 1 m + (Krow44 key i 2 m * Zrow44 z (#[]) 2 m +
          (Krow44 key i 3 m * Zrow44 z (#[]) 3 m + 0)))) : Nat)) % q).toNat := rfl

/-- **The raw lane of the kernel is the `dotEvm` of `evmRow .l44`**, modulo q. -/
theorem rawX44_dot (key : Key) (z : Vec) (c : Array Nat) (i m : Nat)
    (hb : Zrow44 z c 4 m * Krow44 key i 4 m ≤ OFFW) :
    rawX44 (Krow44 key i) (Zrow44 z c) m % q =
      dotEvm (matrixInput .l44 key z i m) (c.getD m 0) ((key.t.getD i #[]).getD m 0) := by
  rw [dotEvm44]
  have e4 : Zrow44 z c 4 m * Krow44 key i 4 m = c.getD m 0 * (key.t.getD i #[]).getD m 0 := by
    unfold Zrow44 Krow44; simp
  have ez : ∀ j, j < 4 → Zrow44 z (#[]) j m = Zrow44 z c j m := fun j hj => by unfold Zrow44; simp [hj]
  rw [ez 0 (by decide), ez 1 (by decide), ez 2 (by decide), ez 3 (by decide)]
  unfold rawX44
  rw [e4] at hb ⊢
  unfold OFFW at hb ⊢
  generalize c.getD m 0 * (key.t.getD i #[]).getD m 0 = P at hb ⊢
  have c0 := Nat.mul_comm (Zrow44 z c 0 m) (Krow44 key i 0 m)
  have c1 := Nat.mul_comm (Zrow44 z c 1 m) (Krow44 key i 1 m)
  have c2 := Nat.mul_comm (Zrow44 z c 2 m) (Krow44 key i 2 m)
  have c3 := Nat.mul_comm (Zrow44 z c 3 m) (Krow44 key i 3 m)
  unfold q
  omega

/-- **The input of `evmRow .l44`'s inverse transform**: `transformE true` of the kernel's raw lanes is
    `transformE true` of the dot products of `evmRow .l44 key z c h err i`. -/
theorem transformE_rawX44 (key : Key) (z : Vec) (c : Array Nat) (i : Nat)
    (hb : ∀ m, m < 256 → Zrow44 z c 4 m * Krow44 key i 4 m ≤ OFFW) :
    transformE true (rawX44 (Krow44 key i) (Zrow44 z c)) =
      transformE true (fun k => dotEvm (matrixInput .l44 key z i k) (c.getD k 0) ((key.t.getD i #[]).getD k 0)) := by
  apply transformE_congr
  intro k hk
  rw [rawX44_dot key z c i k (hb k hk), Nat.mod_eq_of_lt]
  unfold dotEvm
  have hq : (0 : Int) < (q : Int) := by decide
  rw [Int.toNat_lt (Int.emod_nonneg _ (by decide))]
  exact Int.emod_lt_of_pos _ hq

end L17a
