/- SPDX-License-Identifier: MIT
   Arithmetic of one slab row (bench/key-specific/slab, slab 1.3.0).

   A pair word holds three parts: the low lane at bit 0, the cross terms of
   the challenge product (a multiple of 2^81 below 2^168) and the high lane
   at bit 201. An output is MULMOD(k, X, q·2^192) for X the sum or the
   biased difference of the two pair words and k = ka + kb·2^112 + kc·2^192
   with kb + kc·2^80 = 0 mod q: the products below 2^192 stay there, the
   others are multiples of 2^192, and the cross terms get the weight zero.
   The residue above bit 192 is (kc·lo + 2^9·ka·hi) mod q.

   The terminal leaves 2^j·phi times response j and phi times the challenge
   in its records; the key constants carry the inverse factors. `slab_eq`
   shows that `rowVals` returns the canonical residues of the two lazy
   inverse layers, the values of `quartet_eq`, for every key and every
   canonical input. -/
import MLDSA.KS.Quartet
import MLDSA.KS.Q.SlabCode
import MLDSA.KS.Q.SlabTables
import MLDSA.KS.Q.TermSpec

namespace MLDSA.KS.Slab
open MLDSA MLDSA.KS
open MLDSA.KS.QTerm (phi gainZ split_mod nadd_cong nmul_cong)

def kq (n : Nat) : Nat × Nat × Nat := kTabQ.getD n (0, 0, 0)
/-- Factor of the key constants of coefficient k: the pair scale divided by phi k. -/
def scq (k : Nat) : Nat := scTabQ.getD k 0
/-- Factor 2^-j of lane j of a matrix constant. -/
def lanesQ (j : Nat) : Nat := lanesTabQ.getD j 0
/-- Pair scale of coefficient r of quartet n. -/
def sscale (n r : Nat) : Nat := scq (4*n + r) * phi (4*n + r) % q

/-- Field j of the matrix constant of coefficient r. -/
def aQ (n : Nat) (A : Nat → Nat → Nat) (r : Nat) : Nat → Nat :=
  fun col => A r col * scq (4*n + r) * lanesQ col % q

/-- Matrix word of coefficient r: the scaled column values packed at a pitch
    of 49 bits, shifted by 11 for the low lane of a pair and by 5 for the high one. -/
def slabA (n : Nat) (A : Nat → Nat → Nat) (r : Nat) : Nat :=
  (if r < 2 then 2^11 else 2^5) * kronA (aQ n A r)

def tneg (n : Nat) (t : Nat → Nat) (r : Nat) : Nat := (q - t r % q) * scq (4*n + r) % q

/-- The two negated scaled t1 coefficients at bits 0 and 81. -/
def slabT (n : Nat) (t : Nat → Nat) (odd : Nat) : Nat := tneg n t odd + 2^81 * tneg n t (odd+2)

/-- Packed response word of the slab layout: column j at bit 49(4 - j). -/
def kron49 (f : Nat → Nat) : Nat := f 4 + 2^49 * f 3 + 2^98 * f 2 + 2^147 * f 1 + 2^196 * f 0

/-- Response columns of coefficient r as the terminal leaves them. -/
def zScaled (n : Nat) (z : Nat → Nat → Nat) (r : Nat) : Nat → Nat :=
  fun j => gainZ j * (phi (4*n + r) * z r j) % q

/-- Challenge coefficient r as the terminal leaves it. -/
def cScaled (n : Nat) (c : Nat → Nat) (r : Nat) : Nat := phi (4*n + r) * c r % q

/-- Challenge pair word: c[odd] at bit 0, c[odd+2] at bit 120. -/
def pairC (c : Nat → Nat) (odd : Nat) : Nat := c odd + 2^120 * c (odd+2)

/-! Limbs of the multipliers. -/
def limA (k : Nat) : Nat := k % 2^112
def limB (k : Nat) : Nat := k / 2^112 % 2^80
def limC (k : Nat) : Nat := k / 2^192

def limOK (k : Nat) : Bool :=
  decide (limA k < 2^23) && decide (limB k < 2^23) && decide (limC k < 2^23) &&
  decide ((limB k + 2^80 * limC k) % q = 0)

/-- Table checks of quartet n. -/
def constQ (n : Nat) : Bool :=
  let s0 := sscale n 0
  let s1 := sscale n 2
  let k := kq n
  decide (sscale n 1 = s0) && decide (sscale n 3 = s1) &&
  limOK k.1 && limOK k.2.1 && limOK k.2.2 &&
  -- output 4n: weights (1, 1)
  decide (s0 * limC k.1 % q = 1) && decide (s1 * (2^9 * limA k.1) % q = 1) &&
  -- output 4n+2: weights (w2, -w2)
  decide (s0 * limC k.2.1 % q = tw2 n % q) &&
  decide (s1 * (2^9 * limA k.2.1) % q = (q - tw2 n % q) % q) &&
  -- output 4n+1: weights (w0, w1), multiplier FIXEDQ
  decide (s0 * limC FIXEDQ % q = tw0 n % q) && decide (s1 * (2^9 * limA FIXEDQ) % q = tw1 n % q) &&
  -- output 4n+3: weights (w0 w2, -w1 w2)
  decide (s0 * limC k.2.2 % q = tw0 n * tw2 n % q) &&
  decide (s1 * (2^9 * limA k.2.2) % q = (q - tw1 n * tw2 n % q) % q)

set_option maxRecDepth 100000 in
theorem constQ_all : ∀ n, n < 64 → constQ n = true := by decide +kernel

theorem fixedOK : limOK FIXEDQ = true := by decide

theorem lanesOK : ∀ j, j < 5 → lanesQ j * gainZ j % q = 1 := by decide

/-! Products, as polynomial identities with opaque coefficients. -/

theorem poly9 (a0 a1 a2 L J H c1 c2 p r : Nat) :
    (a0 + c1*a1 + c2*a2) * (L + p*J + r*H) =
      a0*L + p*(a0*J) + r*(a0*H) + c1*(a1*L) + (c1*p)*(a1*J) + (c1*r)*(a1*H) +
      c2*(a2*L) + (c2*p)*(a2*J) + (c2*r)*(a2*H) := by
  simp only [Nat.add_mul, Nat.mul_add]; ac_rfl

theorem poly4 (u w P R c r : Nat) :
    (u + c*w) * (P + r*R) = u*P + c*(w*P) + r*(u*R) + (c*r)*(w*R) := by
  simp only [Nat.add_mul, Nat.mul_add]; ac_rfl

/-- The mask keeps bits 201..249. -/
theorem and_dot (Y : Nat) : Y &&& DOTQ = 2^201 * (Y / 2^201 % 2^49) := by
  apply Nat.eq_of_testBit_eq
  intro i
  have h0 : (0 : Nat) < 2^201 := Nat.two_pow_pos 201
  rw [Nat.testBit_and, dotQ_eq, ← Nat.add_zero (2^201 * (2^49 - 1)),
    ← Nat.add_zero (2^201 * (Y / 2^201 % 2^49)),
    Nat.testBit_two_pow_mul_add _ h0, Nat.testBit_two_pow_mul_add _ h0]
  simp only [Nat.testBit_two_pow_sub_one, Nat.testBit_mod_two_pow, Nat.testBit_div_two_pow, Nat.zero_testBit]
  by_cases a : i < 201
  · simp [a]
  · simp only [a, if_false]
    have e : i - 201 + 201 = i := by omega
    rw [e]
    by_cases b : i - 201 < 49 <;> simp [b]

theorem kron49_eq (z : Nat → Nat) : 2^11 * kron49 z = kronZ z := by
  unfold kron49 kronZ; omega

/-- The low dot product: constant shifted by 11, product shifted right by 207. -/
theorem dotLo (a z : Nat → Nat) (ha : ∀ i, i < 5 → a i < q) (hz : ∀ i, i < 5 → z i < q) :
    wshr 207 (wmul (kron49 z) (2^11 * kronA a)) = dot5 a z := by
  have e : wmul (kron49 z) (2^11 * kronA a) = wmul (kronA a) (kronZ z) := by
    unfold wmul
    rw [← kron49_eq]
    congr 1
    ac_rfl
  rw [e]
  exact kron_dot _ _ ha hz

/-- The high dot product: constant shifted by 5, product masked at bit 201. -/
theorem dotHi (a z : Nat → Nat) (ha : ∀ i, i < 5 → a i < q) (hz : ∀ i, i < 5 → z i < q) :
    wand DOTQ (wmul (kron49 z) (2^5 * kronA a)) = 2^201 * dot5 a z := by
  have hk := kron_dot a z ha hz
  have hd := dot5_lt a z ha hz
  unfold wshr wmul W at hk
  rw [if_pos (by decide)] at hk
  have eX1 : kronA a * kronZ z = 2^11 * (kronA a * kron49 z) := by
    rw [← kron49_eq, Nat.mul_left_comm]
  have eX2 : kron49 z * (2^5 * kronA a) = 2^5 * (kronA a * kron49 z) := by
    rw [Nat.mul_left_comm, Nat.mul_comm (kron49 z)]
  unfold wand wmul W
  rw [Nat.and_comm, and_dot, eX2]
  rw [eX1] at hk
  generalize kronA a * kron49 z = X at hk ⊢
  generalize dot5 a z = d at hk hd ⊢
  congr 1
  omega

/-- The challenge product: two lanes and two cross terms, without overflow. -/
theorem prodCT (c0 c2 t0 t2 : Nat) (hc0 : c0 < q) (hc2 : c2 < q) (ht0 : t0 < q) (ht2 : t2 < q) :
    wmul (c0 + 2^120 * c2) (t0 + 2^81 * t2) =
      t0 * c0 + 2^81 * (t2 * c0 + 2^39 * (t0 * c2)) + 2^201 * (t2 * c2) := by
  have b1 : t0 * c0 ≤ 8380416 * 8380416 := Nat.mul_le_mul (by unfold q at ht0; omega) (by unfold q at hc0; omega)
  have b2 : t2 * c0 ≤ 8380416 * 8380416 := Nat.mul_le_mul (by unfold q at ht2; omega) (by unfold q at hc0; omega)
  have b3 : t0 * c2 ≤ 8380416 * 8380416 := Nat.mul_le_mul (by unfold q at ht0; omega) (by unfold q at hc2; omega)
  have b4 : t2 * c2 ≤ 8380416 * 8380416 := Nat.mul_le_mul (by unfold q at ht2; omega) (by unfold q at hc2; omega)
  unfold wmul W
  rw [poly4, Nat.mul_comm c0 t0, Nat.mul_comm c0 t2, Nat.mul_comm c2 t0, Nat.mul_comm c2 t2]
  generalize t0 * c0 = p1 at *; generalize t2 * c0 = p2 at *
  generalize t0 * c2 = p3 at *; generalize t2 * c2 = p4 at *
  omega

section
local notation (name := slabQInt1) "Q" => (q : Int)

/-- One output: the residue above bit 192 of MULMOD(k, X, q·2^192). -/
theorem outM (k xl J xh s0 s1 : Nat) (l h α β : Int)
    (ha : limA k < 2^23) (hb : limB k < 2^23) (hxl : xl < 2^51) (hJ : J < 2^87)
    (hz : (limB k + 2^80 * limC k) % q = 0)
    (hLc : (xl : Int) % Q = ((s0 : Int) * l) % Q) (hHc : (xh : Int) % Q = ((s1 : Int) * h) % Q)
    (hα : ((s0 * limC k : Nat) : Int) % Q = α % Q)
    (hβ : ((s1 * (2^9 * limA k) : Nat) : Int) % Q = β % Q) :
    wmulmod k (xl + 2^81 * J + 2^201 * xh) MODQ / 2^192 = res (l*α + h*β) := by
  have hk : k = limA k + 2^112 * limB k + 2^192 * limC k := by unfold limA limB limC; omega
  generalize limA k = a at *
  generalize limB k = b at *
  generalize limC k = c at *
  subst hk
  obtain ⟨m, hm⟩ := Nat.dvd_of_mod_eq_zero hz
  have b1 := Nat.mul_lt_mul_of_lt_of_lt ha hxl
  have b2 := Nat.mul_lt_mul_of_lt_of_lt ha hJ
  have b3 := Nat.mul_lt_mul_of_lt_of_lt hb hxl
  -- the product, split at bit 192
  have split : (a + 2^112 * b + 2^192 * c) * (xl + 2^81 * J + 2^201 * xh) =
      (a * xl + 2^81 * (a * J) + 2^112 * (b * xl)) +
      2^192 * (c * xl + 2^9 * (a * xh) + q * (2 * (m * J) + 2^121 * (m * xh))) := by
    rw [poly9]
    have e1 : b * J + 2^80 * (c * J) = q * (m * J) := by
      rw [← Nat.mul_assoc, ← Nat.add_mul, hm, Nat.mul_assoc]
    have e2 : b * xh + 2^80 * (c * xh) = q * (m * xh) := by
      rw [← Nat.mul_assoc, ← Nat.add_mul, hm, Nat.mul_assoc]
    generalize a * xl = p1 at *; generalize a * J = p2 at *; generalize a * xh = p3 at *
    generalize b * xl = p4 at *; generalize b * J = p5 at *; generalize b * xh = p6 at *
    generalize c * xl = p7 at *; generalize c * J = p8 at *; generalize c * xh = p9 at *
    generalize m * J = n1 at *; generalize m * xh = n2 at *
    unfold q at *
    omega
  unfold wmulmod
  rw [if_neg (by decide), modQ_eq, split, split_mod _ _ _ (by omega),
    Nat.add_mul_div_left _ _ (Nat.two_pow_pos 192), Nat.div_eq_of_lt (by omega), Nat.zero_add]
  have dropq (R X : Nat) : (R + q * X) % 8380417 = R % q := by
    show (R + q * X) % q = R % q
    rw [Nat.add_mul_mod_self_left]
  rw [dropq]
  unfold res
  apply nat_res
  simp only [Int.natCast_add, Int.natCast_mul]
  have e : (((c : Nat) : Int) * (xl : Int) + ((2^9 : Nat) : Int) * ((a : Int) * (xh : Int))) =
      (xl : Int) * (c : Int) + (xh : Int) * (((2^9 : Nat) : Int) * (a : Int)) := by
    ac_rfl
  rw [e]
  exact add_cong (scale_cong hLc (by simpa [Int.natCast_mul] using hα))
    (scale_cong hHc (by simpa [Int.natCast_mul] using hβ))

end

/-! Lanes. -/

/-- Lane value before the quartet reduction, position r. -/
def laneQ (n : Nat) (A : Nat → Nat → Nat) (t : Nat → Nat) (z : Nat → Nat → Nat) (c : Nat → Nat)
    (r : Nat) : Nat :=
  tneg n t r * cScaled n c r + dot5 (aQ n A r) (zScaled n z r)

/-- Cross terms of the challenge product of pair odd, in units of 2^81. -/
def crossQ (n : Nat) (t : Nat → Nat) (c : Nat → Nat) (odd : Nat) : Nat :=
  tneg n t (odd+2) * cScaled n c odd + 2^39 * (tneg n t odd * cScaled n c (odd+2))

theorem tneg_lt (n : Nat) (t : Nat → Nat) (r : Nat) : tneg n t r < q := Nat.mod_lt _ (by decide)
theorem cScaled_lt (n : Nat) (c : Nat → Nat) (r : Nat) : cScaled n c r < q := Nat.mod_lt _ (by decide)
theorem zScaled_lt (n : Nat) (z : Nat → Nat → Nat) (r j : Nat) : zScaled n z r j < q := Nat.mod_lt _ (by decide)
theorem aQ_lt (n : Nat) (A : Nat → Nat → Nat) (r j : Nat) : aQ n A r j < q := Nat.mod_lt _ (by decide)

theorem laneQ_lt (n : Nat) (A : Nat → Nat → Nat) (t : Nat → Nat) (z : Nat → Nat → Nat) (c : Nat → Nat)
    (r : Nat) : laneQ n A t z c r ≤ 6 * (8380416 * 8380416) := by
  have hd := dot5_lt (aQ n A r) (zScaled n z r) (fun i _ => aQ_lt n A r i) (fun i _ => zScaled_lt n z r i)
  have hm := tneg_lt n t r
  have hc := cScaled_lt n c r
  have ht : tneg n t r * cScaled n c r ≤ 8380416 * 8380416 :=
    Nat.mul_le_mul (by unfold q at hm; omega) (by unfold q at hc; omega)
  unfold laneQ; omega

theorem crossQ_lt (n : Nat) (t : Nat → Nat) (c : Nat → Nat) (odd : Nat) :
    crossQ n t c odd ≤ (1 + 2^39) * (8380416 * 8380416) := by
  have m1 := tneg_lt n t odd; have m2 := tneg_lt n t (odd+2)
  have c1 := cScaled_lt n c odd; have c2 := cScaled_lt n c (odd+2)
  have a : tneg n t (odd+2) * cScaled n c odd ≤ 8380416 * 8380416 :=
    Nat.mul_le_mul (by unfold q at m2; omega) (by unfold q at c1; omega)
  have b : tneg n t odd * cScaled n c (odd+2) ≤ 8380416 * 8380416 :=
    Nat.mul_le_mul (by unfold q at m1; omega) (by unfold q at c2; omega)
  unfold crossQ; omega

/-- A pair word: lanes at bits 0 and 201, cross terms from bit 81. -/
theorem pairQ (n : Nat) (A : Nat → Nat → Nat) (t : Nat → Nat) (z : Nat → Nat → Nat) (c : Nat → Nat)
    (odd : Nat) (hodd : odd < 2) :
    pairW DOTQ (slabA n A odd) (slabA n A (odd+2)) (slabT n t odd) (kron49 (zScaled n z odd))
      (kron49 (zScaled n z (odd+2))) (pairC (cScaled n c) odd) =
    laneQ n A t z c odd + 2^81 * crossQ n t c odd + 2^201 * laneQ n A t z c (odd+2) := by
  have eA : slabA n A odd = 2^11 * kronA (aQ n A odd) := by unfold slabA; rw [if_pos hodd]
  have eB : slabA n A (odd+2) = 2^5 * kronA (aQ n A (odd+2)) := by unfold slabA; rw [if_neg (by omega)]
  unfold pairW
  rw [eA, eB, dotLo _ _ (fun i _ => aQ_lt n A odd i) (fun i _ => zScaled_lt n z odd i),
    dotHi _ _ (fun i _ => aQ_lt n A (odd+2) i) (fun i _ => zScaled_lt n z (odd+2) i)]
  unfold pairC slabT
  rw [prodCT _ _ _ _ (cScaled_lt n c odd) (cScaled_lt n c (odd+2)) (tneg_lt n t odd) (tneg_lt n t (odd+2))]
  have l0 := laneQ_lt n A t z c odd
  have l2 := laneQ_lt n A t z c (odd+2)
  have cr := crossQ_lt n t c odd
  unfold laneQ crossQ at *
  generalize tneg n t odd * cScaled n c odd = p1 at *
  generalize tneg n t (odd+2) * cScaled n c odd = p2 at *
  generalize tneg n t odd * cScaled n c (odd+2) = p3 at *
  generalize tneg n t (odd+2) * cScaled n c (odd+2) = p4 at *
  generalize dot5 (aQ n A odd) (zScaled n z odd) = d0 at *
  generalize dot5 (aQ n A (odd+2)) (zScaled n z (odd+2)) = d2 at *
  unfold wadd W
  omega

theorem sumS (x0 x1 x2 x3 j0 j1 : Nat) (b0 : x0 ≤ 6 * (8380416 * 8380416))
    (b1 : x1 ≤ 6 * (8380416 * 8380416)) (b2 : x2 ≤ 6 * (8380416 * 8380416))
    (b3 : x3 ≤ 6 * (8380416 * 8380416)) (c0 : j0 ≤ (1 + 2^39) * (8380416 * 8380416))
    (c1 : j1 ≤ (1 + 2^39) * (8380416 * 8380416)) :
    wadd (x0 + 2^81*j0 + 2^201*x2) (x1 + 2^81*j1 + 2^201*x3) =
      (x0 + x1) + 2^81*(j0 + j1) + 2^201*(x2 + x3) := by
  unfold wadd W; omega

theorem diffD (x0 x1 x2 x3 j0 j1 : Nat) (b0 : x0 ≤ 6 * (8380416 * 8380416))
    (b1 : x1 ≤ 6 * (8380416 * 8380416)) (b2 : x2 ≤ 6 * (8380416 * 8380416))
    (b3 : x3 ≤ 6 * (8380416 * 8380416)) (c0 : j0 ≤ (1 + 2^39) * (8380416 * 8380416))
    (c1 : j1 ≤ (1 + 2^39) * (8380416 * 8380416)) :
    wsub (wadd BIASQ (x0 + 2^81*j0 + 2^201*x2)) (x1 + 2^81*j1 + 2^201*x3) =
      (x0 + q*2^26 - x1) + 2^81*(j0 + 2^86 - j1) + 2^201*(x2 + q*2^26 - x3) := by
  rw [biasQ_eq]; unfold wsub wadd W q; omega

section
local notation (name := slabQInt2) "Q" => (q : Int)

theorem termQ (A L G φ z : Nat) (hLG : L * G % q = 1) :
    (A * L) * (G * (φ * z) % q) % q = (φ * (A * z)) % q := by
  rw [Nat.mul_mod_mod]
  have e : A * L * (G * (φ * z)) = (L * G) * (φ * (A * z)) := by ac_rfl
  rw [e, Nat.mul_mod, hLG, Nat.one_mul, Nat.mod_mod]

theorem dotQs (A L G : Nat → Nat) (φ : Nat) (z : Nat → Nat) (hLG : ∀ j, j < 5 → L j * G j % q = 1) :
    dot5 (fun col => A col * L col) (fun col => G col * (φ * z col) % q) % q = (φ * dot5 A z) % q := by
  unfold dot5
  simp only [Nat.mul_add]
  exact nadd_cong _ _ _ _ (nadd_cong _ _ _ _ (nadd_cong _ _ _ _ (nadd_cong _ _ _ _
    (termQ _ _ _ _ _ (hLG 0 (by decide))) (termQ _ _ _ _ _ (hLG 1 (by decide))))
    (termQ _ _ _ _ _ (hLG 2 (by decide)))) (termQ _ _ _ _ _ (hLG 3 (by decide))))
    (termQ _ _ _ _ _ (hLG 4 (by decide)))

/-- A lane is the pair scale times the lane of the unscaled key on the unscaled inputs. -/
theorem laneQ_cong (n : Nat) (A : Nat → Nat → Nat) (t : Nat → Nat) (z : Nat → Nat → Nat) (c : Nat → Nat)
    (r : Nat) (v : Int) (hv : v % Q = ((dot5 (A r) (z r) : Nat) - (t r : Int) * c r) % Q) :
    ((laneQ n A t z c r : Nat) : Int) % Q = ((sscale n r : Int) * v) % Q := by
  have ea : aQ n A r = fun col => (A r col * lanesQ col) * scq (4*n + r) % q := by
    funext col; unfold aQ; rw [Nat.mul_right_comm]
  have hd := nat_mod_cong (dotQs (A r) lanesQ gainZ (phi (4*n + r)) (z r) lanesOK)
  have hc : ((cScaled n c r : Nat) : Int) % Q = ((phi (4*n + r) : Int) * (c r : Int)) % Q := by
    unfold cScaled; rw [← Int.natCast_mul]; unfold q; omega
  have hx : (((phi (4*n + r) : Nat) : Int) * v) % Q =
      ((dot5 (fun col => A r col * lanesQ col) (zScaled n z r) : Nat) - (t r : Int) * (cScaled n c r : Nat)) % Q := by
    have h1 := mul_cong (a := ((phi (4*n + r) : Nat) : Int)) rfl hv
    rw [h1, Int.mul_sub]
    refine sub_cong ?_ ?_
    · rw [← Int.natCast_mul]; exact hd.symm
    · rw [mul_cong (a := (t r : Int)) rfl hc, Int.mul_left_comm]
  have h := lane_cong (scq (4*n + r)) (cScaled n c r) (t r) (fun col => A r col * lanesQ col) (zScaled n z r)
    (((phi (4*n + r) : Nat) : Int) * v) hx
  unfold laneQ tneg
  rw [ea, h, ← Int.mul_assoc]
  apply mul_cong _ rfl
  unfold sscale
  rw [← Int.natCast_mul]; unfold q; omega

private theorem ring1 (a b c d w : Int) : (a + b) * w + (c + d) * -w = ((a + b) - (c + d)) * w := by
  simp only [Int.sub_mul, Int.mul_neg, Int.sub_eq_add_neg, Int.add_mul, Int.neg_mul]

private theorem ring3 (a b w0 w1 w2 : Int) :
    a * (w0 * w2) + b * -(w1 * w2) = (a * w0 - b * w1) * w2 := by
  simp only [Int.sub_mul, Int.mul_neg, Int.sub_eq_add_neg, Int.add_mul, Int.neg_mul, Int.mul_assoc]

/-- Main slab theorem: one row of a slab returns the values of `quartet_eq`,
    on the responses and challenge scaled as by the terminal. -/
theorem slab_eq (n : Nat) (hn : n < 64) (A : Nat → Nat → Nat) (t : Nat → Nat)
    (z : Nat → Nat → Nat) (c : Nat → Nat) (v : Nat → Int)
    (hv : ∀ r, r < 4 → v r % Q = ((dot5 (A r) (z r) : Nat) - (t r : Int) * c r) % Q) :
    rowVals (kq n) (slabA n A) (slabT n t) (fun r => kron49 (zScaled n z r)) (pairC (cScaled n c)) =
      (res (y0 v), res (y1 n v), res (y2 n v), res (y3 n v)) := by
  have hc := constQ_all n hn
  simp only [constQ, limOK, Bool.and_eq_true, decide_eq_true_eq, and_assoc] at hc
  obtain ⟨s1e, s3e, a0b, a0c, a0d, a0z, a2b, a2c, a2d, a2z, a3b, a3c, a3d, a3z,
    c0a, c0b, c2a, c2b, c1a, c1b, c3a, c3b⟩ := hc
  have hf := fixedOK
  simp only [limOK, Bool.and_eq_true, decide_eq_true_eq, and_assoc] at hf
  obtain ⟨f1b, f1c, f1d, f1z⟩ := hf
  have X0 := laneQ_cong n A t z c 0 (v 0) (hv 0 (by decide))
  have X1 := laneQ_cong n A t z c 1 (v 1) (hv 1 (by decide))
  have X2 := laneQ_cong n A t z c 2 (v 2) (hv 2 (by decide))
  have X3 := laneQ_cong n A t z c 3 (v 3) (hv 3 (by decide))
  rw [s1e] at X1; rw [s3e] at X3
  have b0 := laneQ_lt n A t z c 0; have b1 := laneQ_lt n A t z c 1
  have b2 := laneQ_lt n A t z c 2; have b3 := laneQ_lt n A t z c 3
  have j0 := crossQ_lt n t c 0
  have j1 := crossQ_lt n t c 1
  have p1 := pairQ n A t z c 1 (by decide)
  have p0 := pairQ n A t z c 0 (by decide)
  simp only [Nat.reduceAdd, Nat.zero_add] at p1 p0
  unfold rowVals rowWide
  simp only []
  rw [p1, p0]
  generalize laneQ n A t z c 0 = x0 at *
  generalize laneQ n A t z c 1 = x1 at *
  generalize laneQ n A t z c 2 = x2 at *
  generalize laneQ n A t z c 3 = x3 at *
  generalize crossQ n t c 0 = j0' at *
  generalize crossQ n t c 1 = j1' at *
  rw [sumS x0 x1 x2 x3 j0' j1' b0 b1 b2 b3 j0 j1, diffD x0 x1 x2 x3 j0' j1' b0 b1 b2 b3 j0 j1]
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
  have lj : j0' + j1' < 2^87 := by omega
  have lj' : j0' + 2^86 - j1' < 2^87 := by clear l3; omega
  have o0 := outM _ _ _ _ _ _ _ _ (1 : Int) (1 : Int) a0b a0c l1 lj a0z hL hH (lit_cong c0a) (lit_cong c0b)
  have o2 := outM _ _ _ _ _ _ _ _ ((tw2 n : Nat) : Int) (-((tw2 n : Nat) : Int)) a2b a2c l1 lj a2z hL hH
    (lit_cong' c2a) (neg_mod_cong c2b)
  have o1 := outM _ _ _ _ _ _ _ _ ((tw0 n : Nat) : Int) ((tw1 n : Nat) : Int) f1b f1c l3 lj' f1z hL' hH'
    (lit_cong' c1a) (lit_cong' c1b)
  have o3 := outM _ _ _ _ _ _ _ _ (((tw0 n : Nat) : Int) * ((tw2 n : Nat) : Int))
    (-(((tw1 n : Nat) : Int) * ((tw2 n : Nat) : Int))) a3b a3c l3 lj' a3z hL' hH'
    (by rw [lit_cong' c3a, Int.natCast_mul]) (by rw [neg_mod_cong c3b, Int.natCast_mul])
  rw [o0, o2, o1, o3]
  unfold y0 y1 y2 y3 e0 e1 e2 e3
  rw [ring1, ring3]
  simp only [Int.mul_one]

end

end MLDSA.KS.Slab
