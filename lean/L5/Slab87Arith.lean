/- SPDX-License-Identifier: MIT
   Arithmetic of one row of an ML-DSA-87 key contract (slab 1.4.0).

   A coefficient has two Z words of four lanes (group 0: responses 0 to 3,
   group 1: responses 4 to 6 and the challenge), lane j at bit 49(3 - j)
   scaled by gain j · phi (gain = 1, 1, 2, 4). A Z word loaded seven bytes
   late is 2^56 times the word. The key word of (row, coefficient, group)
   packs four columns (the matrix entries, -t1 for column 7) at bit 49j,
   scaled by `scq` and the inverse of gain j. One product per group puts the
   dot product of the group at bit 147 + 56 + 4 = 207 (low coefficient,
   key word shifted by 4) or at bit 203 (high coefficient, mask); the two
   groups are added first (`dotLo`, `dotHi`). A pair word is the low dot
   product plus 2^203 times the high one. An output is MULMOD(k, X,
   q·2^192), k = ka + kc·2^192: the residue above bit 192 is
   (kc·lo + (2^11·ka + 2^203·kc)·hi) mod q (`outM`). `constOK` checks the
   tables against the inverse twiddles, and `slab_eq` gives the canonical
   residues of the two lazy inverse layers of Noble's schedule. -/
import MLDSA.KS.Q.SlabArith
import L5.Slab87
import L5.TSpec87

set_option autoImplicit false

namespace MLDSA.KS.S87
open MLDSA MLDSA.KS MLDSA.KS.Evm
open MLDSA.KS.QTerm (phi split_mod nadd_cong nmul_cong)
open MLDSA.KS.QT87 (kron4 gain)
open MLDSA.KS.Slab (MODQ modQ_eq)

def kq (n : Nat) : Nat × Nat × Nat := kTab.getD n (0, 0, 0)
def scq (k : Nat) : Nat := scTab.getD k 0
def lanesQ (j : Nat) : Nat := lanesTab.getD j 0
def sscale (n r : Nat) : Nat := scq (4*n + r) * phi (4*n + r) % q

theorem lanesOK : ∀ j, j < 4 → lanesQ j * gain j % q = 1 := by decide

/-- Column value of column col (0..7) of coefficient r: the matrix entries, then -t1. -/
def colv (A : Nat → Nat → Nat) (t : Nat → Nat) (r col : Nat) : Nat := if col < 7 then A r col else q - t r % q

/-- Field j of the key word of coefficient r, group g (column 4g + j). -/
def aQ (n : Nat) (A : Nat → Nat → Nat) (t : Nat → Nat) (r g : Nat) : Nat → Nat :=
  fun j => colv A t r (4*g + j) * scq (4*n + r) * lanesQ j % q

def kronA4 (a : Nat → Nat) : Nat := a 0 + 2^49 * a 1 + 2^98 * a 2 + 2^147 * a 3

/-- Key word of coefficient r, group g: shifted by 4 for the low lane of a pair, by 0 for the high one. -/
def slabA (n : Nat) (A : Nat → Nat → Nat) (t : Nat → Nat) (r g : Nat) : Nat :=
  (if r < 2 then 2^4 else 1) * kronA4 (aQ n A t r g)

/-- Lane j of the Z word of coefficient r, group g, as the terminal leaves it (column 4g + j of x r). -/
def zS (n : Nat) (x : Nat → Nat → Nat) (r g : Nat) : Nat → Nat :=
  fun j => gain j * (phi (4*n + r) * x r (4*g + j)) % q

def dot4 (a z : Nat → Nat) : Nat := a 0 * z 0 + a 1 * z 1 + a 2 * z 2 + a 3 * z 3

/-! Products of a key word and a Z word loaded seven bytes late. -/

theorem expand4 (a0 a1 a2 a3 z0 z1 z2 z3 b : Nat) :
    (a0 + b*a1 + b*b*a2 + b*b*b*a3) * (z3 + b*z2 + b*b*z1 + b*b*b*z0) =
      a0*z3 + b*(a0*z2 + a1*z3) + b*b*(a0*z1 + a1*z2 + a2*z3) + b*b*b*(a0*z0 + a1*z1 + a2*z2 + a3*z3) +
      b*b*b*b*((a1*z0 + a2*z1 + a3*z2) + b*(a2*z0 + a3*z1) + b*b*(a3*z0)) := by
  simp only [Nat.add_mul, Nat.mul_add]; ac_rfl

private theorem prod_le {x y : Nat} (hx : x < q) (hy : y < q) : x*y ≤ 8380416*8380416 :=
  Nat.mul_le_mul (by unfold q at hx; omega) (by unfold q at hy; omega)

/-- The product splits into the lanes below the dot product, the dot product at bit 147, and the rest at 196. -/
theorem kron_split (a z : Nat → Nat) (ha : ∀ i, i < 4 → a i < q) (hz : ∀ i, i < 4 → z i < q) :
    ∃ L H, kronA4 a * kron4 z = L + 2^147 * dot4 a z + 2^196 * H ∧
      L ≤ 8380416*8380416 * (1 + 2 * 2^49 + 3 * 2^98) ∧ dot4 a z ≤ 4 * (8380416*8380416) := by
  have b {i j : Nat} (hi : i < 4) (hj : j < 4) := prod_le (ha i hi) (hz j hj)
  have := b (i := 0) (j := 0) (by decide) (by decide); have := b (i := 0) (j := 1) (by decide) (by decide)
  have := b (i := 0) (j := 2) (by decide) (by decide); have := b (i := 0) (j := 3) (by decide) (by decide)
  have := b (i := 1) (j := 1) (by decide) (by decide); have := b (i := 1) (j := 2) (by decide) (by decide)
  have := b (i := 1) (j := 3) (by decide) (by decide); have := b (i := 2) (j := 2) (by decide) (by decide)
  have := b (i := 2) (j := 3) (by decide) (by decide); have := b (i := 3) (j := 3) (by decide) (by decide)
  refine ⟨a 0 * z 3 + 2^49 * (a 0 * z 2 + a 1 * z 3) + 2^98 * (a 0 * z 1 + a 1 * z 2 + a 2 * z 3),
    (a 1 * z 0 + a 2 * z 1 + a 3 * z 2) + 2^49 * (a 2 * z 0 + a 3 * z 1) + 2^98 * (a 3 * z 0), ?_, ?_, ?_⟩
  · have e1 : kronA4 a = a 0 + 2^49 * a 1 + 2^49 * 2^49 * a 2 + 2^49 * 2^49 * 2^49 * a 3 := by
      unfold kronA4; omega
    have e2 : kron4 z = z 3 + 2^49 * z 2 + 2^49 * 2^49 * z 1 + 2^49 * 2^49 * 2^49 * z 0 := by
      unfold kron4; omega
    rw [e1, e2, expand4]
    unfold dot4
    omega
  · omega
  · unfold dot4; omega

theorem dotLo (a0 a1 z0 z1 : Nat → Nat) (ha0 : ∀ i, i < 4 → a0 i < q) (ha1 : ∀ i, i < 4 → a1 i < q)
    (hz0 : ∀ i, i < 4 → z0 i < q) (hz1 : ∀ i, i < 4 → z1 i < q) :
    wshr 207 (wadd (wmul (2^56 * kron4 z1) (2^4 * kronA4 a1)) (wmul (2^56 * kron4 z0) (2^4 * kronA4 a0))) =
      dot4 a1 z1 + dot4 a0 z0 := by
  obtain ⟨L1, H1, e1, l1, d1⟩ := kron_split a1 z1 ha1 hz1
  obtain ⟨L0, H0, e0, l0, d0⟩ := kron_split a0 z0 ha0 hz0
  have m1 : 2^56 * kron4 z1 * (2^4 * kronA4 a1) = 2^60 * L1 + 2^207 * dot4 a1 z1 + 2^256 * H1 := by
    rw [show 2^56 * kron4 z1 * (2^4 * kronA4 a1) = 2^60 * (kronA4 a1 * kron4 z1) by
      rw [show (2:Nat)^60 = 2^56 * 2^4 by decide]; ac_rfl, e1]
    omega
  have m0 : 2^56 * kron4 z0 * (2^4 * kronA4 a0) = 2^60 * L0 + 2^207 * dot4 a0 z0 + 2^256 * H0 := by
    rw [show 2^56 * kron4 z0 * (2^4 * kronA4 a0) = 2^60 * (kronA4 a0 * kron4 z0) by
      rw [show (2:Nat)^60 = 2^56 * 2^4 by decide]; ac_rfl, e0]
    omega
  unfold wshr wadd wmul W
  rw [if_pos (by decide), m1, m0]
  generalize dot4 a1 z1 = x1 at *
  generalize dot4 a0 z0 = x0 at *
  omega

/-- 49 bits at bit 203. -/
theorem and_dot (Y : Nat) : Y &&& DOT = 2^203 * (Y / 2^203 % 2^49) := by
  apply Nat.eq_of_testBit_eq
  intro i
  have h0 : (0 : Nat) < 2^203 := Nat.two_pow_pos 203
  rw [Nat.testBit_and, dot_eq, ← Nat.add_zero (2^203 * (2^49 - 1)),
    ← Nat.add_zero (2^203 * (Y / 2^203 % 2^49)),
    Nat.testBit_two_pow_mul_add _ h0, Nat.testBit_two_pow_mul_add _ h0]
  simp only [Nat.testBit_two_pow_sub_one, Nat.testBit_mod_two_pow, Nat.testBit_div_two_pow, Nat.zero_testBit]
  by_cases a : i < 203
  · simp [a]
  · simp only [a, if_false]
    have e : i - 203 + 203 = i := by omega
    rw [e]
    by_cases b : i - 203 < 49 <;> simp [b]

theorem dotHi (a0 a1 z0 z1 : Nat → Nat) (ha0 : ∀ i, i < 4 → a0 i < q) (ha1 : ∀ i, i < 4 → a1 i < q)
    (hz0 : ∀ i, i < 4 → z0 i < q) (hz1 : ∀ i, i < 4 → z1 i < q) :
    wand DOT (wadd (wmul (2^56 * kron4 z1) (1 * kronA4 a1)) (wmul (2^56 * kron4 z0) (1 * kronA4 a0))) =
      2^203 * (dot4 a1 z1 + dot4 a0 z0) := by
  obtain ⟨L1, H1, e1, l1, d1⟩ := kron_split a1 z1 ha1 hz1
  obtain ⟨L0, H0, e0, l0, d0⟩ := kron_split a0 z0 ha0 hz0
  have m1 : 2^56 * kron4 z1 * (1 * kronA4 a1) = 2^56 * L1 + 2^203 * dot4 a1 z1 + 2^252 * H1 := by
    rw [Nat.one_mul, Nat.mul_assoc, Nat.mul_comm (kron4 z1), e1]
    omega
  have m0 : 2^56 * kron4 z0 * (1 * kronA4 a0) = 2^56 * L0 + 2^203 * dot4 a0 z0 + 2^252 * H0 := by
    rw [Nat.one_mul, Nat.mul_assoc, Nat.mul_comm (kron4 z0), e0]
    omega
  unfold wand wadd wmul W
  rw [Nat.and_comm, and_dot, m1, m0]
  generalize dot4 a1 z1 = x1 at *
  generalize dot4 a0 z0 = x0 at *
  congr 1
  omega


def limA (k : Nat) : Nat := k % 2^192
def limC (k : Nat) : Nat := k / 2^192
/-- Weight of the high lane (at bit 203) in the residue. -/
def hiW (k : Nat) : Nat := 2^11 * limA k + 2^203 * limC k

def limOK (k : Nat) : Bool := decide (limA k < 2^23) && decide (limC k < 2^23)

/-- Table checks of quartet n. -/
def constOK (n : Nat) : Bool :=
  let s0 := sscale n 0
  let s1 := sscale n 2
  let k := kq n
  decide (sscale n 1 = s0) && decide (sscale n 3 = s1) &&
  limOK k.1 && limOK k.2.1 && limOK k.2.2 &&
  decide (s0 * limC k.1 % q = 1) && decide (s1 * hiW k.1 % q = 1) &&
  decide (s0 * limC k.2.1 % q = tw2 n % q) && decide (s1 * hiW k.2.1 % q = (q - tw2 n % q) % q) &&
  decide (s0 * limC FIXED % q = tw0 n % q) && decide (s1 * hiW FIXED % q = tw1 n % q) &&
  decide (s0 * limC k.2.2 % q = tw0 n * tw2 n % q) &&
  decide (s1 * hiW k.2.2 % q = (q - tw1 n * tw2 n % q) % q)

set_option maxRecDepth 100000 in
theorem constOK_all : ∀ n, n < 64 → constOK n = true := by decide +kernel

theorem fixedOK : limOK FIXED = true := by decide

theorem aQ_lt (n : Nat) (A : Nat → Nat → Nat) (t : Nat → Nat) (r g j : Nat) : aQ n A t r g j < q :=
  Nat.mod_lt _ (by decide)
theorem zS_lt (n : Nat) (x : Nat → Nat → Nat) (r g j : Nat) : zS n x r g j < q := Nat.mod_lt _ (by decide)

/-- A lane of a pair word: the dot products of both groups. -/
def laneQ (n : Nat) (A : Nat → Nat → Nat) (t : Nat → Nat) (x : Nat → Nat → Nat) (r : Nat) : Nat :=
  dot4 (aQ n A t r 1) (zS n x r 1) + dot4 (aQ n A t r 0) (zS n x r 0)

theorem dot4_lt (a z : Nat → Nat) (ha : ∀ i, i < 4 → a i < q) (hz : ∀ i, i < 4 → z i < q) :
    dot4 a z ≤ 4 * (8380416*8380416) := by
  obtain ⟨_, _, _, _, h⟩ := kron_split a z ha hz
  exact h

theorem laneQ_lt (n : Nat) (A : Nat → Nat → Nat) (t : Nat → Nat) (x : Nat → Nat → Nat) (r : Nat) :
    laneQ n A t x r ≤ 8 * (8380416 * 8380416) := by
  have h1 := dot4_lt (aQ n A t r 1) (zS n x r 1) (fun i _ => aQ_lt n A t r 1 i) (fun i _ => zS_lt n x r 1 i)
  have h0 := dot4_lt (aQ n A t r 0) (zS n x r 0) (fun i _ => aQ_lt n A t r 0 i) (fun i _ => zS_lt n x r 0 i)
  unfold laneQ; omega

/-- A pair word: the low lane at bit 0, the high one at bit 203. -/
theorem pairQ (n : Nat) (A : Nat → Nat → Nat) (t : Nat → Nat) (x : Nat → Nat → Nat) (odd : Nat) (hodd : odd < 2) :
    pairW DOT (slabA n A t odd) (slabA n A t (odd+2)) (fun g => 2^56 * kron4 (zS n x odd g))
      (fun g => 2^56 * kron4 (zS n x (odd+2) g)) =
      laneQ n A t x odd + 2^203 * laneQ n A t x (odd+2) := by
  have eA (g : Nat) : slabA n A t odd g = 2^4 * kronA4 (aQ n A t odd g) := by unfold slabA; rw [if_pos hodd]
  have eB (g : Nat) : slabA n A t (odd+2) g = 1 * kronA4 (aQ n A t (odd+2) g) := by
    unfold slabA; rw [if_neg (by omega)]
  unfold pairW
  rw [eA 0, eA 1, eB 0, eB 1,
    dotLo _ _ _ _ (fun i _ => aQ_lt n A t odd 0 i) (fun i _ => aQ_lt n A t odd 1 i)
      (fun i _ => zS_lt n x odd 0 i) (fun i _ => zS_lt n x odd 1 i),
    dotHi _ _ _ _ (fun i _ => aQ_lt n A t (odd+2) 0 i) (fun i _ => aQ_lt n A t (odd+2) 1 i)
      (fun i _ => zS_lt n x (odd+2) 0 i) (fun i _ => zS_lt n x (odd+2) 1 i)]
  have l0 := laneQ_lt n A t x odd
  have l2 := laneQ_lt n A t x (odd+2)
  unfold laneQ at *
  generalize dot4 (aQ n A t odd 1) (zS n x odd 1) + dot4 (aQ n A t odd 0) (zS n x odd 0) = d0 at *
  generalize dot4 (aQ n A t (odd+2) 1) (zS n x (odd+2) 1) + dot4 (aQ n A t (odd+2) 0) (zS n x (odd+2) 0) = d2 at *
  unfold wadd W
  omega

theorem sumS (x0 x1 x2 x3 : Nat) (b0 : x0 ≤ 8 * (8380416 * 8380416))
    (b1 : x1 ≤ 8 * (8380416 * 8380416)) (b2 : x2 ≤ 8 * (8380416 * 8380416))
    (b3 : x3 ≤ 8 * (8380416 * 8380416)) :
    wadd (x0 + 2^203*x2) (x1 + 2^203*x3) = (x0 + x1) + 2^203*(x2 + x3) := by
  unfold wadd W; omega

theorem diffD (x0 x1 x2 x3 : Nat) (b0 : x0 ≤ 8 * (8380416 * 8380416))
    (b1 : x1 ≤ 8 * (8380416 * 8380416)) (b2 : x2 ≤ 8 * (8380416 * 8380416))
    (b3 : x3 ≤ 8 * (8380416 * 8380416)) :
    wsub (wadd BIAS (x0 + 2^203*x2)) (x1 + 2^203*x3) =
      (x0 + q*2^26 - x1) + 2^203*(x2 + q*2^26 - x3) := by
  rw [bias_eq]; unfold wsub wadd W q; omega

section
local notation (name := l5s87Q) "Q" => (q : Int)

/-- One output: the residue above bit 192 of MULMOD(k, X, q·2^192). -/
theorem outM (k xl xh s0 s1 : Nat) (l h α β : Int)
    (ha : limA k < 2^23) (hxl : xl < 2^51)
    (hLc : (xl : Int) % Q = ((s0 : Int) * l) % Q) (hHc : (xh : Int) % Q = ((s1 : Int) * h) % Q)
    (hα : ((s0 * limC k : Nat) : Int) % Q = α % Q)
    (hβ : ((s1 * hiW k : Nat) : Int) % Q = β % Q) :
    wmulmod k (xl + 2^203 * xh) MODQ / 2^192 = res (l*α + h*β) := by
  have hk : k = limA k + 2^192 * limC k := by unfold limA limC; omega
  unfold hiW at hβ
  generalize limA k = a at *
  generalize limC k = c at *
  subst hk
  have b1 := Nat.mul_lt_mul_of_lt_of_lt ha hxl
  have split : (a + 2^192 * c) * (xl + 2^203 * xh) =
      a * xl + 2^192 * (c * xl + (2^11 * a + 2^203 * c) * xh) := by
    simp only [Nat.add_mul, Nat.mul_add]
    have e1 : 2^192 * c * (2^203 * xh) = 2^192 * (2^203 * c * xh) := by ac_rfl
    have e2 : a * (2^203 * xh) = 2^192 * (2^11 * a * xh) := by
      rw [show (2:Nat)^203 = 2^192 * 2^11 by decide]; ac_rfl
    have e3 : 2^192 * c * xl = 2^192 * (c * xl) := by ac_rfl
    rw [e1, e2, e3]; omega
  unfold wmulmod
  rw [if_neg (by decide), modQ_eq, split, split_mod _ _ _ (by omega),
    Nat.add_mul_div_left _ _ (Nat.two_pow_pos 192), Nat.div_eq_of_lt (by omega), Nat.zero_add]
  show (c * xl + (2^11 * a + 2^203 * c) * xh) % q = _
  unfold res
  apply nat_res
  simp only [Int.natCast_add, Int.natCast_mul]
  have e : ((c : Int) * (xl : Int) + ((2^11 : Nat) * (a : Int) + ((2^203 : Nat) : Int) * (c : Int)) * (xh : Int)) =
      (xl : Int) * (c : Int) + (xh : Int) * ((2^11 : Nat) * (a : Int) + ((2^203 : Nat) : Int) * (c : Int)) := by
    ac_rfl
  rw [e]
  exact add_cong (scale_cong hLc (by simpa [Int.natCast_mul] using hα))
    (scale_cong hHc (by simpa [Int.natCast_mul, Int.natCast_add] using hβ))

/-- The seven-term dot product of row entries and responses. -/
def dot7 (a z : Nat → Nat) : Nat :=
  a 0 * z 0 + a 1 * z 1 + a 2 * z 2 + a 3 * z 3 + a 4 * z 4 + a 5 * z 5 + a 6 * z 6

/-- A lane is the pair scale times A·z - t1·c on the unscaled inputs (x r 7: the challenge). -/
theorem laneQ_cong (n : Nat) (A : Nat → Nat → Nat) (t : Nat → Nat) (x : Nat → Nat → Nat)
    (r : Nat) (v : Int) (hv : v % Q = ((dot7 (A r) (x r) : Nat) - (t r : Int) * x r 7) % Q) :
    ((laneQ n A t x r : Nat) : Int) % Q = ((sscale n r : Int) * v) % Q := by
  have hterm (g j : Nat) (hj : j < 4) : (aQ n A t r g j * zS n x r g j) % q =
      (phi (4*n + r) * scq (4*n + r) * (colv A t r (4*g + j) * x r (4*g + j))) % q := by
    unfold aQ zS
    rw [Nat.mod_mul_mod, Slab.termQ _ _ _ _ _ (lanesOK j hj)]
    congr 1; ac_rfl
  have e3 : laneQ n A t x r % q = (phi (4*n + r) * scq (4*n + r) *
      (colv A t r 4 * x r 4 + colv A t r 5 * x r 5 + colv A t r 6 * x r 6 + colv A t r 7 * x r 7 +
       (colv A t r 0 * x r 0 + colv A t r 1 * x r 1 + colv A t r 2 * x r 2 + colv A t r 3 * x r 3))) % q := by
    unfold laneQ dot4
    have h := nadd_cong _ _ _ _
      (nadd_cong _ _ _ _ (nadd_cong _ _ _ _ (nadd_cong _ _ _ _
        (hterm 1 0 (by decide)) (hterm 1 1 (by decide))) (hterm 1 2 (by decide))) (hterm 1 3 (by decide)))
      (nadd_cong _ _ _ _ (nadd_cong _ _ _ _ (nadd_cong _ _ _ _
        (hterm 0 0 (by decide)) (hterm 0 1 (by decide))) (hterm 0 2 (by decide))) (hterm 0 3 (by decide)))
    rw [h]
    congr 1
    simp only [Nat.mul_add, Nat.mul_zero, Nat.zero_add]
  have ecol : colv A t r 4 * x r 4 + colv A t r 5 * x r 5 + colv A t r 6 * x r 6 + colv A t r 7 * x r 7 +
       (colv A t r 0 * x r 0 + colv A t r 1 * x r 1 + colv A t r 2 * x r 2 + colv A t r 3 * x r 3) =
      dot7 (A r) (x r) + (q - t r % q) * x r 7 := by
    unfold colv dot7
    simp only [show (0:Nat) < 7 by decide, show (1:Nat) < 7 by decide, show (2:Nat) < 7 by decide,
      show (3:Nat) < 7 by decide, show (4:Nat) < 7 by decide, show (5:Nat) < 7 by decide,
      show (6:Nat) < 7 by decide, show ¬ (7:Nat) < 7 by decide, if_true, if_false]
    omega
  rw [ecol] at e3
  have h3 : ((laneQ n A t x r : Nat) : Int) % Q =
      ((phi (4*n + r) * scq (4*n + r) * (dot7 (A r) (x r) + (q - t r % q) * x r 7) : Nat) : Int) % Q := by
    rw [← Int.natCast_emod, ← Int.natCast_emod, e3]
  rw [h3]
  have k1 : ((q - t r % q : Nat) : Int) % Q = (-(t r : Int)) % Q := by
    have ht : t r % q ≤ q := Nat.le_of_lt (Nat.mod_lt _ (by decide))
    rw [Int.natCast_sub ht, Int.natCast_emod]
    have e : (q : Int) - (t r : Int) % (q : Int) = -(t r : Int) + (q : Int) * (1 + (t r : Int) / (q : Int)) := by
      rw [Int.emod_def]; unfold q; omega
    rw [e, Int.add_mul_emod_self_left]
  have hcol : ((dot7 (A r) (x r) + (q - t r % q) * x r 7 : Nat) : Int) % Q =
      ((dot7 (A r) (x r) : Nat) - (t r : Int) * x r 7) % Q := by
    rw [Int.natCast_add, Int.natCast_mul, Int.sub_eq_add_neg, ← Int.neg_mul]
    exact add_cong rfl (mul_cong k1 rfl)
  have h5 : ((phi (4*n + r) * scq (4*n + r) * (dot7 (A r) (x r) + (q - t r % q) * x r 7) : Nat) : Int) =
      ((phi (4*n + r) * scq (4*n + r) : Nat) : Int) *
        ((dot7 (A r) (x r) + (q - t r % q) * x r 7 : Nat) : Int) := by
    simp only [Int.natCast_mul]
  rw [h5, mul_cong rfl hcol, ← mul_cong rfl hv]
  refine mul_cong ?_ rfl
  unfold sscale
  rw [Int.natCast_emod, Int.emod_emod_of_dvd _ (Int.dvd_refl _), Nat.mul_comm]

private theorem ring1 (a b c d w : Int) : (a + b) * w + (c + d) * -w = ((a + b) - (c + d)) * w := by
  simp only [Int.sub_mul, Int.mul_neg, Int.sub_eq_add_neg, Int.add_mul, Int.neg_mul]

private theorem ring3 (a b w0 w1 w2 : Int) :
    a * (w0 * w2) + b * -(w1 * w2) = (a * w0 - b * w1) * w2 := by
  simp only [Int.sub_mul, Int.mul_neg, Int.sub_eq_add_neg, Int.add_mul, Int.neg_mul, Int.mul_assoc]

/-- Main slab theorem: one row of an 87 key contract, on the Z words left by
    the two terminal calls (loaded seven bytes late), returns the canonical residues of the two lazy inverse
    layers of Noble's schedule on v r = A·z - t1·c (coefficient 4n + r). -/
theorem slab_eq (n : Nat) (hn : n < 64) (A : Nat → Nat → Nat) (t : Nat → Nat)
    (x : Nat → Nat → Nat) (v : Nat → Int)
    (hv : ∀ r, r < 4 → v r % Q = ((dot7 (A r) (x r) : Nat) - (t r : Int) * x r 7) % Q) :
    rowVals (kq n) (slabA n A t) (fun r g => 2^56 * kron4 (zS n x r g)) =
      (res (y0 v), res (y1 n v), res (y2 n v), res (y3 n v)) := by
  have hc := constOK_all n hn
  simp only [constOK, limOK, Bool.and_eq_true, decide_eq_true_eq, and_assoc] at hc
  obtain ⟨s1e, s3e, a0a, a0c, a2a, a2c, a3a, a3c, c0a, c0b, c2a, c2b, c1a, c1b, c3a, c3b⟩ := hc
  have hf := fixedOK
  simp only [limOK, Bool.and_eq_true, decide_eq_true_eq] at hf
  obtain ⟨f1a, f1c⟩ := hf
  have X0 := laneQ_cong n A t x 0 (v 0) (hv 0 (by decide))
  have X1 := laneQ_cong n A t x 1 (v 1) (hv 1 (by decide))
  have X2 := laneQ_cong n A t x 2 (v 2) (hv 2 (by decide))
  have X3 := laneQ_cong n A t x 3 (v 3) (hv 3 (by decide))
  rw [s1e] at X1; rw [s3e] at X3
  have b0 := laneQ_lt n A t x 0; have b1 := laneQ_lt n A t x 1
  have b2 := laneQ_lt n A t x 2; have b3 := laneQ_lt n A t x 3
  have p1 := pairQ n A t x 1 (by decide)
  have p0 := pairQ n A t x 0 (by decide)
  simp only [Nat.reduceAdd, Nat.zero_add] at p1 p0
  unfold rowVals rowWide
  simp only []
  rw [p1, p0]
  generalize laneQ n A t x 0 = x0 at *
  generalize laneQ n A t x 1 = x1 at *
  generalize laneQ n A t x 2 = x2 at *
  generalize laneQ n A t x 3 = x3 at *
  rw [sumS x0 x1 x2 x3 b0 b1 b2 b3, diffD x0 x1 x2 x3 b0 b1 b2 b3]
  have sum (a b : Nat) (s : Nat) (va vb : Int) (ha : (a : Int) % Q = ((s : Int) * va) % Q)
      (hb : (b : Int) % Q = ((s : Int) * vb) % Q) :
      ((a + b : Nat) : Int) % Q = ((s : Int) * (va + vb)) % Q := by
    rw [Int.natCast_add, add_cong ha hb, Int.mul_add]
  have diff (a b : Nat) (s : Nat) (va vb : Int) (hab : b ≤ a + q*2^26)
      (ha : (a : Int) % Q = ((s : Int) * va) % Q)
      (hb : (b : Int) % Q = ((s : Int) * vb) % Q) :
      ((a + q*2^26 - b : Nat) : Int) % Q = ((s : Int) * (va - vb)) % Q := by
    have e : ((a + q*2^26 - b : Nat) : Int) = ((a : Int) - b) + Q * 2^26 := by
      unfold q at *; omega
    rw [e, Int.add_mul_emod_self_left, sub_cong ha hb, Int.mul_sub]
  have hL := sum x0 x1 _ _ _ X0 X1
  have hH := sum x2 x3 _ _ _ X2 X3
  have hL' := diff x0 x1 _ _ _ (by unfold q; omega) X0 X1
  have hH' := diff x2 x3 _ _ _ (by unfold q; omega) X2 X3
  have l1 : x0 + x1 < 2^51 := by omega
  have l3 : x0 + q*2^26 - x1 < 2^51 := by unfold q; omega
  have o0 := outM _ _ _ _ _ _ _ (1 : Int) (1 : Int) a0a l1 hL hH (lit_cong c0a) (lit_cong c0b)
  have o2 := outM _ _ _ _ _ _ _ ((tw2 n : Nat) : Int) (-((tw2 n : Nat) : Int)) a2a l1 hL hH
    (lit_cong' c2a) (neg_mod_cong c2b)
  have o1 := outM _ _ _ _ _ _ _ ((tw0 n : Nat) : Int) ((tw1 n : Nat) : Int) f1a l3 hL' hH'
    (lit_cong' c1a) (lit_cong' c1b)
  have o3 := outM _ _ _ _ _ _ _ (((tw0 n : Nat) : Int) * ((tw2 n : Nat) : Int))
    (-(((tw1 n : Nat) : Int) * ((tw2 n : Nat) : Int))) a3a l3 hL' hH'
    (by rw [lit_cong' c3a, Int.natCast_mul]) (by rw [neg_mod_cong c3b, Int.natCast_mul])
  rw [o0, o2, o1, o3]
  unfold y0 y1 y2 y3 e0 e1 e2 e3
  rw [ring1, ring3]
  simp only [Int.mul_one]

end

end MLDSA.KS.S87
