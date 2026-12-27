/- SPDX-License-Identifier: MIT
   Bit-level abstract execution of straight-line EVM code.

   An abstract word is a list of 256 Boolean formulas over input bits, least
   significant bit first. `astep` executes one instruction on abstract words:
   bitwise operations act per bit, ADD is a ripple-carry adder, MUL needs a
   constant operand, shifts, MLOAD, MSTORE and CALLDATALOAD need constant
   offsets. `arun_sound`: for every valuation of the input bits, the concrete
   execution `run` agrees with the abstract one. Checking a property of the
   abstract result, for instance by truth tables over the few input bits of
   each output bit, then proves it for all inputs. -/
import MLDSA.KS.Mem

namespace MLDSA.KS.Bits
open MLDSA.KS MLDSA.KS.Evm

inductive BE where
  | lit (b : Bool)
  | var (n : Nat)
  | xor (a b : BE)
  | and (a b : BE)
  | or (a b : BE)
deriving Repr, Inhabited, DecidableEq

def BE.eval (σ : Nat → Bool) : BE → Bool
  | .lit b => b
  | .var n => σ n
  | .xor a b => Bool.xor (a.eval σ) (b.eval σ)
  | .and a b => (a.eval σ) && (b.eval σ)
  | .or a b => (a.eval σ) || (b.eval σ)

def BE.vars : BE → List Nat
  | .lit _ => []
  | .var n => [n]
  | .xor a b => a.vars ++ b.vars
  | .and a b => a.vars ++ b.vars
  | .or a b => a.vars ++ b.vars

theorem BE.eval_congr (σ σ' : Nat → Bool) (e : BE) (h : ∀ n ∈ e.vars, σ n = σ' n) : e.eval σ = e.eval σ' := by
  induction e with
  | lit b => rfl
  | var n => exact h n (by simp [BE.vars])
  | xor a b iha ihb =>
    simp only [BE.eval]
    rw [iha (fun n hn => h n (by simp [BE.vars, hn])), ihb (fun n hn => h n (by simp [BE.vars, hn]))]
  | and a b iha ihb =>
    simp only [BE.eval]
    rw [iha (fun n hn => h n (by simp [BE.vars, hn])), ihb (fun n hn => h n (by simp [BE.vars, hn]))]
  | or a b iha ihb =>
    simp only [BE.eval]
    rw [iha (fun n hn => h n (by simp [BE.vars, hn])), ihb (fun n hn => h n (by simp [BE.vars, hn]))]

def mkXor : BE → BE → BE
  | .lit x, .lit y => .lit (Bool.xor x y)
  | .lit false, b => b
  | a, .lit false => a
  | a, b => if a = b then .lit false else .xor a b

def mkAnd : BE → BE → BE
  | .lit false, _ => .lit false
  | _, .lit false => .lit false
  | .lit true, b => b
  | a, .lit true => a
  | a, b => if a = b then a else .and a b

def mkOr : BE → BE → BE
  | .lit true, _ => .lit true
  | _, .lit true => .lit true
  | .lit false, b => b
  | a, .lit false => a
  | a, b => if a = b then a else .or a b

theorem mkXor_eval (σ : Nat → Bool) (a b : BE) : (mkXor a b).eval σ = Bool.xor (a.eval σ) (b.eval σ) := by
  unfold mkXor; split <;> (try split) <;> simp_all [BE.eval]

theorem mkAnd_eval (σ : Nat → Bool) (a b : BE) : (mkAnd a b).eval σ = ((a.eval σ) && (b.eval σ)) := by
  unfold mkAnd; split <;> (try split) <;> simp_all [BE.eval]

theorem mkOr_eval (σ : Nat → Bool) (a b : BE) : (mkOr a b).eval σ = ((a.eval σ) || (b.eval σ)) := by
  unfold mkOr; split <;> (try split) <;> simp_all [BE.eval]

/-! Words. -/

abbrev AW := List BE

def ff : BE := .lit false

/-- Value of a list of bits, least significant first. -/
def bv (σ : Nat → Bool) : List BE → Nat
  | [] => 0
  | b :: bs => (b.eval σ).toNat + 2 * bv σ bs

theorem bv_lt (σ : Nat → Bool) (l : List BE) : bv σ l < 2 ^ l.length := by
  induction l with
  | nil => simp [bv]
  | cons b bs ih =>
    simp only [bv, List.length_cons, Nat.pow_succ]
    have : (b.eval σ).toNat ≤ 1 := by cases b.eval σ <;> simp
    omega

theorem toNat_le (b : Bool) : b.toNat ≤ 1 := by cases b <;> decide

theorem bv_testBit (σ : Nat → Bool) (l : List BE) (i : Nat) :
    (bv σ l).testBit i = (l.getD i ff).eval σ := by
  induction l generalizing i with
  | nil => simp [bv, ff, BE.eval]
  | cons b bs ih =>
    cases i with
    | zero =>
      simp only [bv, Nat.testBit_zero, List.getD_cons_zero]
      cases b.eval σ
      · simp only [Bool.toNat_false, Nat.zero_add, Nat.mul_mod_right]; decide
      · simp only [Bool.toNat_true]
        have : (1 + 2 * bv σ bs) % 2 = 1 := by omega
        simp [this]
    | succ i =>
      rw [Nat.testBit_succ, List.getD_cons_succ, ← ih]
      have := toNat_le (b.eval σ)
      congr 1
      rw [bv]
      omega

def WAg (σ : Nat → Bool) (w : AW) (x : Nat) : Prop := w.length = 256 ∧ x = bv σ w

def ofNatW (c : Nat) : AW := (List.range 256).map fun i => .lit (c.testBit i)

/-- The value of a word of literals. -/
def constOf : AW → Option Nat
  | [] => some 0
  | .lit b :: bs => (constOf bs).map fun n => b.toNat + 2 * n
  | _ :: _ => none

theorem constOf_bv (σ : Nat → Bool) (w : AW) (n : Nat) (h : constOf w = some n) : bv σ w = n := by
  induction w generalizing n with
  | nil => simp [constOf] at h; simp [bv, h]
  | cons b bs ih =>
    cases b with
    | lit x =>
      cases hc : constOf bs with
      | none => simp [constOf, hc] at h
      | some m =>
        simp only [constOf, hc, Option.map_some, Option.some.injEq] at h
        subst h
        simp only [bv, BE.eval, ih m hc]
    | _ => simp [constOf] at h

theorem getD_eq (l : List BE) (i : Nat) (h : i < l.length) : l.getD i ff = l[i] := by
  simp [List.getD_eq_getElem?_getD, List.getElem?_eq_getElem h]

theorem getD_out (l : List BE) (i : Nat) (h : l.length ≤ i) : l.getD i ff = ff := by
  simp [List.getD_eq_getElem?_getD, List.getElem?_eq_none h]

theorem bv_ofNatW (σ : Nat → Bool) (c : Nat) (hc : c < 2^256) : bv σ (ofNatW c) = c := by
  apply Nat.eq_of_testBit_eq
  intro i
  rw [bv_testBit]
  by_cases hi : i < 256
  · rw [getD_eq _ _ (by simp [ofNatW, hi])]
    simp [ofNatW, BE.eval]
  · rw [getD_out _ _ (by simp [ofNatW]; omega)]
    simp only [ff, BE.eval]
    exact (Nat.testBit_lt_two_pow (Nat.lt_of_lt_of_le hc (Nat.pow_le_pow_right (by decide) (by omega)))).symm

theorem ofNatW_length (c : Nat) : (ofNatW c).length = 256 := by simp [ofNatW]

/-! Bitwise operations. -/

def zipW (f : BE → BE → BE) (a b : AW) : AW := List.zipWith f a b

theorem zipW_getD (f : BE → BE → BE) (a b : AW) (i : Nat) (ha : a.length = 256) (hb : b.length = 256)
    (hi : i < 256) : (zipW f a b).getD i ff = f (a.getD i ff) (b.getD i ff) := by
  unfold zipW
  rw [getD_eq _ _ (by simp [ha, hb, hi]), getD_eq _ _ (by omega), getD_eq _ _ (by omega)]
  simp

theorem zipW_length (f : BE → BE → BE) (a b : AW) (ha : a.length = 256) (hb : b.length = 256) :
    (zipW f a b).length = 256 := by simp [zipW, ha, hb]

theorem bv_zip (σ : Nat → Bool) (f : BE → BE → BE) (g : Nat → Nat → Nat) (op : Bool → Bool → Bool)
    (hf : ∀ x y, (f x y).eval σ = op (x.eval σ) (y.eval σ))
    (hg : ∀ x y i, (g x y).testBit i = op (x.testBit i) (y.testBit i))
    (a b : AW) (ha : a.length = 256) (hb : b.length = 256) (hop : op false false = false) :
    bv σ (zipW f a b) = g (bv σ a) (bv σ b) := by
  apply Nat.eq_of_testBit_eq
  intro i
  rw [bv_testBit, hg, bv_testBit, bv_testBit]
  by_cases hi : i < 256
  · rw [zipW_getD f a b i ha hb hi, hf]
  · rw [getD_out _ _ (by rw [zipW_length f a b ha hb]; omega),
      getD_out _ _ (by omega), getD_out _ _ (by omega)]
    simp [ff, BE.eval, hop]

/-! Shifts. -/

def zerosW (n : Nat) : AW := List.replicate n ff

theorem bv_zeros_append (σ : Nat → Bool) (n : Nat) (l : List BE) : bv σ (zerosW n ++ l) = 2^n * bv σ l := by
  induction n with
  | zero => simp [zerosW]
  | succ n ih =>
    have e : zerosW (n+1) ++ l = ff :: (zerosW n ++ l) := by simp [zerosW, List.replicate_succ]
    rw [e, bv, ih]
    simp only [ff, BE.eval, Bool.toNat_false, Nat.zero_add, Nat.pow_succ]
    rw [Nat.mul_comm (2^n) 2, Nat.mul_assoc]

theorem bv_append (σ : Nat → Bool) (a b : List BE) : bv σ (a ++ b) = bv σ a + 2^a.length * bv σ b := by
  induction a with
  | nil => simp [bv]
  | cons x xs ih =>
    simp only [List.cons_append, bv, ih, List.length_cons, Nat.pow_succ]
    rw [Nat.mul_add, Nat.mul_comm (2^xs.length) 2, Nat.mul_assoc]
    omega

theorem bv_zeros (σ : Nat → Bool) (n : Nat) : bv σ (zerosW n) = 0 := by
  have := bv_zeros_append σ n []
  simpa [bv] using this

theorem bv_drop (σ : Nat → Bool) (s : Nat) (l : List BE) : bv σ (l.drop s) = bv σ l / 2^s := by
  induction s generalizing l with
  | zero => simp
  | succ s ih =>
    cases l with
    | nil => simp [bv]
    | cons b bs =>
      rw [List.drop_succ_cons, ih, bv, Nat.pow_succ, Nat.mul_comm (2^s) 2, ← Nat.div_div_eq_div_mul]
      congr 1
      have := toNat_le (b.eval σ)
      omega

theorem mod_two_mul (t x P : Nat) (ht : t ≤ 1) (hP : 0 < P) : (t + 2 * x) % (2 * P) = t + 2 * (x % P) := by
  have hx := Nat.mod_add_div x P
  have hr := Nat.mod_lt x hP
  have e : t + 2 * x = (t + 2 * (x % P)) + (2 * P) * (x / P) := by
    calc t + 2 * x = t + 2 * (x % P + P * (x / P)) := by rw [hx]
      _ = (t + 2 * (x % P)) + (2 * P) * (x / P) := by rw [Nat.mul_add, ← Nat.mul_assoc, Nat.add_assoc]
  rw [e, Nat.add_mul_mod_self_left, Nat.mod_eq_of_lt (by omega)]

theorem bv_take (σ : Nat → Bool) (n : Nat) (l : List BE) : bv σ (l.take n) = bv σ l % 2^n := by
  induction n generalizing l with
  | zero => simp [bv, Nat.mod_one]
  | succ n ih =>
    cases l with
    | nil => simp [bv]
    | cons b bs =>
      rw [List.take_succ_cons, bv, bv, ih, Nat.pow_succ, Nat.mul_comm (2^n) 2]
      exact (mod_two_mul _ _ _ (toNat_le _) (Nat.two_pow_pos n)).symm

def shrW (s : Nat) (a : AW) : AW := if s < 256 then a.drop s ++ zerosW s else zerosW 256
def shlW (s : Nat) (a : AW) : AW := if s < 256 then (zerosW s ++ a).take 256 else zerosW 256

theorem shrW_length (s : Nat) (a : AW) (ha : a.length = 256) : (shrW s a).length = 256 := by
  unfold shrW
  split
  · simp only [List.length_append, List.length_drop, List.length_replicate, zerosW, ha]; omega
  · simp only [List.length_replicate, zerosW]

theorem shlW_length (s : Nat) (a : AW) (ha : a.length = 256) : (shlW s a).length = 256 := by
  unfold shlW
  split
  · simp only [List.length_take, List.length_append, List.length_replicate, zerosW, ha]; omega
  · simp only [List.length_replicate, zerosW]

theorem bv_shrW (σ : Nat → Bool) (s : Nat) (a : AW) (ha : a.length = 256) :
    bv σ (shrW s a) = wshr s (bv σ a) := by
  unfold shrW wshr
  split
  · rw [bv_append, bv_zeros, bv_drop]; simp
  · simp [bv_zeros]

theorem bv_shlW (σ : Nat → Bool) (s : Nat) (a : AW) :
    bv σ (shlW s a) = wshl s (bv σ a) := by
  unfold shlW wshl W
  split
  · rw [bv_take, bv_zeros_append, Nat.mul_comm]
  · simp [bv_zeros]

/-! Ripple-carry addition. -/

def maj (a b c : BE) : BE := mkOr (mkAnd a b) (mkAnd c (mkXor a b))

def addLC : List BE → List BE → BE → List BE × BE
  | a :: as, b :: bs, c =>
    let r := addLC as bs (maj a b c)
    (mkXor (mkXor a b) c :: r.1, r.2)
  | _, _, c => ([], c)

theorem bit_add (x y c : Bool) :
    (Bool.xor (Bool.xor x y) c).toNat + 2 * ((x && y) || (c && Bool.xor x y)).toNat =
      x.toNat + y.toNat + c.toNat := by
  cases x <;> cases y <;> cases c <;> rfl

theorem addLC_bv (σ : Nat → Bool) (a b : List BE) (c : BE) (h : a.length = b.length) :
    bv σ (addLC a b c).1 + 2^a.length * ((addLC a b c).2.eval σ).toNat =
      bv σ a + bv σ b + (c.eval σ).toNat := by
  induction a generalizing b c with
  | nil =>
    cases b with
    | nil => simp [addLC, bv]
    | cons _ _ => simp at h
  | cons x xs ih =>
    cases b with
    | nil => simp at h
    | cons y ys =>
      simp only [List.length_cons, Nat.add_right_cancel_iff] at h
      have e := ih ys (maj x y c) h
      have hb := bit_add (x.eval σ) (y.eval σ) (c.eval σ)
      have hm : (maj x y c).eval σ = ((x.eval σ && y.eval σ) || (c.eval σ && Bool.xor (x.eval σ) (y.eval σ))) := by
        simp [maj, mkOr_eval, mkAnd_eval, mkXor_eval]
      rw [hm] at e
      simp only [addLC, bv, List.length_cons, Nat.pow_succ]
      rw [mkXor_eval, mkXor_eval]
      generalize (addLC xs ys (maj x y c)).1 = R at *
      generalize ((addLC xs ys (maj x y c)).2.eval σ).toNat = k at *
      have e2 : 2 ^ xs.length * 2 * k = 2 * (2 ^ xs.length * k) := by
        rw [Nat.mul_comm (2 ^ xs.length) 2, Nat.mul_assoc]
      rw [e2]
      generalize 2 ^ xs.length * k = T at *
      omega

def addW (a b : AW) : AW := (addLC a b ff).1

theorem addLC_length (a b : List BE) (c : BE) (h : a.length = b.length) : (addLC a b c).1.length = a.length := by
  induction a generalizing b c with
  | nil => simp [addLC]
  | cons x xs ih =>
    cases b with
    | nil => simp at h
    | cons y ys => simp only [List.length_cons, Nat.add_right_cancel_iff] at h; simp [addLC, ih ys _ h]

theorem addW_length (a b : AW) (ha : a.length = 256) (hb : b.length = 256) : (addW a b).length = 256 := by
  unfold addW; rw [addLC_length _ _ _ (by rw [ha, hb])]; exact ha

theorem bv_addW (σ : Nat → Bool) (a b : AW) (ha : a.length = 256) (hb : b.length = 256) :
    bv σ (addW a b) = wadd (bv σ a) (bv σ b) := by
  have e := addLC_bv σ a b ff (by rw [ha, hb])
  have hl := bv_lt σ (addW a b)
  rw [addW_length a b ha hb] at hl
  unfold addW at *
  unfold wadd W
  rw [ha] at e
  have e0 : (ff.eval σ).toNat = 0 := rfl
  rw [e0, Nat.add_zero] at e
  rw [← e, Nat.add_mul_mod_self_left, Nat.mod_eq_of_lt hl]

/-! Multiplication by a constant. -/

def mulStep (c : Nat) (a : AW) (acc : AW) (s : Nat) : AW := if c.testBit s then addW acc (shlW s a) else acc

def mulW (c : Nat) (a : AW) : AW := (List.range 256).foldl (mulStep c a) (zerosW 256)

theorem mulFold (σ : Nat → Bool) (c : Nat) (a : AW) (ha : a.length = 256) (k : Nat) (hk : k ≤ 256) :
    ((List.range k).foldl (mulStep c a) (zerosW 256)).length = 256 ∧
    bv σ ((List.range k).foldl (mulStep c a) (zerosW 256)) = (c % 2^k * bv σ a) % 2^256 := by
  induction k with
  | zero =>
    refine ⟨by simp only [List.range_zero, List.foldl_nil, zerosW, List.length_replicate], ?_⟩
    simp only [List.range_zero, List.foldl_nil, bv_zeros, Nat.pow_zero, Nat.mod_one, Nat.zero_mul, Nat.zero_mod]
  | succ k ih =>
    rw [List.range_succ, List.foldl_append, List.foldl_cons, List.foldl_nil]
    obtain ⟨h1, h2⟩ := ih (by omega)
    generalize (List.range k).foldl (mulStep c a) (zerosW 256) = acc at *
    have hm : c % 2^(k+1) = c % 2^k + 2^k * (c / 2^k % 2) := Nat.mod_pow_succ
    have tb : c.testBit k = decide (c / 2^k % 2 = 1) := Nat.testBit_eq_decide_div_mod_eq
    unfold mulStep
    by_cases hc : c.testBit k
    · rw [if_pos hc]
      refine ⟨addW_length _ _ h1 (shlW_length _ _ ha), ?_⟩
      rw [bv_addW σ _ _ h1 (shlW_length _ _ ha), bv_shlW, h2]
      have h1' : c / 2^k % 2 = 1 := by simpa [hc] using tb.symm
      rw [hm, h1', Nat.mul_one]
      unfold wadd wshl W
      rw [if_pos (by omega), Nat.add_mul, ← Nat.add_mod, Nat.mul_comm (bv σ a) (2^k)]
    · rw [if_neg hc]
      refine ⟨h1, ?_⟩
      have h0 : c / 2^k % 2 = 0 := by
        have hne : ¬ (c / 2^k % 2 = 1) := by
          intro h; rw [tb] at hc; simp [h] at hc
        have hl := Nat.mod_lt (c / 2^k) (show 0 < 2 by decide)
        generalize c / 2^k % 2 = r at *
        omega
      rw [h2, hm, h0, Nat.mul_zero, Nat.add_zero]

theorem mulW_length (c : Nat) (a : AW) (ha : a.length = 256) : (mulW c a).length = 256 :=
  (mulFold (fun _ => false) c a ha 256 (Nat.le_refl _)).1

theorem bv_mulW (σ : Nat → Bool) (c : Nat) (a : AW) (ha : a.length = 256) (hc : c < 2^256) :
    bv σ (mulW c a) = wmul c (bv σ a) := by
  rw [mulW, (mulFold σ c a ha 256 (Nat.le_refl _)).2, Nat.mod_eq_of_lt hc]; rfl

/-! Memory: eight bits per byte. -/

theorem testBit_wordN (k : Nat) (f : Nat → Nat) (off i : Nat) (hf : ∀ j, j < k → f (off + j) < 256) :
    (wordN k f off).testBit i = if i < 8 * k then (f (off + k - 1 - i / 8)).testBit (i % 8) else false := by
  induction k generalizing i with
  | zero => simp [wordN]
  | succ k ih =>
    rw [wordN_succ, show wordN k f off * 256 + f (off + k) = 2^8 * wordN k f off + f (off + k) by
      rw [Nat.mul_comm]]
    rw [Nat.testBit_two_pow_mul_add _ (show f (off + k) < 2^8 from hf k (by omega))]
    by_cases hi : i < 8
    · rw [if_pos hi, if_pos (by omega)]
      rw [show off + (k + 1) - 1 - i / 8 = off + k by omega, Nat.mod_eq_of_lt hi]
    · rw [if_neg hi, ih (i - 8) (fun j hj => hf j (by omega))]
      by_cases h2 : i - 8 < 8 * k
      · rw [if_pos h2, if_pos (by omega)]
        rw [show off + k - 1 - (i - 8) / 8 = off + (k + 1) - 1 - i / 8 by omega,
          show (i - 8) % 8 = i % 8 by omega]
      · rw [if_neg h2, if_neg (by omega)]

def mloadW (am : Nat → List BE) (a : Nat) : AW :=
  (List.range 256).map fun i => (am (a + 31 - i / 8)).getD (i % 8) ff

def mstoreW (am : Nat → List BE) (a : Nat) (v : AW) : Nat → List BE := fun x =>
  if a ≤ x ∧ x < a + 32 then (List.range 8).map (fun t => v.getD (8 * (a + 31 - x) + t) ff) else am x

def MAg (σ : Nat → Bool) (am : Nat → List BE) (m : Nat → Nat) : Prop :=
  ∀ x, (am x).length = 8 ∧ m x = bv σ (am x)

theorem mloadW_length (am : Nat → List BE) (a : Nat) : (mloadW am a).length = 256 := by simp [mloadW]

theorem bv_mloadW (σ : Nat → Bool) (am : Nat → List BE) (m : Nat → Nat) (h : MAg σ am m) (a : Nat) :
    wordAt m a = bv σ (mloadW am a) := by
  apply Nat.eq_of_testBit_eq
  intro i
  rw [wordAt_eq, testBit_wordN 32 m a i (fun j _ => by
    rw [(h _).2]; have := bv_lt σ (am (a + j)); rw [(h _).1] at this; omega), bv_testBit]
  by_cases hi : i < 256
  · rw [if_pos (by omega), getD_eq _ _ (by simp [mloadW, hi])]
    simp only [mloadW, List.getElem_map, List.getElem_range]
    rw [(h _).2, bv_testBit, show a + 32 - 1 - i / 8 = a + 31 - i / 8 by omega]
  · rw [if_neg (by omega), getD_out _ _ (by simp [mloadW]; omega)]
    rfl

theorem mstoreW_ag (σ : Nat → Bool) (am : Nat → List BE) (m : Nat → Nat) (h : MAg σ am m) (a : Nat)
    (v : AW) (hv : v.length = 256) : MAg σ (mstoreW am a v) (mstore m a (bv σ v)) := by
  intro x
  unfold mstoreW mstore
  by_cases hx : a ≤ x ∧ x < a + 32
  · rw [if_pos hx, if_pos hx]
    refine ⟨by simp, ?_⟩
    apply Nat.eq_of_testBit_eq
    intro t
    have e1 : (bv σ v / 256 ^ (a + 31 - x) % 256).testBit t =
        (decide (t < 8) && (v.getD (8 * (a + 31 - x) + t) ff).eval σ) := by
      rw [show (256 : Nat) = 2^8 from rfl, ← Nat.pow_mul, Nat.testBit_mod_two_pow, Nat.testBit_div_two_pow,
        bv_testBit, show t + 8 * (a + 31 - x) = 8 * (a + 31 - x) + t by omega]
    rw [e1, bv_testBit]
    by_cases ht : t < 8
    · rw [getD_eq ((List.range 8).map fun t => v.getD (8 * (a + 31 - x) + t) ff) t (by simp [ht])]
      simp [ht]
    · rw [getD_out ((List.range 8).map fun t => v.getD (8 * (a + 31 - x) + t) ff) t (by simp; omega)]
      simp [ht, ff, BE.eval]
  · rw [if_neg hx, if_neg hx]; exact h x

/-! Stacks. -/

def SAg (σ : Nat → Bool) : List AW → List Nat → Prop
  | [], [] => True
  | a :: as, x :: xs => WAg σ a x ∧ SAg σ as xs
  | _, _ => False

theorem SAg_length (σ : Nat → Bool) : ∀ (as : List AW) (xs : List Nat), SAg σ as xs → as.length = xs.length
  | [], [], _ => rfl
  | _ :: as, _ :: xs, h => by simp [SAg_length σ as xs h.2]
  | [], _ :: _, h => h.elim
  | _ :: _, [], h => h.elim

theorem SAg_get (σ : Nat → Bool) : ∀ (as : List AW) (xs : List Nat), SAg σ as xs → ∀ i (h1 : i < as.length)
    (h2 : i < xs.length), WAg σ as[i] xs[i]
  | [], [], _, i, h1, _ => by simp at h1
  | a :: as, x :: xs, h, 0, _, _ => h.1
  | a :: as, x :: xs, h, i+1, h1, h2 => SAg_get σ as xs h.2 i (by simpa using h1) (by simpa using h2)
  | [], _ :: _, h, _, _, _ => h.elim
  | _ :: _, [], h, _, _, _ => h.elim

theorem SAg_set (σ : Nat → Bool) : ∀ (as : List AW) (xs : List Nat), SAg σ as xs → ∀ i a x, WAg σ a x →
    SAg σ (as.set i a) (xs.set i x)
  | [], [], _, _, _, _, _ => trivial
  | b :: as, y :: xs, h, 0, a, x, hw => ⟨hw, h.2⟩
  | b :: as, y :: xs, h, i+1, a, x, hw => ⟨h.1, SAg_set σ as xs h.2 i a x hw⟩
  | [], _ :: _, h, _, _, _, _ => h.elim
  | _ :: _, [], h, _, _, _, _ => h.elim

/-! Abstract execution. -/

structure AS where
  stack : List AW
  mem : Nat → List BE

inductive AR where
  | run (s : AS)
  | ret (out : List (List BE))
  | fail

def astep (cdA : Nat → Option AW) : AR → Op → AR
  | .run s, op =>
    match op, s.stack with
    | .push _ v, st => if v < 2^256 then .run ⟨ofNatW v :: st, s.mem⟩ else .fail
    | .dup k, st => if 1 ≤ k ∧ k ≤ 16 then
                      match st[k-1]? with
                      | some v => .run ⟨v :: st, s.mem⟩
                      | none => .fail
                    else .fail
    | .swap k, st => if 1 ≤ k ∧ k ≤ 16 then
                       match st, st[k]? with
                       | a :: rest, some b => .run ⟨b :: rest.set (k-1) a, s.mem⟩
                       | _, _ => .fail
                     else .fail
    | .pop, _ :: st => .run ⟨st, s.mem⟩
    | .add, a :: b :: st => .run ⟨addW a b :: st, s.mem⟩
    | .mul, a :: b :: st =>
      match constOf a, constOf b with
      | some c, _ => if c < 2^256 then .run ⟨mulW c b :: st, s.mem⟩ else .fail
      | none, some c => if c < 2^256 then .run ⟨mulW c a :: st, s.mem⟩ else .fail
      | none, none => .fail
    | .and, a :: b :: st => .run ⟨zipW mkAnd a b :: st, s.mem⟩
    | .or, a :: b :: st => .run ⟨zipW mkOr a b :: st, s.mem⟩
    | .xor, a :: b :: st => .run ⟨zipW mkXor a b :: st, s.mem⟩
    | .shl, a :: b :: st => match constOf a with
      | some n => .run ⟨shlW n b :: st, s.mem⟩
      | none => .fail
    | .shr, a :: b :: st => match constOf a with
      | some n => .run ⟨shrW n b :: st, s.mem⟩
      | none => .fail
    | .mload, a :: st => match constOf a with
      | some n => .run ⟨mloadW s.mem n :: st, s.mem⟩
      | none => .fail
    | .cdl, a :: st => match constOf a with
      | some n => match cdA n with
        | some w => .run ⟨w :: st, s.mem⟩
        | none => .fail
      | none => .fail
    | .mstore, a :: b :: st => match constOf a with
      | some n => .run ⟨st, mstoreW s.mem n b⟩
      | none => .fail
    | .ret, a :: b :: _ => match constOf a, constOf b with
      | some o, some l => .ret ((List.range l).map fun i => s.mem (o + i))
      | _, _ => .fail
    | _, _ => .fail
  | r, _ => r

def arun (cdA : Nat → Option AW) (prog : List Op) (r : AR) : AR := prog.foldl (astep cdA) r

def RAg (σ : Nat → Bool) : AR → Result → Prop
  | .run s, .running c => SAg σ s.stack c.stack ∧ MAg σ s.mem c.mem
  | .ret o, .returned o' => o' = o.map (bv σ)
  | .fail, _ => True
  | _, _ => False

theorem wag_and (σ : Nat → Bool) (a b : AW) (x y : Nat) (ha : WAg σ a x) (hb : WAg σ b y) :
    WAg σ (zipW mkAnd a b) (wand x y) := by
  refine ⟨zipW_length _ _ _ ha.1 hb.1, ?_⟩
  rw [ha.2, hb.2]
  exact (bv_zip σ mkAnd (· &&& ·) (· && ·) (mkAnd_eval σ) (fun x y i => Nat.testBit_and x y i) a b ha.1 hb.1 rfl).symm

theorem wag_or (σ : Nat → Bool) (a b : AW) (x y : Nat) (ha : WAg σ a x) (hb : WAg σ b y) :
    WAg σ (zipW mkOr a b) (wor x y) := by
  refine ⟨zipW_length _ _ _ ha.1 hb.1, ?_⟩
  rw [ha.2, hb.2]
  exact (bv_zip σ mkOr (· ||| ·) (· || ·) (mkOr_eval σ) (fun x y i => Nat.testBit_or x y i) a b ha.1 hb.1 rfl).symm

theorem wag_xor (σ : Nat → Bool) (a b : AW) (x y : Nat) (ha : WAg σ a x) (hb : WAg σ b y) :
    WAg σ (zipW mkXor a b) (wxor x y) := by
  refine ⟨zipW_length _ _ _ ha.1 hb.1, ?_⟩
  rw [ha.2, hb.2]
  exact (bv_zip σ mkXor (· ^^^ ·) Bool.xor (mkXor_eval σ) (fun x y i => Nat.testBit_xor x y i) a b ha.1 hb.1 rfl).symm

theorem const_eq (σ : Nat → Bool) (a : AW) (x n : Nat) (ha : WAg σ a x) (h : constOf a = some n) : x = n := by
  rw [ha.2, constOf_bv σ a n h]

theorem astep_sound (σ : Nat → Bool) (cd : Nat → UInt8) (cdA : Nat → Option AW)
    (hcd : ∀ n w, cdA n = some w → WAg σ w (cdword cd n)) :
    ∀ (ar : AR) (r : Result) (op : Op), RAg σ ar r → RAg σ (astep cdA ar op) (step cd r op)
  | .fail, _, _, _ => trivial
  | .ret o, .returned o', op, h => by cases op <;> exact h
  | .ret _, .running _, _, h => h.elim
  | .ret _, .failed, _, h => h.elim
  | .run _, .returned _, _, h => h.elim
  | .run _, .failed, _, h => h.elim
  | .run ⟨st, am⟩, .running ⟨cst, cm⟩, op, ⟨hs, hm⟩ => by
    have hl := SAg_length σ st cst hs
    cases op with
    | push w v =>
      simp only [astep, step]
      by_cases hv : v < 2^256
      · rw [if_pos hv]; exact ⟨⟨⟨ofNatW_length v, (bv_ofNatW σ v hv).symm⟩, hs⟩, hm⟩
      · rw [if_neg hv]; trivial
    | dup k =>
      simp only [astep, step]
      by_cases hk : 1 ≤ k ∧ k ≤ 16
      · rw [if_pos hk, if_pos hk]
        cases ha : st[k-1]? with
        | none => trivial
        | some v =>
          have hi : k - 1 < st.length := by
            rcases List.getElem?_eq_some_iff.mp ha with ⟨hi, _⟩; exact hi
          have hv : st[k-1] = v := by
            rcases List.getElem?_eq_some_iff.mp ha with ⟨_, hv⟩; exact hv
          have hc : cst[k-1]? = some cst[k-1] := List.getElem?_eq_getElem (by omega)
          rw [hc]
          refine ⟨⟨?_, hs⟩, hm⟩
          rw [← hv]
          exact SAg_get σ st cst hs (k-1) hi (by omega)
      · rw [if_neg hk, if_neg hk]; trivial
    | swap k =>
      simp only [astep, step]
      by_cases hk : 1 ≤ k ∧ k ≤ 16
      · rw [if_pos hk, if_pos hk]
        cases st with
        | nil => trivial
        | cons a rest =>
          cases cst with
          | nil => exact hs.elim
          | cons x xrest =>
            obtain ⟨hax, hrest⟩ := hs
            have hl' := SAg_length σ rest xrest hrest
            cases hb : (a :: rest)[k]? with
            | none => trivial
            | some b =>
              have hi : k < (a :: rest).length := by
                rcases List.getElem?_eq_some_iff.mp hb with ⟨hi, _⟩; exact hi
              have hbv : (a :: rest)[k] = b := by
                rcases List.getElem?_eq_some_iff.mp hb with ⟨_, hv⟩; exact hv
              have hc : (x :: xrest)[k]? = some (x :: xrest)[k] :=
                List.getElem?_eq_getElem (by simp at hi ⊢; omega)
              rw [hc]
              have hw : WAg σ (a :: rest)[k] (x :: xrest)[k] :=
                SAg_get σ (a :: rest) (x :: xrest) ⟨hax, hrest⟩ k hi (by simp at hi ⊢; omega)
              rw [hbv] at hw
              exact ⟨⟨hw, SAg_set σ rest xrest hrest (k-1) a x hax⟩, hm⟩
      · rw [if_neg hk, if_neg hk]; trivial
    | pop =>
      cases st with
      | nil => trivial
      | cons a st =>
        cases cst with
        | nil => exact hs.elim
        | cons x cst => exact ⟨hs.2, hm⟩
    | ret =>
      match st, cst, hs with
      | [], [], _ => trivial
      | [_], [_], _ => trivial
      | a :: b :: _, x :: y :: _, ⟨hax, hby, _⟩ =>
        simp only [astep, step]
        cases hca : constOf a with
        | none => trivial
        | some o =>
          cases hcb : constOf b with
          | none => trivial
          | some len =>
            simp only []
            rw [const_eq σ a x o hax hca, const_eq σ b y len hby hcb]
            simp only [RAg, List.map_map]
            apply List.map_congr_left
            intro i _
            exact (hm (o + i)).2
    | other b => simp only [astep, step]; cases st <;> trivial
    | sub =>
      rcases st with _ | ⟨a, _ | ⟨b, r⟩⟩ <;> exact trivial
    | mod =>
      rcases st with _ | ⟨a, _ | ⟨b, r⟩⟩ <;> exact trivial
    | mulmod =>
      rcases st with _ | ⟨a, _ | ⟨b, _ | ⟨c, r⟩⟩⟩ <;> exact trivial
    | add =>
      rcases st with _ | ⟨a, _ | ⟨b, r⟩⟩ <;> rcases cst with _ | ⟨x, _ | ⟨y, xr⟩⟩ <;>
        simp only [SAg, and_false, false_and] at hs <;> (try exact hs.elim) <;> (try (simp [astep, step, RAg]; done))
      obtain ⟨hax, hby, hr⟩ := hs
      exact ⟨⟨⟨addW_length _ _ hax.1 hby.1, by rw [hax.2, hby.2, bv_addW σ a b hax.1 hby.1]⟩, hr⟩, hm⟩
    | and =>
      rcases st with _ | ⟨a, _ | ⟨b, r⟩⟩ <;> rcases cst with _ | ⟨x, _ | ⟨y, xr⟩⟩ <;>
        simp only [SAg, and_false, false_and] at hs <;> (try exact hs.elim) <;> (try (simp [astep, step, RAg]; done))
      obtain ⟨hax, hby, hr⟩ := hs
      exact ⟨⟨wag_and σ a b x y hax hby, hr⟩, hm⟩
    | or =>
      rcases st with _ | ⟨a, _ | ⟨b, r⟩⟩ <;> rcases cst with _ | ⟨x, _ | ⟨y, xr⟩⟩ <;>
        simp only [SAg, and_false, false_and] at hs <;> (try exact hs.elim) <;> (try (simp [astep, step, RAg]; done))
      obtain ⟨hax, hby, hr⟩ := hs
      exact ⟨⟨wag_or σ a b x y hax hby, hr⟩, hm⟩
    | xor =>
      rcases st with _ | ⟨a, _ | ⟨b, r⟩⟩ <;> rcases cst with _ | ⟨x, _ | ⟨y, xr⟩⟩ <;>
        simp only [SAg, and_false, false_and] at hs <;> (try exact hs.elim) <;> (try (simp [astep, step, RAg]; done))
      obtain ⟨hax, hby, hr⟩ := hs
      exact ⟨⟨wag_xor σ a b x y hax hby, hr⟩, hm⟩
    | mul =>
      rcases st with _ | ⟨a, _ | ⟨b, r⟩⟩ <;> rcases cst with _ | ⟨x, _ | ⟨y, xr⟩⟩ <;>
        simp only [SAg, and_false, false_and] at hs <;> (try exact hs.elim) <;> (try (simp [astep, step, RAg]; done))
      obtain ⟨hax, hby, hr⟩ := hs
      simp only [astep, step]
      cases hca : constOf a with
      | some c =>
        simp only []
        by_cases hc : c < 2^256
        · rw [if_pos hc, const_eq σ a x c hax hca]
          exact ⟨⟨⟨mulW_length _ _ hby.1, by rw [hby.2, bv_mulW σ c b hby.1 hc]⟩, hr⟩, hm⟩
        · rw [if_neg hc]; trivial
      | none =>
        cases hcb : constOf b with
        | none => trivial
        | some c =>
          simp only []
          by_cases hc : c < 2^256
          · rw [if_pos hc, const_eq σ b y c hby hcb]
            refine ⟨⟨⟨mulW_length _ _ hax.1, ?_⟩, hr⟩, hm⟩
            rw [hax.2, bv_mulW σ c a hax.1 hc]
            unfold wmul; rw [Nat.mul_comm]
          · rw [if_neg hc]; trivial
    | shl =>
      rcases st with _ | ⟨a, _ | ⟨b, r⟩⟩ <;> rcases cst with _ | ⟨x, _ | ⟨y, xr⟩⟩ <;>
        simp only [SAg, and_false, false_and] at hs <;> (try exact hs.elim) <;> (try (simp [astep, step, RAg]; done))
      obtain ⟨hax, hby, hr⟩ := hs
      simp only [astep, step]
      cases hca : constOf a with
      | none => trivial
      | some n =>
        simp only []
        rw [const_eq σ a x n hax hca]
        exact ⟨⟨⟨shlW_length _ _ hby.1, by rw [hby.2, bv_shlW]⟩, hr⟩, hm⟩
    | shr =>
      rcases st with _ | ⟨a, _ | ⟨b, r⟩⟩ <;> rcases cst with _ | ⟨x, _ | ⟨y, xr⟩⟩ <;>
        simp only [SAg, and_false, false_and] at hs <;> (try exact hs.elim) <;> (try (simp [astep, step, RAg]; done))
      obtain ⟨hax, hby, hr⟩ := hs
      simp only [astep, step]
      cases hca : constOf a with
      | none => trivial
      | some n =>
        simp only []
        rw [const_eq σ a x n hax hca]
        exact ⟨⟨⟨shrW_length _ _ hby.1, by rw [hby.2, bv_shrW σ n b hby.1]⟩, hr⟩, hm⟩
    | mstore =>
      rcases st with _ | ⟨a, _ | ⟨b, r⟩⟩ <;> rcases cst with _ | ⟨x, _ | ⟨y, xr⟩⟩ <;>
        simp only [SAg, and_false, false_and] at hs <;> (try exact hs.elim) <;> (try (simp [astep, step, RAg]; done))
      obtain ⟨hax, hby, hr⟩ := hs
      simp only [astep, step]
      cases hca : constOf a with
      | none => trivial
      | some n =>
        simp only []
        rw [const_eq σ a x n hax hca, hby.2]
        exact ⟨hr, mstoreW_ag σ am cm hm n b hby.1⟩
    | mload =>
      rcases st with _ | ⟨a, r⟩ <;> rcases cst with _ | ⟨x, xr⟩ <;>
        simp only [SAg, and_false, false_and] at hs <;> (try exact hs.elim) <;> (try (simp [astep, step, RAg]; done))
      obtain ⟨hax, hr⟩ := hs
      simp only [astep, step]
      cases hca : constOf a with
      | none => trivial
      | some n =>
        simp only []
        rw [const_eq σ a x n hax hca]
        exact ⟨⟨⟨mloadW_length _ _, bv_mloadW σ am cm hm n⟩, hr⟩, hm⟩
    | cdl =>
      rcases st with _ | ⟨a, r⟩ <;> rcases cst with _ | ⟨x, xr⟩ <;>
        simp only [SAg, and_false, false_and] at hs <;> (try exact hs.elim) <;> (try (simp [astep, step, RAg]; done))
      obtain ⟨hax, hr⟩ := hs
      simp only [astep, step]
      cases hca : constOf a with
      | none => trivial
      | some n =>
        simp only []
        cases hw : cdA n with
        | none => trivial
        | some w =>
          simp only []
          rw [const_eq σ a x n hax hca]
          exact ⟨⟨hcd n w hw, hr⟩, hm⟩

theorem arun_sound (σ : Nat → Bool) (cd : Nat → UInt8) (cdA : Nat → Option AW)
    (hcd : ∀ n w, cdA n = some w → WAg σ w (cdword cd n)) (prog : List Op) :
    ∀ (ar : AR) (r : Result), RAg σ ar r → RAg σ (arun cdA prog ar) (run cd prog r) := by
  induction prog with
  | nil => intro ar r h; exact h
  | cons op prog ih =>
    intro ar r h
    exact ih _ _ (astep_sound σ cd cdA hcd ar r op h)

end MLDSA.KS.Bits
