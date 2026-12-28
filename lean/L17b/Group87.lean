/- SPDX-License-Identifier: MIT
   L17b: the 64 dot-product groups of the generic ML-DSA-87 matrix kernel compute Noble's first two inverse NTT
   layers of the row's dot product (port of L12b/Group65.lean and GroupMem65.lean to eight columns).

   * `out24_87`, `out16_87`, `out8_87`, `out0_87`: the four words that group n stores are
     `inv2 (rawX87 K Z) (4n + c)` for c = 0, 2, 1, 3, under `MatrixIn87` (fields < 2^23 + 2).
   * `groups87_mem`: `groupsMem87 cd = lanesMem (slotV (rawX87 K Z))`.
   * `groups87_dot`: the same with the exact dot product of the row mod q (`dotQ87`). -/
import L17b.Lanes87
set_option autoImplicit false

namespace L17b
open MLDSA MLDSA.KS MLDSA.KS.Evm L12b

/-- The 87 kernel uses the twiddles of the 65 kernel. -/
theorem twTab87_eq : twTab87 = L12.twTab := by decide

theorem tw87_facts (n : Nat) (hn : n < 64) :
    let t := twTab87.getD n (0, 0, 0)
    (lo t.1 < 2^23 ∧ hi t.1 < 2^23 ∧ lo t.2.1 < 2^23 ∧ hi t.2.1 < 2^23 ∧ lo t.2.2 < 2^23 ∧ hi t.2.2 < 2^23) ∧
    ((lo t.1 + hi t.1 * R128 : Nat) : Int) % q = ((q : Int) - zeta (127 - n)) % q ∧
    ((lo t.1 * R128 : Nat) : Int) % q = (-((q : Int) - zeta (127 - n))) % q ∧
    (hi t.2.1 : Int) % q = ((q : Int) - zeta (255 - 2*n)) % q ∧
    (lo t.2.1 : Int) % q = ((q : Int) - zeta (254 - 2*n)) % q ∧
    (hi t.2.2 : Int) % q = (((q : Int) - zeta (255 - 2*n)) * ((q : Int) - zeta (127 - n))) % q ∧
    (lo t.2.2 : Int) % q = (-(((q : Int) - zeta (254 - 2*n)) * ((q : Int) - zeta (127 - n)))) % q := by
  rw [twTab87_eq]; exact tw_facts n hn

theorem rawX87_le (K Z : Nat → Nat → Nat) (m : Nat) (h : ∀ j, j < 8 → Z j m < 8380417 ∧ K j m < KB87) :
    rawX87 K Z m ≤ 8 * OFFW := by
  have p : ∀ j, j < 8 → Z j m * K j m ≤ OFFW := fun j hj => prod87_le _ _ (h j hj).1 (h j hj).2
  have := p 0 (by decide); have := p 1 (by decide); have := p 2 (by decide); have := p 3 (by decide)
  have := p 4 (by decide); have := p 5 (by decide); have := p 6 (by decide)
  unfold rawX87; omega

/-- The raw lanes of quartet n are bounded. -/
theorem quartet87_le (cd : Nat → UInt8) (K Z : Nat → Nat → Nat) (h : MatrixIn87 cd K Z) (n c : Nat) (hn : n < 64)
    (hc : c < 4) : rawX87 K Z (4*n+c) ≤ 8 * OFFW :=
  rawX87_le K Z _ (fun j hj => ⟨h.zb j _ hj (by omega), h.kb j _ hj (by omega)⟩)

/-- **Output at 32n + 24** (the sum y0). -/
theorem out24_87 (cd : Nat → UInt8) (K Z : Nat → Nat → Nat) (h : MatrixIn87 cd K Z) (n : Nat) (hn : n < 64) :
    wmod (wmul K0 (wadd (acc87 cd DME DOFFE L12.dln02 n 0) (acc87 cd DME DOFFE L12.dln02 n 1))) 8380417 =
      inv2 (rawX87 K Z) (4*n) := by
  have x0 := quartet87_le cd K Z h n 0 hn (by decide); have x1 := quartet87_le cd K Z h n 1 hn (by decide)
  have x2 := quartet87_le cd K Z h n 2 hn (by decide); have x3 := quartet87_le cd K Z h n 3 hn (by decide)
  rw [acc87_lanes cd K Z h n 0 hn (by decide), acc87_lanes cd K Z h n 1 hn (by decide)]
  simp only [Nat.add_zero] at x0 ⊢
  rw [show 4*n+2+1 = 4*n+3 by omega, show 4*n+1 = 4*n+1 from rfl]
  unfold OFFW at x0 x1 x2 x3
  rw [wadd_lanes _ _ _ _ (by omega)]
  obtain ⟨kl, kh, k1, k2⟩ := k0OK
  apply toNat_cast
  rw [modForm K0 _ _ 1 1 (by
      have := mul_lt_of (lo K0) (rawX87 K Z (4*n) + rawX87 K Z (4*n+1)) (2^23) (2 * (8 * (8380417 * 2^23))) kl (by omega)
      have := mul_lt_of (lo K0) (rawX87 K Z (4*n+2) + rawX87 K Z (4*n+3)) (2^23) (2 * (8 * (8380417 * 2^23))) kl (by omega)
      have := mul_lt_of (hi K0) (rawX87 K Z (4*n) + rawX87 K Z (4*n+1)) (2^23) (2 * (8 * (8380417 * 2^23))) kh (by omega)
      omega) (cq_nat (by rw [k2]; rfl)) (cq_nat (by rw [k1]; rfl))]
  rw [g4]
  simp only [show 4*n % 4 = 0 by omega, Int.mul_one, Int.natCast_add]

/-- **Output at 32n + 16** (y2 = (u0 − u2)·w2). -/
theorem out16_87 (cd : Nat → UInt8) (K Z : Nat → Nat → Nat) (h : MatrixIn87 cd K Z) (n : Nat) (hn : n < 64) :
    wmod (wmul (twTab87.getD n (0, 0, 0)).1 (wadd (acc87 cd DME DOFFE L12.dln02 n 0) (acc87 cd DME DOFFE L12.dln02 n 1))) 8380417 =
      inv2 (rawX87 K Z) (4*n+2) := by
  have x0 := quartet87_le cd K Z h n 0 hn (by decide); have x1 := quartet87_le cd K Z h n 1 hn (by decide)
  have x2 := quartet87_le cd K Z h n 2 hn (by decide); have x3 := quartet87_le cd K Z h n 3 hn (by decide)
  rw [acc87_lanes cd K Z h n 0 hn (by decide), acc87_lanes cd K Z h n 1 hn (by decide)]
  simp only [Nat.add_zero] at x0 ⊢
  rw [show 4*n+2+1 = 4*n+3 by omega]
  unfold OFFW at x0 x1 x2 x3
  rw [wadd_lanes _ _ _ _ (by omega)]
  obtain ⟨⟨kl, kh, -⟩, c1, c2, -⟩ := tw87_facts n hn
  apply toNat_cast
  rw [modForm _ _ _ _ _ (by
      have := mul_lt_of (lo (twTab87.getD n (0, 0, 0)).1) (rawX87 K Z (4*n) + rawX87 K Z (4*n+1)) (2^23) (2 * (8 * (8380417 * 2^23))) kl (by omega)
      have := mul_lt_of (lo (twTab87.getD n (0, 0, 0)).1) (rawX87 K Z (4*n+2) + rawX87 K Z (4*n+3)) (2^23) (2 * (8 * (8380417 * 2^23))) kl (by omega)
      have := mul_lt_of (hi (twTab87.getD n (0, 0, 0)).1) (rawX87 K Z (4*n) + rawX87 K Z (4*n+1)) (2^23) (2 * (8 * (8380417 * 2^23))) kh (by omega)
      omega) c1 c2]
  rw [g4c n 2 (by decide)]
  simp only [m4c n 2 (by decide), Int.natCast_add]
  rw [Int.sub_mul, Int.mul_neg]
  congr 1

/-- **Output at 32n + 8** (y1 = u1 + u3). -/
theorem out8_87 (cd : Nat → UInt8) (K Z : Nat → Nat → Nat) (h : MatrixIn87 cd K Z) (n : Nat) (hn : n < 64) :
    wmod (wshr 128 (wmul (twTab87.getD n (0, 0, 0)).2.1 (wsub (wadd DBIAS (acc87 cd DME DOFFE L12.dln02 n 0))
      (acc87 cd DME DOFFE L12.dln02 n 1)))) 8380417 = inv2 (rawX87 K Z) (4*n+1) := by
  have x0 := quartet87_le cd K Z h n 0 hn (by decide); have x1 := quartet87_le cd K Z h n 1 hn (by decide)
  have x2 := quartet87_le cd K Z h n 2 hn (by decide); have x3 := quartet87_le cd K Z h n 3 hn (by decide)
  rw [acc87_lanes cd K Z h n 0 hn (by decide), acc87_lanes cd K Z h n 1 hn (by decide)]
  simp only [Nat.add_zero] at x0 ⊢
  rw [show 4*n+2+1 = 4*n+3 by omega]
  unfold OFFW at x0 x1 x2 x3
  rw [dbias_eq, wadd_lanes _ _ _ _ (by unfold BB; omega), wsub_lanes _ _ _ _ (by unfold BB; omega)
    (by unfold BB; omega) (by unfold BB; omega)]
  obtain ⟨⟨-, -, kl, kh, -⟩, -, -, c1, c2, -⟩ := tw87_facts n hn
  apply toNat_cast
  have bd : BB = 8380417 * 2^26 := rfl
  rw [topForm _ _ _ _ _ (by
      have := mul_lt_of (lo (twTab87.getD n (0, 0, 0)).2.1) (BB + rawX87 K Z (4*n) - rawX87 K Z (4*n+1)) (2^23) (2^52) kl (by omega)
      omega) (by
      have := mul_lt_of (lo (twTab87.getD n (0, 0, 0)).2.1) (BB + rawX87 K Z (4*n) - rawX87 K Z (4*n+1)) (2^23) (2^52) kl (by omega)
      have := mul_lt_of (lo (twTab87.getD n (0, 0, 0)).2.1) (BB + rawX87 K Z (4*n+2) - rawX87 K Z (4*n+3)) (2^23) (2^52) kl (by omega)
      have := mul_lt_of (hi (twTab87.getD n (0, 0, 0)).2.1) (BB + rawX87 K Z (4*n) - rawX87 K Z (4*n+1)) (2^23) (2^52) kh (by omega)
      omega) c1 c2]
  rw [g4c n 1 (by decide)]
  simp only [m4c n 1 (by decide)]
  rw [Int.ofNat_sub (by unfold BB; omega), Int.ofNat_sub (by unfold BB; omega)]
  simp only [Int.natCast_add]
  apply cq_add (cq_mul ?_ rfl) (cq_mul ?_ rfl) <;> (unfold BB q; omega)

/-- **Output at 32n** (y3 = (u1 − u3)·w2). -/
theorem out0_87 (cd : Nat → UInt8) (K Z : Nat → Nat → Nat) (h : MatrixIn87 cd K Z) (n : Nat) (hn : n < 64) :
    wmod (wshr 128 (wmul (twTab87.getD n (0, 0, 0)).2.2 (wsub (wadd DBIAS (acc87 cd DME DOFFE L12.dln02 n 0))
      (acc87 cd DME DOFFE L12.dln02 n 1)))) 8380417 = inv2 (rawX87 K Z) (4*n+3) := by
  have x0 := quartet87_le cd K Z h n 0 hn (by decide); have x1 := quartet87_le cd K Z h n 1 hn (by decide)
  have x2 := quartet87_le cd K Z h n 2 hn (by decide); have x3 := quartet87_le cd K Z h n 3 hn (by decide)
  rw [acc87_lanes cd K Z h n 0 hn (by decide), acc87_lanes cd K Z h n 1 hn (by decide)]
  simp only [Nat.add_zero] at x0 ⊢
  rw [show 4*n+2+1 = 4*n+3 by omega]
  unfold OFFW at x0 x1 x2 x3
  rw [dbias_eq, wadd_lanes _ _ _ _ (by unfold BB; omega), wsub_lanes _ _ _ _ (by unfold BB; omega)
    (by unfold BB; omega) (by unfold BB; omega)]
  obtain ⟨⟨-, -, -, -, kl, kh⟩, -, -, -, -, c1, c2⟩ := tw87_facts n hn
  apply toNat_cast
  rw [topForm _ _ _ _ _ (by
      have := mul_lt_of (lo (twTab87.getD n (0, 0, 0)).2.2) (BB + rawX87 K Z (4*n) - rawX87 K Z (4*n+1)) (2^23) (2^52) kl (by unfold BB; omega)
      omega) (by
      have := mul_lt_of (lo (twTab87.getD n (0, 0, 0)).2.2) (BB + rawX87 K Z (4*n) - rawX87 K Z (4*n+1)) (2^23) (2^52) kl (by unfold BB; omega)
      have := mul_lt_of (lo (twTab87.getD n (0, 0, 0)).2.2) (BB + rawX87 K Z (4*n+2) - rawX87 K Z (4*n+3)) (2^23) (2^52) kl (by unfold BB; omega)
      have := mul_lt_of (hi (twTab87.getD n (0, 0, 0)).2.2) (BB + rawX87 K Z (4*n) - rawX87 K Z (4*n+1)) (2^23) (2^52) kh (by unfold BB; omega)
      omega) c1 c2]
  rw [g4c n 3 (by decide)]
  simp only [m4c n 3 (by decide)]
  rw [Int.ofNat_sub (by unfold BB; omega), Int.ofNat_sub (by unfold BB; omega)]
  simp only [Int.natCast_add]
  have e1 : ((BB : Int) + (rawX87 K Z (4*n) : Int) - (rawX87 K Z (4*n+1) : Int)) % q =
      ((rawX87 K Z (4*n) : Int) - (rawX87 K Z (4*n+1) : Int)) % q := by
    unfold BB q; omega
  have e2 : ((BB : Int) + (rawX87 K Z (4*n+2) : Int) - (rawX87 K Z (4*n+3) : Int)) % q =
      ((rawX87 K Z (4*n+2) : Int) - (rawX87 K Z (4*n+3) : Int)) % q := by
    unfold BB q; omega
  rw [cq_add (cq_mul e1 rfl) (cq_mul e2 rfl), ring3]

/-! ### The memory after the 64 groups -/

theorem gW87_st4 (cd : Nat → UInt8) (K Z : Nat → Nat → Nat) (h : MatrixIn87 cd K Z) (n : Nat) (hn : n < 64)
    (mem : Nat → Nat) :
    gW87 cd 0xffffffff00000000ffffffff 0x3ff000800000000100000000000000003ff000800000 L12.dln02 8380417
      0x44e62f00000000000000000000000000011f13 0x1ff800400000000000000000000000001ff8004000000 128 n mem =
      st4 (slotV (rawX87 K Z)) n mem := by
  have a24 := out24_87 cd K Z h n hn
  have a16 := out16_87 cd K Z h n hn
  have a8 := out8_87 cd K Z h n hn
  have a0 := out0_87 cd K Z h n hn
  unfold DME DOFFE at a24 a16 a8 a0
  unfold K0 at a24
  unfold DBIAS at a8 a0
  unfold gW87 st4 slotV
  simp only []
  rw [a24, a16, a8, a0]
  have e : ∀ c, c < 4 → (4 * n + c) / 4 = n := fun c hc => by omega
  have f : ∀ c, c < 4 → (4 * n + c) % 4 = c := fun c hc => by omega
  rw [e 3 (by decide), e 2 (by decide), e 1 (by decide), show 4 * n = 4 * n + 0 by rfl, e 0 (by decide),
    f 3 (by decide), f 2 (by decide), f 1 (by decide), f 0 (by decide)]
  rfl

/-- **The memory after the 64 groups** of the deployed ML-DSA-87 matrix kernel. -/
theorem groups87_mem (cd : Nat → UInt8) (K Z : Nat → Nat → Nat) (h : MatrixIn87 cd K Z) :
    groupsMem87 cd = lanesMem (slotV (rawX87 K Z)) := by
  have hv : ∀ s, s < 256 → slotV (rawX87 K Z) s < 2^64 := fun s _ =>
    Nat.lt_trans (inv2_lt _ _) (by decide)
  unfold groupsMem87 lanesMem
  rw [← lanesFrom_256 (slotV (rawX87 K Z)), ← fold_st4 _ hv 64 (Nat.le_refl _)]
  exact foldl_eq_of _ _ _ _ (fun n hn m => gW87_st4 cd K Z h n (by simpa using hn) m)


/-- The exact dot product of the row at coefficient m, mod q: Σ_{j<7} Z j m · K j m − Z 7 m · K 7 m. -/
def dotQ87 (K Z : Nat → Nat → Nat) (m : Nat) : Nat :=
  (((Z 0 m * K 0 m + Z 1 m * K 1 m + Z 2 m * K 2 m + Z 3 m * K 3 m + Z 4 m * K 4 m + Z 5 m * K 5 m +
    Z 6 m * K 6 m : Nat) - ((Z 7 m * K 7 m : Nat) : Int)) % (q : Int)).toNat

/-- `inv2` depends only on its inputs mod q. -/
theorem inv2_congr (X Y : Nat → Nat) (h : ∀ m, X m % q = Y m % q) (m : Nat) : inv2 X m = inv2 Y m := by
  have c : ∀ m, (X m : Int) % q = (Y m : Int) % q := fun m => cq_nat (h m)
  unfold inv2
  simp only []
  have a0 := c (4 * (m / 4)); have a1 := c (4 * (m / 4) + 1); have a2 := c (4 * (m / 4) + 2)
  have a3 := c (4 * (m / 4) + 3)
  split
  · exact congrArg Int.toNat (cq_add (cq_add a0 a1) (cq_add a2 a3))
  · exact congrArg Int.toNat (cq_add (cq_mul (cq_sub a0 a1) rfl) (cq_mul (cq_sub a2 a3) rfl))
  · exact congrArg Int.toNat (cq_mul (cq_sub (cq_add a0 a1) (cq_add a2 a3)) rfl)
  · exact congrArg Int.toNat (cq_mul (cq_sub (cq_mul (cq_sub a0 a1) rfl) (cq_mul (cq_sub a2 a3) rfl)) rfl)

theorem rawX87_mod (K Z : Nat → Nat → Nat) (m : Nat) (h7 : Z 7 m * K 7 m ≤ OFFW) :
    rawX87 K Z m % q = dotQ87 K Z m % q := by
  apply Int.natCast_inj.mp
  rw [Int.natCast_emod, Int.natCast_emod]
  unfold dotQ87
  rw [Int.toNat_of_nonneg (Int.emod_nonneg _ (by decide)), Int.emod_emod_of_dvd _ (Int.dvd_refl _)]
  unfold rawX87
  rw [Int.natCast_add, Int.ofNat_sub h7]
  have e : ((OFFW : Nat) : Int) = (2^23 : Int) * (q : Int) := by decide
  rw [e]
  generalize (Z 7 m * K 7 m : Nat) = P
  push_cast
  rw [show ∀ (A B C : Int), A + (B - C) = (A - C) + B from fun A B C => by omega, Int.mul_comm,
    Int.add_mul_emod_self_right]

/-- **The memory after the 64 groups, with the exact dot product**: under `MatrixIn87` (key fields ≤ 2^23 + 1,
    values < q) the 64 groups of the deployed ML-DSA-87 matrix kernel store Noble's first two inverse NTT layers of
    Σ_{j<7} Z_j ∘ K_j − Z_7 ∘ K_7 (mod q). -/
theorem groups87_dot (cd : Nat → UInt8) (K Z : Nat → Nat → Nat) (h : MatrixIn87 cd K Z) :
    groupsMem87 cd = lanesMem (slotV (fun m => if m < 256 then dotQ87 K Z m else rawX87 K Z m)) := by
  rw [groups87_mem cd K Z h]
  congr 1
  funext s
  unfold slotV
  apply inv2_congr
  intro m
  by_cases hm : m < 256
  · rw [if_pos hm]
    exact rawX87_mod K Z m (prod87_le _ _ (h.zb 7 m (by decide) hm) (h.kb 7 m (by decide) hm))
  · rw [if_neg hm]

end L17b
