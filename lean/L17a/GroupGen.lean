/- SPDX-License-Identifier: MIT
   L17a: level-generic form of L12b's group outputs (L12b/Group65.lean `out24`, `out16`, `out8`, `out0`).

   The 64 dot-product groups of the Verity matrix kernels (ML-DSA-44 and ML-DSA-65: same registers DME, DOFFE,
   DLN02, q, K0, DBIAS, shift128 and the same twiddle table `L12.twTab`) combine the even accumulator
   `X(4n) + X(4n+2)·2^128` and the odd one `X(4n+1) + X(4n+3)·2^128` of raw lanes X into Noble's first two inverse
   layers `L12b.inv2 X` at 4n, 4n+2, 4n+1, 4n+3. L12b proved this for the ML-DSA-65 lanes `rawX K Z` under
   `MatrixIn65`; the proofs use only the lane form and the bound X ≤ 6·OFFW, so they are restated here for any X
   (`out24G` … `out0G`), for the ML-DSA-44 kernel (L17a/Group44.lean) and any other level with the same group
   code. -/
import L12b.Group65
set_option autoImplicit false

namespace L17a
open MLDSA MLDSA.KS MLDSA.KS.Evm L12 L12b

/-- **Output at 32n + 24** (the sum y0). -/
theorem out24G (X : Nat → Nat) (n : Nat) (hn : n < 64) (hx : ∀ c, c < 4 → X (4*n+c) ≤ 6 * OFFW) :
    wmod (wmul K0 (wadd (X (4*n) + X (4*n+2) * 2^128) (X (4*n+1) + X (4*n+3) * 2^128))) 8380417 =
      inv2 (X) (4*n) := by
  have x0 := hx 0 (by decide); have x1 := hx 1 (by decide)
  have x2 := hx 2 (by decide); have x3 := hx 3 (by decide)
  simp only [Nat.add_zero] at x0 ⊢
  unfold OFFW at x0 x1 x2 x3
  rw [wadd_lanes _ _ _ _ (by omega)]
  obtain ⟨kl, kh, k1, k2⟩ := k0OK
  apply toNat_cast
  rw [modForm K0 _ _ 1 1 (by
      have := mul_lt_of (lo K0) (X (4*n) + X (4*n+1)) (2^23) (2 * (6 * (8380417 * 2^23))) kl (by omega)
      have := mul_lt_of (lo K0) (X (4*n+2) + X (4*n+3)) (2^23) (2 * (6 * (8380417 * 2^23))) kl (by omega)
      have := mul_lt_of (hi K0) (X (4*n) + X (4*n+1)) (2^23) (2 * (6 * (8380417 * 2^23))) kh (by omega)
      omega) (cq_nat (by rw [k2]; rfl)) (cq_nat (by rw [k1]; rfl))]
  rw [g4]
  simp only [show 4*n % 4 = 0 by omega, Int.mul_one, Int.natCast_add]

/-- **Output at 32n + 16** (y2 = (u0 − u2)·w2). -/
theorem out16G (X : Nat → Nat) (n : Nat) (hn : n < 64) (hx : ∀ c, c < 4 → X (4*n+c) ≤ 6 * OFFW) :
    wmod (wmul (twTab.getD n (0, 0, 0)).1 (wadd (X (4*n) + X (4*n+2) * 2^128) (X (4*n+1) + X (4*n+3) * 2^128))) 8380417 =
      inv2 (X) (4*n+2) := by
  have x0 := hx 0 (by decide); have x1 := hx 1 (by decide)
  have x2 := hx 2 (by decide); have x3 := hx 3 (by decide)
  simp only [Nat.add_zero] at x0 ⊢
  unfold OFFW at x0 x1 x2 x3
  rw [wadd_lanes _ _ _ _ (by omega)]
  obtain ⟨⟨kl, kh, -⟩, c1, c2, -⟩ := tw_facts n hn
  apply toNat_cast
  rw [modForm _ _ _ _ _ (by
      have := mul_lt_of (lo (twTab.getD n (0, 0, 0)).1) (X (4*n) + X (4*n+1)) (2^23) (2 * (6 * (8380417 * 2^23))) kl (by omega)
      have := mul_lt_of (lo (twTab.getD n (0, 0, 0)).1) (X (4*n+2) + X (4*n+3)) (2^23) (2 * (6 * (8380417 * 2^23))) kl (by omega)
      have := mul_lt_of (hi (twTab.getD n (0, 0, 0)).1) (X (4*n) + X (4*n+1)) (2^23) (2 * (6 * (8380417 * 2^23))) kh (by omega)
      omega) c1 c2]
  rw [g4c n 2 (by decide)]
  simp only [m4c n 2 (by decide), Int.natCast_add]
  rw [Int.sub_mul, Int.mul_neg]
  congr 1

/-- **Output at 32n + 8** (y1 = u1 + u3). -/
theorem out8G (X : Nat → Nat) (n : Nat) (hn : n < 64) (hx : ∀ c, c < 4 → X (4*n+c) ≤ 6 * OFFW) :
    wmod (wshr 128 (wmul (twTab.getD n (0, 0, 0)).2.1 (wsub (wadd DBIAS (X (4*n) + X (4*n+2) * 2^128))
      (X (4*n+1) + X (4*n+3) * 2^128)))) 8380417 = inv2 (X) (4*n+1) := by
  have x0 := hx 0 (by decide); have x1 := hx 1 (by decide)
  have x2 := hx 2 (by decide); have x3 := hx 3 (by decide)
  simp only [Nat.add_zero] at x0 ⊢
  unfold OFFW at x0 x1 x2 x3
  rw [dbias_eq, wadd_lanes _ _ _ _ (by unfold BB; omega), wsub_lanes _ _ _ _ (by unfold BB; omega)
    (by unfold BB; omega) (by unfold BB; omega)]
  obtain ⟨⟨-, -, kl, kh, -⟩, -, -, c1, c2, -⟩ := tw_facts n hn
  apply toNat_cast
  have bd : BB = 8380417 * 2^26 := rfl
  rw [topForm _ _ _ _ _ (by
      have := mul_lt_of (lo (twTab.getD n (0, 0, 0)).2.1) (BB + X (4*n) - X (4*n+1)) (2^23) (2^52) kl (by omega)
      omega) (by
      have := mul_lt_of (lo (twTab.getD n (0, 0, 0)).2.1) (BB + X (4*n) - X (4*n+1)) (2^23) (2^52) kl (by omega)
      have := mul_lt_of (lo (twTab.getD n (0, 0, 0)).2.1) (BB + X (4*n+2) - X (4*n+3)) (2^23) (2^52) kl (by omega)
      have := mul_lt_of (hi (twTab.getD n (0, 0, 0)).2.1) (BB + X (4*n) - X (4*n+1)) (2^23) (2^52) kh (by omega)
      omega) c1 c2]
  rw [g4c n 1 (by decide)]
  simp only [m4c n 1 (by decide)]
  rw [Int.ofNat_sub (by unfold BB; omega), Int.ofNat_sub (by unfold BB; omega)]
  simp only [Int.natCast_add]
  apply cq_add (cq_mul ?_ rfl) (cq_mul ?_ rfl) <;> (unfold BB q; omega)

theorem ring3 (a b u v w : Int) : a * (u * w) + b * (-(v * w)) = (a * u - b * v) * w := by
  rw [Int.sub_mul, Int.mul_assoc, Int.mul_assoc, Int.mul_neg, Int.sub_eq_add_neg]

/-- **Output at 32n** (y3 = (u1 − u3)·w2). -/
theorem out0G (X : Nat → Nat) (n : Nat) (hn : n < 64) (hx : ∀ c, c < 4 → X (4*n+c) ≤ 6 * OFFW) :
    wmod (wshr 128 (wmul (twTab.getD n (0, 0, 0)).2.2 (wsub (wadd DBIAS (X (4*n) + X (4*n+2) * 2^128))
      (X (4*n+1) + X (4*n+3) * 2^128)))) 8380417 = inv2 (X) (4*n+3) := by
  have x0 := hx 0 (by decide); have x1 := hx 1 (by decide)
  have x2 := hx 2 (by decide); have x3 := hx 3 (by decide)
  simp only [Nat.add_zero] at x0 ⊢
  unfold OFFW at x0 x1 x2 x3
  rw [dbias_eq, wadd_lanes _ _ _ _ (by unfold BB; omega), wsub_lanes _ _ _ _ (by unfold BB; omega)
    (by unfold BB; omega) (by unfold BB; omega)]
  obtain ⟨⟨-, -, -, -, kl, kh⟩, -, -, -, -, c1, c2⟩ := tw_facts n hn
  apply toNat_cast
  rw [topForm _ _ _ _ _ (by
      have := mul_lt_of (lo (twTab.getD n (0, 0, 0)).2.2) (BB + X (4*n) - X (4*n+1)) (2^23) (2^52) kl (by unfold BB; omega)
      omega) (by
      have := mul_lt_of (lo (twTab.getD n (0, 0, 0)).2.2) (BB + X (4*n) - X (4*n+1)) (2^23) (2^52) kl (by unfold BB; omega)
      have := mul_lt_of (lo (twTab.getD n (0, 0, 0)).2.2) (BB + X (4*n+2) - X (4*n+3)) (2^23) (2^52) kl (by unfold BB; omega)
      have := mul_lt_of (hi (twTab.getD n (0, 0, 0)).2.2) (BB + X (4*n) - X (4*n+1)) (2^23) (2^52) kh (by unfold BB; omega)
      omega) c1 c2]
  rw [g4c n 3 (by decide)]
  simp only [m4c n 3 (by decide)]
  rw [Int.ofNat_sub (by unfold BB; omega), Int.ofNat_sub (by unfold BB; omega)]
  simp only [Int.natCast_add]
  have e1 : ((BB : Int) + (X (4*n) : Int) - (X (4*n+1) : Int)) % q =
      ((X (4*n) : Int) - (X (4*n+1) : Int)) % q := by
    unfold BB q; omega
  have e2 : ((BB : Int) + (X (4*n+2) : Int) - (X (4*n+3) : Int)) % q =
      ((X (4*n+2) : Int) - (X (4*n+3) : Int)) % q := by
    unfold BB q; omega
  rw [cq_add (cq_mul e1 rfl) (cq_mul e2 rfl), ring3]

end L17a
