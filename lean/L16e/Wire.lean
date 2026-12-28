/- SPDX-License-Identifier: MIT
   L16e: bit wirings of 256-bit EVM words, for the last stage of the inverse kernel of DFS44G3 (UseHint and w1
   packing, sring/inv.py `last`).

   A wiring is a list of 256 entries, one per bit: `.z` (the bit is 0), `.a n` (the bit is atom n of an
   environment) or `.j` (unknown). `Rep env w x` says that the word x has these bits. The operations AND with a
   constant, shifts, ADD (with a sound carry analysis: an unknown carry makes bits unknown until a position where
   both operands are 0) and MUL by a constant (as the ADD of the shifted copies) map representations to
   representations. Kernel evaluation of the wirings (`decide`) then gives the bits of the concrete words. -/
import MLDSA.KS.Arith
set_option autoImplicit false

namespace L16e
open MLDSA.KS

inductive Bt where
  | z
  | a (n : Nat)
  | j
  deriving DecidableEq, Repr

abbrev Wr := List Bt

/-- What an entry says about a bit. -/
def Bt.ok (env : Nat → Bool) : Bt → Bool → Prop
  | .z, b => b = false
  | .a n, b => b = env n
  | .j, _ => True

def Rep (env : Nat → Bool) (w : Wr) (x : Nat) : Prop :=
  w.length = 256 ∧ x < 2 ^ 256 ∧ ∀ p, (w.getD p .z).ok env (x.testBit p)

theorem getD_ge (w : Wr) (p : Nat) (h : w.length ≤ p) : w.getD p .z = .z := by
  rw [List.getD_eq_getElem?_getD, List.getElem?_eq_none h]; rfl

/-! ### AND with a constant -/

def andC : Nat → Wr → Wr
  | _, [] => []
  | c, b :: w => (if c % 2 = 1 then b else .z) :: andC (c / 2) w

theorem andC_length (c : Nat) (w : Wr) : (andC c w).length = w.length := by
  induction w generalizing c with
  | nil => rfl
  | cons b w ih => simp [andC, ih]

theorem andC_getD (c : Nat) (w : Wr) (p : Nat) :
    (andC c w).getD p .z = if c.testBit p then w.getD p .z else .z := by
  induction w generalizing c p with
  | nil => simp [andC]
  | cons b w ih =>
    cases p with
    | zero =>
      simp only [andC, List.getD_cons_zero, Nat.testBit_zero]
      by_cases h : c % 2 = 1 <;> simp [h]
    | succ p =>
      simp only [andC, List.getD_cons_succ, ih, Nat.testBit_succ]

theorem rep_and (env : Nat → Bool) (c : Nat) (w : Wr) (x : Nat) (h : Rep env w x) :
    Rep env (andC c w) (wand c x) := by
  obtain ⟨hl, hx, hb⟩ := h
  refine ⟨by rw [andC_length, hl], Nat.and_lt_two_pow _ hx, fun p => ?_⟩
  rw [andC_getD]
  unfold wand
  rw [Nat.testBit_and]
  by_cases hc : c.testBit p
  · simp only [hc, if_true, Bool.true_and]; exact hb p
  · simp only [hc, Bool.false_and]; rfl

/-! ### Shifts -/

def shrW (k : Nat) (w : Wr) : Wr := w.drop k ++ List.replicate (256 - (w.drop k).length) .z

theorem shrW_length (k : Nat) (w : Wr) (hl : w.length = 256) : (shrW k w).length = 256 := by
  unfold shrW; simp only [List.length_append, List.length_replicate, List.length_drop]; omega

theorem shrW_getD (k : Nat) (w : Wr) (hl : w.length = 256) (p : Nat) :
    (shrW k w).getD p .z = w.getD (k + p) .z := by
  unfold shrW
  simp only [List.getD_eq_getElem?_getD, List.getElem?_append, List.length_drop, List.getElem?_drop]
  split
  · rfl
  · rw [List.getElem?_eq_none (show w.length ≤ k + p by omega), List.getElem?_replicate]
    split <;> rfl

theorem rep_shr (env : Nat → Bool) (k : Nat) (hk : k < 256) (w : Wr) (x : Nat) (h : Rep env w x) :
    Rep env (shrW k w) (wshr k x) := by
  obtain ⟨hl, hx, hb⟩ := h
  refine ⟨shrW_length k w hl, ?_, fun p => ?_⟩
  · unfold wshr; rw [if_pos hk]; exact Nat.lt_of_le_of_lt (Nat.div_le_self _ _) hx
  · rw [shrW_getD k w hl]
    unfold wshr; rw [if_pos hk, Nat.testBit_div_two_pow, show p + k = k + p from Nat.add_comm p k]
    exact hb (k + p)

def shlW (k : Nat) (w : Wr) : Wr := (List.replicate k Bt.z ++ w).take 256

theorem shlW_length (k : Nat) (w : Wr) (hl : w.length = 256) : (shlW k w).length = 256 := by
  unfold shlW; simp only [List.length_take, List.length_append, List.length_replicate]; omega

theorem shlW_getD (k : Nat) (w : Wr) (p : Nat) :
    (shlW k w).getD p .z = if p < 256 ∧ k ≤ p then w.getD (p - k) Bt.z else Bt.z := by
  unfold shlW
  simp only [List.getD_eq_getElem?_getD, List.getElem?_take, List.getElem?_append, List.length_replicate,
    List.getElem?_replicate]
  by_cases h1 : p < 256
  · simp only [h1, if_true, true_and]
    by_cases h2 : p < k
    · simp only [h2, if_true, Option.getD_some]
      rw [if_neg (by omega)]
    · simp only [h2, if_false]
      rw [if_pos (by omega)]
  · simp only [h1, if_false, false_and]; rfl

theorem rep_shl (env : Nat → Bool) (k : Nat) (w : Wr) (x : Nat) (h : Rep env w x) :
    Rep env (shlW k w) (wshl k x) := by
  obtain ⟨hl, hx, hb⟩ := h
  refine ⟨shlW_length k w hl, ?_, fun p => ?_⟩
  · unfold wshl; split
    · exact Nat.mod_lt _ (by decide)
    · exact Nat.two_pow_pos _
  · rw [shlW_getD]
    unfold wshl
    by_cases hk : k < 256
    · rw [if_pos hk]
      show (w.getD (p - k) Bt.z |> fun e => if p < 256 ∧ k ≤ p then e else Bt.z).ok env _
      unfold W
      rw [Nat.testBit_mod_two_pow, Nat.testBit_mul_two_pow]
      by_cases hp : p < 256 ∧ k ≤ p
      · simp only [hp, if_true, decide_true, Bool.true_and]; exact hb (p - k)
      · simp only [hp, if_false]
        show _ = false
        by_cases h1 : p < 256
        · have : ¬ k ≤ p := fun h2 => hp ⟨h1, h2⟩
          simp [h1, this]
        · simp [h1]
    · rw [if_neg hk]
      have : ¬ (p < 256 ∧ k ≤ p) := by omega
      rw [if_neg this]; simp [Bt.ok]

/-! ### Carries -/

/-- The carry into bit p of x + y. -/
def cy (x y p : Nat) : Bool := decide (2 ^ p ≤ x % 2 ^ p + y % 2 ^ p)

theorem cy_zero (x y : Nat) : cy x y 0 = false := by simp [cy, Nat.mod_one]

theorem add_testBit (x y p : Nat) : (x + y).testBit p = ((x.testBit p ^^ y.testBit p) ^^ cy x y p) := by
  unfold cy
  simp only [Nat.testBit_eq_decide_div_mod_eq]
  have hP : 0 < 2 ^ p := Nat.two_pow_pos p
  generalize 2 ^ p = P at *
  have hx := Nat.div_add_mod x P
  have hy := Nat.div_add_mod y P
  have hX := Nat.mod_lt x hP
  have hY := Nat.mod_lt y hP
  have e : (x + y) / P = x / P + y / P + (x % P + y % P) / P := by
    have h1 : x + y = (x % P + y % P) + P * (x / P + y / P) := by rw [Nat.mul_add]; omega
    rw [h1, Nat.add_mul_div_left _ _ hP]; omega
  have hq : (x % P + y % P) / P = if P ≤ x % P + y % P then 1 else 0 := by
    split
    · exact Nat.div_eq_of_lt_le (by omega) (by omega)
    · exact Nat.div_eq_of_lt (by omega)
  rw [e, hq]
  generalize x / P = a
  generalize y / P = b
  by_cases h : P ≤ x % P + y % P
  · simp only [h, ite_true, decide_true]
    rcases Nat.mod_two_eq_zero_or_one a with ha | ha <;> rcases Nat.mod_two_eq_zero_or_one b with hb | hb <;>
      simp [ha, hb] <;> omega
  · simp only [h, ite_false, decide_false]
    rcases Nat.mod_two_eq_zero_or_one a with ha | ha <;> rcases Nat.mod_two_eq_zero_or_one b with hb | hb <;>
      simp [ha, hb] <;> omega

theorem cy_succ (x y p : Nat) :
    cy x y (p + 1) = ((x.testBit p && y.testBit p) || ((x.testBit p || y.testBit p) && cy x y p)) := by
  unfold cy
  simp only [Nat.testBit_eq_decide_div_mod_eq]
  rw [Nat.mod_pow_succ, Nat.mod_pow_succ, Nat.pow_succ]
  have hP : 0 < 2 ^ p := Nat.two_pow_pos p
  generalize 2 ^ p = P at *
  have hX := Nat.mod_lt x hP
  have hY := Nat.mod_lt y hP
  rcases Nat.mod_two_eq_zero_or_one (x / P) with ha | ha <;>
    rcases Nat.mod_two_eq_zero_or_one (y / P) with hb | hb <;>
    simp only [ha, hb, Nat.mul_zero, Nat.mul_one] <;>
    by_cases h : P ≤ x % P + y % P <;> simp [h] <;> omega

/-! ### ADD with the carry analysis -/

/-- One position: (entry of the sum, the carry out is known to be 0). -/
def step (cz : Bool) (a b : Bt) : Bt × Bool :=
  if cz then (if a = .z then (b, true) else if b = .z then (a, true) else (.j, false))
  else (.j, decide (a = .z ∧ b = .z))

def addL : Bool → List (Bt × Bt) → Wr
  | _, [] => []
  | cz, (a, b) :: r => (step cz a b).1 :: addL (step cz a b).2 r

def addW (w1 w2 : Wr) : Wr := addL true (w1.zip w2)

theorem addL_length (cz : Bool) (L : List (Bt × Bt)) : (addL cz L).length = L.length := by
  induction L generalizing cz with
  | nil => rfl
  | cons ab r ih => obtain ⟨a, b⟩ := ab; simp [addL, ih]

theorem addW_length (w1 w2 : Wr) (h1 : w1.length = 256) (h2 : w2.length = 256) : (addW w1 w2).length = 256 := by
  unfold addW; rw [addL_length, List.length_zip, h1, h2]; rfl

theorem ok_z (env : Nat → Bool) (b : Bool) : Bt.ok env .z b ↔ b = false := Iff.rfl

theorem step_sound (env : Nat → Bool) (cz : Bool) (a b : Bt) (xb yb c : Bool) (ha : a.ok env xb) (hb : b.ok env yb)
    (hc : cz = true → c = false) :
    (step cz a b).1.ok env ((xb ^^ yb) ^^ c) ∧
      ((step cz a b).2 = true → ((xb && yb) || ((xb || yb) && c)) = false) := by
  cases cz with
  | true =>
    have hc' := hc rfl
    subst hc'
    unfold step
    by_cases h1 : a = .z
    · subst h1
      simp only [Bt.ok] at ha
      subst ha
      simp only [ite_true]
      refine ⟨?_, fun _ => by simp⟩
      simpa using hb
    · by_cases h2 : b = .z
      · subst h2
        simp only [Bt.ok] at hb
        subst hb
        simp only [h1, ite_true, ite_false]
        refine ⟨?_, fun _ => by simp⟩
        simpa using ha
      · simp only [h1, h2, ite_false, ite_true]
        exact ⟨trivial, fun h => by cases h⟩
  | false =>
    unfold step
    simp only [Bool.false_eq_true, ite_false]
    refine ⟨trivial, fun h => ?_⟩
    simp only [decide_eq_true_eq] at h
    obtain ⟨h1, h2⟩ := h
    subst h1; subst h2
    simp only [Bt.ok] at ha hb
    subst ha; subst hb
    simp

theorem addL_sound (env : Nat → Bool) (w1 w2 : Wr) (x y : Nat) (h1 : ∀ p, (w1.getD p .z).ok env (x.testBit p))
    (h2 : ∀ p, (w2.getD p .z).ok env (y.testBit p)) :
    ∀ (L : List (Bt × Bt)) (p : Nat) (cz : Bool), (w1.zip w2).drop p = L → (cz = true → cy x y p = false) →
      ∀ i, i < L.length → ((addL cz L).getD i .z).ok env ((x + y).testBit (p + i)) := by
  intro L
  induction L with
  | nil => intro p cz _ _ i hi; simp at hi
  | cons ab r ih =>
    intro p cz hL hcz i hi
    obtain ⟨a, b⟩ := ab
    have hg : (w1.zip w2)[p]? = some (a, b) := by
      have := congrArg (fun l => l[0]?) hL
      simpa [List.getElem?_drop] using this
    rw [List.getElem?_zip_eq_some] at hg
    obtain ⟨ga, gb⟩ := hg
    have ha : a.ok env (x.testBit p) := by
      have := h1 p; rwa [List.getD_eq_getElem?_getD, ga] at this
    have hb : b.ok env (y.testBit p) := by
      have := h2 p; rwa [List.getD_eq_getElem?_getD, gb] at this
    have S := step_sound env cz a b _ _ _ ha hb hcz
    cases i with
    | zero =>
      simp only [addL, List.getD_cons_zero, Nat.add_zero, add_testBit]
      exact S.1
    | succ i =>
      simp only [addL, List.getD_cons_succ]
      have hr : (w1.zip w2).drop (p + 1) = r := by
        rw [← List.drop_drop, hL]; rfl
      have := ih (p + 1) _ hr (fun h => by rw [cy_succ]; exact S.2 h) i (by simp at hi; omega)
      rwa [show p + 1 + i = p + (i + 1) by omega] at this

theorem rep_add (env : Nat → Bool) (w1 w2 : Wr) (x y : Nat) (h1 : Rep env w1 x) (h2 : Rep env w2 y) :
    Rep env (addW w1 w2) (wadd x y) := by
  obtain ⟨l1, x1, b1⟩ := h1
  obtain ⟨l2, x2, b2⟩ := h2
  refine ⟨addW_length w1 w2 l1 l2, Nat.mod_lt _ (by decide), fun p => ?_⟩
  unfold wadd W
  rw [Nat.testBit_mod_two_pow]
  by_cases hp : p < 256
  · simp only [hp, decide_true, Bool.true_and]
    have := addL_sound env w1 w2 x y b1 b2 (w1.zip w2) 0 true (List.drop_zero) (fun _ => cy_zero x y) p
      (by rw [List.length_zip, l1, l2]; simpa using hp)
    rw [Nat.zero_add] at this
    exact this
  · simp only [hp, decide_false, Bool.false_and]
    rw [getD_ge _ _ (by rw [addW_length w1 w2 l1 l2]; omega)]
    rfl

/-! ### MUL by a constant -/

def zW : Wr := List.replicate 256 .z

theorem rep_zW (env : Nat → Bool) : Rep env zW 0 := by
  refine ⟨List.length_replicate, Nat.two_pow_pos _, fun p => ?_⟩
  unfold zW
  rw [List.getD_eq_getElem?_getD, List.getElem?_replicate]
  split <;> simp [Bt.ok]

def mulGo : Nat → Nat → Nat → Wr → Wr → Wr
  | 0, _, _, _, acc => acc
  | n + 1, c, k, w, acc => mulGo n (c / 2) (k + 1) w (if c % 2 = 1 then addW acc (shlW k w) else acc)

def mulW (c : Nat) (w : Wr) : Wr := mulGo 256 c 0 w zW

theorem wshl_eq (k x : Nat) : wshl k x = (2 ^ k * x) % W := by
  unfold wshl
  split
  · rw [Nat.mul_comm]
  · unfold W
    have : 2 ^ 256 ∣ 2 ^ k * x := Nat.dvd_trans (Nat.pow_dvd_pow 2 (by omega)) (Nat.dvd_mul_right _ _)
    exact (Nat.mod_eq_zero_of_dvd this).symm

theorem modfix (A T R : Nat) : (A + T % W + R) % W = (A + T + R) % W := by
  unfold W; omega

theorem lin (A T m W : Nat) : (A + T + m * (2 * T)) % W = (A + (1 + 2 * m) * T) % W := by
  congr 1
  rw [Nat.add_mul, Nat.one_mul, Nat.mul_assoc, Nat.mul_left_comm m 2 T, Nat.add_assoc]

theorem lin0 (A T m W : Nat) : (A + m * (2 * T)) % W = (A + (0 + 2 * m) * T) % W := by
  congr 1
  rw [Nat.zero_add, Nat.mul_assoc, Nat.mul_left_comm m 2 T]

theorem rep_mulGo (env : Nat → Bool) (w : Wr) (x : Nat) (hw : Rep env w x) :
    ∀ n c k acc A, Rep env acc A → Rep env (mulGo n c k w acc) ((A + c % 2 ^ n * (2 ^ k * x)) % W) := by
  intro n
  induction n with
  | zero =>
    intro c k acc A h
    simp only [mulGo, Nat.pow_zero, Nat.mod_one, Nat.zero_mul, Nat.add_zero]
    rw [show A % W = A from Nat.mod_eq_of_lt h.2.1]; exact h
  | succ n ih =>
    intro c k acc A h
    simp only [mulGo]
    have hc : c % 2 ^ (n + 1) = c % 2 + 2 * (c / 2 % 2 ^ n) := by
      rw [Nat.pow_succ', Nat.mod_mul]
    rw [hc]
    by_cases h1 : c % 2 = 1
    · rw [if_pos h1]
      have h' := ih (c / 2) (k + 1) _ _ (rep_add env acc (shlW k w) A (wshl k x) h (rep_shl env k w x hw))
      rw [wshl_eq] at h'
      unfold wadd at h'
      rw [Nat.mod_add_mod, modfix, Nat.pow_succ, Nat.mul_comm (2 ^ k) 2, Nat.mul_assoc, lin] at h'
      rw [h1]; exact h'
    · rw [if_neg h1]
      have h0 : c % 2 = 0 := by omega
      have h' := ih (c / 2) (k + 1) acc A h
      rw [Nat.pow_succ, Nat.mul_comm (2 ^ k) 2, Nat.mul_assoc, lin0] at h'
      rw [h0]; exact h'

theorem rep_mul (env : Nat → Bool) (c : Nat) (hc : c < 2 ^ 256) (w : Wr) (x : Nat) (h : Rep env w x) :
    Rep env (mulW c w) (wmul c x) := by
  have := rep_mulGo env w x h 256 c 0 zW 0 (rep_zW env)
  rw [Nat.mod_eq_of_lt hc, Nat.pow_zero, Nat.one_mul, Nat.zero_add] at this
  exact this

/-! ### Identity wirings and bytes -/

/-- Little-endian bytes. -/
def bwN : Nat → (Nat → Nat) → Nat
  | 0, _ => 0
  | n + 1, f => bwN n f + f n * 256 ^ n

def bw (f : Nat → Nat) : Nat := bwN 32 f

theorem bwN_lt (f : Nat → Nat) : ∀ n, (∀ b, b < n → f b < 256) → bwN n f < 256 ^ n := by
  intro n
  induction n with
  | zero => intro _; simp [bwN]
  | succ n ih =>
    intro h
    simp only [bwN]
    have h1 := ih (fun b hb => h b (by omega))
    have h2 := h n (by omega)
    rw [Nat.pow_succ]
    have : f n * 256 ^ n ≤ 255 * 256 ^ n := Nat.mul_le_mul_right _ (by omega)
    omega

theorem bwN_testBit (f : Nat → Nat) (hf : ∀ b, f b < 256) :
    ∀ n b i, i < 8 → (bwN n f).testBit (8 * b + i) = (decide (b < n) && (f b).testBit i) := by
  intro n
  induction n with
  | zero => intro b i _; simp [bwN]
  | succ n ih =>
    intro b i hi
    simp only [bwN]
    have hlt := bwN_lt f n (fun b _ => hf b)
    have e : bwN n f + f n * 256 ^ n = 2 ^ (8 * n) * f n + bwN n f := by
      rw [Nat.add_comm, Nat.mul_comm, Nat.pow_mul]
    rw [e, Nat.testBit_two_pow_mul_add _ (by rw [Nat.pow_mul]; exact hlt)]
    by_cases hb : b < n
    · rw [if_pos (by omega), ih b i hi]
      simp [hb, show b < n + 1 by omega]
    · rw [if_neg (by omega)]
      by_cases hb' : b = n
      · subst hb'; simp
      · have : f n < 2 ^ (8 * b + i - 8 * n) := by
          have : 8 ≤ 8 * b + i - 8 * n := by omega
          have : 2 ^ 8 ≤ 2 ^ (8 * b + i - 8 * n) := Nat.pow_le_pow_right (by decide) this
          have := hf n; omega
        rw [Nat.testBit_lt_two_pow this]
        simp <;> omega

theorem bw_lt (f : Nat → Nat) (hf : ∀ b, f b < 256) : bw f < 2 ^ 256 := by
  have := bwN_lt f 32 (fun b _ => hf b); unfold bw; exact this

theorem bw_testBit (f : Nat → Nat) (hf : ∀ b, f b < 256) (b i : Nat) (hb : b < 32) (hi : i < 8) :
    (bw f).testBit (8 * b + i) = (f b).testBit i := by
  unfold bw; rw [bwN_testBit f hf 32 b i hi]; simp [hb]

/-- A word with no unknown bit in its wiring, whose bits agree with the bytes f, is `bw f`. -/
theorem rep_bw (env : Nat → Bool) (w : Wr) (x : Nat) (h : Rep env w x) (f : Nat → Nat) (hf : ∀ b, f b < 256)
    (hw : ∀ b i, b < 32 → i < 8 → w.getD (8 * b + i) .z ≠ .j ∧ (w.getD (8 * b + i) .z).ok env ((f b).testBit i)) :
    x = bw f := by
  obtain ⟨_, hx, hb⟩ := h
  apply Nat.eq_of_testBit_eq
  intro n
  by_cases hn : n < 256
  · have e : n = 8 * (n / 8) + n % 8 := by omega
    rw [e, bw_testBit f hf _ _ (by omega) (by omega)]
    obtain ⟨hj, hok⟩ := hw (n / 8) (n % 8) (by omega) (by omega)
    have h2 := hb (8 * (n / 8) + n % 8)
    revert hj hok h2
    cases w.getD (8 * (n / 8) + n % 8) .z with
    | z => intro _ h1 h2; simp only [Bt.ok] at h1 h2; rw [h1, h2]
    | a k => intro _ h1 h2; simp only [Bt.ok] at h1 h2; rw [h1, h2]
    | j => intro hj; exact absurd rfl hj
  · rw [Nat.testBit_lt_two_pow (Nat.lt_of_lt_of_le hx (Nat.pow_le_pow_right (by decide) (by omega))),
      Nat.testBit_lt_two_pow (Nat.lt_of_lt_of_le (bw_lt f hf) (Nat.pow_le_pow_right (by decide) (by omega)))]

/-- Conversely, bytes give a representation for a wiring that agrees with them. -/
theorem bw_rep (env : Nat → Bool) (w : Wr) (hl : w.length = 256) (f : Nat → Nat) (hf : ∀ b, f b < 256)
    (hw : ∀ b i, b < 32 → i < 8 → (w.getD (8 * b + i) .z).ok env ((f b).testBit i)) : Rep env w (bw f) := by
  refine ⟨hl, bw_lt f hf, fun n => ?_⟩
  by_cases hn : n < 256
  · have e : n = 8 * (n / 8) + n % 8 := by omega
    rw [e, bw_testBit f hf _ _ (by omega) (by omega)]
    exact hw _ _ (by omega) (by omega)
  · rw [getD_ge _ _ (by omega), Nat.testBit_lt_two_pow (Nat.lt_of_lt_of_le (bw_lt f hf)
      (Nat.pow_le_pow_right (by decide) (by omega)))]
    rfl

end L16e
