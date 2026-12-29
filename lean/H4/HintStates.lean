/- SPDX-License-Identifier: MIT
   The intermediate states of the hint: a sponge cut in pieces by three intermediate states, for any permutation.

   `stI P M b` is the state that enters permutation b (from 1) of the sponge on M: block b absorbed. The
   hint gives three of them. The helpers run the pieces between them side by side and compare. If the
   three comparisons hold, the three states are the ones of the sponge and the last piece ends in the
   state after the whole input; and they hold for the true states. Nothing is asked of the permutation:
   `fnOf PL` is any function of the 25 lanes. -/
import MLDSA.KS.Host.Keccak
set_option autoImplicit false

namespace MLDSA.KS.H4
open MLDSA.KS.Host

abbrev State := Nat → Nat

/-- Equal on the 25 lanes. -/
def SEq (S S' : State) : Prop := ∀ i, i < 25 → S i = S' i

theorem fnOf_congr (PL : List Nat → List Nat) (S S' : State) (h : SEq S S') : fnOf PL S = fnOf PL S' := by
  have : (List.range 25).map S = (List.range 25).map S' :=
    List.map_congr_left fun i hi => h i (List.mem_range.mp hi)
  funext i
  show (PL ((List.range 25).map S)).getD i 0 = (PL ((List.range 25).map S')).getD i 0
  rw [this]

/-- Block b, from 1, of an input: 136 bytes, or the padded rest. -/
def blk (M : List Nat) (b : Nat) : List Nat :=
  if 136 * b ≤ M.length then (M.drop (136 * (b - 1))).take 136 else padBlock (M.drop (136 * (b - 1)))

/-- The state that enters permutation b. -/
def stI (P : State → State) (M : List Nat) : Nat → State
  | 0 => fun _ => 0
  | 1 => xorBlock (fun _ => 0) (blk M 1)
  | b + 2 => xorBlock (P (stI P M (b + 1))) (blk M (b + 2))

theorem absorbN_stI (P : State → State) (M : List Nat) : ∀ (n a : Nat) (S : State), 136 * a ≤ M.length →
    n = (M.length - 136 * a) / 136 → xorBlock S (blk M (a + 1)) = stI P M (a + 1) →
    absorbN P n S (M.drop (136 * a)) = P (stI P M (a + n + 1)) := by
  intro n
  induction n with
  | zero =>
    intro a S ha hn hs
    show P (xorBlock S (padBlock (M.drop (136 * a)))) = _
    rw [Nat.add_zero, ← hs]
    unfold blk
    rw [if_neg (by omega), Nat.add_sub_cancel]
  | succ n ih =>
    intro a S ha hn hs
    show absorbN P n (P (xorBlock S ((M.drop (136 * a)).take 136))) ((M.drop (136 * a)).drop 136) = _
    have h1 : 136 * (a + 1) ≤ M.length := by omega
    have e : xorBlock S ((M.drop (136 * a)).take 136) = stI P M (a + 1) := by
      rw [← hs]; unfold blk; rw [if_pos h1, Nat.add_sub_cancel]
    rw [e, List.drop_drop, show 136 * a + 136 = 136 * (a + 1) by omega,
      ih (a + 1) _ h1 (by omega) rfl, show a + 1 + n + 1 = a + (n + 1) + 1 by omega]

/-- The sponge is the permutation of the last of these states. -/
theorem absorb_stI (P : State → State) (M : List Nat) : absorb P M = P (stI P M (M.length / 136 + 1)) := by
  have := absorbN_stI P M (M.length / 136) 0 (fun _ => 0) (Nat.zero_le _) (by omega) rfl
  rwa [Nat.mul_zero, List.drop_zero, Nat.zero_add] at this

theorem xorBlock_congr (S S' : State) (B : List Nat) (h : SEq S S') : SEq (xorBlock S B) (xorBlock S' B) := by
  intro i hi
  unfold xorBlock
  rw [h i hi]

section
variable (PL : List Nat → List Nat) (M : List Nat) (h1 h2 h3 : State)

local notation "P" => fnOf PL
local notation "I" => stI (fnOf PL) M
local notation "B" => blk M

theorem step_of (b : Nat) (S : State) (h : SEq S (I (b + 1))) : xorBlock (P S) (B (b + 2)) = I (b + 2) := by
  rw [fnOf_congr PL _ _ h]; rfl

/-- **ML-DSA-44 and 65**: seven blocks, hint I_2, I_4, I_6, two passes. -/
theorem hintStates65 :
    (SEq h1 (xorBlock (P (I 1)) (B 2)) ∧ SEq h2 (xorBlock (P (xorBlock (P h1) (B 3))) (B 4)) ∧
      SEq h3 (xorBlock (P (xorBlock (P h2) (B 5))) (B 6))) ↔ (SEq h1 (I 2) ∧ SEq h2 (I 4) ∧ SEq h3 (I 6)) := by
  have e1 : xorBlock (P (I 1)) (B 2) = I 2 := rfl
  constructor
  · rintro ⟨a1, a2, a3⟩
    rw [e1] at a1
    rw [step_of PL M 1 h1 a1, step_of PL M 2 _ (fun _ _ => rfl)] at a2
    rw [step_of PL M 3 h2 a2, step_of PL M 4 _ (fun _ _ => rfl)] at a3
    exact ⟨a1, a2, a3⟩
  · rintro ⟨a1, a2, a3⟩
    rw [e1, step_of PL M 1 h1 a1, step_of PL M 2 _ (fun _ _ => rfl), step_of PL M 3 h2 a2,
      step_of PL M 4 _ (fun _ _ => rfl)]
    exact ⟨a1, a2, a3⟩

/-- With the right states the last piece ends in the state after the whole input. -/
theorem hintStates65_out (hl : M.length / 136 = 6) (h : SEq h3 (I 6)) :
    P (xorBlock (P h3) (B 7)) = absorb P M := by
  rw [absorb_stI, hl, step_of PL M 5 h3 h]

/-- **ML-DSA-87**: nine blocks, hint I_3, I_6, I_9, three passes. -/
theorem hintStates87 :
    (SEq h1 (xorBlock (P (xorBlock (P (I 1)) (B 2))) (B 3)) ∧
      SEq h2 (xorBlock (P (xorBlock (P (xorBlock (P h1) (B 4))) (B 5))) (B 6)) ∧
      SEq h3 (xorBlock (P (xorBlock (P (xorBlock (P h2) (B 7))) (B 8))) (B 9))) ↔
    (SEq h1 (I 3) ∧ SEq h2 (I 6) ∧ SEq h3 (I 9)) := by
  have e1 : xorBlock (P (xorBlock (P (I 1)) (B 2))) (B 3) = I 3 := rfl
  constructor
  · rintro ⟨a1, a2, a3⟩
    rw [e1] at a1
    rw [step_of PL M 2 h1 a1, step_of PL M 3 _ (fun _ _ => rfl), step_of PL M 4 _ (fun _ _ => rfl)] at a2
    rw [step_of PL M 5 h2 a2, step_of PL M 6 _ (fun _ _ => rfl), step_of PL M 7 _ (fun _ _ => rfl)] at a3
    exact ⟨a1, a2, a3⟩
  · rintro ⟨a1, a2, a3⟩
    rw [e1, step_of PL M 2 h1 a1, step_of PL M 3 _ (fun _ _ => rfl), step_of PL M 4 _ (fun _ _ => rfl),
      step_of PL M 5 h2 a2, step_of PL M 6 _ (fun _ _ => rfl), step_of PL M 7 _ (fun _ _ => rfl)]
    exact ⟨a1, a2, a3⟩

theorem hintStates87_out (hl : M.length / 136 = 8) (h : SEq h3 (I 9)) : P h3 = absorb P M := by
  rw [absorb_stI, hl, fnOf_congr PL _ _ h]

end

/-! The same for Keccak-f, with the pieces as the helpers compute them. -/

theorem hintStatesK65 (M : List Nat) (h1 h2 h3 F0 F1 F2 : State) (e0 : F0 = stI keccakF M 1)
    (e1 : F1 = xorBlock (keccakF h1) (blk M 3)) (e2 : F2 = xorBlock (keccakF h2) (blk M 5)) :
    (SEq h1 (xorBlock (keccakF F0) (blk M 2)) ∧ SEq h2 (xorBlock (keccakF F1) (blk M 4)) ∧
      SEq h3 (xorBlock (keccakF F2) (blk M 6))) ↔
    (SEq h1 (stI keccakF M 2) ∧ SEq h2 (stI keccakF M 4) ∧ SEq h3 (stI keccakF M 6)) := by
  subst e0 e1 e2; exact hintStates65 keccakL M h1 h2 h3

theorem hintStatesK65_out (M : List Nat) (hl : M.length / 136 = 6) (h3 F3 : State) (h : SEq h3 (stI keccakF M 6))
    (e : F3 = xorBlock (keccakF h3) (blk M 7)) : keccakF F3 = absorb keccakF M := by
  subst e; exact hintStates65_out keccakL M h3 hl h

theorem hintStatesK87 (M : List Nat) (h1 h2 h3 F0 F1 F2 G0 G1 G2 : State) (e0 : F0 = stI keccakF M 1)
    (e1 : F1 = xorBlock (keccakF h1) (blk M 4)) (e2 : F2 = xorBlock (keccakF h2) (blk M 7))
    (g0 : G0 = xorBlock (keccakF F0) (blk M 2)) (g1 : G1 = xorBlock (keccakF F1) (blk M 5))
    (g2 : G2 = xorBlock (keccakF F2) (blk M 8)) :
    (SEq h1 (xorBlock (keccakF G0) (blk M 3)) ∧ SEq h2 (xorBlock (keccakF G1) (blk M 6)) ∧
      SEq h3 (xorBlock (keccakF G2) (blk M 9))) ↔
    (SEq h1 (stI keccakF M 3) ∧ SEq h2 (stI keccakF M 6) ∧ SEq h3 (stI keccakF M 9)) := by
  subst g0 g1 g2 e0 e1 e2; exact hintStates87 keccakL M h1 h2 h3

theorem hintStatesK87_out (M : List Nat) (hl : M.length / 136 = 8) (h3 F3 : State) (h : SEq h3 (stI keccakF M 9))
    (e : F3 = h3) : keccakF F3 = absorb keccakF M := by
  subst e; exact hintStates87_out keccakL M F3 hl h

end MLDSA.KS.H4
