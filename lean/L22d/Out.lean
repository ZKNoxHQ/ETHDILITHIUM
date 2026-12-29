/- SPDX-License-Identifier: MIT
   L22d: the checks on the abstract values left by a run (L22d/Abs.lean) and what they give.

   * `linOK Γ a lo hi G`: the value is a form whose four lanes lie in [lo, hi] and are, modulo q, the packed
     vector G applied to the inputs of the lane (`linOK_sound`); used after the first pass (G = gtab 3).
   * `outOK Γ a neg K1 K2 G`: the value is the packed output word of two dot products with the keys K1, K2 of
     a word whose lanes lie in [0, 16q] and are G applied to the inputs (G = gtab 6); `outOK_sound` evaluates
     the word: `res S1 + 2^64 res S2` with S = e0 c0 ± e1 c1 + e2 c2 ± e3 c3, c_l = cpw K l. -/
import L22d.Abs
set_option autoImplicit false

namespace L22d
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Inv MLDSA.KS.Fwd L6e

/-! ## Forms with an interval and a packed meaning -/

def fChk (Γ : List Var) (f : Form) (lo hi : Int) (G : Nat) : Bool :=
  scopedT Γ.length f.t && decide (lo ≤ (iv Γ f).1) && decide ((iv Γ f).2 ≤ hi) &&
    decide (((meanP Γ f.t).2.2 + f.c) % 8380417 = 0) && decide ((meanP Γ f.t).2.1 < PB) &&
    congP 64 1 (meanP Γ f.t).1 G

theorem fChk_sound (x ρ : Nat → Nat → Int) (Γ : List Var) (f : Form) (lo hi : Int) (G : Nat) (hv : Valid x ρ Γ)
    (h : fChk Γ f lo hi G = true) (i : Nat) (hi4 : i < 4) :
    lo ≤ f.eval (ρ i) ∧ f.eval (ρ i) ≤ hi ∧ f.eval (ρ i) % 8380417 = evP 64 G (x i) % 8380417 := by
  unfold fChk at h
  simp only [Bool.and_eq_true, decide_eq_true_eq] at h
  obtain ⟨⟨⟨⟨⟨hsc, hlo⟩, hhi⟩, hc0⟩, hβ⟩, hcong⟩ := h
  have hI := iv_sound Γ (ρ i) f hsc (fun k hk => ⟨(hv k hk i hi4).1, (hv k hk i hi4).2.1⟩)
  have hmean := meanP_sound Γ (ρ i) (x i) f.t hsc (fun k hk => (hv k hk i hi4).2.2)
  have hE := hmean.evP hβ
  have hC := congP_sound 64 1 _ _ (x i) hcong
  rw [Int.natCast_one, Int.one_mul] at hC
  have hev : f.eval (ρ i) = f.c + evT (ρ i) f.t := rfl
  refine ⟨by omega, by omega, ?_⟩
  rw [← hC, ← hE, hev]
  generalize (meanP Γ f.t).2.2 = M2 at hc0 ⊢
  generalize evT (ρ i) f.t = T
  omega

/-! ## After the first pass -/

def linOK (Γ : List Var) (a : AW) (lo hi : Int) (G : Nat) : Bool :=
  match a with
  | .lin f => fChk Γ f lo hi G
  | _ => false

theorem linOK_sound (x ρ : Nat → Nat → Int) (Γ : List Var) (a : AW) (lo hi : Int) (G w : Nat) (hv : Valid x ρ Γ)
    (hr : RepW ρ w a) (h : linOK Γ a lo hi G = true) :
    ∃ e : Nat → Int, w = ipk (e 0) (e 1) (e 2) (e 3) ∧
      ∀ i, i < 4 → lo ≤ e i ∧ e i ≤ hi ∧ e i % 8380417 = evP 64 G (x i) % 8380417 := by
  cases a with
  | lin f =>
    exact ⟨fun i => f.eval (ρ i), hr, fun i hi4 => fChk_sound x ρ Γ f lo hi G hv h i hi4⟩
  | _ => simp [linOK] at h

/-! ## The dot products -/

/-- The signed sum of a dot product: lanes 1 and 3 negated when `neg`, weights c_l = cpw K l. -/
def dotS4 (neg : Bool) (K : Nat) (e0 e1 e2 e3 : Int) : Int :=
  if neg then e0 * (cpw K 0 : Int) - e1 * (cpw K 1 : Int) + e2 * (cpw K 2 : Int) - e3 * (cpw K 3 : Int)
  else e0 * (cpw K 0 : Int) + e1 * (cpw K 1 : Int) + e2 * (cpw K 2 : Int) + e3 * (cpw K 3 : Int)

theorem D13_pk : D13 = pk (2 ^ 27 - 1) 134086672 (2 ^ 27 - 1) 134086672 := by decide

theorem prod_bound (e c : Int) (h0 : 0 ≤ e) (h1 : e ≤ 134086672) (c0 : 0 ≤ c) (c1 : c < 2 ^ 224) :
    0 ≤ e * c ∧ e * c ≤ 134086672 * 2 ^ 224 := by
  refine ⟨Int.mul_nonneg h0 c0, ?_⟩
  calc e * c ≤ 134086672 * c := Int.mul_le_mul_of_nonneg_right h1 c0
    _ ≤ 134086672 * 2 ^ 224 := Int.mul_le_mul_of_nonneg_left (by omega) (by decide)

theorem mod_q_cast (y : Nat) : ((wmod y q : Nat) : Int) = (y : Int) % 8380417 := by
  unfold wmod
  rw [if_neg (by decide)]
  exact Int.natCast_emod y 8380417

theorem res_of (z : Nat) (P : Int) (h : (z : Int) = P % 8380417) : z = KS.res P := by
  unfold KS.res
  have : (q : Int) = 8380417 := rfl
  rw [this, ← h]
  rfl

theorem res_lt (P : Int) : KS.res P < 8380417 := by
  unfold KS.res
  have e : (q : Int) = 8380417 := rfl
  rw [e]
  have h0 := Int.emod_nonneg P (show (8380417 : Int) ≠ 0 by decide)
  have h1 := Int.emod_lt_of_pos P (show (0 : Int) < 8380417 by decide)
  generalize P % 8380417 = r at *
  omega

theorem pk_cast (a0 a1 a2 a3 : Nat) :
    ((pk a0 a1 a2 a3 : Nat) : Int) = (a0 : Int) + 2^64 * (a1 : Int) + 2^128 * (a2 : Int) + 2^192 * (a3 : Int) := by
  unfold pk; omega

/-- **The dot product of a word with lanes in [0, 16q]** (the odd lanes negated modulo 16q when `neg`). -/
theorem dot_word (e0 e1 e2 e3 : Int) (b0 : 0 ≤ e0 ∧ e0 ≤ 134086672) (b1 : 0 ≤ e1 ∧ e1 ≤ 134086672)
    (b2 : 0 ≤ e2 ∧ e2 ≤ 134086672) (b3 : 0 ≤ e3 ∧ e3 ≤ 134086672) (neg : Bool) (K : Nat)
    (hK : ∀ l, l < 4 → cpw K l < 2 ^ 224) :
    wmod (wmul (if neg then wsub D13 (wxor X13 (ipk e0 e1 e2 e3)) else ipk e0 e1 e2 e3) K) q =
      KS.res (dotS4 neg K e0 e1 e2 e3) := by
  have k0 := hK 0 (by decide)
  have k1 := hK 1 (by decide)
  have k2 := hK 2 (by decide)
  have k3 := hK 3 (by decide)
  have c0 : (0 : Int) ≤ cpw K 0 ∧ (cpw K 0 : Int) < 2 ^ 224 := ⟨Int.natCast_nonneg _, by exact_mod_cast k0⟩
  have c1 : (0 : Int) ≤ cpw K 1 ∧ (cpw K 1 : Int) < 2 ^ 224 := ⟨Int.natCast_nonneg _, by exact_mod_cast k1⟩
  have c2 : (0 : Int) ≤ cpw K 2 ∧ (cpw K 2 : Int) < 2 ^ 224 := ⟨Int.natCast_nonneg _, by exact_mod_cast k2⟩
  have c3 : (0 : Int) ≤ cpw K 3 ∧ (cpw K 3 : Int) < 2 ^ 224 := ⟨Int.natCast_nonneg _, by exact_mod_cast k3⟩
  have hL : ipk e0 e1 e2 e3 = pk e0.toNat e1.toNat e2.toNat e3.toNat :=
    ipk_pk _ _ _ _ ⟨b0.1, by omega⟩ ⟨b1.1, by omega⟩ ⟨b2.1, by omega⟩ ⟨b3.1, by omega⟩
  have t0 : ((e0.toNat : Nat) : Int) = e0 := Int.toNat_of_nonneg b0.1
  have t1 : ((e1.toNat : Nat) : Int) = e1 := Int.toNat_of_nonneg b1.1
  have t2 : ((e2.toNat : Nat) : Int) = e2 := Int.toNat_of_nonneg b2.1
  have t3 : ((e3.toNat : Nat) : Int) = e3 := Int.toNat_of_nonneg b3.1
  rw [hL]
  cases neg with
  | false =>
    simp only [Bool.false_eq_true, ite_false, dotS4]
    apply res_of
    rw [mod_q_cast]
    have p0 := prod_bound e0 _ b0.1 b0.2 c0.1 c0.2
    have p1 := prod_bound e1 _ b1.1 b1.2 c1.1 c1.2
    have p2 := prod_bound e2 _ b2.1 b2.2 c2.1 c2.2
    have p3 := prod_bound e3 _ b3.1 b3.2 c3.1 c3.2
    rw [wmul_exact _ K e0 e1 e2 e3 (by rw [pk_cast, t0, t1, t2, t3]) _ rfl (by omega) (by omega)]
  | true =>
    simp only [ite_true, dotS4]
    have a0 : e0.toNat < 2 ^ 27 := by omega
    have a2 : e2.toNat < 2 ^ 27 := by omega
    have hx : wsub D13 (wxor X13 (pk e0.toNat e1.toNat e2.toNat e3.toNat)) =
        pk e0.toNat (134086672 - e1.toNat) e2.toNat (134086672 - e3.toNat) := by
      rw [wxor_comm, xr_eq _ _ _ _ a0 (by omega) a2 (by omega), D13_pk]
      unfold wsub W pk
      omega
    rw [hx]
    apply res_of
    rw [mod_q_cast]
    have p0 := prod_bound e0 _ b0.1 b0.2 c0.1 c0.2
    have p1 := prod_bound (134086672 - e1) _ (by omega) (by omega) c1.1 c1.2
    have p2 := prod_bound e2 _ b2.1 b2.2 c2.1 c2.2
    have p3 := prod_bound (134086672 - e3) _ (by omega) (by omega) c3.1 c3.2
    have s1 : (((134086672 - e1.toNat : Nat) : Int)) = 134086672 - e1 := by omega
    have s3 : (((134086672 - e3.toNat : Nat) : Int)) = 134086672 - e3 := by omega
    rw [wmul_exact _ K e0 (134086672 - e1) e2 (134086672 - e3) (by rw [pk_cast, t0, s1, t2, s3]) _ rfl
      (by omega) (by omega)]
    have e : e0 * (cpw K 0 : Int) + (134086672 - e1) * (cpw K 1 : Int) + e2 * (cpw K 2 : Int) +
        (134086672 - e3) * (cpw K 3 : Int) =
        (e0 * (cpw K 0 : Int) - e1 * (cpw K 1 : Int) + e2 * (cpw K 2 : Int) - e3 * (cpw K 3 : Int)) +
        8380417 * (16 * ((cpw K 1 : Int) + (cpw K 3 : Int))) := by
      rw [Int.sub_mul, Int.sub_mul]
      generalize e0 * (cpw K 0 : Int) = X0
      generalize e1 * (cpw K 1 : Int) = X1
      generalize e2 * (cpw K 2 : Int) = X2
      generalize e3 * (cpw K 3 : Int) = X3
      omega
    rw [e, Int.add_mul_emod_self_left]

theorem dv_dot (ρ : Nat → Nat → Int) (f : Form) (neg : Bool) (K : Nat)
    (hb : ∀ i, i < 4 → 0 ≤ f.eval (ρ i) ∧ f.eval (ρ i) ≤ 134086672) (hK : ∀ l, l < 4 → cpw K l < 2 ^ 224) :
    dv ρ f neg K = KS.res (dotS4 neg K (f.eval (ρ 0)) (f.eval (ρ 1)) (f.eval (ρ 2)) (f.eval (ρ 3))) := by
  unfold dv Wv lanesOf
  exact dot_word _ _ _ _ (hb 0 (by decide)) (hb 1 (by decide)) (hb 2 (by decide)) (hb 3 (by decide)) neg K hK

theorem or64 (a b : Nat) (ha : a < 2 ^ 64) : a ||| (2 ^ 64 * b) = a + 2 ^ 64 * b := by
  apply Nat.eq_of_testBit_eq
  intro j
  rw [Nat.testBit_or, Nat.add_comm a, Nat.testBit_two_pow_mul_add _ ha]
  have h0 : 2 ^ 64 * b = 2 ^ 64 * b + 0 := rfl
  rw [h0, Nat.testBit_two_pow_mul_add _ (Nat.two_pow_pos 64)]
  by_cases hj : j < 64
  · rw [if_pos hj, if_pos hj, Nat.zero_testBit, Bool.or_false]
  · rw [if_neg hj, if_neg hj]
    have : a.testBit j = false := Nat.testBit_lt_two_pow (Nat.lt_of_lt_of_le ha (Nat.pow_le_pow_right (by decide)
      (by omega)))
    rw [this, Bool.false_or]

theorem out_word (d1 d2 : Nat) (h1 : d1 < 8380417) (h2 : d2 < 8380417) : wor d1 (wshl 64 d2) = d1 + 2 ^ 64 * d2 := by
  unfold wor wshl W
  rw [if_pos (by decide), Nat.mod_eq_of_lt (by omega), Nat.mul_comm, or64 _ _ (by omega)]

/-! ## The output words of the in-word pass -/

def outOK (Γ : List Var) (a : AW) (neg : Bool) (K1 K2 G : Nat) : Bool :=
  match a with
  | .out f1 n1 k1 f2 n2 k2 =>
    fChk Γ f1 0 134086672 G && fChk Γ f2 0 134086672 G && (n1 == neg) && (n2 == neg) && (k1 == K1) && (k2 == K2)
  | _ => false

/-- Lanes in [0, 16q] that are G applied to the inputs, modulo q. -/
def LaneOK (x : Nat → Nat → Int) (G : Nat) (e : Nat → Int) : Prop :=
  ∀ i, i < 4 → 0 ≤ e i ∧ e i ≤ 134086672 ∧ e i % 8380417 = evP 64 G (x i) % 8380417

theorem outOK_sound (x ρ : Nat → Nat → Int) (Γ : List Var) (a : AW) (neg : Bool) (K1 K2 G w : Nat)
    (hv : Valid x ρ Γ) (hr : RepW ρ w a) (h : outOK Γ a neg K1 K2 G = true)
    (hK1 : ∀ l, l < 4 → cpw K1 l < 2 ^ 224) (hK2 : ∀ l, l < 4 → cpw K2 l < 2 ^ 224) :
    ∃ e1 e2 : Nat → Int, LaneOK x G e1 ∧ LaneOK x G e2 ∧
      w = KS.res (dotS4 neg K1 (e1 0) (e1 1) (e1 2) (e1 3)) + 2 ^ 64 * KS.res (dotS4 neg K2 (e2 0) (e2 1) (e2 2) (e2 3)) := by
  cases a with
  | out f1 n1 k1 f2 n2 k2 =>
    simp only [outOK, Bool.and_eq_true, beq_iff_eq] at h
    obtain ⟨⟨⟨⟨⟨c1, c2⟩, e1⟩, e2⟩, e3⟩, e4⟩ := h
    subst e1 e2 e3 e4
    have s1 := fChk_sound x ρ Γ f1 0 134086672 G hv c1
    have s2 := fChk_sound x ρ Γ f2 0 134086672 G hv c2
    refine ⟨fun i => f1.eval (ρ i), fun i => f2.eval (ρ i), fun i hi => s1 i hi, fun i hi => s2 i hi, ?_⟩
    have hw : w = wor (dv ρ f1 _ _) (wshl 64 (dv ρ f2 _ _)) := hr
    rw [hw, dv_dot ρ f1 _ _ (fun i hi => ⟨(s1 i hi).1, (s1 i hi).2.1⟩) hK1,
      dv_dot ρ f2 _ _ (fun i hi => ⟨(s2 i hi).1, (s2 i hi).2.1⟩) hK2]
    exact out_word _ _ (res_lt _) (res_lt _)
  | _ => simp [outOK] at h

end L22d
