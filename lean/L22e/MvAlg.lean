/- SPDX-License-Identifier: MIT
   L22e: the output word `outLanes` of a packed position is the canonical residues of the first two inverse layers
   (`MLDSA.KS.y0 .. y3` of L5/L12's quartet model) of the raw lanes, given the table congruences of the in-word
   constants. -/
import L22e.MvLane
import MLDSA.KS.Quartet
set_option autoImplicit false

namespace L22e
open MLDSA MLDSA.KS MLDSA.KS.Inv

section
local notation "Q" => (q : Int)

private theorem ring1 (a b c d w : Int) : (a + b) * w + (c + d) * -w = ((a + b) - (c + d)) * w := by
  simp only [Int.sub_mul, Int.mul_neg, Int.sub_eq_add_neg, Int.add_mul, Int.neg_mul]

private theorem ring3 (a b w0 w1 w2 : Int) :
    a * (w0 * w2) + b * -(w1 * w2) = (a * w0 - b * w1) * w2 := by
  simp only [Int.sub_mul, Int.mul_neg, Int.sub_eq_add_neg, Int.add_mul, Int.neg_mul, Int.mul_assoc]

private theorem nat_e2 (s0 s1 v0 v1 : Nat) :
    s0 * v0 + 2 ^ 128 * (s0 * v1 + s1 * v0) = s0 * (v0 + 2 ^ 128 * v1) + s1 * (2 ^ 128 * v0) := by
  simp only [Nat.mul_add, Nat.add_mul]; ac_rfl

theorem diff_cong (a b : Nat) (va vb : Int) (hab : b ≤ Bq + a) (ha : (a : Int) % Q = va % Q)
    (hb : (b : Int) % Q = vb % Q) : ((Bq + a - b : Nat) : Int) % Q = (va - vb) % Q := by
  have e : ((Bq + a - b : Nat) : Int) = ((a : Int) - b) + Q * 2 ^ 26 := by
    unfold Bq at *; omega
  rw [e, Int.add_mul_emod_self_left]
  exact sub_cong ha hb

/-- **The output word of a packed position.** -/
theorem outLanes_eq (n : Nat) (x0 x1 x2 x3 u0 u1 v0 v1 w0 w1 : Nat) (V : Nat → Int)
    (h0 : (x0 : Int) % Q = V 0 % Q) (h1 : (x1 : Int) % Q = V 1 % Q) (h2 : (x2 : Int) % Q = V 2 % Q)
    (h3 : (x3 : Int) % Q = V 3 % Q) (b01 : x1 ≤ Bq + x0) (b23 : x3 ≤ Bq + x2)
    (hu1 : u1 % q = tw0 n % q) (hu0 : u0 % q = tw1 n % q) (hv : (v0 + 2 ^ 128 * v1) % q = tw2 n % q)
    (hv' : (2 ^ 128 * v0) % q = (q - tw2 n % q) % q) (hw1 : w1 % q = (tw0 n * tw2 n) % q)
    (hw0 : w0 % q = (q - (tw1 n * tw2 n) % q) % q) :
    outLanes x0 x1 x2 x3 u0 u1 v0 v1 w0 w1 =
      pk (res (y0 V)) (res (y1 n V)) (res (y2 n V)) (res (y3 n V)) := by
  unfold outLanes res
  have sL : ((x0 + x1 : Nat) : Int) % Q = (V 0 + V 1) % Q := by rw [Int.natCast_add]; exact add_cong h0 h1
  have sH : ((x2 + x3 : Nat) : Int) % Q = (V 2 + V 3) % Q := by rw [Int.natCast_add]; exact add_cong h2 h3
  have dL := diff_cong x0 x1 _ _ b01 h0 h1
  have dH := diff_cong x2 x3 _ _ b23 h2 h3
  congr 1
  · apply nat_res
    unfold y0 e0 e2
    rw [Int.natCast_add]; exact add_cong sL sH
  · apply nat_res
    unfold y1 e1 e3
    rw [Int.natCast_add, Int.natCast_mul, Int.natCast_mul]
    exact add_cong (mul_cong dL (lit_cong' hu1)) (mul_cong dH (lit_cong' hu0))
  · apply nat_res
    unfold y2 e0 e2
    rw [nat_e2, Int.natCast_add, Int.natCast_mul, Int.natCast_mul,
      add_cong (mul_cong sL (lit_cong' hv)) (mul_cong sH (neg_mod_cong hv')), ring1]
  · apply nat_res
    unfold y3 e1 e3
    rw [Int.natCast_add, Int.natCast_mul, Int.natCast_mul,
      add_cong (mul_cong dL (show ((w1 : Nat) : Int) % Q = (((tw0 n : Nat) : Int) * ((tw2 n : Nat) : Int)) % Q by
        rw [lit_cong' hw1, Int.natCast_mul]))
        (mul_cong dH (show ((w0 : Nat) : Int) % Q = (-(((tw1 n : Nat) : Int) * ((tw2 n : Nat) : Int))) % Q by
        rw [neg_mod_cong hw0, Int.natCast_mul])), ring3]

end

end L22e
