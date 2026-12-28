/- SPDX-License-Identifier: MIT
   Fixed-point recovery of a two-term product modulo q, lane by lane.
   multiplier, recovery, weighted, fusedPair and carryStep are taken from
   verity/Inverse87.lean at 742604e (same statements, same proofs). -/
import MLDSA.KS.Inv.Swar

namespace MLDSA.KS.Inv
open MLDSA MLDSA.KS

theorem multiplier (root : Nat) :
    let t := (2^64 * root + 8380416) / 8380417 + 2048
    2^64 * root + 2048 * 8380417 ≤ 8380417 * t ∧
    8380417 * t < 2^64 * root + 2049 * 8380417 := by
  dsimp
  omega

-- x and y are nonnegative lifted differences. Their sum lies in
-- (q,24q). Multiplying each bound by its own operand and adding
-- gives the two hypotheses below on the untruncated sum of products.
theorem recovery (total raw target carry : Nat)
    (lo : 8380417 < total) (hi : total < 24 * 8380417)
    (carryBound : carry ≤ 24 * 8380417)
    (lower : 2^64 * target + 2048 * 8380417 * total ≤ 8380417 * raw)
    (upper : 8380417 * raw ≤ 2^64 * target + 2049 * 8380417 * total) :
    let lane := (raw + carry) % 2^64
    let masked := lane / 2^32 * 2^32
    (8380417 * masked) / 2^64 = target % 8380417 := by
  dsimp
  have blocks : (raw + carry) / 2^64 = target / 8380417 := by
    omega
  omega

def factor (r : Nat) := (2^64 * r + 8380416) / 8380417 + 2048

theorem weighted (x r : Nat) :
    2^64 * (r*x) + 2048 * 8380417 * x ≤ 8380417 * (factor r * x) ∧
    8380417 * (factor r * x) ≤ 2^64 * (r*x) + 2049 * 8380417 * x := by
  obtain ⟨hl,hu⟩ := multiplier r
  constructor
  · simpa only [factor, Nat.add_mul, Nat.mul_assoc] using Nat.mul_le_mul_right x hl
  · simpa only [factor, Nat.add_mul, Nat.mul_assoc] using Nat.mul_le_mul_right x (Nat.le_of_lt hu)

/-- Each of the two products uses the same fixed-point encoding.
    Carries are bounded inductively from initial carry zero. -/
theorem fusedPair (x y a b carry : Nat)
    (lo : 8380417 < x + y) (hi : x + y < 24 * 8380417)
    (carryBound : carry ≤ 24 * 8380417) :
    let lane := (factor a * x + factor b * y + carry) % 2^64
    let masked := lane / 2^32 * 2^32
    (8380417 * masked) / 2^64 = (a*x + b*y) % 8380417 := by
  obtain ⟨ha, ha'⟩ := weighted x a
  obtain ⟨hb, hb'⟩ := weighted y b
  apply recovery (x+y) _ _ _ lo hi carryBound <;> omega

theorem carryStep (x y a b carry : Nat)
    (ha : a < 8380417) (hb : b < 8380417)
    (hi : x + y < 24 * 8380417) (hc : carry ≤ 24 * 8380417) :
    (factor a*x + factor b*y + carry) / 2^64 ≤ 24 * 8380417 := by
  have fa : factor a ≤ 2^64 := by
    unfold factor
    omega
  have fb : factor b ≤ 2^64 := by
    unfold factor
    omega
  have qa := Nat.mul_le_mul_right x fa
  have qb := Nat.mul_le_mul_right y fb
  omega

/-- The dot stage reduces even unrestricted input words modulo q.
    For the six fused blocks of level 44, these are the
    three pairs entering fusedPair. The strict lower bounds exclude
    a borrow across packed lanes in each input subtraction. -/
def HI : Nat := pk 0xffffffff00000000 0xffffffff00000000 0xffffffff00000000 0xffffffff00000000
def LO : Nat := pk 0xffffffff 0xffffffff 0xffffffff 0xffffffff
def SC : Nat := q * 2^192
def MX : Nat := 2^256 - 1

/-- The recover sequence of the bytecode: AND hi, MULMOD by SC modulo MX, AND lo. -/
def rec (X : Nat) : Nat := wand LO (wmulmod SC (wand HI X) MX)

theorem lane_rec (d : Nat) (hd : d < 2^64) :
    let g := d / 2^32
    g < 2^32 ∧ 2^32 * g = d / 2^32 * 2^32 := by
  intro g; constructor <;> omega

theorem pk_mul (c a0 a1 a2 a3 : Nat) :
    c * pk a0 a1 a2 a3 = c*a0 + 2^64*(c*a1) + 2^128*(c*a2) + 2^192*(c*a3) := by
  unfold pk; simp only [Nat.mul_add, Nat.mul_left_comm]

theorem lane_out (g g' : Nat) (hg : g < 2^32) :
    ((2^32 * g' * 8380417) % 2^64 + 2^32 * g * 8380417 / 2^64) % 2^32 = 8380417 * (2^32 * g) / 2^64 := by
  have e1 : (2^32 * g' * 8380417) % 2^64 = 2^32 * ((g' * 8380417) % 2^32) := by omega
  have e2 : 2^32 * g * 8380417 / 2^64 < 2^32 := by omega
  rw [e1, Nat.add_comm, Nat.mul_comm (2^32) (g' * 8380417 % 2^32), Nat.add_mul_mod_self_right,
    Nat.mod_eq_of_lt e2, Nat.mul_comm (2^32 * g) 8380417]

theorem rec_pk (d0 d1 d2 d3 : Nat) (b0 : d0 < 2^64) (b1 : d1 < 2^64) (b2 : d2 < 2^64) (b3 : d3 < 2^64) :
    rec (pk d0 d1 d2 d3) = pk (8380417 * (d0 / 2^32 * 2^32) / 2^64) (8380417 * (d1 / 2^32 * 2^32) / 2^64)
      (8380417 * (d2 / 2^32 * 2^32) / 2^64) (8380417 * (d3 / 2^32 * 2^32) / 2^64) := by
  unfold rec HI LO SC MX
  rw [and_pk _ _ _ _ _ b0 b1 b2 b3 (by decide), and_hi _ b0, and_hi _ b1, and_hi _ b2, and_hi _ b3]
  have g (d : Nat) (h : d < 2^64) : d / 2^32 < 2^32 := by omega
  have g0 := g d0 b0; have g1 := g d1 b1; have g2 := g d2 b2; have g3 := g d3 b3
  rw [show d0 / 2^32 * 2^32 = 2^32 * (d0 / 2^32) by omega, show d1 / 2^32 * 2^32 = 2^32 * (d1 / 2^32) by omega,
    show d2 / 2^32 * 2^32 = 2^32 * (d2 / 2^32) by omega, show d3 / 2^32 * 2^32 = 2^32 * (d3 / 2^32) by omega]
  rw [mulmod_rot _ _ _ _ g0 g1 g2 g3]
  unfold q
  rw [and_pk _ _ _ _ _ (by omega) (by omega) (by omega) (by omega) (by decide), and_lo, and_lo, and_lo, and_lo]
  have m (d : Nat) : 2^32 * (d / 2^32) = d / 2^32 * 2^32 := Nat.mul_comm _ _
  congr
  · rw [lane_out _ _ g0, m]
  · rw [lane_out _ _ g1, m]
  · rw [lane_out _ _ g2, m]
  · rw [lane_out _ _ g3, m]

theorem rec_digits (z0 z1 z2 z3 r0 r1 r2 r3 : Nat)
    (f0 : 8380417 * ((z0 + 0) % 2^64 / 2^32 * 2^32) / 2^64 = r0)
    (f1 : 8380417 * ((z1 + (z0 + 0) / 2^64) % 2^64 / 2^32 * 2^32) / 2^64 = r1)
    (f2 : 8380417 * ((z2 + (z1 + (z0 + 0) / 2^64) / 2^64) % 2^64 / 2^32 * 2^32) / 2^64 = r2)
    (f3 : 8380417 * ((z3 + (z2 + (z1 + (z0 + 0) / 2^64) / 2^64) / 2^64) % 2^64 / 2^32 * 2^32) / 2^64 = r3) :
    rec ((z0 + 2^64*z1 + 2^128*z2 + 2^192*z3) % 2^256) = pk r0 r1 r2 r3 := by
  have hX : (z0 + 2^64*z1 + 2^128*z2 + 2^192*z3) % 2^256 =
      pk ((z0 + 0) % 2^64) ((z1 + (z0 + 0) / 2^64) % 2^64) ((z2 + (z1 + (z0 + 0) / 2^64) / 2^64) % 2^64)
        ((z3 + (z2 + (z1 + (z0 + 0) / 2^64) / 2^64) / 2^64) % 2^64) := by
    unfold pk; omega
  rw [hX, rec_pk _ _ _ _ (Nat.mod_lt _ (by decide)) (Nat.mod_lt _ (by decide)) (Nat.mod_lt _ (by decide))
    (Nat.mod_lt _ (by decide)), f0, f1, f2, f3]

/-- Two products by fixed-point roots, summed and recovered: every lane is
    the exact residue (A·x + B·y) mod q. -/
theorem rec_pair (A B x0 x1 x2 x3 y0 y1 y2 y3 : Nat) (hA : A < 8380417) (hB : B < 8380417)
    (l0 : 8380417 < x0 + y0 ∧ x0 + y0 < 24 * 8380417)
    (l1 : 8380417 < x1 + y1 ∧ x1 + y1 < 24 * 8380417)
    (l2 : 8380417 < x2 + y2 ∧ x2 + y2 < 24 * 8380417)
    (l3 : 8380417 < x3 + y3 ∧ x3 + y3 < 24 * 8380417) :
    rec (wadd (wmul (factor B) (pk y0 y1 y2 y3)) (wmul (factor A) (pk x0 x1 x2 x3))) =
      pk ((A*x0 + B*y0) % 8380417) ((A*x1 + B*y1) % 8380417) ((A*x2 + B*y2) % 8380417)
        ((A*x3 + B*y3) % 8380417) := by
  have hz : wadd (wmul (factor B) (pk y0 y1 y2 y3)) (wmul (factor A) (pk x0 x1 x2 x3)) =
      ((factor A*x0 + factor B*y0) + 2^64*(factor A*x1 + factor B*y1) + 2^128*(factor A*x2 + factor B*y2)
        + 2^192*(factor A*x3 + factor B*y3)) % 2^256 := by
    unfold wadd wmul W
    rw [Nat.add_mod_mod, Nat.mod_add_mod, pk_mul, pk_mul]
    congr 1; omega
  have k1 := carryStep x0 y0 A B 0 hA hB l0.2 (by omega)
  have k2 := carryStep x1 y1 A B _ hA hB l1.2 k1
  have k3 := carryStep x2 y2 A B _ hA hB l2.2 k2
  rw [hz]
  exact rec_digits _ _ _ _ _ _ _ _ (fusedPair x0 y0 A B 0 l0.1 l0.2 (by omega))
    (fusedPair x1 y1 A B _ l1.1 l1.2 k1) (fusedPair x2 y2 A B _ l2.1 l2.2 k2)
    (fusedPair x3 y3 A B _ l3.1 l3.2 k3)

/-- One product by a fixed-point root, recovered. -/
theorem rec_single (A x0 x1 x2 x3 : Nat) (hA : A < 8380417)
    (l0 : 8380417 < x0 ∧ x0 < 24 * 8380417) (l1 : 8380417 < x1 ∧ x1 < 24 * 8380417)
    (l2 : 8380417 < x2 ∧ x2 < 24 * 8380417) (l3 : 8380417 < x3 ∧ x3 < 24 * 8380417) :
    rec (wmul (factor A) (pk x0 x1 x2 x3)) =
      pk ((A*x0) % 8380417) ((A*x1) % 8380417) ((A*x2) % 8380417) ((A*x3) % 8380417) := by
  have e := rec_pair A 0 x0 x1 x2 x3 0 0 0 0 hA (by decide) (by omega) (by omega) (by omega) (by omega)
  have hw : wadd (wmul (factor 0) (pk 0 0 0 0)) (wmul (factor A) (pk x0 x1 x2 x3)) = wmul (factor A) (pk x0 x1 x2 x3) := by
    unfold wadd wmul pk W; simp
  rw [hw] at e
  simpa using e

/-- The bytecode form of the recovery with literal registers. -/
theorem rec_num (P : Nat) :
    wand 0xffffffff00000000ffffffff00000000ffffffff00000000ffffffff
      (wmulmod 0x7fe001000000000000000000000000000000000000000000000000
        (wand 0xffffffff00000000ffffffff00000000ffffffff00000000ffffffff00000000 P)
        0xffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffff) = rec P := by
  unfold rec HI LO SC MX pk q; rfl

end MLDSA.KS.Inv
