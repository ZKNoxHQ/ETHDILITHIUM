/- SPDX-License-Identifier: MIT
   L12b: the 64 dot-product groups of the generic ML-DSA-65 matrix kernel compute Noble's first two inverse
   NTT layers of the row's dot product.

   * `inv2 X m`: the value at index m after the first two layers (stages t = 1, 2 of Noble's inverse schedule
     `MLDSA.schedule true`, butterflies (a + b, (a − b)·(q − ζ_k)), k = 255 − 2g, 254 − 2g, then 127 − g for
     the quartet g = m / 4), reduced mod q, of the raw lanes X.
   * `grpVal`: the four words that group n stores (L12's `gW`), and `grp_vals`: they are
     `inv2 (rawX K Z) (4n + c)` for c = 0, 2, 1, 3 (stored at 32n + 24, 16, 8, 0), under `MatrixIn65`.
   * `twOK`: the 64 twiddle triples of the image (`twTab`) and K0 against `MLDSA.zeta`, by `decide +kernel`. -/
import L12b.Lanes65
import MLDSA.Key
set_option autoImplicit false

namespace L12b
open MLDSA MLDSA.KS MLDSA.KS.Evm L12

/-- Noble's first two inverse layers at index m (raw lanes X, reduced mod q at the end). -/
def inv2 (X : Nat → Nat) (m : Nat) : Nat :=
  let g := m / 4
  let w0 : Int := q - zeta (255 - 2*g)
  let w1 : Int := q - zeta (254 - 2*g)
  let w2 : Int := q - zeta (127 - g)
  let x0 : Int := X (4*g); let x1 : Int := X (4*g+1); let x2 : Int := X (4*g+2); let x3 : Int := X (4*g+3)
  let u0 := x0 + x1; let u1 := (x0 - x1) * w0; let u2 := x2 + x3; let u3 := (x2 - x3) * w1
  (match m % 4 with
   | 0 => (u0 + u2) % q
   | 1 => (u1 + u3) % q
   | 2 => ((u0 - u2) * w2) % q
   | _ => ((u1 - u3) * w2) % q).toNat

def R128 : Nat := 2^128 % 8380417
def K0 : Nat := 0x44e62f00000000000000000000000000011f13
def DBIAS : Nat := 0x1ff800400000000000000000000000001ff8004000000
def BB : Nat := 8380417 * 2^26

theorem dbias_eq : DBIAS = BB + BB * 2^128 := by decide

def lo (t : Nat) : Nat := t % 2^128
def hi (t : Nat) : Nat := t / 2^128

/-- The constant conditions of group n (twiddles t0 t1 t2 of `twTab`), as residues. -/
def twCond (n : Nat) : Bool :=
  let t := twTab.getD n (0, 0, 0)
  let w0 := q - zeta (255 - 2*n); let w1 := q - zeta (254 - 2*n); let w2 := q - zeta (127 - n)
  decide (lo t.1 < 2^23 ∧ hi t.1 < 2^23 ∧ lo t.2.1 < 2^23 ∧ hi t.2.1 < 2^23 ∧ lo t.2.2 < 2^23 ∧ hi t.2.2 < 2^23) &&
  decide ((lo t.1 + hi t.1 * R128) % q = w2 % q) && decide ((lo t.1 * R128 + w2) % q = 0) &&
  decide (hi t.2.1 % q = w0 % q) && decide (lo t.2.1 % q = w1 % q) &&
  decide (hi t.2.2 % q = (w0 * w2) % q) && decide ((lo t.2.2 + w1 * w2) % q = 0)

theorem twOK : (List.range 64).all twCond = true := by decide +kernel

theorem k0OK : lo K0 < 2^23 ∧ hi K0 < 2^23 ∧ (lo K0 * R128) % q = 1 ∧ (lo K0 + hi K0 * R128) % q = 1 := by
  decide

theorem twCond_of (n : Nat) (hn : n < 64) : twCond n = true :=
  List.all_eq_true.mp twOK n (List.mem_range.mpr hn)

/-! ### Word arithmetic on two 128-bit lanes -/

theorem two_lanes_mul (a b c d P : Nat) :
    (a + b * P) * (c + d * P) = a * c + (a * d + b * c) * P + b * d * (P * P) := by
  simp only [Nat.add_mul, Nat.mul_add, Nat.mul_assoc]
  ac_rfl

theorem wmul_lanes (a b c d : Nat) (h1 : a * c + (a * d + b * c) * 2^128 < 2^256) :
    wmul (a + b * 2^128) (c + d * 2^128) = a * c + (a * d + b * c) * 2^128 := by
  unfold wmul W
  rw [two_lanes_mul, show (2:Nat)^128 * 2^128 = 2^256 by decide, Nat.add_mul_mod_self_right, Nat.mod_eq_of_lt h1]

theorem wshr_lanes (a b c d : Nat) (h0 : a * c < 2^128) (h1 : a * c + (a * d + b * c) * 2^128 < 2^256) :
    wshr 128 (wmul (a + b * 2^128) (c + d * 2^128)) = a * d + b * c := by
  rw [wmul_lanes a b c d h1]
  unfold wshr
  rw [if_pos (by decide), Nat.add_mul_div_right _ _ (by decide), Nat.div_eq_of_lt h0, Nat.zero_add]

theorem wadd_lanes (a b c d : Nat) (h : (a + c) + (b + d) * 2^128 < 2^256) :
    wadd (a + b * 2^128) (c + d * 2^128) = (a + c) + (b + d) * 2^128 := by
  unfold wadd W
  rw [show a + b * 2^128 + (c + d * 2^128) = (a + c) + (b + d) * 2^128 by rw [Nat.add_mul]; omega]
  exact Nat.mod_eq_of_lt h

theorem wsub_lanes (a b c d : Nat) (hc : c ≤ a) (hd : d ≤ b) (h : a + b * 2^128 < 2^256) :
    wsub (a + b * 2^128) (c + d * 2^128) = (a - c) + (b - d) * 2^128 := by
  unfold wsub W
  have hle : c + d * 2^128 ≤ a + b * 2^128 := by
    have := Nat.mul_le_mul_right (2^128) hd; omega
  rw [Nat.mod_eq_of_lt (by omega : c + d * 2^128 < 2^256)]
  rw [show a + b * 2^128 + (2^256 - (c + d * 2^128)) = (a + b * 2^128 - (c + d * 2^128)) + 2^256 by omega,
    Nat.add_mod_right, Nat.mod_eq_of_lt (by omega)]
  have : (b - d) * 2^128 = b * 2^128 - d * 2^128 := Nat.sub_mul b d (2^128)
  have := Nat.mul_le_mul_right (2^128) hd
  omega

/-! ### Residues -/

theorem cq_add {x x' y y' : Int} (hx : x % q = x' % q) (hy : y % q = y' % q) : (x + y) % q = (x' + y') % q := by
  rw [Int.add_emod, hx, hy, ← Int.add_emod]

theorem cq_sub {x x' y y' : Int} (hx : x % q = x' % q) (hy : y % q = y' % q) : (x - y) % q = (x' - y') % q := by
  rw [Int.sub_emod, hx, hy, ← Int.sub_emod]

theorem cq_mul {x x' y y' : Int} (hx : x % q = x' % q) (hy : y % q = y' % q) : (x * y) % q = (x' * y') % q := by
  rw [Int.mul_emod, hx, hy, ← Int.mul_emod]

theorem cq_nat {a b : Nat} (h : a % q = b % q) : (a : Int) % q = (b : Int) % q := by
  rw [← Int.natCast_emod, ← Int.natCast_emod, h]

theorem cq_p128 : ((2^128 : Nat) : Int) % q = (R128 : Int) % q := cq_nat (by decide)

theorem cq_bias (x : Int) : (x + (BB : Int)) % q = x % q := by
  rw [show (BB : Int) = (2^26 : Nat) * (q : Int) by decide, Int.add_mul_emod_self_right]

theorem wmod_q (a : Nat) : wmod a 8380417 = a % q := by unfold wmod; rfl

theorem lohi (t : Nat) : t = lo t + hi t * 2^128 := by
  unfold lo hi; have := Nat.mod_add_div t (2^128); rw [Nat.mul_comm] at this; omega

theorem modForm (K A B : Nat) (e1 e2 : Int)
    (hb : lo K * A + (lo K * B + hi K * A) * 2^128 < 2^256)
    (h1 : ((lo K + hi K * R128 : Nat) : Int) % q = e1 % q) (h2 : ((lo K * R128 : Nat) : Int) % q = e2 % q) :
    ((wmod (wmul K (A + B * 2^128)) 8380417 : Nat) : Int) = ((A : Int) * e1 + (B : Int) * e2) % q := by
  rw [lohi K, wmul_lanes _ _ _ _ hb, wmod_q, Int.natCast_emod]
  have e : lo K * A + (lo K * B + hi K * A) * 2^128 = A * (lo K + hi K * 2^128) + B * (lo K * 2^128) := by
    simp only [Nat.add_mul, Nat.mul_add]; ac_rfl
  rw [e]
  have hp : ∀ x, (x * 2^128) % q = (x * R128) % q := fun x => by
    rw [Nat.mul_mod, Nat.mul_mod x R128, show 2^128 % q = R128 % q by decide]
  have c1 : ((lo K + hi K * 2^128 : Nat) : Int) % q = e1 % q := by
    rw [← h1]; apply cq_nat; rw [Nat.add_mod, hp, ← Nat.add_mod]
  have c2 : ((lo K * 2^128 : Nat) : Int) % q = e2 % q := by
    rw [← h2]; apply cq_nat; exact hp _
  simp only [Int.natCast_add, Int.natCast_mul] at c1 c2 ⊢
  exact cq_add (cq_mul rfl c1) (cq_mul rfl c2)

theorem topForm (t c d : Nat) (e1 e2 : Int) (h0 : lo t * c < 2^128)
    (hb : lo t * c + (lo t * d + hi t * c) * 2^128 < 2^256)
    (h1 : (hi t : Int) % q = e1 % q) (h2 : (lo t : Int) % q = e2 % q) :
    ((wmod (wshr 128 (wmul t (c + d * 2^128))) 8380417 : Nat) : Int) = ((c : Int) * e1 + (d : Int) * e2) % q := by
  rw [lohi t, wshr_lanes _ _ _ _ h0 hb, wmod_q, Int.natCast_emod]
  simp only [Int.natCast_add, Int.natCast_mul]
  rw [Int.add_comm, Int.mul_comm (hi t : Int), Int.mul_comm (lo t : Int)]
  exact cq_add (cq_mul rfl h1) (cq_mul rfl h2)

/-! ### The four outputs of a group -/

theorem rawX_le (K Z : Nat → Nat → Nat) (m : Nat) (h : ∀ j, j < 6 → Z j m < 8380417 ∧ K j m < 2^23) :
    rawX K Z m ≤ 6 * OFFW := by
  have p : ∀ j, j < 6 → Z j m * K j m ≤ OFFW := fun j hj =>
    Nat.mul_le_mul (Nat.le_of_lt (h j hj).1) (Nat.le_of_lt (h j hj).2)
  have := p 0 (by decide); have := p 1 (by decide); have := p 2 (by decide); have := p 3 (by decide)
  have := p 4 (by decide)
  unfold rawX; omega

theorem mul_lt_of (a b A B : Nat) (ha : a < A) (hb : b ≤ B) : a * b ≤ A * B :=
  Nat.mul_le_mul (Nat.le_of_lt ha) hb

theorem toNat_cast (v : Nat) (e : Int) (h : (v : Int) = e) : v = e.toNat := by
  rw [← h, Int.toNat_natCast]

/-- The raw lanes of quartet n are bounded. -/
theorem quartet_le (cd : Nat → UInt8) (K Z : Nat → Nat → Nat) (h : MatrixIn65 cd K Z) (n c : Nat) (hn : n < 64)
    (hc : c < 4) : rawX K Z (4*n+c) ≤ 6 * OFFW :=
  rawX_le K Z _ (fun j hj => ⟨h.zb j _ hj (by omega), h.kb j _ hj (by omega)⟩)

theorem g4 (n : Nat) : (4*n) / 4 = n := by omega
theorem g4c (n c : Nat) (hc : c < 4) : (4*n+c) / 4 = n := by omega
theorem m4c (n c : Nat) (hc : c < 4) : (4*n+c) % 4 = c := by omega

/-- **Output at 32n + 24** (the sum y0). -/
theorem out24 (cd : Nat → UInt8) (K Z : Nat → Nat → Nat) (h : MatrixIn65 cd K Z) (n : Nat) (hn : n < 64) :
    wmod (wmul K0 (wadd (acc cd DME DOFFE dln02 n 0) (acc cd DME DOFFE dln02 n 1))) 8380417 =
      inv2 (rawX K Z) (4*n) := by
  have x0 := quartet_le cd K Z h n 0 hn (by decide); have x1 := quartet_le cd K Z h n 1 hn (by decide)
  have x2 := quartet_le cd K Z h n 2 hn (by decide); have x3 := quartet_le cd K Z h n 3 hn (by decide)
  rw [acc_lanes cd K Z h n 0 hn (by decide), acc_lanes cd K Z h n 1 hn (by decide)]
  simp only [Nat.add_zero] at x0 ⊢
  rw [show 4*n+2+1 = 4*n+3 by omega, show 4*n+1 = 4*n+1 from rfl]
  unfold OFFW at x0 x1 x2 x3
  rw [wadd_lanes _ _ _ _ (by omega)]
  obtain ⟨kl, kh, k1, k2⟩ := k0OK
  apply toNat_cast
  rw [modForm K0 _ _ 1 1 (by
      have := mul_lt_of (lo K0) (rawX K Z (4*n) + rawX K Z (4*n+1)) (2^23) (2 * (6 * (8380417 * 2^23))) kl (by omega)
      have := mul_lt_of (lo K0) (rawX K Z (4*n+2) + rawX K Z (4*n+3)) (2^23) (2 * (6 * (8380417 * 2^23))) kl (by omega)
      have := mul_lt_of (hi K0) (rawX K Z (4*n) + rawX K Z (4*n+1)) (2^23) (2 * (6 * (8380417 * 2^23))) kh (by omega)
      omega) (cq_nat (by rw [k2]; rfl)) (cq_nat (by rw [k1]; rfl))]
  rw [g4]
  simp only [show 4*n % 4 = 0 by omega, Int.mul_one, Int.natCast_add]

theorem zeta_le (k : Nat) : zeta k ≤ q := Nat.le_of_lt (Nat.mod_lt _ (by decide))

theorem cast_w (k : Nat) : ((q - zeta k : Nat) : Int) = (q : Int) - zeta k := by
  rw [Int.ofNat_sub (zeta_le k)]

theorem neg_cong (a w : Nat) (wi : Int) (hw : (w : Int) = wi) (h : (a + w) % q = 0) :
    (a : Int) % q = (-wi) % q := by
  subst hw; unfold q at *; omega

/-- The twiddle facts of group n. -/
theorem tw_facts (n : Nat) (hn : n < 64) :
    let t := twTab.getD n (0, 0, 0)
    (lo t.1 < 2^23 ∧ hi t.1 < 2^23 ∧ lo t.2.1 < 2^23 ∧ hi t.2.1 < 2^23 ∧ lo t.2.2 < 2^23 ∧ hi t.2.2 < 2^23) ∧
    ((lo t.1 + hi t.1 * R128 : Nat) : Int) % q = ((q : Int) - zeta (127 - n)) % q ∧
    ((lo t.1 * R128 : Nat) : Int) % q = (-((q : Int) - zeta (127 - n))) % q ∧
    (hi t.2.1 : Int) % q = ((q : Int) - zeta (255 - 2*n)) % q ∧
    (lo t.2.1 : Int) % q = ((q : Int) - zeta (254 - 2*n)) % q ∧
    (hi t.2.2 : Int) % q = (((q : Int) - zeta (255 - 2*n)) * ((q : Int) - zeta (127 - n))) % q ∧
    (lo t.2.2 : Int) % q = (-(((q : Int) - zeta (254 - 2*n)) * ((q : Int) - zeta (127 - n)))) % q := by
  have h := twCond_of n hn
  simp only [twCond, Bool.and_eq_true, decide_eq_true_eq] at h
  obtain ⟨⟨⟨⟨⟨⟨hb, h1⟩, h2⟩, h3⟩, h4⟩, h5⟩, h6⟩ := h
  refine ⟨hb, ?_, ?_, ?_, ?_, ?_, ?_⟩
  · rw [← cast_w]; exact cq_nat h1
  · exact neg_cong _ _ _ (cast_w _) h2
  · rw [← cast_w]; exact cq_nat h3
  · rw [← cast_w]; exact cq_nat h4
  · rw [← cast_w, ← cast_w, ← Int.natCast_mul]; exact cq_nat h5
  · exact neg_cong _ _ _ (by rw [Int.natCast_mul, cast_w, cast_w]) h6

/-- **Output at 32n + 16** (y2 = (u0 − u2)·w2). -/
theorem out16 (cd : Nat → UInt8) (K Z : Nat → Nat → Nat) (h : MatrixIn65 cd K Z) (n : Nat) (hn : n < 64) :
    wmod (wmul (twTab.getD n (0, 0, 0)).1 (wadd (acc cd DME DOFFE dln02 n 0) (acc cd DME DOFFE dln02 n 1))) 8380417 =
      inv2 (rawX K Z) (4*n+2) := by
  have x0 := quartet_le cd K Z h n 0 hn (by decide); have x1 := quartet_le cd K Z h n 1 hn (by decide)
  have x2 := quartet_le cd K Z h n 2 hn (by decide); have x3 := quartet_le cd K Z h n 3 hn (by decide)
  rw [acc_lanes cd K Z h n 0 hn (by decide), acc_lanes cd K Z h n 1 hn (by decide)]
  simp only [Nat.add_zero] at x0 ⊢
  rw [show 4*n+2+1 = 4*n+3 by omega]
  unfold OFFW at x0 x1 x2 x3
  rw [wadd_lanes _ _ _ _ (by omega)]
  obtain ⟨⟨kl, kh, -⟩, c1, c2, -⟩ := tw_facts n hn
  apply toNat_cast
  rw [modForm _ _ _ _ _ (by
      have := mul_lt_of (lo (twTab.getD n (0, 0, 0)).1) (rawX K Z (4*n) + rawX K Z (4*n+1)) (2^23) (2 * (6 * (8380417 * 2^23))) kl (by omega)
      have := mul_lt_of (lo (twTab.getD n (0, 0, 0)).1) (rawX K Z (4*n+2) + rawX K Z (4*n+3)) (2^23) (2 * (6 * (8380417 * 2^23))) kl (by omega)
      have := mul_lt_of (hi (twTab.getD n (0, 0, 0)).1) (rawX K Z (4*n) + rawX K Z (4*n+1)) (2^23) (2 * (6 * (8380417 * 2^23))) kh (by omega)
      omega) c1 c2]
  rw [g4c n 2 (by decide)]
  simp only [m4c n 2 (by decide), Int.natCast_add]
  rw [Int.sub_mul, Int.mul_neg]
  congr 1

/-- **Output at 32n + 8** (y1 = u1 + u3). -/
theorem out8 (cd : Nat → UInt8) (K Z : Nat → Nat → Nat) (h : MatrixIn65 cd K Z) (n : Nat) (hn : n < 64) :
    wmod (wshr 128 (wmul (twTab.getD n (0, 0, 0)).2.1 (wsub (wadd DBIAS (acc cd DME DOFFE dln02 n 0))
      (acc cd DME DOFFE dln02 n 1)))) 8380417 = inv2 (rawX K Z) (4*n+1) := by
  have x0 := quartet_le cd K Z h n 0 hn (by decide); have x1 := quartet_le cd K Z h n 1 hn (by decide)
  have x2 := quartet_le cd K Z h n 2 hn (by decide); have x3 := quartet_le cd K Z h n 3 hn (by decide)
  rw [acc_lanes cd K Z h n 0 hn (by decide), acc_lanes cd K Z h n 1 hn (by decide)]
  simp only [Nat.add_zero] at x0 ⊢
  rw [show 4*n+2+1 = 4*n+3 by omega]
  unfold OFFW at x0 x1 x2 x3
  rw [dbias_eq, wadd_lanes _ _ _ _ (by unfold BB; omega), wsub_lanes _ _ _ _ (by unfold BB; omega)
    (by unfold BB; omega) (by unfold BB; omega)]
  obtain ⟨⟨-, -, kl, kh, -⟩, -, -, c1, c2, -⟩ := tw_facts n hn
  apply toNat_cast
  have bd : BB = 8380417 * 2^26 := rfl
  rw [topForm _ _ _ _ _ (by
      have := mul_lt_of (lo (twTab.getD n (0, 0, 0)).2.1) (BB + rawX K Z (4*n) - rawX K Z (4*n+1)) (2^23) (2^52) kl (by omega)
      omega) (by
      have := mul_lt_of (lo (twTab.getD n (0, 0, 0)).2.1) (BB + rawX K Z (4*n) - rawX K Z (4*n+1)) (2^23) (2^52) kl (by omega)
      have := mul_lt_of (lo (twTab.getD n (0, 0, 0)).2.1) (BB + rawX K Z (4*n+2) - rawX K Z (4*n+3)) (2^23) (2^52) kl (by omega)
      have := mul_lt_of (hi (twTab.getD n (0, 0, 0)).2.1) (BB + rawX K Z (4*n) - rawX K Z (4*n+1)) (2^23) (2^52) kh (by omega)
      omega) c1 c2]
  rw [g4c n 1 (by decide)]
  simp only [m4c n 1 (by decide)]
  rw [Int.ofNat_sub (by unfold BB; omega), Int.ofNat_sub (by unfold BB; omega)]
  simp only [Int.natCast_add]
  apply cq_add (cq_mul ?_ rfl) (cq_mul ?_ rfl) <;> (unfold BB q; omega)

theorem ring3 (a b u v w : Int) : a * (u * w) + b * (-(v * w)) = (a * u - b * v) * w := by
  rw [Int.sub_mul, Int.mul_assoc, Int.mul_assoc, Int.mul_neg, Int.sub_eq_add_neg]

/-- **Output at 32n** (y3 = (u1 − u3)·w2). -/
theorem out0 (cd : Nat → UInt8) (K Z : Nat → Nat → Nat) (h : MatrixIn65 cd K Z) (n : Nat) (hn : n < 64) :
    wmod (wshr 128 (wmul (twTab.getD n (0, 0, 0)).2.2 (wsub (wadd DBIAS (acc cd DME DOFFE dln02 n 0))
      (acc cd DME DOFFE dln02 n 1)))) 8380417 = inv2 (rawX K Z) (4*n+3) := by
  have x0 := quartet_le cd K Z h n 0 hn (by decide); have x1 := quartet_le cd K Z h n 1 hn (by decide)
  have x2 := quartet_le cd K Z h n 2 hn (by decide); have x3 := quartet_le cd K Z h n 3 hn (by decide)
  rw [acc_lanes cd K Z h n 0 hn (by decide), acc_lanes cd K Z h n 1 hn (by decide)]
  simp only [Nat.add_zero] at x0 ⊢
  rw [show 4*n+2+1 = 4*n+3 by omega]
  unfold OFFW at x0 x1 x2 x3
  rw [dbias_eq, wadd_lanes _ _ _ _ (by unfold BB; omega), wsub_lanes _ _ _ _ (by unfold BB; omega)
    (by unfold BB; omega) (by unfold BB; omega)]
  obtain ⟨⟨-, -, -, -, kl, kh⟩, -, -, -, -, c1, c2⟩ := tw_facts n hn
  apply toNat_cast
  rw [topForm _ _ _ _ _ (by
      have := mul_lt_of (lo (twTab.getD n (0, 0, 0)).2.2) (BB + rawX K Z (4*n) - rawX K Z (4*n+1)) (2^23) (2^52) kl (by unfold BB; omega)
      omega) (by
      have := mul_lt_of (lo (twTab.getD n (0, 0, 0)).2.2) (BB + rawX K Z (4*n) - rawX K Z (4*n+1)) (2^23) (2^52) kl (by unfold BB; omega)
      have := mul_lt_of (lo (twTab.getD n (0, 0, 0)).2.2) (BB + rawX K Z (4*n+2) - rawX K Z (4*n+3)) (2^23) (2^52) kl (by unfold BB; omega)
      have := mul_lt_of (hi (twTab.getD n (0, 0, 0)).2.2) (BB + rawX K Z (4*n) - rawX K Z (4*n+1)) (2^23) (2^52) kh (by unfold BB; omega)
      omega) c1 c2]
  rw [g4c n 3 (by decide)]
  simp only [m4c n 3 (by decide)]
  rw [Int.ofNat_sub (by unfold BB; omega), Int.ofNat_sub (by unfold BB; omega)]
  simp only [Int.natCast_add]
  have e1 : ((BB : Int) + (rawX K Z (4*n) : Int) - (rawX K Z (4*n+1) : Int)) % q =
      ((rawX K Z (4*n) : Int) - (rawX K Z (4*n+1) : Int)) % q := by
    unfold BB q; omega
  have e2 : ((BB : Int) + (rawX K Z (4*n+2) : Int) - (rawX K Z (4*n+3) : Int)) % q =
      ((rawX K Z (4*n+2) : Int) - (rawX K Z (4*n+3) : Int)) % q := by
    unfold BB q; omega
  rw [cq_add (cq_mul e1 rfl) (cq_mul e2 rfl), ring3]

end L12b
