/- SPDX-License-Identifier: MIT
   L22e: the accumulators of `_matvecRowDotMem` on abstract lanes (even and odd branch, offsets included), and the
   output word of a packed position from its four raw lanes. -/
import L22e.MvArith
set_option autoImplicit false

namespace L22e
open MLDSA MLDSA.KS MLDSA.KS.Inv

/-- `B = q · 2^26`, the bias of the difference branch. -/
def Bq : Nat := q * 2 ^ 26

/-- The output word of a packed position from its raw lanes x0..x3 and its three table pairs. -/
def outLanes (x0 x1 x2 x3 u0 u1 v0 v1 w0 w1 : Nat) : Nat :=
  pk ((x0 + x1 + (x2 + x3)) % q) (((Bq + x0 - x1) * u1 + (Bq + x2 - x3) * u0) % q)
    (((x0 + x1) * v0 + 2 ^ 128 * ((x0 + x1) * v1 + (x2 + x3) * v0)) % q)
    (((Bq + x0 - x1) * w1 + (Bq + x2 - x3) * w0) % q)

theorem qlt : q < 2 ^ 32 := by unfold q; decide

theorem pq (a f : Nat) (ha : a < q) (hf : f < q) : a * f < 70231389093889 := by
  have := Nat.mul_lt_mul'' ha hf
  unfold q at this; exact Nat.lt_of_lt_of_le this (by decide)

set_option maxHeartbeats 4000000 in
/-- The even accumulator: four columns and the subtracted challenge product, with the offsets. -/
theorem accE (a0 b0 f0 g0 a1 b1 f1 g1 a2 b2 f2 g2 a3 b3 f3 g3 ac bc fc gc : Nat)
    (ha0 : a0 < q) (hb0 : b0 < q) (hf0 : f0 < q) (hg0 : g0 < q)
    (ha1 : a1 < q) (hb1 : b1 < q) (hf1 : f1 < q) (hg1 : g1 < q)
    (ha2 : a2 < q) (hb2 : b2 < q) (hf2 : f2 < q) (hg2 : g2 < q)
    (ha3 : a3 < q) (hb3 : b3 < q) (hf3 : f3 < q) (hg3 : g3 < q)
    (hac : ac < q) (hbc : bc < q) (hfc : fc < q) (hgc : gc < q) :
    wadd DOFF (wsub (wadd (wmul (a3 + 2 ^ 64 * b3) (f3 + 2 ^ 64 * g3)) (wadd (wmul (a2 + 2 ^ 64 * b2) (f2 + 2 ^ 64 * g2))
      (wadd (wmul (a1 + 2 ^ 64 * b1) (f1 + 2 ^ 64 * g1)) (wmul (a0 + 2 ^ 64 * b0) (f0 + 2 ^ 64 * g0)))))
      (wmul (ac + 2 ^ 64 * bc) (fc + 2 ^ 64 * gc))) =
    T3 (q * 2 ^ 23 + (a3 * f3 + (a2 * f2 + (a1 * f1 + a0 * f0))) - ac * fc)
      (2 ^ 48 + ((a3 * g3 + b3 * f3) + ((a2 * g2 + b2 * f2) + ((a1 * g1 + b1 * f1) + (a0 * g0 + b0 * f0)))) -
        (ac * gc + bc * fc))
      (q * 2 ^ 23 + (b3 * g3 + (b2 * g2 + (b1 * g1 + b0 * g0))) - bc * gc) := by
  have l := qlt
  rewrite [prodE a3 b3 f3 g3 (by omega) (by omega) (by omega) (by omega),
    prodE a2 b2 f2 g2 (by omega) (by omega) (by omega) (by omega),
    prodE a1 b1 f1 g1 (by omega) (by omega) (by omega) (by omega),
    prodE a0 b0 f0 g0 (by omega) (by omega) (by omega) (by omega),
    prodE ac bc fc gc (by omega) (by omega) (by omega) (by omega)]
  have := pq a0 f0 ha0 hf0; have := pq a0 g0 ha0 hg0; have := pq b0 f0 hb0 hf0; have := pq b0 g0 hb0 hg0
  have := pq a1 f1 ha1 hf1; have := pq a1 g1 ha1 hg1; have := pq b1 f1 hb1 hf1; have := pq b1 g1 hb1 hg1
  have := pq a2 f2 ha2 hf2; have := pq a2 g2 ha2 hg2; have := pq b2 f2 hb2 hf2; have := pq b2 g2 hb2 hg2
  have := pq a3 f3 ha3 hf3; have := pq a3 g3 ha3 hg3; have := pq b3 f3 hb3 hf3; have := pq b3 g3 hb3 hg3
  have := pq ac fc hac hfc; have := pq ac gc hac hgc; have := pq bc fc hbc hfc; have := pq bc gc hbc hgc
  rewrite [addT (a1 * f1) _ _ (a0 * f0) _ _ (by omega) (by omega) (by omega),
    addT (a2 * f2) _ _ _ _ _ (by omega) (by omega) (by omega),
    addT (a3 * f3) _ _ _ _ _ (by omega) (by omega) (by omega)]
  unfold DOFF
  rewrite [offT _ _ _ _ _ _ _ _ _ (by unfold q; omega) (by omega) (by unfold q; omega) (by unfold q; omega) (by omega)
    (by unfold q; omega) (by omega) (by omega) (by omega)]
  rfl

set_option maxHeartbeats 4000000 in
/-- The odd accumulator (fields at bit 32 of each lane), with the offsets. -/
theorem accO (a0 b0 f0 g0 a1 b1 f1 g1 a2 b2 f2 g2 a3 b3 f3 g3 ac bc fc gc : Nat)
    (ha0 : a0 < q) (hb0 : b0 < q) (hf0 : f0 < q) (hg0 : g0 < q)
    (ha1 : a1 < q) (hb1 : b1 < q) (hf1 : f1 < q) (hg1 : g1 < q)
    (ha2 : a2 < q) (hb2 : b2 < q) (hf2 : f2 < q) (hg2 : g2 < q)
    (ha3 : a3 < q) (hb3 : b3 < q) (hf3 : f3 < q) (hg3 : g3 < q)
    (hac : ac < q) (hbc : bc < q) (hfc : fc < q) (hgc : gc < q) :
    wadd (2 ^ 32 * DOFF) (wsub (wadd (wmul (a3 + 2 ^ 64 * b3) (2 ^ 32 * (f3 + 2 ^ 64 * g3)))
      (wadd (wmul (a2 + 2 ^ 64 * b2) (2 ^ 32 * (f2 + 2 ^ 64 * g2)))
      (wadd (wmul (a1 + 2 ^ 64 * b1) (2 ^ 32 * (f1 + 2 ^ 64 * g1))) (wmul (a0 + 2 ^ 64 * b0) (2 ^ 32 * (f0 + 2 ^ 64 * g0))))))
      (wmul (ac + 2 ^ 64 * bc) (2 ^ 32 * (fc + 2 ^ 64 * gc)))) =
    2 ^ 32 * T3 (q * 2 ^ 23 + (a3 * f3 + (a2 * f2 + (a1 * f1 + a0 * f0))) - ac * fc)
      (2 ^ 48 + ((a3 * g3 + b3 * f3) + ((a2 * g2 + b2 * f2) + ((a1 * g1 + b1 * f1) + (a0 * g0 + b0 * f0)))) -
        (ac * gc + bc * fc))
      (q * 2 ^ 23 + (b3 * g3 + (b2 * g2 + (b1 * g1 + b0 * g0))) - bc * gc) := by
  have l := qlt
  rewrite [prodO a3 b3 f3 g3 (by omega) (by omega) (by omega) (by omega),
    prodO a2 b2 f2 g2 (by omega) (by omega) (by omega) (by omega),
    prodO a1 b1 f1 g1 (by omega) (by omega) (by omega) (by omega),
    prodO a0 b0 f0 g0 (by omega) (by omega) (by omega) (by omega),
    prodO ac bc fc gc (by omega) (by omega) (by omega) (by omega)]
  have := pq a0 f0 ha0 hf0; have := pq a0 g0 ha0 hg0; have := pq b0 f0 hb0 hf0; have := pq b0 g0 hb0 hg0
  have := pq a1 f1 ha1 hf1; have := pq a1 g1 ha1 hg1; have := pq b1 f1 hb1 hf1; have := pq b1 g1 hb1 hg1
  have := pq a2 f2 ha2 hf2; have := pq a2 g2 ha2 hg2; have := pq b2 f2 hb2 hf2; have := pq b2 g2 hb2 hg2
  have := pq a3 f3 ha3 hf3; have := pq a3 g3 ha3 hg3; have := pq b3 f3 hb3 hf3; have := pq b3 g3 hb3 hg3
  have := pq ac fc hac hfc; have := pq ac gc hac hgc; have := pq bc fc hbc hfc; have := pq bc gc hbc hgc
  rewrite [addT32 (a1 * f1) _ _ (a0 * f0) _ _ (by omega) (by omega) (by omega),
    addT32 (a2 * f2) _ _ _ _ _ (by omega) (by omega) (by omega),
    addT32 (a3 * f3) _ _ _ _ _ (by omega) (by omega) (by omega)]
  unfold DOFF
  rewrite [offT32 _ _ _ _ _ _ _ _ _ (by unfold q; omega) (by omega) (by unfold q; omega) (by unfold q; omega)
    (by omega) (by unfold q; omega) (by omega) (by omega) (by omega)]
  rfl

end L22e
