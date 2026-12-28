/- SPDX-License-Identifier: MIT
   L16c: a product by a Plantard multiplier (MULMOD modulo 2^224 + 1) of a word of residues one lane up,
   and the phase of a deferred sum. -/
import L16c.AbsR

set_option autoImplicit false
set_option linter.unusedSimpArgs false

namespace L16c
open MLDSA.KS

/-- A word of residues one lane up: lane t at bit 56 (t + 1), each in [0, q). -/
def ResW (X : Nat) (r : L4) : Prop :=
  (∀ t, t < 4 → 0 ≤ r.get t ∧ r.get t ≤ 8380416) ∧ (X : Int) = 72057594037927936 * lsum r

/-- X holds the residues of m. -/
def RelR (X : Nat) (m : L4) : Prop :=
  ∃ r : L4, ResW X r ∧ ∀ t, t < 4 → (8380417 : Int) ∣ r.get t - m.get t

/-! Multipliers. c = K 2^56 mod (2^224 + 1) holds the four Plantard multipliers c_t = b_t q^-1 mod 2^56,
    b_t = c_t q mod 2^56, and the element of S they stand for is w_t = −b_t 2^-56 mod q. -/

def cOf (K : Nat) : Nat := K * 72057594037927936 % NP
def cL (K : Nat) : L4 := ⟨dg 0 (cOf K), dg 1 (cOf K), dg 2 (cOf K), dg 3 (cOf K)⟩
def bL (K : Nat) : L4 :=
  ⟨dg 0 (cOf K) * 8380417 % 72057594037927936, dg 1 (cOf K) * 8380417 % 72057594037927936,
   dg 2 (cOf K) * 8380417 % 72057594037927936, dg 3 (cOf K) * 8380417 % 72057594037927936⟩
def wv (b : Int) : Int := (8380417 - b % 8380417) * 8044825 % 8380417
def wmap (b : L4) : L4 := ⟨wv b.x0, wv b.x1, wv b.x2, wv b.x3⟩
def wL (K : Nat) : L4 := wmap (bL K)

/-- K is a multiplier whose b lanes are at most bh. -/
def MulOK (K : Nat) (bh : L4) : Prop :=
  cOf K < 26959946667150639794667015087019630673637144422540572481103610249216 ∧
    (bL K).x0 ≤ bh.x0 ∧ (bL K).x1 ≤ bh.x1 ∧ (bL K).x2 ≤ bh.x2 ∧ (bL K).x3 ≤ bh.x3

def mulOKb (K : Nat) (bh : L4) : Bool :=
  decide (cOf K < 26959946667150639794667015087019630673637144422540572481103610249216) &&
    decide ((bL K).x0 ≤ bh.x0) && decide ((bL K).x1 ≤ bh.x1) && decide ((bL K).x2 ≤ bh.x2) &&
    decide ((bL K).x3 ≤ bh.x3)

theorem mulOK_of (K : Nat) (bh : L4) (h : mulOKb K bh = true) : MulOK K bh := by
  simp only [mulOKb, Bool.and_eq_true, decide_eq_true_eq] at h
  exact ⟨h.1.1.1.1, h.1.1.1.2, h.1.1.2, h.1.2, h.2⟩

def q1 : Int := 8380416

/-- Bounds of the lanes of r y for lanes of r in [0, q − 1] and of y in [0, Y]. -/
def loF (Y : L4) : L4 := ⟨-q1 * (Y.x1 + Y.x2 + Y.x3), -q1 * (Y.x2 + Y.x3), -q1 * Y.x3, 0⟩
def hiF (Y : L4) : L4 := ⟨q1 * Y.x0, q1 * (Y.x1 + Y.x0), q1 * (Y.x2 + Y.x1 + Y.x0), q1 * (Y.x3 + Y.x2 + Y.x1 + Y.x0)⟩

def lamLo : L4 := ⟨-3 * q1, -2 * q1, -q1, 0⟩
def lamHi : L4 := ⟨q1, 2 * q1, 3 * q1, 4 * q1⟩

/-- The abstract value of a product of residues (lanes ≤ q − 1) by a multiplier with b lanes ≤ bh. -/
def elem (bh : L4) : AbsV :=
  ⟨loF bh, hiF bh, carLo lamLo lamHi, carHi lamLo lamHi, lamLo, lamHi, 0, 1, true⟩

theorem lsum_mul (x y : L4) : lsum x * lsum y - lsum (nmul x y) =
    (NP : Int) * (x.x1*y.x3 + x.x2*y.x2 + x.x3*y.x1 + 72057594037927936*(x.x2*y.x3 + x.x3*y.x2) +
      5192296858534827628530496329220096*(x.x3*y.x3)) := by
  obtain ⟨x0, x1, x2, x3⟩ := x
  obtain ⟨y0, y1, y2, y3⟩ := y
  simp only [lsum, nmul, NP]
  grind

theorem nmul_dvd_right (n : Int) (x y : L4) (h0 : n ∣ y.x0) (h1 : n ∣ y.x1) (h2 : n ∣ y.x2) (h3 : n ∣ y.x3)
    (t : Nat) : n ∣ (nmul x y).get t := by
  obtain ⟨a, ha⟩ := h0; obtain ⟨b, hb⟩ := h1; obtain ⟨c, hc⟩ := h2; obtain ⟨d, hd⟩ := h3
  obtain ⟨x0, x1, x2, x3⟩ := x
  obtain ⟨y0, y1, y2, y3⟩ := y
  simp only at ha hb hc hd
  subst ha hb hc hd
  match t with
  | 0 => exact ⟨x0*a - x1*d - x2*c - x3*b, by simp only [nmul, L4.get]; grind⟩
  | 1 => exact ⟨x0*b + x1*a - x2*d - x3*c, by simp only [nmul, L4.get]; grind⟩
  | 2 => exact ⟨x0*c + x1*b + x2*a - x3*d, by simp only [nmul, L4.get]; grind⟩
  | _ + 3 => exact ⟨x0*d + x1*c + x2*b + x3*a, by simp only [nmul, L4.get]; grind⟩

theorem nmul_comm (x y : L4) : nmul x y = nmul y x := by
  obtain ⟨x0, x1, x2, x3⟩ := x
  obtain ⟨y0, y1, y2, y3⟩ := y
  simp only [nmul, L4.mk.injEq]
  refine ⟨by grind, by grind, by grind, by grind⟩

theorem nmul_add_right (x y z : L4) (t : Nat) : (nmul x (y.add z)).get t = (nmul x y).get t + (nmul x z).get t := by
  obtain ⟨x0, x1, x2, x3⟩ := x
  obtain ⟨y0, y1, y2, y3⟩ := y
  obtain ⟨z0, z1, z2, z3⟩ := z
  match t with
  | 0 => simp only [nmul, L4.add, L4.get]; grind
  | 1 => simp only [nmul, L4.add, L4.get]; grind
  | 2 => simp only [nmul, L4.add, L4.get]; grind
  | _ + 3 => simp only [nmul, L4.add, L4.get]; grind

theorem nmul_sub_left (x y z : L4) (t : Nat) : (nmul (x.sub y) z).get t = (nmul x z).get t - (nmul y z).get t := by
  obtain ⟨x0, x1, x2, x3⟩ := x
  obtain ⟨y0, y1, y2, y3⟩ := y
  obtain ⟨z0, z1, z2, z3⟩ := z
  match t with
  | 0 => simp only [nmul, L4.sub, L4.get]; grind
  | 1 => simp only [nmul, L4.sub, L4.get]; grind
  | 2 => simp only [nmul, L4.sub, L4.get]; grind
  | _ + 3 => simp only [nmul, L4.sub, L4.get]; grind

theorem lemA (r c b : L4) (t : Nat) : (nmul r c).get t * 8380417 - (nmul r b).get t =
    (nmul r ⟨c.x0 * 8380417 - b.x0, c.x1 * 8380417 - b.x1, c.x2 * 8380417 - b.x2, c.x3 * 8380417 - b.x3⟩).get t := by
  obtain ⟨r0, r1, r2, r3⟩ := r; obtain ⟨c0, c1, c2, c3⟩ := c; obtain ⟨b0, b1, b2, b3⟩ := b
  match t with
  | 0 => simp only [nmul, L4.get]; grind
  | 1 => simp only [nmul, L4.get]; grind
  | 2 => simp only [nmul, L4.get]; grind
  | _ + 3 => simp only [nmul, L4.get]; grind

theorem lemB (r m b w : L4) (t : Nat) : (nmul r b).get t + 72057594037927936 * (nmul m w).get t =
    (nmul r ⟨b.x0 + 72057594037927936 * w.x0, b.x1 + 72057594037927936 * w.x1, b.x2 + 72057594037927936 * w.x2,
      b.x3 + 72057594037927936 * w.x3⟩).get t + 72057594037927936 * (nmul w (m.sub r)).get t := by
  obtain ⟨r0, r1, r2, r3⟩ := r; obtain ⟨m0, m1, m2, m3⟩ := m; obtain ⟨b0, b1, b2, b3⟩ := b
  obtain ⟨w0, w1, w2, w3⟩ := w
  match t with
  | 0 => simp only [nmul, L4.get, L4.sub]; grind
  | 1 => simp only [nmul, L4.get, L4.sub]; grind
  | 2 => simp only [nmul, L4.get, L4.sub]; grind
  | _ + 3 => simp only [nmul, L4.get, L4.sub]; grind

theorem wv_ok (b : Int) : (8380417 : Int) ∣ b + 72057594037927936 * wv b := by
  unfold wv
  have h := Int.emod_emod_of_dvd b (show (8380417 : Int) ∣ 8380417 from Int.dvd_refl _)
  omega

theorem c_lsum (K : Nat) (h : cOf K < 26959946667150639794667015087019630673637144422540572481103610249216) :
    (cOf K : Int) = lsum (cL K) := by
  have e := hUe_t (cOf K) (Nat.lt_trans h (by decide))
  rw [Nat.div_eq_of_lt h] at e
  simp only [lsum, cL]
  generalize dg 0 (cOf K) = a0 at e ⊢
  generalize dg 1 (cOf K) = a1 at e ⊢
  generalize dg 2 (cOf K) = a2 at e ⊢
  generalize dg 3 (cOf K) = a3 at e ⊢
  generalize cOf K = c at e ⊢
  subst e
  omega

theorem pbd (x y X Y : Int) (hx : 0 ≤ x ∧ x ≤ X) (hy : 0 ≤ y ∧ y ≤ Y) : 0 ≤ x * y ∧ x * y ≤ X * Y :=
  ⟨Int.mul_nonneg hx.1 hy.1, Int.mul_le_mul hx.2 hy.2 hy.1 (Int.le_trans hx.1 hx.2)⟩

theorem nmul_bd (r y Y : L4) (hr : ∀ t, t < 4 → 0 ≤ r.get t ∧ r.get t ≤ 8380416)
    (hy : ∀ t, t < 4 → 0 ≤ y.get t ∧ y.get t ≤ Y.get t) (t : Nat) (ht : t < 4) :
    (loF Y).get t ≤ (nmul r y).get t ∧ (nmul r y).get t ≤ (hiF Y).get t := by
  obtain ⟨r0, r1, r2, r3⟩ := r; obtain ⟨y0, y1, y2, y3⟩ := y; obtain ⟨Y0, Y1, Y2, Y3⟩ := Y
  have a0 := hr 0 (by decide); have a1 := hr 1 (by decide); have a2 := hr 2 (by decide); have a3 := hr 3 (by decide)
  have c0 := hy 0 (by decide); have c1 := hy 1 (by decide); have c2 := hy 2 (by decide); have c3 := hy 3 (by decide)
  simp only [L4.get] at a0 a1 a2 a3 c0 c1 c2 c3
  have p00 := pbd _ _ _ _ a0 c0; have p01 := pbd _ _ _ _ a0 c1; have p02 := pbd _ _ _ _ a0 c2; have p03 := pbd _ _ _ _ a0 c3
  have p10 := pbd _ _ _ _ a1 c0; have p11 := pbd _ _ _ _ a1 c1; have p12 := pbd _ _ _ _ a1 c2; have p13 := pbd _ _ _ _ a1 c3
  have p20 := pbd _ _ _ _ a2 c0; have p21 := pbd _ _ _ _ a2 c1; have p22 := pbd _ _ _ _ a2 c2; have p23 := pbd _ _ _ _ a2 c3
  have p30 := pbd _ _ _ _ a3 c0; have p31 := pbd _ _ _ _ a3 c1; have p32 := pbd _ _ _ _ a3 c2; have p33 := pbd _ _ _ _ a3 c3
  match t, ht with
  | 0, _ => simp only [loF, hiF, nmul, L4.get, q1]; omega
  | 1, _ => simp only [loF, hiF, nmul, L4.get, q1]; omega
  | 2, _ => simp only [loF, hiF, nmul, L4.get, q1]; omega
  | 3, _ => simp only [loF, hiF, nmul, L4.get, q1]; omega

theorem cL_get (K t : Nat) (ht : t < 4) : (cL K).get t = (dg t (cOf K) : Int) := by
  match t, ht with
  | 0, _ => rfl
  | 1, _ => rfl
  | 2, _ => rfl
  | 3, _ => rfl

theorem bL_get (K t : Nat) (ht : t < 4) :
    (bL K).get t = (dg t (cOf K) : Int) * 8380417 % 72057594037927936 := by
  match t, ht with
  | 0, _ => simp only [bL, L4.get]
  | 1, _ => simp only [bL, L4.get]
  | 2, _ => simp only [bL, L4.get]
  | 3, _ => simp only [bL, L4.get]

theorem wmap_get (b : L4) (t : Nat) (ht : t < 4) : (wmap b).get t = wv (b.get t) := by
  obtain ⟨b0, b1, b2, b3⟩ := b
  match t, ht with
  | 0, _ => rfl
  | 1, _ => rfl
  | 2, _ => rfl
  | 3, _ => rfl

theorem wL_get (K t : Nat) (ht : t < 4) : (wL K).get t = wv ((bL K).get t) := wmap_get (bL K) t ht

theorem bh_get (K : Nat) (bh : L4) (hK : MulOK K bh) (t : Nat) (ht : t < 4) : (bL K).get t ≤ bh.get t := by
  obtain ⟨_, h0, h1, h2, h3⟩ := hK
  match t, ht with
  | 0, _ => exact h0
  | 1, _ => exact h1
  | 2, _ => exact h2
  | 3, _ => exact h3

/-- The product of a word of residues of mx by a multiplier K: MULMOD (K, X, 2^224 + 1) stands for mx w_K. -/
theorem rel_prod (K X : Nat) (bh mx : L4) (hK : MulOK K bh) (hX : RelR X mx) :
    Rel (elem bh) (wmulmod K X NP) (nmul mx (wL K)) := by
  obtain ⟨r, ⟨hr, hXr⟩, hrm⟩ := hX
  have hc : ∀ t, t < 4 → 0 ≤ (cL K).get t ∧ (cL K).get t ≤ (L4.cst 72057594037927936).get t := by
    intro t ht
    have hcst : (L4.cst 72057594037927936).get t = 72057594037927936 := by
      match t, ht with
      | 0, _ => rfl
      | 1, _ => rfl
      | 2, _ => rfl
      | 3, _ => rfl
    rw [cL_get K t ht, hcst]
    have := dg_lt t (cOf K)
    omega
  have hb : ∀ t, t < 4 → 0 ≤ (bL K).get t ∧ (bL K).get t ≤ bh.get t := by
    intro t ht
    refine ⟨?_, bh_get K bh hK t ht⟩
    rw [bL_get K t ht]; exact Int.emod_nonneg _ (by decide)
  have hcb : ∀ t, t < 4 → (72057594037927936 : Int) ∣ (cL K).get t * 8380417 - (bL K).get t := by
    intro t ht
    rw [cL_get K t ht, bL_get K t ht]
    rw [Int.emod_def]
    exact ⟨(dg t (cOf K) : Int) * 8380417 / 72057594037927936, by omega⟩
  -- the congruence of the product
  have hPlt : K * X % NP < NP := Nat.mod_lt _ (by decide)
  have hP : (NP : Int) ∣ lsum (nmul r (cL K)) - ((K * X % NP : Nat) : Int) := by
    have d1 := dvd_sub_mod (K * X) NP
    have d2 := dvd_sub_mod (K * 72057594037927936) NP
    have e2 := lsum_mul (cL K) r
    rw [nmul_comm] at e2
    have e3 := c_lsum K hK.1
    have e1 : lsum (nmul r (cL K)) - ((K * X % NP : Nat) : Int) =
        (((K * X : Nat) : Int) - ((K * X % NP : Nat) : Int)) -
          (((K * 72057594037927936 : Nat) : Int) - ((K * 72057594037927936 % NP : Nat) : Int)) * lsum r -
          (lsum (cL K) * lsum r - lsum (nmul r (cL K))) := by
      rw [Int.natCast_mul, Int.natCast_mul, hXr, ← e3]
      simp only [cOf]
      generalize ((K * 72057594037927936 % NP : Nat) : Int) = a
      generalize ((K * X % NP : Nat) : Int) = p
      generalize lsum r = l
      generalize lsum (nmul r (cL K)) = n
      generalize (K : Int) = k
      grind
    rw [e1, e2]
    exact Int.dvd_sub (Int.dvd_sub d1 (Int.dvd_mul_of_dvd_left d2)) (Int.dvd_mul_right _ _)
  have hLb : ∀ t, t < 4 → lamLo.get t * 72057594037927936 ≤ (nmul r (cL K)).get t ∧
      (nmul r (cL K)).get t ≤ lamHi.get t * 72057594037927936 := by
    intro t ht
    have := nmul_bd r (cL K) _ hr hc t ht
    match t, ht with
    | 0, _ => simp only [loF, hiF, lamLo, lamHi, L4.cst, L4.get, q1] at this ⊢; omega
    | 1, _ => simp only [loF, hiF, lamLo, lamHi, L4.cst, L4.get, q1] at this ⊢; omega
    | 2, _ => simp only [loF, hiF, lamLo, lamHi, L4.cst, L4.get, q1] at this ⊢; omega
    | 3, _ => simp only [loF, hiF, lamLo, lamHi, L4.cst, L4.get, q1] at this ⊢; omega
  have red := dg_red4 _ hPlt (nmul r (cL K)) lamLo lamHi (by
      have : lsum (nmul r (cL K)) - ((K * X % NP : Nat) : Int) =
          -(((K * X % NP : Nat) : Int) - lsum (nmul r (cL K))) := by omega
      exact hP) (by
      intro t ht
      match t, ht with
      | 0, _ => decide
      | 1, _ => decide
      | 2, _ => decide
      | 3, _ => decide) hLb
  refine ⟨Nat.lt_trans hPlt (by decide), ((K * X % NP : Nat) : Int), nmul r (cL K),
    fun _ => ⟨by simp only [elem, Int.zero_mul]; exact Int.natCast_nonneg _, ?_, ⟨0, by rw [wmulmod_eq]; omega⟩, ?_⟩, ?_⟩
  · simp only [elem, Int.one_mul]; exact Int.le_of_lt (Int.ofNat_lt.mpr hPlt)
  · have : lsum (nmul r (cL K)) - ((K * X % NP : Nat) : Int) =
        -(((K * X % NP : Nat) : Int) - lsum (nmul r (cL K))) := by omega
    rw [← Int.dvd_neg, ← this]; exact hP
  intro t ht
  obtain ⟨e, he1, he2, he3⟩ := red t ht
  have hF := nmul_bd r (bL K) bh hr hb t ht
  have hm : (8380417 : Int) ∣ (nmul r (bL K)).get t + 72057594037927936 * (nmul mx (wL K)).get t := by
    rw [lemB]
    refine Int.dvd_add (nmul_dvd_right _ _ _ ?_ ?_ ?_ ?_ t) (Int.dvd_mul_of_dvd_right (nmul_dvd_right _ _ _ ?_ ?_ ?_ ?_ t))
    · simp only [wL, wmap]; exact wv_ok (bL K).x0
    · simp only [wL, wmap]; exact wv_ok (bL K).x1
    · simp only [wL, wmap]; exact wv_ok (bL K).x2
    · simp only [wL, wmap]; exact wv_ok (bL K).x3
    · have := hrm 0 (by decide); simp only [L4.get] at this; simp only [L4.sub]
      rw [show mx.x0 - r.x0 = -(r.x0 - mx.x0) by omega]; exact Int.dvd_neg.mpr this
    · have := hrm 1 (by decide); simp only [L4.get] at this; simp only [L4.sub]
      rw [show mx.x1 - r.x1 = -(r.x1 - mx.x1) by omega]; exact Int.dvd_neg.mpr this
    · have := hrm 2 (by decide); simp only [L4.get] at this; simp only [L4.sub]
      rw [show mx.x2 - r.x2 = -(r.x2 - mx.x2) by omega]; exact Int.dvd_neg.mpr this
    · have := hrm 3 (by decide); simp only [L4.get] at this; simp only [L4.sub]
      rw [show mx.x3 - r.x3 = -(r.x3 - mx.x3) by omega]; exact Int.dvd_neg.mpr this
  have hL : LamOK (lamLo.get t) (lamHi.get t) ((nmul r (cL K)).get t) ((nmul r (bL K)).get t) := by
    refine ⟨(hLb t ht).1, (hLb t ht).2, ?_⟩
    rw [lemA]
    exact nmul_dvd_right _ _ _ (hcb 0 (by decide)) (hcb 1 (by decide)) (hcb 2 (by decide)) (hcb 3 (by decide)) t
  have hred : (72057594037927936 : Int) ∣ (dg t (wmulmod K X NP) : Int) - (if false = true then
      -(nmul r (cL K)).get t else (nmul r (cL K)).get t) - e := by
    simp only [Bool.false_eq_true, ite_false, wmulmod_eq]; exact he3
  have := lane_rot false _ _ _ _ _ _ _ _ e _ _ hF hm hL hred ⟨he1, he2⟩
  simp only [Bool.false_eq_true, ite_false] at this
  exact ⟨_, e, this.1, fun _ => this.2⟩

end L16c
