/- SPDX-License-Identifier: MIT
   MULMOD by a constant modulo 2^244 - 1 on abstract words.

   A multiplication by 2^s modulo 2^244 - 1 rotates the low 244 bits by s,
   and the twelve bits above them count as the twelve lowest ones.
   `mulmodW c a` adds the rotations of both parts of a for the set bits of
   c, as an exact sum S, and then adds the bits of S from 244 on to its low
   244 bits. It returns this word when an upper bound of it (every bit that
   is not the literal false counted as one) stays below 2^244 - 1: the word
   is then the residue itself. Rotated copies may overlap: their carries
   are part of S. `astepM` is `astep` with this rule for MULMOD, and
   `arunM_sound` its soundness. -/
import MLDSA.KS.Bits

namespace MLDSA.KS.Bits
open MLDSA.KS MLDSA.KS.Evm

def N244 : Nat := 2^244 - 1

def isFF : BE → Bool
  | .lit false => true
  | _ => false

theorem isFF_eval (σ : Nat → Bool) (e : BE) (h : isFF e = true) : e.eval σ = false := by
  cases e with
  | lit b => cases b with
    | false => rfl
    | true => simp [isFF] at h
  | var n => simp [isFF] at h
  | xor a b => simp [isFF] at h
  | and a b => simp [isFF] at h
  | or a b => simp [isFF] at h

/-- Upper bound of the value of a list of bits. -/
def ubW : List BE → Nat
  | [] => 0
  | e :: l => (if isFF e then 0 else 1) + 2 * ubW l

theorem bv_le_ub (σ : Nat → Bool) (l : List BE) : bv σ l ≤ ubW l := by
  induction l with
  | nil => simp [bv, ubW]
  | cons e l ih =>
    simp only [bv, ubW]
    by_cases h : isFF e = true
    · rw [isFF_eval σ e h, if_pos h]
      simp only [Bool.toNat_false]
      omega
    · rw [if_neg h]
      have := toNat_le (e.eval σ)
      omega

theorem bv_allFF (σ : Nat → Bool) (l : List BE) (h : l.all isFF = true) : bv σ l = 0 := by
  induction l with
  | nil => rfl
  | cons e l ih =>
    simp only [List.all_cons, Bool.and_eq_true] at h
    simp only [bv, isFF_eval σ e h.1, ih h.2, Bool.toNat_false]

/-- Rotation by s of a list of 244 bits, as a word. -/
def rotW (s : Nat) (l : List BE) : AW := l.drop (244 - s) ++ l.take (244 - s) ++ zerosW 12

theorem rotW_length (s : Nat) (l : List BE) (hl : l.length = 244) (hs : s ≤ 244) : (rotW s l).length = 256 := by
  simp only [rotW, List.length_append, List.length_drop, List.length_take, zerosW, List.length_replicate, hl]
  omega

theorem rot_cong (L s : Nat) (hs : s ≤ 244) :
    2^s * L = (L / 2^(244 - s) + 2^s * (L % 2^(244 - s))) + N244 * (L / 2^(244 - s)) := by
  have hp : 2^s * 2^(244 - s) = 2^244 := by rw [← Nat.pow_add]; congr 1; omega
  have hd := Nat.div_add_mod L (2^(244 - s))
  generalize L / 2^(244 - s) = d at *
  generalize L % 2^(244 - s) = r at *
  rw [← hd, Nat.mul_add, ← Nat.mul_assoc, hp]
  generalize 2^s * r = t
  unfold N244
  omega

theorem bv_rotW (σ : Nat → Bool) (s : Nat) (l : List BE) (hl : l.length = 244) (hs : s ≤ 244) :
    bv σ (rotW s l) = bv σ l / 2^(244 - s) + 2^s * (bv σ l % 2^(244 - s)) := by
  have hd : (l.drop (244 - s)).length = s := by
    simp only [List.length_drop, hl]; omega
  unfold rotW
  rw [List.append_assoc, bv_append, bv_append, bv_zeros, hd, bv_drop, bv_take σ (244 - s) l,
    Nat.mul_zero, Nat.add_zero]

/-- The low 244 bits and the twelve bits above them, as lists of 244 bits. -/
def loPart (a : AW) : List BE := a.take 244
def hiPart (a : AW) : List BE := a.drop 244 ++ zerosW 232

theorem loPart_length (a : AW) (ha : a.length = 256) : (loPart a).length = 244 := by
  simp only [loPart, List.length_take, ha]; omega

theorem hiPart_length (a : AW) (ha : a.length = 256) : (hiPart a).length = 244 := by
  simp only [hiPart, List.length_append, List.length_drop, zerosW, List.length_replicate, ha]

theorem bv_parts (σ : Nat → Bool) (a : AW) (ha : a.length = 256) :
    bv σ a = bv σ (loPart a) + 2^244 * bv σ (hiPart a) := by
  have e : a = a.take 244 ++ a.drop 244 := (List.take_append_drop 244 a).symm
  have hl : (a.take 244).length = 244 := by simp only [List.length_take, ha]; omega
  conv => lhs; rw [e]
  rw [bv_append, hl]
  unfold loPart hiPart
  rw [bv_append, bv_zeros, Nat.mul_zero, Nat.add_zero]

/-- The sum of the rotations of both parts for the bits below k of c, and the sum of their bounds. -/
def mmAcc (c : Nat) (a : AW) : Nat → AW × Nat
  | 0 => (zerosW 256, 0)
  | k+1 =>
    match mmAcc c a k with
    | (w, u) =>
      if c.testBit k then
        (addW (addW w (rotW k (loPart a))) (rotW k (hiPart a)), u + ubW (rotW k (loPart a)) + ubW (rotW k (hiPart a)))
      else (w, u)

theorem mmAcc_inv (σ : Nat → Bool) (c : Nat) (a : AW) (ha : a.length = 256) :
    ∀ k, k ≤ 244 → (mmAcc c a k).2 < 2^256 →
      (mmAcc c a k).1.length = 256 ∧ bv σ (mmAcc c a k).1 ≤ (mmAcc c a k).2 ∧
      ∃ Q, (c % 2^k) * (bv σ (loPart a) + bv σ (hiPart a)) = bv σ (mmAcc c a k).1 + N244 * Q := by
  intro k
  induction k with
  | zero =>
    intro _ _
    have e0 : mmAcc c a 0 = (zerosW 256, 0) := rfl
    rw [e0]
    refine ⟨List.length_replicate .., ?_, 0, ?_⟩
    · show bv σ (zerosW 256) ≤ 0
      rw [bv_zeros]; exact Nat.le_refl _
    · show c % 2^0 * _ = bv σ (zerosW 256) + N244 * 0
      rw [bv_zeros, Nat.pow_zero, Nat.mod_one, Nat.zero_mul, Nat.mul_zero]
  | succ k ih =>
    intro hk hu
    have step : mmAcc c a (k+1) = (match mmAcc c a k with
      | (w, u) =>
        if c.testBit k then
          (addW (addW w (rotW k (loPart a))) (rotW k (hiPart a)),
            u + ubW (rotW k (loPart a)) + ubW (rotW k (hiPart a)))
        else (w, u)) := rfl
    rw [step] at hu ⊢
    cases hm : mmAcc c a k with
    | mk w u =>
      rw [hm] at ih hu
      simp only [] at ih hu ⊢
      have hpow : c % 2^(k+1) = c % 2^k + 2^k * (c / 2^k % 2) := Nat.mod_pow_succ
      have htb : c.testBit k = decide (c / 2^k % 2 = 1) := Nat.testBit_eq_decide_div_mod_eq
      by_cases hb : c.testBit k = true
      · rw [if_pos hb] at hu ⊢
        simp only [] at hu ⊢
        obtain ⟨hl, hle, Q, hQ⟩ := ih (by omega) (by omega)
        have hll := loPart_length a ha
        have hhl := hiPart_length a ha
        have hr1 := rotW_length k (loPart a) hll (by omega)
        have hr2 := rotW_length k (hiPart a) hhl (by omega)
        have hb1 := bv_le_ub σ (rotW k (loPart a))
        have hb2 := bv_le_ub σ (rotW k (hiPart a))
        have hadd1 : bv σ (addW w (rotW k (loPart a))) = bv σ w + bv σ (rotW k (loPart a)) := by
          rw [bv_addW σ w _ hl hr1]
          unfold wadd W
          exact Nat.mod_eq_of_lt (by omega)
        have hl1 := addW_length w (rotW k (loPart a)) hl hr1
        have hadd : bv σ (addW (addW w (rotW k (loPart a))) (rotW k (hiPart a))) =
            bv σ w + bv σ (rotW k (loPart a)) + bv σ (rotW k (hiPart a)) := by
          rw [bv_addW σ _ _ hl1 hr2, hadd1]
          unfold wadd W
          exact Nat.mod_eq_of_lt (by omega)
        refine ⟨addW_length _ _ hl1 hr2, by rw [hadd]; omega,
          Q + bv σ (loPart a) / 2^(244 - k) + bv σ (hiPart a) / 2^(244 - k), ?_⟩
        have h1 : c / 2^k % 2 = 1 := by rw [htb] at hb; exact of_decide_eq_true hb
        rw [hpow, h1, Nat.mul_one, Nat.add_mul, hQ, hadd, bv_rotW σ k _ hll (by omega),
          bv_rotW σ k _ hhl (by omega), Nat.mul_add (2^k), rot_cong (bv σ (loPart a)) k (by omega),
          rot_cong (bv σ (hiPart a)) k (by omega), Nat.mul_add, Nat.mul_add]
        omega
      · rw [if_neg hb] at hu ⊢
        simp only [] at hu ⊢
        obtain ⟨hl, hle, Q, hQ⟩ := ih (by omega) hu
        refine ⟨hl, hle, Q, ?_⟩
        have h0 : c / 2^k % 2 = 0 := by
          have : ¬ (c / 2^k % 2 = 1) := by
            intro h; apply hb; rw [htb]; exact decide_eq_true h
          omega
        rw [hpow, h0, Nat.mul_zero, Nat.add_zero, hQ]

/-- (c · a) mod (2^244 - 1): the sum S of the rotations, then its bits from 244 on added to its
    low 244 bits, when a bound of the result shows that it stays below the modulus. -/
def mulmodW (c : Nat) (a : AW) : Option AW :=
  match mmAcc c a 244 with
  | (w, u) =>
    if c < 2^244 ∧ u < 2^256 ∧ ubW (addW (w.take 244 ++ zerosW 12) (w.drop 244 ++ zerosW 244)) < N244 then
      some (addW (w.take 244 ++ zerosW 12) (w.drop 244 ++ zerosW 244))
    else none

theorem mulmodW_sound (σ : Nat → Bool) (c : Nat) (a r : AW) (x : Nat) (ha : WAg σ a x)
    (h : mulmodW c a = some r) : WAg σ r (wmulmod c x N244) := by
  unfold mulmodW at h
  cases hm : mmAcc c a 244 with
  | mk w u =>
    rw [hm] at h
    simp only [] at h
    by_cases hc : c < 2^244 ∧ u < 2^256 ∧ ubW (addW (w.take 244 ++ zerosW 12) (w.drop 244 ++ zerosW 244)) < N244
    · rw [if_pos hc] at h
      cases h
      obtain ⟨hc1, hc2, hc3⟩ := hc
      have inv := mmAcc_inv σ c a ha.1 244 (Nat.le_refl _) (by rw [hm]; exact hc2)
      rw [hm] at inv
      obtain ⟨hl, hle, Q, hQ⟩ := inv
      simp only [] at hl hle hQ
      have hl1 : (w.take 244 ++ zerosW 12).length = 256 := by
        simp only [List.length_append, List.length_take, zerosW, List.length_replicate, hl]
        omega
      have hl2 : (w.drop 244 ++ zerosW 244).length = 256 := by
        simp only [List.length_append, List.length_drop, zerosW, List.length_replicate, hl]
      have hlt : (w.take 244).length = 244 := by simp only [List.length_take, hl]; omega
      have hld : (w.drop 244).length = 12 := by simp only [List.length_drop, hl]
      have hS : bv σ w < 2^256 := by have := bv_lt σ w; rw [hl] at this; exact this
      have hb1 : bv σ (w.take 244 ++ zerosW 12) = bv σ w % 2^244 := by
        rw [bv_append, bv_zeros, Nat.mul_zero, Nat.add_zero, bv_take]
      have hb2 : bv σ (w.drop 244 ++ zerosW 244) = bv σ w / 2^244 := by
        rw [bv_append, bv_zeros, Nat.mul_zero, Nat.add_zero, bv_drop]
      have hr : bv σ (addW (w.take 244 ++ zerosW 12) (w.drop 244 ++ zerosW 244)) =
          bv σ w % 2^244 + bv σ w / 2^244 := by
        rw [bv_addW σ _ _ hl1 hl2, hb1, hb2]
        unfold wadd W
        exact Nat.mod_eq_of_lt (by omega)
      refine ⟨addW_length _ _ hl1 hl2, ?_⟩
      have hub := bv_le_ub σ (addW (w.take 244 ++ zerosW 12) (w.drop 244 ++ zerosW 244))
      have hx : c * x = bv σ (addW (w.take 244 ++ zerosW 12) (w.drop 244 ++ zerosW 244)) +
          N244 * (Q + c * bv σ (hiPart a) + bv σ w / 2^244) := by
        rw [ha.2, bv_parts σ a ha.1, hr]
        rw [Nat.mod_eq_of_lt hc1, Nat.mul_add] at hQ
        rw [Nat.mul_add, Nat.mul_add N244, Nat.mul_add N244]
        have e : c * (2^244 * bv σ (hiPart a)) = c * bv σ (hiPart a) + N244 * (c * bv σ (hiPart a)) := by
          rw [Nat.mul_left_comm]
          generalize c * bv σ (hiPart a) = t
          unfold N244
          omega
        have e2 : bv σ w = bv σ w % 2^244 + bv σ w / 2^244 + N244 * (bv σ w / 2^244) := by
          have := Nat.div_add_mod (bv σ w) (2^244)
          unfold N244
          omega
        rw [e]
        generalize N244 * (c * bv σ (hiPart a)) = t1 at *
        generalize N244 * Q = t2 at *
        generalize N244 * (bv σ w / 2^244) = t3 at *
        omega
      unfold wmulmod
      rw [if_neg (by decide), hx, Nat.add_mul_mod_self_left]
      exact Nat.mod_eq_of_lt (by omega)
    · rw [if_neg hc] at h; cases h

/-- `astep` with MULMOD by a constant modulo 2^244 - 1. -/
def astepM (cdA : Nat → Option AW) (r : AR) (op : Op) : AR :=
  match op, r with
  | .mulmod, .run ⟨a :: b :: n :: st, mem⟩ =>
    if constOf n = some N244 then
      match constOf a with
      | some c => match mulmodW c b with
        | some w => .run ⟨w :: st, mem⟩
        | none => .fail
      | none => .fail
    else .fail
  | _, _ => astep cdA r op

def arunM (cdA : Nat → Option AW) (prog : List Op) (r : AR) : AR := prog.foldl (astepM cdA) r

theorem astepM_sound (σ : Nat → Bool) (cd : Nat → UInt8) (cdA : Nat → Option AW)
    (hcd : ∀ n w, cdA n = some w → WAg σ w (cdword cd n)) (ar : AR) (r : Result) (op : Op)
    (h : RAg σ ar r) : RAg σ (astepM cdA ar op) (step cd r op) := by
  by_cases hop : op = .mulmod
  · subst hop
    match ar, r, h with
    | .fail, _, _ => trivial
    | .ret o, .returned o', h => exact h
    | .ret _, .running _, h => exact h.elim
    | .ret _, .failed, h => exact h.elim
    | .run _, .returned _, h => exact h.elim
    | .run _, .failed, h => exact h.elim
    | .run ⟨st, am⟩, .running ⟨cst, cm⟩, ⟨hs, hm⟩ =>
      match st, cst, hs with
      | a :: b :: n :: st, x :: y :: z :: cst, ⟨hax, hby, hnz, hrest⟩ =>
        simp only [astepM, step]
        by_cases hn : constOf n = some N244
        · rw [if_pos hn]
          cases hca : constOf a with
          | none => trivial
          | some c =>
            simp only []
            cases hw : mulmodW c b with
            | none => trivial
            | some w =>
              simp only []
              rw [const_eq σ n z N244 hnz hn, const_eq σ a x c hax hca]
              exact ⟨⟨mulmodW_sound σ c b w y hby hw, hrest⟩, hm⟩
        · rw [if_neg hn]; trivial
      | [], _, _ => trivial
      | [_], _, _ => trivial
      | [_, _], _, _ => trivial
      | _ :: _ :: _ :: _, [], hs => exact hs.elim
      | _ :: _ :: _ :: _, [_], hs => exact hs.2.elim
      | _ :: _ :: _ :: _, [_, _], hs => exact hs.2.2.elim
  · have e : astepM cdA ar op = astep cdA ar op := by
      cases op <;> first | (exact absurd rfl hop) | rfl
    rw [e]
    exact astep_sound σ cd cdA hcd ar r op h

theorem arunM_sound (σ : Nat → Bool) (cd : Nat → UInt8) (cdA : Nat → Option AW)
    (hcd : ∀ n w, cdA n = some w → WAg σ w (cdword cd n)) (prog : List Op) :
    ∀ (ar : AR) (r : Result), RAg σ ar r → RAg σ (arunM cdA prog ar) (run cd prog r) := by
  induction prog with
  | nil => intro ar r h; exact h
  | cons op prog ih =>
    intro ar r h
    exact ih _ _ (astepM_sound σ cd cdA hcd ar r op h)

end MLDSA.KS.Bits
