/- SPDX-License-Identifier: MIT
   Arithmetic of one row of an ML-DSA-44 key contract (slab 1.4.0).

   A Z word of the 44 terminal holds five lanes at a pitch of 49 bits: the
   four responses and the challenge, lane j scaled by 2^j·phi. The key
   constant of (row, coefficient) packs the four matrix entries and -t1 at a
   pitch of 49 bits, scaled by `scq` and by 2^-j, so one product gives the
   whole dot product A·z - t1·c in its lane at bit 196 (`Slab.dotLo`,
   `Slab.dotHi`). A pair word is the low dot product plus 2^201 times the
   high one, with no cross term. An output is MULMOD(k, X, q·2^192) with
   k = ka + kc·2^192: the residue above bit 192 is
   (kc·lo + (2^9·ka + 2^201·kc)·hi) mod q (`outM`). `constOK` checks, for
   the 64 quartets, the multipliers and pair scales against the inverse
   twiddles of `quartet_eq`, so `slab_eq` gives the canonical residues of
   the two lazy inverse layers of Noble's schedule. -/
import MLDSA.KS.Q.SlabArith
import L5.Slab44

set_option autoImplicit false

namespace MLDSA.KS.S44
open MLDSA MLDSA.KS MLDSA.KS.Evm
open MLDSA.KS.QTerm (phi gainZ split_mod nadd_cong nmul_cong)
open MLDSA.KS.Slab (MODQ DOTQ modQ_eq kron49 dotLo dotHi lanesQ lanesOK)

def kq (n : Nat) : Nat × Nat × Nat := kTab.getD n (0, 0, 0)
/-- Factor of the key constants of coefficient k: the pair scale divided by phi k. -/
def scq (k : Nat) : Nat := scTab.getD k 0
/-- Pair scale of coefficient r of quartet n. -/
def sscale (n r : Nat) : Nat := scq (4*n + r) * phi (4*n + r) % q

/-- Column value j of coefficient r: the matrix entries, then -t1. -/
def colv (A : Nat → Nat → Nat) (t : Nat → Nat) (r j : Nat) : Nat := if j < 4 then A r j else q - t r % q

/-- Field j of the key constant of coefficient r. -/
def aQ (n : Nat) (A : Nat → Nat → Nat) (t : Nat → Nat) (r : Nat) : Nat → Nat :=
  fun j => colv A t r j * scq (4*n + r) * lanesQ j % q

/-- Key word of coefficient r: shifted by 11 for the low lane of a pair, by 5 for the high one. -/
def slabA (n : Nat) (A : Nat → Nat → Nat) (t : Nat → Nat) (r : Nat) : Nat :=
  (if r < 2 then 2^11 else 2^5) * kronA (aQ n A t r)

/-- Lane j of the Z word of coefficient r as the terminal leaves it (x r 4: the challenge). -/
def zS (n : Nat) (x : Nat → Nat → Nat) (r : Nat) : Nat → Nat :=
  fun j => gainZ j * (phi (4*n + r) * x r j) % q

def limA (k : Nat) : Nat := k % 2^192
def limC (k : Nat) : Nat := k / 2^192
/-- Weight of the high lane (at bit 201) in the residue. -/
def hiW (k : Nat) : Nat := 2^9 * limA k + 2^201 * limC k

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

theorem lanes_eq : lanesTab = Slab.lanesTabQ := by decide

theorem lanesOK' : ∀ j, j < 5 → lanesQ j * gainZ j % q = 1 := lanesOK

theorem colv_lt (A : Nat → Nat → Nat) (t : Nat → Nat) (r j : Nat) (hA : A r j < q) : colv A t r j ≤ q := by
  unfold colv; split <;> omega

theorem aQ_lt (n : Nat) (A : Nat → Nat → Nat) (t : Nat → Nat) (r j : Nat) : aQ n A t r j < q :=
  Nat.mod_lt _ (by decide)
theorem zS_lt (n : Nat) (x : Nat → Nat → Nat) (r j : Nat) : zS n x r j < q := Nat.mod_lt _ (by decide)

/-- A lane of a pair word: the dot product of the key constant and the Z word. -/
def laneQ (n : Nat) (A : Nat → Nat → Nat) (t : Nat → Nat) (x : Nat → Nat → Nat) (r : Nat) : Nat :=
  dot5 (aQ n A t r) (zS n x r)

theorem laneQ_lt (n : Nat) (A : Nat → Nat → Nat) (t : Nat → Nat) (x : Nat → Nat → Nat) (r : Nat) :
    laneQ n A t x r ≤ 5 * (8380416 * 8380416) :=
  dot5_lt _ _ (fun i _ => aQ_lt n A t r i) (fun i _ => zS_lt n x r i)

/-- A pair word: the low lane at bit 0, the high one at bit 201. -/
theorem pairQ (n : Nat) (A : Nat → Nat → Nat) (t : Nat → Nat) (x : Nat → Nat → Nat) (odd : Nat) (hodd : odd < 2) :
    pairW DOTQ (slabA n A t odd) (slabA n A t (odd+2)) (kron49 (zS n x odd)) (kron49 (zS n x (odd+2))) =
      laneQ n A t x odd + 2^201 * laneQ n A t x (odd+2) := by
  have eA : slabA n A t odd = 2^11 * kronA (aQ n A t odd) := by unfold slabA; rw [if_pos hodd]
  have eB : slabA n A t (odd+2) = 2^5 * kronA (aQ n A t (odd+2)) := by unfold slabA; rw [if_neg (by omega)]
  unfold pairW
  rw [eA, eB, dotLo _ _ (fun i _ => aQ_lt n A t odd i) (fun i _ => zS_lt n x odd i),
    dotHi _ _ (fun i _ => aQ_lt n A t (odd+2) i) (fun i _ => zS_lt n x (odd+2) i)]
  have l0 := laneQ_lt n A t x odd
  have l2 := laneQ_lt n A t x (odd+2)
  unfold laneQ at *
  generalize dot5 (aQ n A t odd) (zS n x odd) = d0 at *
  generalize dot5 (aQ n A t (odd+2)) (zS n x (odd+2)) = d2 at *
  unfold wadd W
  omega

theorem sumS (x0 x1 x2 x3 : Nat) (b0 : x0 ≤ 5 * (8380416 * 8380416))
    (b1 : x1 ≤ 5 * (8380416 * 8380416)) (b2 : x2 ≤ 5 * (8380416 * 8380416))
    (b3 : x3 ≤ 5 * (8380416 * 8380416)) :
    wadd (x0 + 2^201*x2) (x1 + 2^201*x3) = (x0 + x1) + 2^201*(x2 + x3) := by
  unfold wadd W; omega

theorem diffD (x0 x1 x2 x3 : Nat) (b0 : x0 ≤ 5 * (8380416 * 8380416))
    (b1 : x1 ≤ 5 * (8380416 * 8380416)) (b2 : x2 ≤ 5 * (8380416 * 8380416))
    (b3 : x3 ≤ 5 * (8380416 * 8380416)) :
    wsub (wadd BIAS (x0 + 2^201*x2)) (x1 + 2^201*x3) =
      (x0 + q*2^26 - x1) + 2^201*(x2 + q*2^26 - x3) := by
  rw [bias_eq]; unfold wsub wadd W q; omega

section
local notation (name := l5s44Q) "Q" => (q : Int)

/-- One output: the residue above bit 192 of MULMOD(k, X, q·2^192). -/
theorem outM (k xl xh s0 s1 : Nat) (l h α β : Int)
    (ha : limA k < 2^23) (hxl : xl < 2^51)
    (hLc : (xl : Int) % Q = ((s0 : Int) * l) % Q) (hHc : (xh : Int) % Q = ((s1 : Int) * h) % Q)
    (hα : ((s0 * limC k : Nat) : Int) % Q = α % Q)
    (hβ : ((s1 * hiW k : Nat) : Int) % Q = β % Q) :
    wmulmod k (xl + 2^201 * xh) MODQ / 2^192 = res (l*α + h*β) := by
  have hk : k = limA k + 2^192 * limC k := by unfold limA limC; omega
  unfold hiW at hβ
  generalize limA k = a at *
  generalize limC k = c at *
  subst hk
  have b1 := Nat.mul_lt_mul_of_lt_of_lt ha hxl
  have split : (a + 2^192 * c) * (xl + 2^201 * xh) =
      a * xl + 2^192 * (c * xl + (2^9 * a + 2^201 * c) * xh) := by
    simp only [Nat.add_mul, Nat.mul_add]
    have e1 : 2^192 * c * (2^201 * xh) = 2^192 * (2^201 * c * xh) := by ac_rfl
    have e2 : a * (2^201 * xh) = 2^192 * (2^9 * a * xh) := by
      rw [show (2:Nat)^201 = 2^192 * 2^9 by decide]; ac_rfl
    have e3 : 2^192 * c * xl = 2^192 * (c * xl) := by ac_rfl
    rw [e1, e2, e3]; omega
  unfold wmulmod
  rw [if_neg (by decide), modQ_eq, split, split_mod _ _ _ (by omega),
    Nat.add_mul_div_left _ _ (Nat.two_pow_pos 192), Nat.div_eq_of_lt (by omega), Nat.zero_add]
  show (c * xl + (2^9 * a + 2^201 * c) * xh) % q = _
  unfold res
  apply nat_res
  simp only [Int.natCast_add, Int.natCast_mul]
  have e : ((c : Int) * (xl : Int) + ((2^9 : Nat) * (a : Int) + ((2^201 : Nat) : Int) * (c : Int)) * (xh : Int)) =
      (xl : Int) * (c : Int) + (xh : Int) * ((2^9 : Nat) * (a : Int) + ((2^201 : Nat) : Int) * (c : Int)) := by
    ac_rfl
  rw [e]
  exact add_cong (scale_cong hLc (by simpa [Int.natCast_mul] using hα))
    (scale_cong hHc (by simpa [Int.natCast_mul, Int.natCast_add] using hβ))

/-- The four-term dot product of row entries and responses. -/
def dot4 (a z : Nat → Nat) : Nat := a 0 * z 0 + a 1 * z 1 + a 2 * z 2 + a 3 * z 3

/-- A lane is the pair scale times A·z - t1·c on the unscaled inputs. -/
theorem laneQ_cong (n : Nat) (A : Nat → Nat → Nat) (t : Nat → Nat) (x : Nat → Nat → Nat)
    (r : Nat) (v : Int) (hv : v % Q = ((dot4 (A r) (x r) : Nat) - (t r : Int) * x r 4) % Q) :
    ((laneQ n A t x r : Nat) : Int) % Q = ((sscale n r : Int) * v) % Q := by
  have hterm (j : Nat) (hj : j < 5) : (aQ n A t r j * zS n x r j) % q =
      (phi (4*n + r) * scq (4*n + r) * (colv A t r j * x r j)) % q := by
    unfold aQ zS
    rw [Nat.mod_mul_mod, Slab.termQ _ _ _ _ _ (lanesOK j hj)]
    congr 1; ac_rfl
  have e3 : laneQ n A t x r % q = (phi (4*n + r) * scq (4*n + r) * dot5 (colv A t r) (x r)) % q := by
    unfold laneQ
    have h := nadd_cong _ _ _ _ (nadd_cong _ _ _ _ (nadd_cong _ _ _ _ (nadd_cong _ _ _ _
      (hterm 0 (by decide)) (hterm 1 (by decide))) (hterm 2 (by decide))) (hterm 3 (by decide)))
      (hterm 4 (by decide))
    unfold dot5 at h ⊢
    rw [h]
    congr 1
    simp only [Nat.mul_add]
  have h3 : ((laneQ n A t x r : Nat) : Int) % Q =
      ((phi (4*n + r) * scq (4*n + r) * dot5 (colv A t r) (x r) : Nat) : Int) % Q := by
    rw [← Int.natCast_emod, ← Int.natCast_emod, e3]
  rw [h3]
  -- the column of -t1
  have ecol : dot5 (colv A t r) (x r) = dot4 (A r) (x r) + (q - t r % q) * x r 4 := by
    unfold dot5 dot4 colv
    simp only [show (0:Nat) < 4 by decide, show (1:Nat) < 4 by decide, show (2:Nat) < 4 by decide,
      show (3:Nat) < 4 by decide, show ¬ (4:Nat) < 4 by decide, if_true, if_false]
  have k1 : ((q - t r % q : Nat) : Int) % Q = (-(t r : Int)) % Q := by
    have ht : t r % q ≤ q := Nat.le_of_lt (Nat.mod_lt _ (by decide))
    rw [Int.natCast_sub ht, Int.natCast_emod]
    have e : (q : Int) - (t r : Int) % (q : Int) = -(t r : Int) + (q : Int) * (1 + (t r : Int) / (q : Int)) := by
      rw [Int.emod_def]; unfold q; omega
    rw [e, Int.add_mul_emod_self_left]
  have hcol : ((dot5 (colv A t r) (x r) : Nat) : Int) % Q = ((dot4 (A r) (x r) : Nat) - (t r : Int) * x r 4) % Q := by
    rw [ecol, Int.natCast_add, Int.natCast_mul, Int.sub_eq_add_neg, ← Int.neg_mul]
    exact add_cong rfl (mul_cong k1 rfl)
  have h5 : ((phi (4*n + r) * scq (4*n + r) * dot5 (colv A t r) (x r) : Nat) : Int) =
      ((phi (4*n + r) * scq (4*n + r) : Nat) : Int) * ((dot5 (colv A t r) (x r) : Nat) : Int) := by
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

/-- Main slab theorem: one row of a 44 key contract, on the Z words left by
    the terminal, returns the canonical residues of the two lazy inverse
    layers of Noble's schedule on v r = A·z - t1·c (coefficient 4n + r). -/
theorem slab_eq (n : Nat) (hn : n < 64) (A : Nat → Nat → Nat) (t : Nat → Nat)
    (x : Nat → Nat → Nat) (v : Nat → Int)
    (hv : ∀ r, r < 4 → v r % Q = ((dot4 (A r) (x r) : Nat) - (t r : Int) * x r 4) % Q) :
    rowVals (kq n) (slabA n A t) (fun r => kron49 (zS n x r)) =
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

end MLDSA.KS.S44
