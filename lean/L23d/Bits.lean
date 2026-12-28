/- SPDX-License-Identifier: MIT
   L23d: symbolic 256-bit words for the bit unpacking of `_unpackZRotCalldata`.

   A symbolic word is a list of cell codes, least significant bit first: 0 = the bit 0, 1 = the bit 1, 2 = an
   unknown bit (junk), t + 3 = the input bit `ρ t`. `MatchL ρ x L` says that the number x has |L| bits and that
   every bit agrees with its cell. The operations used by the routine (AND with a constant, SHR by a constant,
   ADD with carry tracking, MULMOD by a sparse constant modulo 2^256 − 1 = a sum of rotations) have a symbolic
   counterpart and a soundness lemma; the concrete computations are checked by `decide` on the lists. -/
import L21c.Kernels
import MLDSA.KS.Helper.Words
set_option autoImplicit false

namespace L23d
open MLDSA.KS MLDSA.KS.Evm

/-- A cell agrees with a bit. -/
def cOK (ρ : Nat → Bool) (c : Nat) (b : Bool) : Bool :=
  if c = 0 then b == false else if c = 1 then b == true else if c = 2 then true else b == ρ (c - 3)

/-- The number x is described by the cells L (least significant first); in particular x < 2 ^ |L|. -/
def MatchL (ρ : Nat → Bool) : Nat → List Nat → Prop
  | x, [] => x = 0
  | x, c :: L => cOK ρ c (x % 2 == 1) = true ∧ MatchL ρ (x / 2) L

theorem matchL_lt (ρ : Nat → Bool) : ∀ (L : List Nat) (x : Nat), MatchL ρ x L → x < 2 ^ L.length
  | [], x, h => by simp only [MatchL] at h; subst h; simp
  | c :: L, x, ⟨_, h⟩ => by
    have := matchL_lt ρ L (x / 2) h
    simp only [List.length_cons, Nat.pow_succ]
    omega

theorem matchL_bit (ρ : Nat → Bool) : ∀ (L : List Nat) (x : Nat), MatchL ρ x L →
    ∀ i, i < L.length → cOK ρ (L.getD i 0) (x.testBit i) = true
  | [], _, _, i, hi => by simp at hi
  | c :: L, x, ⟨h1, h2⟩, i, hi => by
    cases i with
    | zero =>
      simp only [List.getD_cons_zero, Nat.testBit_zero]
      have e : (x % 2 == 1) = decide (x % 2 = 1) := by cases h : x % 2 == 1 <;> simp_all
      rw [← e]; exact h1
    | succ i =>
      simp only [List.getD_cons_succ, Nat.testBit_succ]
      exact matchL_bit ρ L (x / 2) h2 i (by simp at hi; omega)

theorem matchL_of_bit (ρ : Nat → Bool) : ∀ (L : List Nat) (x : Nat), x < 2 ^ L.length →
    (∀ i, i < L.length → cOK ρ (L.getD i 0) (x.testBit i) = true) → MatchL ρ x L
  | [], x, h, _ => by simp at h; exact h
  | c :: L, x, h, hb => by
    refine ⟨?_, matchL_of_bit ρ L (x / 2) ?_ fun i hi => ?_⟩
    · have := hb 0 (by simp)
      simp only [List.getD_cons_zero, Nat.testBit_zero] at this
      have e : (x % 2 == 1) = decide (x % 2 = 1) := by cases h : x % 2 == 1 <;> simp_all
      rw [e]; exact this
    · simp only [List.length_cons, Nat.pow_succ] at h; omega
    · have := hb (i + 1) (by simp; omega)
      simpa [List.getD_cons_succ, Nat.testBit_succ] using this

/-! ### Constants, AND, SHR -/

def constL : Nat → Nat → List Nat
  | _, 0 => []
  | v, n + 1 => v % 2 :: constL (v / 2) n

theorem matchL_const (ρ : Nat → Bool) : ∀ (n v : Nat), v < 2 ^ n → MatchL ρ v (constL v n)
  | 0, v, h => by simp at h; exact h
  | n + 1, v, h => by
    refine ⟨?_, matchL_const ρ n (v / 2) (by rw [Nat.pow_succ] at h; omega)⟩
    rcases Nat.mod_two_eq_zero_or_one v with e | e <;> simp [cOK, e]

/-- AND with the constant M. -/
def andL : List Nat → Nat → List Nat
  | [], _ => []
  | c :: L, M => (if M % 2 = 1 then c else 0) :: andL L (M / 2)

theorem andL_length : ∀ (L : List Nat) (M : Nat), (andL L M).length = L.length
  | [], _ => rfl
  | _ :: L, M => by simp [andL, andL_length L]

theorem and_mod_two (a b : Nat) : (a &&& b) % 2 = if b % 2 = 1 then a % 2 else 0 := by
  have h := Nat.testBit_and a b 0
  simp only [Nat.testBit_zero] at h
  rcases Nat.mod_two_eq_zero_or_one a with ea | ea <;> rcases Nat.mod_two_eq_zero_or_one b with eb | eb <;>
    rcases Nat.mod_two_eq_zero_or_one (a &&& b) with ec | ec <;> simp_all

theorem matchL_and (ρ : Nat → Bool) : ∀ (L : List Nat) (x M : Nat), MatchL ρ x L → MatchL ρ (x &&& M) (andL L M)
  | [], x, M, h => by simp only [MatchL] at h; subst h; simp [andL, MatchL]
  | c :: L, x, M, ⟨h1, h2⟩ => by
    refine ⟨?_, by rw [Nat.and_div_two]; exact matchL_and ρ L (x / 2) (M / 2) h2⟩
    rw [and_mod_two]
    by_cases hm : M % 2 = 1
    · simp only [hm, ite_true]; exact h1
    · simp [hm, cOK]

theorem andL_drop_cOK (ρ : Nat → Bool) (b : Bool) (h : cOK ρ 0 b = true) : b = false := by
  simpa [cOK] using h

theorem matchL_drop (ρ : Nat → Bool) : ∀ (n : Nat) (L : List Nat) (x : Nat), MatchL ρ x L →
    MatchL ρ (x / 2 ^ n) (L.drop n)
  | 0, L, x, h => by simpa using h
  | n + 1, [], x, h => by simp only [MatchL] at h; subst h; simp [MatchL]
  | n + 1, c :: L, x, ⟨_, h⟩ => by
    have := matchL_drop ρ n L (x / 2) h
    rw [Nat.div_div_eq_div_mul, ← Nat.pow_succ'] at this
    simpa using this

theorem matchL_take (ρ : Nat → Bool) : ∀ (n : Nat) (L : List Nat) (x : Nat), MatchL ρ x L →
    MatchL ρ (x % 2 ^ n) (L.take n)
  | 0, L, x, _ => by simp [MatchL, Nat.mod_one]
  | n + 1, [], x, h => by simp only [MatchL] at h; subst h; simp [MatchL]
  | n + 1, c :: L, x, ⟨h1, h2⟩ => by
    refine ⟨?_, ?_⟩
    · rw [Nat.pow_succ', Nat.mod_mul_right_mod]; exact h1
    · rw [Nat.pow_succ', Nat.mod_mul_right_div_self]; exact matchL_take ρ n L (x / 2) h2

theorem matchL_append (ρ : Nat → Bool) : ∀ (A B : List Nat) (a b : Nat), MatchL ρ a A → MatchL ρ b B →
    MatchL ρ (a + 2 ^ A.length * b) (A ++ B)
  | [], B, a, b, h, hb => by simp only [MatchL] at h; subst h; simpa using hb
  | c :: A, B, a, b, ⟨h1, h2⟩, hb => by
    have e : a + 2 ^ (c :: A).length * b = a % 2 + 2 * (a / 2 + 2 ^ A.length * b) := by
      simp only [List.length_cons, Nat.pow_succ']
      rw [Nat.mul_add, ← Nat.mul_assoc]
      omega
    refine ⟨?_, ?_⟩
    · rw [e, Nat.add_mul_mod_self_left, Nat.mod_mod]; exact h1
    · rw [e, Nat.add_mul_div_left _ _ (by decide), show a % 2 / 2 = 0 by omega, Nat.zero_add]
      exact matchL_append ρ A B (a / 2) b h2 hb

theorem matchL_zeros (ρ : Nat → Bool) : ∀ (n : Nat), MatchL ρ 0 (List.replicate n 0)
  | 0 => rfl
  | n + 1 => ⟨by simp [cOK], by simpa using matchL_zeros ρ n⟩

/-- SHR by the constant n (on 256 cells). -/
def shrL (n : Nat) (L : List Nat) : List Nat := L.drop n ++ List.replicate n 0

theorem matchL_shr (ρ : Nat → Bool) (n : Nat) (L : List Nat) (x : Nat) (h : MatchL ρ x L) :
    MatchL ρ (x / 2 ^ n) (shrL n L) := by
  have := matchL_append ρ _ _ _ 0 (matchL_drop ρ n L x h) (matchL_zeros ρ n)
  rw [Nat.mul_zero, Nat.add_zero] at this
  exact this

/-! ### Addition with carry tracking -/

/-- Cellwise addition, least significant first; `cs` = a carry may come in. Where a carry may come in or both
    cells may be 1 the result is junk (2) and a carry may go out, up to the first position where both cells are 0.
    The second component: a carry may go out of the top. -/
def addJ : Bool → List Nat → List Nat → List Nat × Bool
  | cs, [], [] => ([], cs)
  | cs, a :: A, b :: B =>
    let r := addJ (if cs then decide (a ≠ 0 ∨ b ≠ 0) else decide (a ≠ 0 ∧ b ≠ 0)) A B
    ((if cs = true ∨ (a ≠ 0 ∧ b ≠ 0) then 2 else a + b) :: r.1, r.2)
  | _, _, _ => ([], true)

theorem cOK_zero (ρ : Nat → Bool) (b : Bool) (h : cOK ρ 0 b = true) : b = false := by
  simpa [cOK] using h

theorem bit_of_zero (ρ : Nat → Bool) (x : Nat) (h : cOK ρ 0 (x % 2 == 1) = true) : x % 2 = 0 := by
  have := cOK_zero ρ _ h
  rcases Nat.mod_two_eq_zero_or_one x with e | e <;> simp_all

theorem matchL_addJ (ρ : Nat → Bool) : ∀ (A B : List Nat) (cs : Bool) (x y c : Nat), MatchL ρ x A → MatchL ρ y B →
    c ≤ 1 → (c = 1 → cs = true) → (addJ cs A B).2 = false → MatchL ρ (x + y + c) (addJ cs A B).1
  | [], [], cs, x, y, c, hx, hy, hc, hcs, h => by
    simp only [MatchL] at hx hy; subst hx; subst hy
    simp only [addJ] at h ⊢
    have : c = 0 := by
      rcases Nat.lt_or_ge c 1 with h1 | h1
      · omega
      · have := hcs (by omega); simp_all
    subst this; rfl
  | [], _ :: _, _, _, _, _, _, _, _, _, h => by simp [addJ] at h
  | _ :: _, [], _, _, _, _, _, _, _, _, h => by simp [addJ] at h
  | a :: A, b :: B, cs, x, y, c, ⟨hx1, hx2⟩, ⟨hy1, hy2⟩, hc, hcs, h => by
    simp only [addJ] at h ⊢
    have hx0 := Nat.mod_two_eq_zero_or_one x
    have hy0 := Nat.mod_two_eq_zero_or_one y
    have e1 : x + y + c = (x % 2 + y % 2 + c) % 2 + 2 * (x / 2 + y / 2 + (x % 2 + y % 2 + c) / 2) := by omega
    have hxa : a = 0 → x % 2 = 0 := fun ha => by subst ha; exact bit_of_zero ρ x hx1
    have hyb : b = 0 → y % 2 = 0 := fun hb => by subst hb; exact bit_of_zero ρ y hy1
    have hcz : cs = false → c = 0 := fun e => by
      rcases Nat.lt_or_ge c 1 with h1 | h1
      · omega
      · have := hcs (by omega); simp_all
    refine ⟨?_, ?_⟩
    · rw [e1, Nat.add_mul_mod_self_left, Nat.mod_mod]
      by_cases hj : cs = true ∨ (a ≠ 0 ∧ b ≠ 0)
      · rw [if_pos hj]; simp [cOK]
      · rw [if_neg hj]
        have hcs0 : cs = false := by cases cs <;> simp_all
        have hc0 := hcz hcs0
        subst hc0
        by_cases ha : a = 0
        · subst ha
          rw [hxa rfl]; simp only [Nat.zero_add, Nat.add_zero, Nat.mod_mod]; exact hy1
        · have hb : b = 0 := by omega
          subst hb
          rw [hyb rfl]; simp only [Nat.add_zero, Nat.mod_mod]; exact hx1
    · rw [e1, Nat.add_mul_div_left _ _ (by decide), show (x % 2 + y % 2 + c) % 2 / 2 = 0 by omega, Nat.zero_add]
      refine matchL_addJ ρ A B _ (x / 2) (y / 2) _ hx2 hy2 (by omega) (fun h1 => ?_) h
      cases cs
      · have hc0 := hcz rfl
        subst hc0
        simp only [Bool.false_eq_true, ite_false, decide_eq_true_eq]
        apply Classical.byContradiction
        intro hh
        by_cases ha : a = 0
        · have := hxa ha; omega
        · have hb : b = 0 := by omega
          have := hyb hb; omega
      · simp only [ite_true, decide_eq_true_eq]
        apply Classical.byContradiction
        intro hh
        have ha : a = 0 := by omega
        have hb : b = 0 := by omega
        have := hxa ha; have := hyb hb; omega

/-! ### MULMOD by a sparse constant modulo 2^256 − 1 -/

/-- Rotation left by k of 256 cells. -/
def rotL (k : Nat) (L : List Nat) : List Nat := L.drop (256 - k) ++ L.take (256 - k)

/-- Rotation left by k of a 256-bit number. -/
def rotV (x k : Nat) : Nat := x / 2 ^ (256 - k) + 2 ^ k * (x % 2 ^ (256 - k))

theorem matchL_rot (ρ : Nat → Bool) (k : Nat) (hk : k ≤ 256) (L : List Nat) (hL : L.length = 256) (x : Nat)
    (h : MatchL ρ x L) : MatchL ρ (rotV x k) (rotL k L) := by
  have := matchL_append ρ _ _ _ _ (matchL_drop ρ (256 - k) L x h) (matchL_take ρ (256 - k) L x h)
  rw [List.length_drop, hL, show 256 - (256 - k) = k by omega] at this
  exact this

/-- x · 2^k ≡ rotV x k modulo 2^256 − 1. -/
theorem mul_pow_mod (x k : Nat) (hk : k ≤ 256) :
    x * 2 ^ k % (2 ^ 256 - 1) = rotV x k % (2 ^ 256 - 1) := by
  unfold rotV
  have hx : x = 2 ^ (256 - k) * (x / 2 ^ (256 - k)) + x % 2 ^ (256 - k) := (Nat.div_add_mod _ _).symm
  have e : 2 ^ (256 - k) * 2 ^ k = (2 ^ 256 - 1) + 1 := by
    rw [← Nat.pow_add, show 256 - k + k = 256 by omega]
  generalize x / 2 ^ (256 - k) = hi at hx ⊢
  generalize x % 2 ^ (256 - k) = lo at hx ⊢
  subst hx
  rw [Nat.add_mul, Nat.mul_comm (2 ^ (256 - k)) hi, Nat.mul_assoc, e, Nat.mul_add, Nat.mul_one,
    Nat.add_assoc, Nat.mul_comm hi, Nat.mul_add_mod, Nat.mul_comm lo]

def bitsOf (K : Nat) : List Nat := (List.range 256).filter fun k => K.testBit k

/-- The sum of the rotations of L by the k in ks, on 258 cells (room for the carries out of bit 255). -/
def sumRot (L : List Nat) : List Nat → Option (List Nat)
  | [] => some (List.replicate 258 0)
  | k :: ks => (sumRot L ks).bind fun R =>
      if (addJ false (rotL k L ++ [0, 0]) R).2 then none else some (addJ false (rotL k L ++ [0, 0]) R).1

def hasZero (L : List Nat) : Bool := L.any (· == 0)

theorem matchL_pad (ρ : Nat → Bool) (L : List Nat) (x n : Nat) (h : MatchL ρ x L) :
    MatchL ρ x (L ++ List.replicate n 0) := by
  have := matchL_append ρ L _ x 0 h (matchL_zeros ρ n)
  rwa [Nat.mul_zero, Nat.add_zero] at this

theorem sumRot_ok (ρ : Nat → Bool) (L : List Nat) (hL : L.length = 256) (x : Nat) (h : MatchL ρ x L) :
    ∀ (ks : List Nat) (R : List Nat), (∀ k ∈ ks, k ≤ 256) → sumRot L ks = some R →
      MatchL ρ (ks.map (rotV x)).sum R
  | [], R, _, e => by
    simp only [sumRot, Option.some.injEq] at e; subst e
    rw [List.map_nil, List.sum_nil]; exact matchL_zeros ρ 258
  | k :: ks, R, hk, e => by
    simp only [sumRot] at e
    cases e1 : sumRot L ks with
    | none => rw [e1] at e; cases e
    | some R' =>
      rw [e1] at e
      simp only [Option.bind_some] at e
      by_cases hc : (addJ false (rotL k L ++ [0, 0]) R').2 = true
      · rw [if_pos hc] at e; cases e
      · rw [if_neg hc] at e
        simp only [Option.some.injEq] at e; subst e
        have h1 := matchL_pad ρ _ _ 2 (matchL_rot ρ k (hk k (by simp)) L hL x h)
        have h2 := sumRot_ok ρ L hL x h ks R' (fun k' hk' => hk k' (by simp [hk'])) e1
        have := matchL_addJ ρ _ _ false _ _ 0 h1 h2 (by decide) (by decide) (by simpa using hc)
        simpa using this

theorem lt_of_zero_cell (ρ : Nat → Bool) (L : List Nat) (hL : L.length = 256) (x : Nat) (h : MatchL ρ x L)
    (hz : hasZero L = true) : x < 2 ^ 256 - 1 := by
  have hlt := matchL_lt ρ L x h
  rw [hL] at hlt
  unfold hasZero at hz
  rw [List.any_eq_true] at hz
  obtain ⟨c, hc, hc0⟩ := hz
  obtain ⟨i, hi, e⟩ := List.getElem_of_mem hc
  have hb := matchL_bit ρ L x h i hi
  rw [List.getD_eq_getElem?_getD, List.getElem?_eq_getElem hi, Option.getD_some, e] at hb
  simp only [beq_iff_eq] at hc0
  subst hc0
  have hb0 := cOK_zero ρ _ hb
  apply Nat.lt_of_le_of_ne (by omega)
  intro hx
  rw [hx, Nat.testBit_two_pow_sub_one] at hb0
  simp at hb0
  omega

/-- Folding the two carry cells back to bit 0 (2^256 ≡ 1 modulo 2^256 − 1). -/
def foldTop (R : List Nat) : Option (List Nat) :=
  let r := addJ false (R.take 256) (R.drop 256 ++ List.replicate 254 0)
  if r.2 = false ∧ hasZero r.1 = true ∧ r.1.length = 256 then some r.1 else none

/-- The symbolic MULMOD(x, K, 2^256 − 1). -/
def mmL (K : Nat) (L : List Nat) : Option (List Nat) :=
  if L.length = 256 ∧ hasZero L = true ∧ ((bitsOf K).map (2 ^ ·)).sum = K then
    (sumRot L (bitsOf K)).bind fun R => if R.length = 258 then foldTop R else none
  else none

theorem matchL_mm (ρ : Nat → Bool) (K : Nat) (L : List Nat) (x : Nat) (h : MatchL ρ x L) (R : List Nat)
    (e : mmL K L = some R) : MatchL ρ (wmulmod x K (2 ^ 256 - 1)) R := by
  unfold mmL at e
  by_cases hc : L.length = 256 ∧ hasZero L = true ∧ ((bitsOf K).map (2 ^ ·)).sum = K
  · rw [if_pos hc] at e
    obtain ⟨hL, hz, hK⟩ := hc
    cases e1 : sumRot L (bitsOf K) with
    | none => rw [e1] at e; cases e
    | some R' =>
      rw [e1] at e
      simp only [Option.bind_some] at e
      by_cases hr : R'.length = 258
      · rw [if_pos hr] at e
        unfold foldTop at e
        dsimp only at e
        by_cases hf : (addJ false (R'.take 256) (R'.drop 256 ++ List.replicate 254 0)).2 = false ∧
            hasZero (addJ false (R'.take 256) (R'.drop 256 ++ List.replicate 254 0)).1 = true ∧
            (addJ false (R'.take 256) (R'.drop 256 ++ List.replicate 254 0)).1.length = 256
        · rw [if_pos hf, Option.some.injEq] at e
          subst e
          have hks : ∀ k ∈ bitsOf K, k ≤ 256 := fun k hk => by
            unfold bitsOf at hk; simp at hk; omega
          have hs := sumRot_ok ρ L hL x h (bitsOf K) R' hks e1
          have key : x * K % (2 ^ 256 - 1) = ((bitsOf K).map (rotV x)).sum % (2 ^ 256 - 1) := by
            have eK : x * K = x * ((bitsOf K).map (2 ^ ·)).sum := by rw [hK]
            rw [eK, MLDSA.KS.Helper.mul_sum, MLDSA.KS.Helper.sum_mod]
            have : ∀ k ∈ bitsOf K, x * 2 ^ k % (2 ^ 256 - 1) = rotV x k % (2 ^ 256 - 1) :=
              fun k hk => mul_pow_mod x k (hks k hk)
            rw [List.map_congr_left this, ← MLDSA.KS.Helper.sum_mod]
          generalize ((bitsOf K).map (rotV x)).sum = Sm at hs key
          have hlo := matchL_take ρ 256 R' _ hs
          have hhi := matchL_pad ρ _ _ 254 (matchL_drop ρ 256 R' _ hs)
          have hF := matchL_addJ ρ _ _ false _ _ 0 hlo hhi (by decide) (by decide) hf.1
          rw [Nat.add_zero] at hF
          have hFN := lt_of_zero_cell ρ _ hf.2.2 _ hF hf.2.1
          have e2 : Sm % (2 ^ 256 - 1) = (Sm % 2 ^ 256 + Sm / 2 ^ 256) % (2 ^ 256 - 1) := by
            have hS : Sm = (2 ^ 256 - 1) * (Sm / 2 ^ 256) + (Sm % 2 ^ 256 + Sm / 2 ^ 256) := by
              have := Nat.div_add_mod Sm (2 ^ 256)
              have h2 : 2 ^ 256 * (Sm / 2 ^ 256) = (2 ^ 256 - 1) * (Sm / 2 ^ 256) + Sm / 2 ^ 256 := by
                rw [Nat.sub_mul, Nat.one_mul]
                have : Sm / 2 ^ 256 ≤ 2 ^ 256 * (Sm / 2 ^ 256) := Nat.le_mul_of_pos_left _ (Nat.two_pow_pos _)
                omega
              omega
            conv => lhs; rw [hS]
            rw [Nat.mul_add_mod]
          unfold wmulmod
          rw [if_neg (by decide), key, e2, Nat.mod_eq_of_lt hFN]
          exact hF
        · rw [if_neg hf] at e; cases e
      · rw [if_neg hr] at e; cases e
  · rw [if_neg hc] at e; cases e

/-! ### Calldata words -/

theorem foldl_bytes (f : Nat → Nat) (off : Nat) (hf : ∀ a, f a < 256) : ∀ (n : Nat),
    (List.range n).foldl (fun acc i => acc * 256 + f (off + i)) 0 < 2 ^ (8 * n) ∧
    ∀ i, i < 8 * n → ((List.range n).foldl (fun acc i => acc * 256 + f (off + i)) 0).testBit i =
      (f (off + n - 1 - i / 8)).testBit (i % 8)
  | 0 => ⟨by simp, fun i hi => by omega⟩
  | n + 1 => by
    obtain ⟨h1, h2⟩ := foldl_bytes f off hf n
    rw [List.range_succ, List.foldl_append]
    simp only [List.foldl_cons, List.foldl_nil]
    generalize (List.range n).foldl (fun acc i => acc * 256 + f (off + i)) 0 = V at h1 h2
    have hb := hf (off + n)
    have e : V * 256 + f (off + n) = 2 ^ 8 * V + f (off + n) := by rw [Nat.mul_comm]
    refine ⟨?_, fun i hi => ?_⟩
    · rw [show 8 * (n + 1) = 8 * n + 8 by omega, Nat.pow_add]
      have h3 : V * 256 + f (off + n) < (V + 1) * 256 := by omega
      exact Nat.lt_of_lt_of_le h3 (Nat.mul_le_mul (by omega) (Nat.le_of_eq rfl))
    · rw [e, Nat.testBit_two_pow_mul_add _ (by omega)]
      by_cases hi8 : i < 8
      · rw [if_pos hi8, show off + (n + 1) - 1 - i / 8 = off + n by omega, Nat.mod_eq_of_lt hi8]
      · rw [if_neg hi8, h2 (i - 8) (by omega), show (i - 8) / 8 = i / 8 - 1 by omega,
          show (i - 8) % 8 = i % 8 by omega, show off + n - 1 - (i / 8 - 1) = off + (n + 1) - 1 - i / 8 by omega]
        all_goals rfl

theorem wordAt_testBit (f : Nat → Nat) (off : Nat) (hf : ∀ a, f a < 256) (i : Nat) (hi : i < 256) :
    (wordAt f off).testBit i = (f (off + 31 - i / 8)).testBit (i % 8) := by
  have := (foldl_bytes f off hf 32).2 i (by omega)
  unfold wordAt
  rw [this, show off + 32 - 1 - i / 8 = off + 31 - i / 8 by omega]

theorem wordAt_lt256 (f : Nat → Nat) (off : Nat) (hf : ∀ a, f a < 256) : wordAt f off < 2 ^ 256 := by
  have := (foldl_bytes f off hf 32).1
  unfold wordAt
  exact this

/-- The input bits: bit t is bit t % 8 of the byte at a + t / 8. -/
def rhoCd (cd : Nat → UInt8) (a : Nat) (t : Nat) : Bool := (cd (a + t / 8)).toNat.testBit (t % 8)

/-- The cells of the calldata word at a + j. -/
def cdL (j : Nat) : List Nat := (List.range 256).map fun i => 8 * (j + 31 - i / 8) + i % 8 + 3

theorem matchL_cd (cd : Nat → UInt8) (a j : Nat) : MatchL (rhoCd cd a) (cdword cd (a + j)) (cdL j) := by
  have hf : ∀ a, (fun a => (cd a).toNat) a < 256 := fun a => (cd a).toNat_lt
  apply matchL_of_bit
  · unfold cdL; rw [List.length_map, List.length_range]; exact wordAt_lt256 _ _ hf
  · intro i hi
    unfold cdL at hi ⊢
    rw [List.length_map, List.length_range] at hi
    rw [List.getD_eq_getElem?_getD, List.getElem?_map, List.getElem?_range hi]
    simp only [Option.map_some, Option.getD_some]
    unfold cdword
    rw [wordAt_testBit _ _ hf i hi]
    simp only [cOK, rhoCd]
    rw [if_neg (by omega), if_neg (by omega), if_neg (by omega), Nat.add_sub_cancel,
      show (8 * (j + 31 - i / 8) + i % 8) / 8 = j + 31 - i / 8 by omega,
      show (8 * (j + 31 - i / 8) + i % 8) % 8 = i % 8 by omega, show a + j + 31 - i / 8 = a + (j + 31 - i / 8) by omega]
    simp

end L23d
