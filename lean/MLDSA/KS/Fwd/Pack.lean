/- SPDX-License-Identifier: MIT
   Coefficient vectors packed in one natural number, one digit of 512 bits
   per input. Sums and scalar multiples of vectors are then single
   operations, which keeps the kernel checks of the forward kernel small.
   `Means P β y V` says that P packs a vector with entries at most β whose
   value on y is V modulo q. -/
namespace MLDSA.KS.Fwd

def PB : Nat := 2 ^ 512

set_option exponentiation.threshold 600 in
theorem PB_pos : 0 < PB := by unfold PB; exact Nat.pow_pos (by decide)

def packL : List Nat → Nat
  | [] => 0
  | a :: L => a + PB * packL L

def evN : List Nat → (Nat → Int) → Int
  | [], _ => 0
  | a :: L, y => (a : Int) * y 0 + evN L (fun n => y (n + 1))

def nadd : List Nat → List Nat → List Nat
  | [], L => L
  | a :: L, [] => a :: L
  | a :: L1, b :: L2 => (a + b) :: nadd L1 L2

def nscale (c : Nat) (L : List Nat) : List Nat := L.map (c * ·)

def nzeros : Nat → List Nat
  | 0 => []
  | k + 1 => 0 :: nzeros k

def nunit : Nat → Nat → List Nat
  | 0, _ => []
  | k + 1, 0 => 1 :: nzeros k
  | k + 1, n + 1 => 0 :: nunit k n

theorem packL_nadd (A B : List Nat) : packL (nadd A B) = packL A + packL B := by
  induction A generalizing B with
  | nil => simp [nadd, packL]
  | cons a A ih =>
    cases B with
    | nil => simp [nadd, packL]
    | cons b B =>
      simp only [nadd, packL, ih, Nat.mul_add]
      omega

theorem packL_nscale (c : Nat) (A : List Nat) : packL (nscale c A) = c * packL A := by
  induction A with
  | nil => simp [nscale, packL]
  | cons a A ih =>
    simp only [nscale, List.map_cons, packL] at ih ⊢
    rw [ih, Nat.mul_add, Nat.mul_left_comm]

theorem evN_nadd (A B : List Nat) (y : Nat → Int) : evN (nadd A B) y = evN A y + evN B y := by
  induction A generalizing B y with
  | nil => simp [nadd, evN]
  | cons a A ih =>
    cases B with
    | nil => simp [nadd, evN]
    | cons b B =>
      simp only [nadd, evN, ih, Int.natCast_add, Int.add_mul]
      omega

theorem evN_nscale (c : Nat) (A : List Nat) (y : Nat → Int) : evN (nscale c A) y = (c : Int) * evN A y := by
  induction A generalizing y with
  | nil => simp [nscale, evN]
  | cons a A ih =>
    simp only [nscale, List.map_cons, evN] at ih ⊢
    rw [ih, Int.natCast_mul, Int.mul_add, Int.mul_assoc]

theorem nadd_le (A B : List Nat) (α β : Nat) (hA : ∀ a ∈ A, a ≤ α) (hB : ∀ b ∈ B, b ≤ β) :
    ∀ c ∈ nadd A B, c ≤ α + β := by
  induction A generalizing B with
  | nil => intro c hc; simp only [nadd] at hc; have := hB c hc; omega
  | cons a A ih =>
    cases B with
    | nil => intro c hc; simp only [nadd] at hc; have := hA c hc; omega
    | cons b B =>
      intro c hc
      simp only [nadd, List.mem_cons] at hc
      rcases hc with rfl | hc
      · have := hA a (List.mem_cons_self ..); have := hB b (List.mem_cons_self ..); omega
      · exact ih B (fun x hx => hA x (List.mem_cons_of_mem _ hx)) (fun x hx => hB x (List.mem_cons_of_mem _ hx)) c hc

theorem nscale_le (c : Nat) (A : List Nat) (α : Nat) (hA : ∀ a ∈ A, a ≤ α) : ∀ b ∈ nscale c A, b ≤ c * α := by
  intro b hb
  simp only [nscale, List.mem_map] at hb
  obtain ⟨a, ha, rfl⟩ := hb
  exact Nat.mul_le_mul_left c (hA a ha)

theorem nadd_length (A B : List Nat) (K : Nat) (hA : A.length ≤ K) (hB : B.length ≤ K) :
    (nadd A B).length ≤ K := by
  induction A generalizing B K with
  | nil => simpa [nadd] using hB
  | cons a A ih =>
    cases B with
    | nil => simpa [nadd] using hA
    | cons b B =>
      simp only [nadd, List.length_cons] at hA hB ⊢
      cases K with
      | zero => omega
      | succ K => have := ih B K (by omega) (by omega); omega

theorem packL_zeros (k : Nat) : packL (nzeros k) = 0 := by
  induction k with
  | zero => rfl
  | succ k ih => simp [nzeros, packL, ih]

theorem evN_zeros (k : Nat) (y : Nat → Int) : evN (nzeros k) y = 0 := by
  induction k generalizing y with
  | zero => rfl
  | succ k ih => simp [nzeros, evN, ih]

theorem nzeros_le (k : Nat) : ∀ a ∈ nzeros k, a ≤ 1 := by
  induction k with
  | zero => intro a ha; simp [nzeros] at ha
  | succ k ih =>
    intro a ha
    simp only [nzeros, List.mem_cons] at ha
    rcases ha with rfl | ha
    · omega
    · exact ih a ha

theorem nzeros_length (k : Nat) : (nzeros k).length = k := by
  induction k with
  | zero => rfl
  | succ k ih => simp [nzeros, ih]

theorem packL_unit (k n : Nat) (h : n < k) : packL (nunit k n) = PB ^ n := by
  induction k generalizing n with
  | zero => omega
  | succ k ih =>
    cases n with
    | zero => simp [nunit, packL, packL_zeros]
    | succ n => simp only [nunit, packL, ih n (by omega), Nat.zero_add, Nat.pow_succ, Nat.mul_comm]

theorem evN_unit (k n : Nat) (y : Nat → Int) (h : n < k) : evN (nunit k n) y = y n := by
  induction k generalizing n y with
  | zero => omega
  | succ k ih =>
    cases n with
    | zero => simp [nunit, evN, evN_zeros]
    | succ n => simp [nunit, evN, ih n (fun n => y (n + 1)) (by omega)]

theorem nunit_le (k n : Nat) : ∀ a ∈ nunit k n, a ≤ 1 := by
  induction k generalizing n with
  | zero => intro a ha; simp [nunit] at ha
  | succ k ih =>
    cases n with
    | zero =>
      intro a ha
      simp only [nunit, List.mem_cons] at ha
      rcases ha with rfl | ha
      · omega
      · exact nzeros_le k a ha
    | succ n =>
      intro a ha
      simp only [nunit, List.mem_cons] at ha
      rcases ha with rfl | ha
      · omega
      · exact ih n a ha

theorem nunit_length (k n : Nat) : (nunit k n).length = k := by
  induction k generalizing n with
  | zero => rfl
  | succ k ih =>
    cases n with
    | zero => simp [nunit, nzeros_length]
    | succ n => simp [nunit, ih n]

/-- Value of a packed vector: digits in base PB against y. -/
def evP : Nat → Nat → (Nat → Int) → Int
  | 0, _, _ => 0
  | k + 1, P, y => ((P % PB : Nat) : Int) * y 0 + evP k (P / PB) (fun n => y (n + 1))

theorem evP_zero (k : Nat) (y : Nat → Int) : evP k 0 y = 0 := by
  induction k generalizing y with
  | zero => rfl
  | succ k ih => simp [evP, ih]

theorem evP_pack (m : List Nat) (K : Nat) (hK : m.length ≤ K) (hb : ∀ a ∈ m, a < PB) (y : Nat → Int) :
    evP K (packL m) y = evN m y := by
  induction m generalizing K y with
  | nil => simp [packL, evN, evP_zero]
  | cons a m ih =>
    cases K with
    | zero => simp at hK
    | succ K =>
      have ha := hb a (List.mem_cons_self ..)
      simp only [packL, evP, evN]
      rw [Nat.add_mul_mod_self_left, Nat.mod_eq_of_lt ha, Nat.add_mul_div_left _ _ PB_pos,
        Nat.div_eq_of_lt ha, Nat.zero_add,
        ih K (by simpa using hK) (fun x hx => hb x (List.mem_cons_of_mem _ hx))]

def Means (P β : Nat) (y : Nat → Int) (V : Int) : Prop :=
  ∃ m : List Nat, m.length ≤ 64 ∧ (∀ a ∈ m, a ≤ β) ∧ packL m = P ∧ V % 8380417 = evN m y % 8380417

theorem Means.add {P1 P2 β1 β2 : Nat} {y : Nat → Int} {V1 V2 : Int} (h1 : Means P1 β1 y V1)
    (h2 : Means P2 β2 y V2) : Means (P1 + P2) (β1 + β2) y (V1 + V2) := by
  obtain ⟨m1, l1, b1, p1, e1⟩ := h1
  obtain ⟨m2, l2, b2, p2, e2⟩ := h2
  refine ⟨nadd m1 m2, nadd_length _ _ _ l1 l2, nadd_le _ _ _ _ b1 b2, by rw [packL_nadd, p1, p2], ?_⟩
  rw [evN_nadd]; omega

theorem Means.nscale {P β : Nat} {y : Nat → Int} {V : Int} (c : Nat) (h : Means P β y V) :
    Means (c * P) (c * β) y ((c : Int) * V) := by
  obtain ⟨m, l, b, p, e⟩ := h
  refine ⟨Fwd.nscale c m, by simpa [Fwd.nscale] using l, nscale_le _ _ _ b, by rw [packL_nscale, p], ?_⟩
  rw [evN_nscale, Int.mul_emod, e, ← Int.mul_emod]

theorem Means.congr {P β : Nat} {y : Nat → Int} {V V' : Int} (h : Means P β y V)
    (e : V' % 8380417 = V % 8380417) : Means P β y V' := by
  obtain ⟨m, l, b, p, e'⟩ := h
  exact ⟨m, l, b, p, e.trans e'⟩

theorem Means.mono {P β β' : Nat} {y : Nat → Int} {V : Int} (h : Means P β y V) (hb : β ≤ β') :
    Means P β' y V := by
  obtain ⟨m, l, b, p, e⟩ := h
  exact ⟨m, l, fun a ha => Nat.le_trans (b a ha) hb, p, e⟩

/-- Scaling by an integer through its residue. -/
theorem Means.scale {P β : Nat} {y : Nat → Int} {V : Int} (a : Int) (h : Means P β y V) :
    Means ((a % 8380417).toNat * P) ((a % 8380417).toNat * β) y (a * V) := by
  have ha : (((a % 8380417).toNat : Nat) : Int) = a % 8380417 :=
    Int.toNat_of_nonneg (Int.emod_nonneg _ (by decide))
  refine (h.nscale (a % 8380417).toNat).congr ?_
  rw [ha, Int.mul_emod a V, Int.mul_emod (a % 8380417) V, Int.emod_emod_of_dvd _ (Int.dvd_refl _)]

theorem Means.zero (y : Nat → Int) : Means 0 0 y 0 :=
  ⟨[], by simp, by simp, rfl, rfl⟩

theorem Means.unit (n : Nat) (hn : n < 64) (y : Nat → Int) : Means (PB ^ n) 1 y (y n) :=
  ⟨nunit 64 n, by rw [nunit_length]; exact Nat.le_refl _, nunit_le 64 n, packL_unit 64 n hn, by rw [evN_unit 64 n y hn]⟩

theorem Means.evP {P β : Nat} {y : Nat → Int} {V : Int} (h : Means P β y V) (hβ : β < PB) :
    V % 8380417 = Fwd.evP 64 P y % 8380417 := by
  obtain ⟨m, l, b, p, e⟩ := h
  rw [← p, evP_pack m 64 l (fun a ha => Nat.lt_of_le_of_lt (b a ha) hβ), e]

/-- Digit by digit: σ·P and R are congruent modulo q. -/
def congP : Nat → Nat → Nat → Nat → Bool
  | 0, _, _, _ => true
  | k + 1, σ, P, R => (σ * (P % PB) % 8380417 == R % PB % 8380417) && congP k σ (P / PB) (R / PB)

theorem congP_sound (k σ P R : Nat) (y : Nat → Int) (h : congP k σ P R = true) :
    ((σ : Int) * evP k P y) % 8380417 = evP k R y % 8380417 := by
  induction k generalizing P R y with
  | zero => show (σ : Int) * 0 % 8380417 = 0 % 8380417; rw [Int.mul_zero]
  | succ k ih =>
    have h' : (σ * (P % PB) % 8380417 == R % PB % 8380417) = true ∧ congP k σ (P / PB) (R / PB) = true := by
      rw [← Bool.and_eq_true]; exact h
    have h := And.intro (beq_iff_eq.mp h'.1) h'.2
    have h2 := ih (P / PB) (R / PB) (fun n => y (n + 1)) h.2
    have h1 : ((σ : Int) * ((P % PB : Nat) : Int)) % 8380417 = ((R % PB : Nat) : Int) % 8380417 := by
      have h0 := h.1
      rw [← Int.natCast_mul]
      generalize σ * (P % PB) = z at h0 ⊢
      generalize R % PB = r at h0 ⊢
      omega
    simp only [evP]
    rw [Int.mul_add, ← Int.mul_assoc]
    have h4 : (σ : Int) * ((P % PB : Nat) : Int) * y 0 % 8380417 = ((R % PB : Nat) : Int) * y 0 % 8380417 := by
      rw [Int.mul_emod, h1, ← Int.mul_emod]
    omega

end MLDSA.KS.Fwd
