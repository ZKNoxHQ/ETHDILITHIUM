/- SPDX-License-Identifier: MIT
   Signed lanes. ADD, SUB and MUL by a constant act lane by lane on the
   integer combination a0 + 2^64 a1 + 2^128 a2 + 2^192 a3 taken modulo
   2^256, whatever the signs of the lanes. The recovery then reads the
   digits through the signed carry chain. signedPair, signedCarry and
   product are taken from verity/Inverse87.lean at 742604e. -/
import MLDSA.KS.Inv.Recover

namespace MLDSA.KS.Inv
open MLDSA MLDSA.KS

/-- Word of four signed lanes, lane 0 least significant. -/
def ipk (a0 a1 a2 a3 : Int) : Nat :=
  ((a0 + 2^64*a1 + 2^128*a2 + 2^192*a3) % 2^256).toNat

set_option maxRecDepth 20000 in
theorem ipk_cast (a0 a1 a2 a3 : Int) :
    ((ipk a0 a1 a2 a3 : Nat) : Int) = (a0 + 2^64*a1 + 2^128*a2 + 2^192*a3) % 2^256 := by
  unfold ipk
  exact Int.toNat_of_nonneg (Int.emod_nonneg _ (by decide))

theorem ipk_eq (n : Nat) (A : Int) (h : (n : Int) = A % 2^256) (a0 a1 a2 a3 : Int)
    (hA : A % 2^256 = (a0 + 2^64*a1 + 2^128*a2 + 2^192*a3) % 2^256) : n = ipk a0 a1 a2 a3 := by
  apply Int.ofNat.inj
  show (n : Int) = ((ipk a0 a1 a2 a3 : Nat) : Int)
  rw [ipk_cast, h, hA]

theorem M_cast : ((2^256 : Nat) : Int) = 2^256 := by norm_cast

theorem cast_wadd (a b : Nat) (A B : Int) (ha : (a:Int) = A % 2^256) (hb : (b:Int) = B % 2^256) :
    ((wadd a b : Nat) : Int) = (A + B) % 2^256 := by
  unfold wadd W
  rw [Int.natCast_emod, Int.natCast_add, ha, hb, M_cast, ← Int.add_emod]

theorem cast_wmul (c b : Nat) (B : Int) (hb : (b:Int) = B % 2^256) :
    ((wmul c b : Nat) : Int) = (c * B) % 2^256 := by
  unfold wmul W
  rw [Int.natCast_emod, Int.natCast_mul, hb, M_cast, Int.mul_emod, Int.emod_emod, ← Int.mul_emod]

set_option maxRecDepth 100000 in
theorem cast_wsub (a b : Nat) (A B : Int) (ha : (a:Int) = A % 2^256) (hb : (b:Int) = B % 2^256) :
    ((wsub a b : Nat) : Int) = (A - B) % 2^256 := by
  have hb' : b < 2^256 := by
    have hp : (0:Int) < 2^256 := by exact_mod_cast Nat.two_pow_pos 256
    have := Int.emod_lt_of_pos B hp
    omega
  unfold wsub W
  rw [Nat.mod_eq_of_lt hb', Int.natCast_emod, Int.natCast_add, Int.ofNat_sub (Nat.le_of_lt hb'), ha, hb, M_cast]
  have e : A % 2^256 + (2^256 - B % 2^256) = (A - B) + 2^256 * (1 + B / 2^256 - A / 2^256) := by
    rw [Int.emod_def A, Int.emod_def B]
    simp only [Int.mul_add, Int.mul_sub, Int.mul_one]
    omega
  rw [e, Int.add_mul_emod_self_left]

theorem ipk_wadd (a0 a1 a2 a3 b0 b1 b2 b3 : Int) :
    wadd (ipk a0 a1 a2 a3) (ipk b0 b1 b2 b3) = ipk (a0+b0) (a1+b1) (a2+b2) (a3+b3) := by
  apply Int.ofNat.inj
  show ((wadd _ _ : Nat) : Int) = ((ipk _ _ _ _ : Nat) : Int)
  rw [cast_wadd _ _ _ _ (ipk_cast ..) (ipk_cast ..), ipk_cast]
  congr 1; omega

theorem ipk_wsub (a0 a1 a2 a3 b0 b1 b2 b3 : Int) :
    wsub (ipk a0 a1 a2 a3) (ipk b0 b1 b2 b3) = ipk (a0-b0) (a1-b1) (a2-b2) (a3-b3) := by
  apply Int.ofNat.inj
  show ((wsub _ _ : Nat) : Int) = ((ipk _ _ _ _ : Nat) : Int)
  rw [cast_wsub _ _ _ _ (ipk_cast ..) (ipk_cast ..), ipk_cast]
  congr 1; omega

theorem ipk_wmul (c : Nat) (a0 a1 a2 a3 : Int) :
    wmul c (ipk a0 a1 a2 a3) = ipk (c*a0) (c*a1) (c*a2) (c*a3) := by
  apply Int.ofNat.inj
  show ((wmul _ _ : Nat) : Int) = ((ipk _ _ _ _ : Nat) : Int)
  rw [cast_wmul _ _ _ (ipk_cast ..), ipk_cast]
  congr 1
  simp only [Int.mul_add]
  rw [Int.mul_left_comm (c : Int) (2^64), Int.mul_left_comm (c : Int) (2^128), Int.mul_left_comm (c : Int) (2^192)]

theorem ipk_wmul' (c : Nat) (a0 a1 a2 a3 : Int) :
    wmul (ipk a0 a1 a2 a3) c = ipk (c*a0) (c*a1) (c*a2) (c*a3) := by
  rw [← ipk_wmul]; unfold wmul; rw [Nat.mul_comm]

theorem pk_ipk (a0 a1 a2 a3 : Nat) (h0 : a0 < 2^64) (h1 : a1 < 2^64) (h2 : a2 < 2^64) (h3 : a3 < 2^64) :
    pk a0 a1 a2 a3 = ipk a0 a1 a2 a3 := by
  apply Int.ofNat.inj
  show ((pk _ _ _ _ : Nat) : Int) = ((ipk _ _ _ _ : Nat) : Int)
  rw [ipk_cast]
  have c64 : ((2^64 : Nat) : Int) = 2^64 := by norm_cast
  have c128 : ((2^128 : Nat) : Int) = 2^128 := by norm_cast
  have c192 : ((2^192 : Nat) : Int) = 2^192 := by norm_cast
  unfold pk
  rw [Int.natCast_add, Int.natCast_add, Int.natCast_add, Int.natCast_mul, Int.natCast_mul, Int.natCast_mul, c64, c128, c192]
  rw [Int.emod_eq_of_lt (by omega) (by omega)]

theorem ipk_pk (a0 a1 a2 a3 : Int) (h0 : 0 ≤ a0 ∧ a0 < 2^64) (h1 : 0 ≤ a1 ∧ a1 < 2^64)
    (h2 : 0 ≤ a2 ∧ a2 < 2^64) (h3 : 0 ≤ a3 ∧ a3 < 2^64) :
    ipk a0 a1 a2 a3 = pk a0.toNat a1.toNat a2.toNat a3.toNat := by
  rw [pk_ipk _ _ _ _ (by omega) (by omega) (by omega) (by omega)]
  rw [Int.toNat_of_nonneg h0.1, Int.toNat_of_nonneg h1.1, Int.toNat_of_nonneg h2.1, Int.toNat_of_nonneg h3.1]

/-! Verity's signed recovery. -/

abbrev qI : Int := 8380417
abbrev bI : Int := 18446744073709551616
def weight (r : Int) := (bI*r + qI - 1) / qI + 2048

theorem weight_factor (r : Nat) : ((factor r : Nat) : Int) = weight r := by
  unfold factor weight qI bI; omega

theorem product (r z : Int) (hz : 0 ≤ z) :
    bI*(r*z)+2048*qI*z ≤ qI*(weight r*z) ∧
    qI*(weight r*z) ≤ bI*(r*z)+2049*qI*z := by
  have ha : bI*r + 2048*qI ≤ qI * weight r := by
    unfold weight bI qI
    omega
  have hb : qI * weight r ≤ bI*r + 2049*qI := by
    unfold weight bI qI
    omega
  constructor
  · simpa only [Int.add_mul, Int.mul_assoc] using Int.mul_le_mul_of_nonneg_right ha hz
  · simpa only [Int.add_mul, Int.mul_assoc] using Int.mul_le_mul_of_nonneg_right hb hz

theorem signedPair (x y r s carry : Int)
    (hx : 5*qI < x ∧ x < 98*qI) (hy : -qI < y ∧ y < 8*qI)
    (hc : -qI ≤ carry ∧ carry ≤ 106*qI) :
    let raw := weight r*x + weight s*y + carry
    let lane := raw % bI
    let masked := lane / 4294967296 * 4294967296
    (qI*masked) / bI = (r*x+s*y) % qI := by
  dsimp only [qI, bI] at *
  have ha := product r x (by omega)
  have hb := product s (y+8380417) (by omega)
  have hd := product s 8380417 (by omega)
  simp only [Int.mul_add, qI, bI] at ha hb hd
  have block : (weight r*x + weight s*y + carry) / 18446744073709551616 =
      (r*x+s*y) / 8380417 := by omega
  omega

theorem signedCarry (x y r s carry : Int)
    (hx : 5*qI < x ∧ x < 98*qI) (hy : -qI < y ∧ y < 8*qI)
    (hr : 0 ≤ r ∧ r < qI) (hs : 0 ≤ s ∧ s < qI)
    (hc : -qI ≤ carry ∧ carry ≤ 106*qI) :
    let cOut := (weight r*x + weight s*y + carry) / bI
    (-qI) ≤ cOut ∧ cOut ≤ 106*qI := by
  dsimp only [qI, bI] at *
  have ha : 0 ≤ weight r ∧ weight r ≤ bI := by unfold weight bI qI; omega
  have hb : 0 ≤ weight s ∧ weight s ≤ bI := by unfold weight bI qI; omega
  have ax := Int.mul_nonneg ha.1 (show 0 ≤ x by omega)
  have bx := Int.mul_le_mul_of_nonneg_right ha.2 (show 0 ≤ x by omega)
  have ay := Int.mul_le_mul_of_nonneg_left (show 1-8380417 ≤ y by omega) hb.1
  have by' := Int.mul_le_mul_of_nonneg_left (show y ≤ 8*8380417 by omega) hb.1
  unfold bI at ha hb bx
  omega

/-! Recovery of a word of signed weighted pairs. -/

/-- Bounds of one signed pair. -/
def SP (x y : Int) : Prop := (5*qI < x ∧ x < 98*qI) ∧ (-qI < y ∧ y < 8*qI)

/-- Lane decoding of a residue: Nat form of the Int residue. -/
def res (r s : Nat) (x y : Int) : Nat := ((r*x + s*y) % qI).toNat

theorem lane_dec (x y : Int) (r s : Nat) (c : Int) (h : SP x y) (hc : -qI ≤ c ∧ c ≤ 106*qI) :
    8380417 * (((weight r*x + weight s*y + c) % bI).toNat / 2^32 * 2^32) / 2^64 = res r s x y := by
  have e := signedPair x y r s c h.1 h.2 hc
  dsimp only at e
  unfold res
  have h0 : 0 ≤ (weight r*x + weight s*y + c) % bI := Int.emod_nonneg _ (by decide)
  have h1 : 0 ≤ (↑r * x + ↑s * y) % qI := Int.emod_nonneg _ (by decide)
  generalize (weight r*x + weight s*y + c) % bI = v at e h0 ⊢
  generalize (↑r * x + ↑s * y) % qI = T at e h1 ⊢
  obtain ⟨n, rfl⟩ := Int.eq_ofNat_of_zero_le h0
  obtain ⟨m, rfl⟩ := Int.eq_ofNat_of_zero_le h1
  simp only [Int.toNat_natCast]
  have hq : qI = 8380417 := rfl
  have hb : bI = 18446744073709551616 := rfl
  rw [hq, hb] at e
  omega

theorem carry_ok (x y : Int) (r s : Nat) (c : Int) (h : SP x y) (hr : r < 8380417) (hs : s < 8380417)
    (hc : -qI ≤ c ∧ c ≤ 106*qI) :
    -qI ≤ (weight r*x + weight s*y + c) / bI ∧ (weight r*x + weight s*y + c) / bI ≤ 106*qI :=
  signedCarry x y r s c h.1 h.2 (by have hq : qI = 8380417 := rfl; omega) (by have hq : qI = 8380417 := rfl; omega) hc

theorem res_lt (r s : Nat) (x y : Int) : res r s x y < 8380417 := by
  unfold res qI; omega

set_option maxRecDepth 20000 in
theorem rec_ipk (r s : Nat) (hr : r < 8380417) (hs : s < 8380417) (x0 x1 x2 x3 y0 y1 y2 y3 : Int)
    (h0 : SP x0 y0) (h1 : SP x1 y1) (h2 : SP x2 y2) (h3 : SP x3 y3) :
    rec (ipk (factor r*x0 + factor s*y0) (factor r*x1 + factor s*y1) (factor r*x2 + factor s*y2)
      (factor r*x3 + factor s*y3)) = pk (res r s x0 y0) (res r s x1 y1) (res r s x2 y2) (res r s x3 y3) := by
  simp only [weight_factor]
  -- signed digits
  generalize hz0 : weight r*x0 + weight s*y0 = z0
  generalize hz1 : weight r*x1 + weight s*y1 = z1
  generalize hz2 : weight r*x2 + weight s*y2 = z2
  generalize hz3 : weight r*x3 + weight s*y3 = z3
  have c0 : -qI ≤ (0:Int) ∧ (0:Int) ≤ 106*qI := by decide
  have k1 := carry_ok x0 y0 r s 0 h0 hr hs c0
  rw [Int.add_zero, hz0] at k1
  have k2 := carry_ok x1 y1 r s _ h1 hr hs k1
  rw [hz1] at k2
  have k3 := carry_ok x2 y2 r s _ h2 hr hs k2
  rw [hz2] at k3
  have f0 := lane_dec x0 y0 r s 0 h0 c0
  rw [Int.add_zero, hz0] at f0
  have f1 := lane_dec x1 y1 r s _ h1 k1
  rw [hz1] at f1
  have f2 := lane_dec x2 y2 r s _ h2 k2
  rw [hz2] at f2
  have f3 := lane_dec x3 y3 r s _ h3 k3
  rw [hz3] at f3
  have hX : ipk z0 z1 z2 z3 = pk (z0 % bI).toNat ((z1 + z0/bI) % bI).toNat
      ((z2 + (z1 + z0/bI)/bI) % bI).toNat ((z3 + (z2 + (z1 + z0/bI)/bI)/bI) % bI).toNat := by
    have hb : bI = 18446744073709551616 := rfl
    apply Int.ofNat.inj
    show ((ipk z0 z1 z2 z3 : Nat) : Int) = ((pk _ _ _ _ : Nat) : Int)
    rw [ipk_cast]
    have c64 : ((2^64 : Nat) : Int) = 2^64 := by norm_cast
    have c128 : ((2^128 : Nat) : Int) = 2^128 := by norm_cast
    have c192 : ((2^192 : Nat) : Int) = 2^192 := by norm_cast
    unfold pk
    rw [Int.natCast_add, Int.natCast_add, Int.natCast_add, Int.natCast_mul, Int.natCast_mul, Int.natCast_mul, c64, c128, c192]
    have nn (v : Int) : 0 ≤ v % bI := Int.emod_nonneg _ (by decide)
    rw [Int.toNat_of_nonneg (nn _), Int.toNat_of_nonneg (nn _), Int.toNat_of_nonneg (nn _), Int.toNat_of_nonneg (nn _)]
    rw [hb]
    omega
  have hb : bI = 18446744073709551616 := rfl
  have lt (v : Int) : (v % bI).toNat < 2^64 := by rw [hb]; omega
  rw [hX, rec_pk _ _ _ _ (lt _) (lt _) (lt _) (lt _), f0, f1, f2, f3]

theorem rec_eq (r s : Nat) (hr : r < 8380417) (hs : s < 8380417) (x0 x1 x2 x3 y0 y1 y2 y3 z0 z1 z2 z3 : Int)
    (h0 : SP x0 y0) (h1 : SP x1 y1) (h2 : SP x2 y2) (h3 : SP x3 y3)
    (e0 : z0 = factor r*x0 + factor s*y0) (e1 : z1 = factor r*x1 + factor s*y1)
    (e2 : z2 = factor r*x2 + factor s*y2) (e3 : z3 = factor r*x3 + factor s*y3) :
    rec (ipk z0 z1 z2 z3) = pk (res r s x0 y0) (res r s x1 y1) (res r s x2 y2) (res r s x3 y3) := by
  subst e0 e1 e2 e3; exact rec_ipk r s hr hs _ _ _ _ _ _ _ _ h0 h1 h2 h3

/-- Simp forms: the signed term first, or a single product. -/
theorem rec_swap (r s : Nat) (hr : r < 8380417) (hs : s < 8380417) (x0 x1 x2 x3 y0 y1 y2 y3 : Int)
    (h0 : SP x0 y0) (h1 : SP x1 y1) (h2 : SP x2 y2) (h3 : SP x3 y3) :
    rec (ipk (factor s*y0 + factor r*x0) (factor s*y1 + factor r*x1) (factor s*y2 + factor r*x2)
      (factor s*y3 + factor r*x3)) = pk (res r s x0 y0) (res r s x1 y1) (res r s x2 y2) (res r s x3 y3) :=
  rec_eq r s hr hs _ _ _ _ _ _ _ _ _ _ _ _ h0 h1 h2 h3 (Int.add_comm _ _) (Int.add_comm _ _)
    (Int.add_comm _ _) (Int.add_comm _ _)

theorem rec_one (r : Nat) (hr : r < 8380417) (x0 x1 x2 x3 : Int)
    (h0 : SP x0 0) (h1 : SP x1 0) (h2 : SP x2 0) (h3 : SP x3 0) :
    rec (ipk (factor r*x0) (factor r*x1) (factor r*x2) (factor r*x3)) =
      pk (res r 0 x0 0) (res r 0 x1 0) (res r 0 x2 0) (res r 0 x3 0) :=
  rec_eq r 0 hr (by decide) _ _ _ _ _ _ _ _ _ _ _ _ h0 h1 h2 h3 (by omega) (by omega) (by omega) (by omega)

theorem pk_res (r0 s0 r1 s1 r2 s2 r3 s3 : Nat) (x0 y0 x1 y1 x2 y2 x3 y3 : Int) :
    pk (res r0 s0 x0 y0) (res r1 s1 x1 y1) (res r2 s2 x2 y2) (res r3 s3 x3 y3) =
      ipk (res r0 s0 x0 y0) (res r1 s1 x1 y1) (res r2 s2 x2 y2) (res r3 s3 x3 y3) :=
  pk_ipk _ _ _ _ (Nat.lt_trans (res_lt ..) (by decide)) (Nat.lt_trans (res_lt ..) (by decide))
    (Nat.lt_trans (res_lt ..) (by decide)) (Nat.lt_trans (res_lt ..) (by decide))

theorem rec_fold (X : Nat) : wand LO (wmulmod SC (wand HI X) MX) = rec X := rfl

theorem wand_HI (X : Nat) : wand X HI = wand HI X := by unfold wand; exact Nat.and_comm _ _
theorem wand_LO (X : Nat) : wand X LO = wand LO X := by unfold wand; exact Nat.and_comm _ _
theorem wmulmod_SC (X : Nat) : wmulmod X SC MX = wmulmod SC X MX := by
  unfold wmulmod; rw [Nat.mul_comm]

/-- Word from four lanes. -/
def W4 (f : Nat → Int) : Nat := ipk (f 0) (f 1) (f 2) (f 3)

end MLDSA.KS.Inv
