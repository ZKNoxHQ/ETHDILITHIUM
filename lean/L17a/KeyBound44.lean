/- SPDX-License-Identifier: MIT
   L17a: the exact key-field bound of the generic ML-DSA-44 matrix kernel.

   The 44 kernel subtracts the t1 product from the offset lane: lane value `OFFW − Z·K_t` with OFFW = q·2^23. For all
   values Z < q this does not borrow iff K_t ≤ 2^23 + 1 ((q − 1)(2^23 + 1) = q·2^23 − 8192, `t1_lane_exact`). The
   A side (four columns) has room to spare: the odd raw lane is at most 4·q·2^23 + OFFW < BB = q·2^26 with fields
   ≤ 2^23 + 1 (`rawX44_le`), so the binding constraint is the t1 lane and the exact uniform bound is
   **K < 2^23 + 2** (`KB44`), as for ML-DSA-87 (L17b/Tight87.lean).

   * `groups44_dot`: under `MatrixIn44` (fields < 2^23 + 2, values < q) the 64 groups store Noble's first two inverse
     layers of the exact dot product Σ_{j<4} Z_j K_j − Z_4 K_4 (mod q).
   * `key44_bound_exact`: the word at 32n + 24 is the exact one for every calldata with fields < 2^23 + 2; there is a
     calldata `cdT` (A fields 0, t1 fields 2^23 + 2, values q − 1) on which group 0 stores a different word.
   * `keyBound44_sufficient`: `KeyBound .l44` (blob fields < 2^23, the wire front end's blobs) is inside the bound.
   The pyrevm reproduction is tools/l17a_check.py (part 1): the deployed verifier rejects the KAT signature when a
   t1 field c is replaced by c + 2q or c + 3q (≥ 2^24) and when an A field is lifted by 18q, and accepts c + q
   lifts that stay inside the lanes. -/
import L17a.Group44
set_option autoImplicit false

namespace L17a
open MLDSA MLDSA.KS MLDSA.KS.Evm
open L12b (DME DOFFE OFFW K0 DBIAS inv2 slotV lanesMem cq_nat cq_add cq_sub cq_mul)
open L12 (dln02)

/-- **The t1 lane is exact.** `OFFW − Z·K` does not borrow for all Z < q iff K ≤ 2^23 + 1. -/
theorem t1_lane_exact (K : Nat) : (∀ Z, Z < 8380417 → Z * K ≤ OFFW) ↔ K ≤ 2^23 + 1 := by
  constructor
  · intro h
    have := h 8380416 (by decide)
    unfold OFFW at this
    omega
  · intro hK Z hZ
    exact prod44_le Z K hZ (by unfold KB44; omega)

/-- The exact dot product of the row at coefficient m, mod q: Σ_{j<4} Z j m · K j m − Z 4 m · K 4 m. -/
def dotQ44 (K Z : Nat → Nat → Nat) (m : Nat) : Nat :=
  (((Z 0 m * K 0 m + Z 1 m * K 1 m + Z 2 m * K 2 m + Z 3 m * K 3 m : Nat) - ((Z 4 m * K 4 m : Nat) : Int)) %
    (8380417 : Int)).toNat

/-- `inv2` depends only on its inputs mod q. -/
theorem inv2_congr44 (X Y : Nat → Nat) (h : ∀ m, X m % 8380417 = Y m % 8380417) (m : Nat) :
    inv2 X m = inv2 Y m := by
  have c : ∀ m, (X m : Int) % 8380417 = (Y m : Int) % 8380417 := fun m => cq_nat (h m)
  unfold inv2
  simp only []
  have a0 := c (4 * (m / 4)); have a1 := c (4 * (m / 4) + 1); have a2 := c (4 * (m / 4) + 2)
  have a3 := c (4 * (m / 4) + 3)
  split
  · exact congrArg Int.toNat (cq_add (cq_add a0 a1) (cq_add a2 a3))
  · exact congrArg Int.toNat (cq_add (cq_mul (cq_sub a0 a1) rfl) (cq_mul (cq_sub a2 a3) rfl))
  · exact congrArg Int.toNat (cq_mul (cq_sub (cq_add a0 a1) (cq_add a2 a3)) rfl)
  · exact congrArg Int.toNat (cq_mul (cq_sub (cq_mul (cq_sub a0 a1) rfl) (cq_mul (cq_sub a2 a3) rfl)) rfl)

theorem rawX44_mod (K Z : Nat → Nat → Nat) (m : Nat) (h4 : Z 4 m * K 4 m ≤ OFFW) :
    rawX44 K Z m % 8380417 = dotQ44 K Z m % 8380417 := by
  apply Int.natCast_inj.mp
  rw [Int.natCast_emod, Int.natCast_emod]
  unfold dotQ44
  rw [show ((8380417 : Nat) : Int) = (8380417 : Int) from rfl]
  rw [Int.toNat_of_nonneg (Int.emod_nonneg _ (by decide)), Int.emod_emod_of_dvd _ (Int.dvd_refl _)]
  unfold rawX44
  rw [Int.natCast_add, Int.ofNat_sub h4]
  have e : ((OFFW : Nat) : Int) = (2^23 : Int) * (8380417 : Int) := by decide
  rw [e]
  generalize (Z 4 m * K 4 m : Nat) = P
  push_cast
  rw [show ∀ (A B C : Int), A + (B - C) = (A - C) + B from fun A B C => by omega,
    show (70300033089536 : Int) = 8388608 * 8380417 from rfl, Int.add_mul_emod_self_right]

/-- The exact dot product, extended by the raw lanes beyond 256. -/
def dotX44 (K Z : Nat → Nat → Nat) (m : Nat) : Nat := if m < 256 then dotQ44 K Z m else rawX44 K Z m

theorem rawX44_dotX (K Z : Nat → Nat → Nat) (hk : ∀ m, m < 256 → K 4 m < KB44)
    (hz : ∀ m, m < 256 → Z 4 m < 8380417) (m : Nat) :
    rawX44 K Z m % 8380417 = dotX44 K Z m % 8380417 := by
  unfold dotX44
  by_cases hm : m < 256
  · rw [if_pos hm]; exact rawX44_mod K Z m (prod44_le _ _ (hz m hm) (hk m hm))
  · rw [if_neg hm]

/-- **The memory after the 64 groups, with the exact dot product**: under `MatrixIn44` (key fields ≤ 2^23 + 1,
    values < q) the 64 groups of the deployed ML-DSA-44 matrix kernel store Noble's first two inverse NTT layers of
    Σ_{j<4} Z_j ∘ K_j − Z_4 ∘ K_4 (mod q). -/
theorem groups44_dot (cd : Nat → UInt8) (K Z : Nat → Nat → Nat) (h : MatrixIn44 cd K Z) :
    groupsMem cd = lanesMem (slotV (dotX44 K Z)) := by
  rw [groups44_mem cd K Z h]
  congr 1
  funext s
  unfold slotV
  exact inv2_congr44 _ _ (rawX44_dotX K Z (fun m hm => h.kb 4 m (by decide) hm)
    (fun m hm => h.zb 4 m (by decide) hm)) _

/-- The lane layout of `MatrixIn44`, without bounds on the lanes. -/
structure MatrixW44 (cd : Nat → UInt8) (K Z : Nat → Nat → Nat) : Prop where
  kw : ∀ n, n < 64 → ∀ j, j < 5 → ∀ o, o < 2 →
    wand DME (cdword cd (kaddr n j o)) = K j (4*n+o) + K j (4*n+2+o) * 2^64
  zw : ∀ n, n < 64 → ∀ j, j < 5 → ∀ o, o < 2 →
    cdword cd (zaddr n j o) % 2^192 = Z j (4*n+o) + Z j (4*n+2+o) * 2^64

theorem matrixIn44_of (cd : Nat → UInt8) (K Z : Nat → Nat → Nat) (h : MatrixW44 cd K Z)
    (hk : ∀ j m, j < 5 → m < 256 → K j m < KB44) (hz : ∀ j m, j < 5 → m < 256 → Z j m < 8380417) :
    MatrixIn44 cd K Z :=
  ⟨fun n j o hn hj ho => h.kw n hn j hj o ho, fun n j o hn hj ho => h.zw n hn j hj o ho, hk, hz⟩

/-- The word that group n stores at 32n + 24 (`grp_run`, registers `regs`). -/
def w24 (cd : Nat → UInt8) (n : Nat) : Nat :=
  wmod (wmul K0 (wadd (acc cd DME DOFFE dln02 n 0) (acc cd DME DOFFE dln02 n 1))) 8380417

theorem w24_exact (cd : Nat → UInt8) (K Z : Nat → Nat → Nat) (h : MatrixIn44 cd K Z) (n : Nat) (hn : n < 64) :
    w24 cd n = inv2 (dotX44 K Z) (4*n) := by
  have hx := quartet_le44 cd K Z h n hn
  have l0 := acc_lanes44 cd K Z h n 0 hn (by decide)
  have l1 := acc_lanes44 cd K Z h n 1 hn (by decide)
  simp only [Nat.add_zero, show 4*n+2+1 = 4*n+3 by omega] at l0 l1
  have a24 := out24G (rawX44 K Z) n hn hx
  rw [← l0, ← l1] at a24
  unfold w24
  rw [a24]
  exact inv2_congr44 _ _ (rawX44_dotX K Z (fun m hm => h.kb 4 m (by decide) hm)
    (fun m hm => h.zb 4 m (by decide) hm)) _

/-- The values of the counterexample: all q − 1. -/
def Zt (_ _ : Nat) : Nat := 8380416

/-- The key fields of the counterexample: A fields 0, t1 fields 2^23 + 2. -/
def Kt (j _ : Nat) : Nat := if j = 4 then 2^23 + 2 else 0

/-- A byte of the response records (five records of 3080 bytes, coefficient k at 48⌊k/4⌋ + [24,48,16,40][k%4],
    big-endian on 8 bytes, as the forward kernel writes them), all values q − 1. -/
def zbyteT (a : Nat) : Nat :=
  let r := a % 3080
  let g := r / 48
  let off := r % 48
  let pos := if 24 ≤ off ∧ off < 32 then off - 24 else if 16 ≤ off ∧ off < 24 then off - 16
    else if 40 ≤ off then off - 40 else if off < 8 ∧ 1 ≤ g then off else 8
  if pos < 8 then 8380416 / 256 ^ (7 - pos) % 256 else 0

/-- A byte of the key row (five polynomials of 32-bit fields from 15432 (after the row's header word), 1056 bytes apart, field k%8 of word
    k/8 at bits 32·(k%8)). -/
def kbyteT (a : Nat) : Nat :=
  let u := (a - 15432) % 1056
  let j := (a - 15432) / 1056
  if u < 1024 then Kt j (8 * (u / 32) + (31 - u % 32) / 4) / 256 ^ (3 - u % 32 % 4) % 256 else 0

/-- The calldata of the counterexample. -/
def cdT (a : Nat) : UInt8 :=
  UInt8.ofNat (if a < 15400 then zbyteT a else if 15432 ≤ a ∧ a < 15432 + 5 * 1056 then kbyteT a else 0)

set_option maxRecDepth 200000 in
theorem matrixW44_cdT : MatrixW44 cdT Kt Zt := ⟨by decide +kernel, by decide +kernel⟩

theorem cdT_bounds : ∀ j m, Kt j m ≤ 2^23 + 2 ∧ Zt j m < 8380417 := by
  intro j m
  refine ⟨?_, by unfold Zt; decide⟩
  unfold Kt; split <;> omega

set_option maxRecDepth 200000 in
/-- **Group 0 of the deployed kernel is wrong on `cdT`**: the word it stores at 24 (`grp_run`) is not the
    inverse-layer value of the exact dot product (it is 1116159, the exact one is 32772). -/
theorem w24_wrong_cdT : w24 cdT 0 ≠ inv2 (dotX44 Kt Zt) 0 := by
  decide +kernel

/-- **The bound is exact.** For key fields below 2^23 + 2 (values < q) the word of group n at 32n + 24 is the exact
    one; there are lanes with fields at most 2^23 + 2 on which it is not. -/
theorem key44_bound_exact :
    (∀ cd K Z, MatrixW44 cd K Z → (∀ j m, j < 5 → m < 256 → K j m < 2^23 + 2) →
      (∀ j m, j < 5 → m < 256 → Z j m < 8380417) → ∀ n, n < 64 → w24 cd n = inv2 (dotX44 K Z) (4*n)) ∧
    (∃ cd K Z, MatrixW44 cd K Z ∧ (∀ j m, K j m ≤ 2^23 + 2 ∧ Z j m < 8380417) ∧
      w24 cd 0 ≠ inv2 (dotX44 K Z) 0) :=
  ⟨fun cd K Z h hk hz n hn => w24_exact cd K Z (matrixIn44_of cd K Z h hk hz) n hn,
   ⟨cdT, Kt, Zt, matrixW44_cdT, cdT_bounds, w24_wrong_cdT⟩⟩

/-- **`KeyBound .l44` is inside the bound**: blob fields below 2^23 are below `KB44`. -/
theorem keyBound44_sufficient (x : Nat) (h : x < 2^23) : x < KB44 := by unfold KB44; omega

end L17a
