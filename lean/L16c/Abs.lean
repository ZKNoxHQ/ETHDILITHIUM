/- SPDX-License-Identifier: MIT
   L16c: the interval analysis of the sums of the S layout that are not reduced, proved sound.

   A word U < 2^256 stands for an element m of S = Z_q[Z]/(Z^4 + 1) (four lanes) through
   - for each lane t: integers F_t, d_t with dg t U · q ≡ F_t + d_t q (mod 2^56) and F_t ≡ −2^56 m_t (mod q);
     F_t and d_t lie in the intervals of the abstract value (`DigOK`);
   - when `lam` holds: an integer V ≡ U (mod 2^256) with ilo (2^224 + 1) ≤ V ≤ ihi (2^224 + 1) and lane sums
     Λ_t with V ≡ Σ Λ_t 2^(56 t) (mod 2^224 + 1), Λ_t q ≡ F_t (mod 2^56) and llo_t 2^56 ≤ Λ_t ≤ lhi_t 2^56.
   This is `smath.Sum` of sring, with the carries of an addition on lanes 1 to 3 only, the borrows of a
   subtraction, and the carries of a constant added to a word (lift, bias) accounted for. -/
import L16c.Arith

set_option autoImplicit false
set_option linter.unusedSimpArgs false

namespace L16c
open MLDSA.KS

/-- Four lanes. -/
structure L4 where
  x0 : Int
  x1 : Int
  x2 : Int
  x3 : Int
deriving DecidableEq, Repr

def L4.get (v : L4) : Nat → Int
  | 0 => v.x0
  | 1 => v.x1
  | 2 => v.x2
  | _ => v.x3

def L4.add (a b : L4) : L4 := ⟨a.x0 + b.x0, a.x1 + b.x1, a.x2 + b.x2, a.x3 + b.x3⟩
def L4.sub (a b : L4) : L4 := ⟨a.x0 - b.x0, a.x1 - b.x1, a.x2 - b.x2, a.x3 - b.x3⟩
def L4.neg (a : L4) : L4 := ⟨-a.x0, -a.x1, -a.x2, -a.x3⟩
def L4.cst (k : Int) : L4 := ⟨k, k, k, k⟩
def L4.addc (a : L4) (k : Int) : L4 := ⟨a.x0 + k, a.x1 + k, a.x2 + k, a.x3 + k⟩
def L4.z : L4 := ⟨0, 0, 0, 0⟩

/-- Product in S over the integers (negacyclic in the lanes). -/
def nmul (x y : L4) : L4 :=
  ⟨x.x0 * y.x0 - x.x1 * y.x3 - x.x2 * y.x2 - x.x3 * y.x1,
   x.x0 * y.x1 + x.x1 * y.x0 - x.x2 * y.x3 - x.x3 * y.x2,
   x.x0 * y.x2 + x.x1 * y.x1 + x.x2 * y.x0 - x.x3 * y.x3,
   x.x0 * y.x3 + x.x1 * y.x2 + x.x2 * y.x1 + x.x3 * y.x0⟩

/-- Product by Z^j (j = 1, 2, 3): the lanes move up by j and change sign as they wrap. -/
def rotL : Nat → L4 → L4
  | 1, x => ⟨-x.x3, x.x0, x.x1, x.x2⟩
  | 2, x => ⟨-x.x2, -x.x3, x.x0, x.x1⟩
  | 3, x => ⟨-x.x1, -x.x2, -x.x3, x.x0⟩
  | _, x => x

/-- Σ Λ_t 2^(56 t). -/
def lsum (x : L4) : Int :=
  x.x0 + 72057594037927936 * x.x1 + 5192296858534827628530496329220096 * x.x2 +
    374144419156711147060143317175368453031918731001856 * x.x3

/-- Abstract value: intervals of F (lo, hi), of the carried units d (dlo, dhi), of the lane sums in
    units of 2^56 (llo, lhi) and of the integer in units of 2^224 + 1 (ilo, ihi), valid when `lam`. -/
structure AbsV where
  lo : L4
  hi : L4
  dlo : L4
  dhi : L4
  llo : L4
  lhi : L4
  ilo : Int
  ihi : Int
  lam : Bool
deriving DecidableEq, Repr

/-- One lane: the digit D with F and d. -/
def DigOK (lo hi dlo dhi : Int) (D : Nat) (F d m : Int) : Prop :=
  lo ≤ F ∧ F ≤ hi ∧ dlo ≤ d ∧ d ≤ dhi ∧ (72057594037927936 : Int) ∣ (D : Int) * 8380417 - F - d * 8380417 ∧
    (8380417 : Int) ∣ F + 72057594037927936 * m

/-- The lane-sum conditions of one lane. -/
def LamOK (llo lhi : Int) (L F : Int) : Prop :=
  llo * 72057594037927936 ≤ L ∧ L ≤ lhi * 72057594037927936 ∧ (72057594037927936 : Int) ∣ L * 8380417 - F

def Glob (A : AbsV) (U : Nat) (V : Int) (Λ : L4) : Prop :=
  A.ilo * (NP : Int) ≤ V ∧ V ≤ A.ihi * (NP : Int) ∧ (Wd : Int) ∣ V - U ∧ (NP : Int) ∣ V - lsum Λ

/-- U stands for m under A. -/
def Rel (A : AbsV) (U : Nat) (m : L4) : Prop :=
  U < Wd ∧ ∃ (V : Int) (Λ : L4), (A.lam = true → Glob A U V Λ) ∧
    ∀ t, t < 4 → ∃ F d : Int, DigOK (A.lo.get t) (A.hi.get t) (A.dlo.get t) (A.dhi.get t) (dg t U) F d (m.get t) ∧
      (A.lam = true → LamOK (A.llo.get t) (A.lhi.get t) (Λ.get t) F)

/-! Addition and subtraction. -/

def cy : L4 := ⟨0, 1, 1, 1⟩

def AbsV.add (A B : AbsV) : AbsV :=
  ⟨A.lo.add B.lo, A.hi.add B.hi, A.dlo.add B.dlo, (A.dhi.add B.dhi).add cy, A.llo.add B.llo, A.lhi.add B.lhi,
    A.ilo + B.ilo, A.ihi + B.ihi, A.lam && B.lam⟩

def AbsV.sub (A B : AbsV) : AbsV :=
  ⟨A.lo.sub B.hi, A.hi.sub B.lo, (A.dlo.sub B.dhi).sub cy, A.dhi.sub B.dlo, A.llo.sub B.lhi, A.lhi.sub B.llo,
    A.ilo - B.ihi, A.ihi - B.ilo, A.lam && B.lam⟩

theorem get_add (a b : L4) (t : Nat) : (a.add b).get t = a.get t + b.get t := by
  match t with
  | 0 => rfl
  | 1 => rfl
  | 2 => rfl
  | _ + 3 => rfl

theorem get_sub (a b : L4) (t : Nat) : (a.sub b).get t = a.get t - b.get t := by
  match t with
  | 0 => rfl
  | 1 => rfl
  | 2 => rfl
  | _ + 3 => rfl

theorem cy_get (t : Nat) (ht : t < 4) : cy.get t = if t = 0 then 0 else 1 := by
  match t with
  | 0 => rfl
  | 1 => rfl
  | 2 => rfl
  | 3 => rfl

theorem lsum_add (a b : L4) : lsum (a.add b) = lsum a + lsum b := by
  unfold lsum L4.add; dsimp only; omega

theorem lsum_sub (a b : L4) : lsum (a.sub b) = lsum a - lsum b := by
  unfold lsum L4.sub; dsimp only; omega

theorem dig_add (lo hi dlo dhi lo' hi' dlo' dhi' : Int) (D D' S : Nat) (F d m F' d' m' c cm : Int)
    (h : DigOK lo hi dlo dhi D F d m) (h' : DigOK lo' hi' dlo' dhi' D' F' d' m')
    (hc : 0 ≤ c ∧ c ≤ cm) (hs : (72057594037927936 : Int) ∣ (S : Int) - D - D' - c) :
    DigOK (lo + lo') (hi + hi') (dlo + dlo') (dhi + dhi' + cm) S (F + F') (d + d' + c) (m + m') := by
  obtain ⟨a1, a2, a3, a4, a5, a6⟩ := h
  obtain ⟨b1, b2, b3, b4, b5, b6⟩ := h'
  refine ⟨by clear a5 a6 b5 b6 hs; omega, by clear a5 a6 b5 b6 hs; omega, by clear a5 a6 b5 b6 hs; omega,
    by clear a5 a6 b5 b6 hs; omega, ?_, ?_⟩
  · have e : (S : Int) * 8380417 - (F + F') - (d + d' + c) * 8380417 =
        ((S : Int) - D - D' - c) * 8380417 + ((D : Int) * 8380417 - F - d * 8380417) +
          ((D' : Int) * 8380417 - F' - d' * 8380417) := by
      clear a5 a6 b5 b6 hs; simp only [Int.sub_mul, Int.add_mul]; omega
    rw [e]; exact Int.dvd_add (Int.dvd_add (Int.dvd_mul_of_dvd_left hs) a5) b5
  · have e : F + F' + 72057594037927936 * (m + m') = (F + 72057594037927936 * m) + (F' + 72057594037927936 * m') := by
      clear a5 a6 b5 b6 hs; simp only [Int.mul_add]; omega
    rw [e]; exact Int.dvd_add a6 b6

theorem dig_sub (lo hi dlo dhi lo' hi' dlo' dhi' : Int) (D D' S : Nat) (F d m F' d' m' c cm : Int)
    (h : DigOK lo hi dlo dhi D F d m) (h' : DigOK lo' hi' dlo' dhi' D' F' d' m')
    (hc : 0 ≤ c ∧ c ≤ cm) (hs : (72057594037927936 : Int) ∣ (S : Int) - D + D' + c) :
    DigOK (lo - hi') (hi - lo') (dlo - dhi' - cm) (dhi - dlo') S (F - F') (d - d' - c) (m - m') := by
  obtain ⟨a1, a2, a3, a4, a5, a6⟩ := h
  obtain ⟨b1, b2, b3, b4, b5, b6⟩ := h'
  refine ⟨by clear a5 a6 b5 b6 hs; omega, by clear a5 a6 b5 b6 hs; omega, by clear a5 a6 b5 b6 hs; omega,
    by clear a5 a6 b5 b6 hs; omega, ?_, ?_⟩
  · have e : (S : Int) * 8380417 - (F - F') - (d - d' - c) * 8380417 =
        ((S : Int) - D + D' + c) * 8380417 + ((D : Int) * 8380417 - F - d * 8380417) -
          ((D' : Int) * 8380417 - F' - d' * 8380417) := by
      clear a5 a6 b5 b6 hs; simp only [Int.sub_mul, Int.add_mul]; omega
    rw [e]; exact Int.dvd_sub (Int.dvd_add (Int.dvd_mul_of_dvd_left hs) a5) b5
  · have e : F - F' + 72057594037927936 * (m - m') = (F + 72057594037927936 * m) - (F' + 72057594037927936 * m') := by
      clear a5 a6 b5 b6 hs; simp only [Int.mul_sub]; omega
    rw [e]; exact Int.dvd_sub a6 b6

theorem lam_add (l h l' h' L F L' F' : Int) (a : LamOK l h L F) (b : LamOK l' h' L' F') :
    LamOK (l + l') (h + h') (L + L') (F + F') := by
  unfold LamOK at *; omega

theorem lam_sub (l h l' h' L F L' F' : Int) (a : LamOK l h L F) (b : LamOK l' h' L' F') :
    LamOK (l - h') (h - l') (L - L') (F - F') := by
  unfold LamOK at *; omega

theorem wadd_lt (a b : Nat) : wadd a b < Wd := Nat.mod_lt _ (by decide)
theorem wsub_lt (a b : Nat) : wsub a b < Wd := Nat.mod_lt _ (by decide)
theorem wadd_eqW (a b : Nat) : wadd a b = (a + b) % Wd := rfl
theorem wsub_eqW (a b : Nat) : wsub a b = (a + (Wd - b % Wd)) % Wd := rfl

theorem rel_add (A B : AbsV) (U U' : Nat) (m m' : L4) (h : Rel A U m) (h' : Rel B U' m') :
    Rel (A.add B) (wadd U U') (m.add m') := by
  obtain ⟨hU, V, Λ, hg, hl⟩ := h
  obtain ⟨hU', V', Λ', hg', hl'⟩ := h'
  refine ⟨wadd_lt _ _, V + V', Λ.add Λ', ?_, ?_⟩
  · intro hlam
    simp only [AbsV.add, Bool.and_eq_true] at hlam
    obtain ⟨a1, a2, a3, a4⟩ := hg hlam.1
    obtain ⟨b1, b2, b3, b4⟩ := hg' hlam.2
    refine ⟨by simp only [AbsV.add]; rw [Int.add_mul]; omega, by simp only [AbsV.add]; rw [Int.add_mul]; omega, ?_, ?_⟩
    · rw [wadd_eqW]; simp only [Wd] at *; omega
    · rw [lsum_add]; simp only [NP] at *; omega
  · intro t ht
    obtain ⟨F, d, hd, hL⟩ := hl t ht
    obtain ⟨F', d', hd', hL'⟩ := hl' t ht
    obtain ⟨c, c0, c1, c2⟩ := dg_add U U' t ht
    refine ⟨F + F', d + d' + c, ?_, ?_⟩
    · simp only [AbsV.add, get_add, cy_get t ht]
      rw [← wadd_eqW] at c2
      exact dig_add (h := hd) (h' := hd') (hc := ⟨c0, c1⟩) (hs := c2)
    · intro hlam
      simp only [AbsV.add, Bool.and_eq_true] at hlam
      simp only [AbsV.add, get_add]
      exact lam_add _ _ _ _ _ _ _ _ (hL hlam.1) (hL' hlam.2)

theorem rel_sub (A B : AbsV) (U U' : Nat) (m m' : L4) (h : Rel A U m) (h' : Rel B U' m') :
    Rel (A.sub B) (wsub U U') (m.sub m') := by
  obtain ⟨hU, V, Λ, hg, hl⟩ := h
  obtain ⟨hU', V', Λ', hg', hl'⟩ := h'
  refine ⟨wsub_lt _ _, V - V', Λ.sub Λ', ?_, ?_⟩
  · intro hlam
    simp only [AbsV.sub, Bool.and_eq_true] at hlam
    obtain ⟨a1, a2, a3, a4⟩ := hg hlam.1
    obtain ⟨b1, b2, b3, b4⟩ := hg' hlam.2
    refine ⟨by simp only [AbsV.sub]; rw [Int.sub_mul]; omega, by simp only [AbsV.sub]; rw [Int.sub_mul]; omega, ?_, ?_⟩
    · rw [wsub_eqW]; simp only [Wd] at *; omega
    · rw [lsum_sub]; simp only [NP] at *; omega
  · intro t ht
    obtain ⟨F, d, hd, hL⟩ := hl t ht
    obtain ⟨F', d', hd', hL'⟩ := hl' t ht
    obtain ⟨c, c0, c1, c2⟩ := dg_sub U U' hU' t ht
    refine ⟨F - F', d - d' - c, ?_, ?_⟩
    · simp only [AbsV.sub, get_sub, cy_get t ht]
      rw [← wsub_eqW] at c2
      exact dig_sub (h := hd) (h' := hd') (hc := ⟨c0, c1⟩) (hs := c2)
    · intro hlam
      simp only [AbsV.sub, Bool.and_eq_true] at hlam
      simp only [AbsV.sub, get_sub]
      exact lam_sub _ _ _ _ _ _ _ _ (hL hlam.1) (hL' hlam.2)

end L16c
