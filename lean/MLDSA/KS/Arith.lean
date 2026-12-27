/- SPDX-License-Identifier: MIT
   EVM word arithmetic used by the key-specific ML-DSA-65 rows. -/
import MLDSA.Params

namespace MLDSA.KS

/-- Size of an EVM word. -/
def W : Nat := 2^256

/-! Word operations on natural numbers. The first argument is the top of the
    stack, as in the EVM: `wsub a b = a - b`, `wshr s v = v >> s`,
    `wmod a b = a mod b`. -/
def wadd (a b : Nat) : Nat := (a + b) % W
def wmul (a b : Nat) : Nat := (a * b) % W
def wsub (a b : Nat) : Nat := (a + (W - b % W)) % W
def wshr (s v : Nat) : Nat := if s < 256 then v / 2^s else 0
def wshl (s v : Nat) : Nat := if s < 256 then (v * 2^s) % W else 0
def wand (a b : Nat) : Nat := a &&& b
def wor (a b : Nat) : Nat := a ||| b
def wxor (a b : Nat) : Nat := a ^^^ b
def wmulmod (a b n : Nat) : Nat := if n = 0 then 0 else (a * b) % n
def wmod (a b : Nat) : Nat := if b = 0 then 0 else a % b

/-- Two 64-bit lanes at bits 0 and 128. -/
def keep : Nat := 2^128 * (2^64 - 1) + (2^64 - 1)

theorem keep_eq : keep = 0xffffffffffffffff0000000000000000ffffffffffffffff := by decide

/-! Products in generic bases. Powers stay opaque so `ac_rfl` sees products. -/

theorem expand2 (L H u v b : Nat) :
    (L + b*H) * (u + b*v) = L*u + b*(L*v + H*u) + b*b*(H*v) := by
  simp only [Nat.add_mul, Nat.mul_add]; ac_rfl

theorem expand_chal (tl th cl ch r b : Nat) :
    (tl + b*th) * (cl + b*ch + b*b*b*r) =
      tl*cl + b*(tl*ch + th*cl) + b*b*(th*ch) + b*b*b*(tl*r) + b*b*b*b*(th*r) := by
  simp only [Nat.add_mul, Nat.mul_add]; ac_rfl

theorem expand5 (a0 a1 a2 a3 a4 z0 z1 z2 z3 z4 b : Nat) :
  (a0 + b*a1 + b*b*a2 + b*b*b*a3 + b*b*b*b*a4) * (z4 + b*z3 + b*b*z2 + b*b*b*z1 + b*b*b*b*z0)
  = a0*z4 + b*(a0*z3 + a1*z4) + b*b*(a0*z2 + a1*z3 + a2*z4) + b*b*b*(a0*z1 + a1*z2 + a2*z3 + a3*z4)
    + b*b*b*b*(a0*z0 + a1*z1 + a2*z2 + a3*z3 + a4*z4)
    + b*b*b*b*b*(a1*z0 + a2*z1 + a3*z2 + a4*z3 + b*(a2*z0 + a3*z1 + a4*z2) + b*b*(a3*z0 + a4*z1)
      + b*b*b*(a4*z0)) := by
  simp only [Nat.add_mul, Nat.mul_add]; ac_rfl

private theorem prod_le {x y : Nat} (hx : x < q) (hy : y < q) : x*y ≤ 8380416*8380416 :=
  Nat.mul_le_mul (by unfold q at hx; omega) (by unfold q at hy; omega)

/-- Matrix entries: five columns at a spacing of 49 bits. -/
def kronA (a : Nat → Nat) : Nat :=
  a 0 + 2^49*a 1 + 2^49*2^49*a 2 + 2^49*2^49*2^49*a 3 + 2^49*2^49*2^49*2^49*a 4

/-- Responses: the reversed spacing with an 11-bit offset puts the
    diagonal of the product at bit 207. -/
def kronZ (z : Nat → Nat) : Nat :=
  2^11*(z 4 + 2^49*z 3 + 2^49*2^49*z 2 + 2^49*2^49*2^49*z 1 + 2^49*2^49*2^49*2^49*z 0)

def dot5 (a z : Nat → Nat) : Nat := a 0*z 0 + a 1*z 1 + a 2*z 2 + a 3*z 3 + a 4*z 4

/-- MUL followed by SHR 207 recovers the five-term dot product exactly. -/
theorem kron_dot (a z : Nat → Nat) (ha : ∀ i, i < 5 → a i < q) (hz : ∀ i, i < 5 → z i < q) :
    wshr 207 (wmul (kronA a) (kronZ z)) = dot5 a z := by
  have b {i j : Nat} (hi : i < 5) (hj : j < 5) := prod_le (ha i hi) (hz j hj)
  have := b (i := 0) (j := 0) (by decide) (by decide); have := b (i := 0) (j := 1) (by decide) (by decide)
  have := b (i := 0) (j := 2) (by decide) (by decide); have := b (i := 0) (j := 3) (by decide) (by decide)
  have := b (i := 0) (j := 4) (by decide) (by decide); have := b (i := 1) (j := 0) (by decide) (by decide)
  have := b (i := 1) (j := 1) (by decide) (by decide); have := b (i := 1) (j := 2) (by decide) (by decide)
  have := b (i := 1) (j := 3) (by decide) (by decide); have := b (i := 1) (j := 4) (by decide) (by decide)
  have := b (i := 2) (j := 0) (by decide) (by decide); have := b (i := 2) (j := 1) (by decide) (by decide)
  have := b (i := 2) (j := 2) (by decide) (by decide); have := b (i := 2) (j := 3) (by decide) (by decide)
  have := b (i := 2) (j := 4) (by decide) (by decide); have := b (i := 3) (j := 0) (by decide) (by decide)
  have := b (i := 3) (j := 1) (by decide) (by decide); have := b (i := 3) (j := 2) (by decide) (by decide)
  have := b (i := 3) (j := 3) (by decide) (by decide); have := b (i := 3) (j := 4) (by decide) (by decide)
  have := b (i := 4) (j := 0) (by decide) (by decide); have := b (i := 4) (j := 1) (by decide) (by decide)
  have := b (i := 4) (j := 2) (by decide) (by decide); have := b (i := 4) (j := 3) (by decide) (by decide)
  have := b (i := 4) (j := 4) (by decide) (by decide)
  unfold wshr wmul kronA kronZ dot5 W
  simp only [show (207 : Nat) < 256 from by decide, if_true]
  rw [Nat.mul_left_comm, expand5]
  omega

theorem dot5_lt (a z : Nat → Nat) (ha : ∀ i, i < 5 → a i < q) (hz : ∀ i, i < 5 → z i < q) :
    dot5 a z ≤ 5 * (8380416*8380416) := by
  have b {i j : Nat} (hi : i < 5) (hj : j < 5) := prod_le (ha i hi) (hz j hj)
  have := b (i := 0) (j := 0) (by decide) (by decide); have := b (i := 1) (j := 1) (by decide) (by decide)
  have := b (i := 2) (j := 2) (by decide) (by decide); have := b (i := 3) (j := 3) (by decide) (by decide)
  have := b (i := 4) (j := 4) (by decide) (by decide)
  unfold dot5; omega

/-- AND with two lanes. -/
theorem and_keep (n : Nat) : n &&& keep = n % 2^64 + 2^128 * (n / 2^128 % 2^64) := by
  apply Nat.eq_of_testBit_eq
  intro i
  have h1 : (2^64 - 1 : Nat) < 2^128 := by decide
  have h2 : n % 2^64 < 2^128 := by omega
  rw [Nat.testBit_and, keep, Nat.testBit_two_pow_mul_add _ h1, Nat.add_comm,
    Nat.testBit_two_pow_mul_add _ h2]
  simp only [Nat.testBit_two_pow_sub_one, Nat.testBit_mod_two_pow, Nat.testBit_div_two_pow]
  by_cases a : i < 128
  · simp only [a, if_true]
    by_cases b : i < 64 <;> simp [b]
  · simp only [a, if_false]
    have e : i - 128 + 128 = i := by omega
    rw [e]
    by_cases b : i - 128 < 64 <;> simp [b]

/-- The challenge product. Bits 128..191 of the loaded word must be zero.
    Bits 192..255 are arbitrary. -/
theorem chal_lanes (tl th cl ch cw : Nat) (htl : tl < q) (hth : th < q) (hcl : cl < q)
    (hch : ch < q) (hw : cw < W) (hc : cw % 2^192 = cl + 2^64*ch) :
    wand (wmul (tl + 2^64*th) cw) keep = tl*cl + 2^128*(th*ch) := by
  have e : cw = cl + 2^64*ch + 2^64*2^64*2^64*(cw / 2^192) := by
    have := Nat.mod_add_div cw (2^192); omega
  have hr : cw / 2^192 < 2^64 := by unfold W at hw; omega
  have p1 := prod_le htl hcl; have p2 := prod_le htl hch
  have p3 := prod_le hth hcl; have p4 := prod_le hth hch
  have p5 := Nat.mul_le_mul (show tl ≤ 8380416 by unfold q at htl; omega) (Nat.le_of_lt hr)
  unfold wand wmul W
  rw [and_keep, e, expand_chal]
  omega

/-- No carry in the truncated product of two lane pairs. -/
theorem trunc (L H u v : Nat) (hL : L < 2^60) (hH : H < 2^60) (hu : u < 2^64) (hv : v < 2^64) :
    wmul (L + 2^128*H) (u + 2^128*v) = L*u + 2^128*(L*v + H*u) := by
  have h1 := Nat.mul_lt_mul_of_lt_of_lt hL hu
  have h2 := Nat.mul_lt_mul_of_lt_of_lt hL hv
  have h3 := Nat.mul_lt_mul_of_lt_of_lt hH hu
  unfold wmul W
  rw [expand2]
  omega

/-! Congruences modulo q in ℤ. -/
section
local notation "Q" => (q : Int)

theorem add_cong {a a' b b' : Int} (h1 : a % Q = a' % Q) (h2 : b % Q = b' % Q) :
    (a + b) % Q = (a' + b') % Q := by
  rw [Int.add_emod, h1, h2, ← Int.add_emod]

theorem sub_cong {a a' b b' : Int} (h1 : a % Q = a' % Q) (h2 : b % Q = b' % Q) :
    (a - b) % Q = (a' - b') % Q := by
  rw [Int.sub_emod, h1, h2, ← Int.sub_emod]

theorem mul_cong {a a' b b' : Int} (h1 : a % Q = a' % Q) (h2 : b % Q = b' % Q) :
    (a * b) % Q = (a' * b') % Q := by
  rw [Int.mul_emod, h1, h2, ← Int.mul_emod]

theorem self_cong (a : Int) : (a % Q) % Q = a % Q := Int.emod_emod_of_dvd a (Int.dvd_refl _)

/-- Scaled operand times compensating multiplier. -/
theorem scale_cong {L l s K α : Int} (hL : L % Q = (s*l) % Q) (hK : (s*K) % Q = α % Q) :
    (L*K) % Q = (l*α) % Q := by
  rw [mul_cong hL rfl, show s*l*K = l*(s*K) by
    rw [Int.mul_comm s l, Int.mul_assoc]]
  exact mul_cong rfl hK

theorem nat_res {N : Nat} {y : Int} (h : (N : Int) % Q = y % Q) : N % q = (y % Q).toNat := by
  rw [← h, ← Int.natCast_emod]; rfl

end
end MLDSA.KS
