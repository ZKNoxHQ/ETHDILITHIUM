/- SPDX-License-Identifier: MIT
   L17d: a straight-line program that never reaches below the top n stack items does not depend on the items
   below them.

   KS's ML-DSA-87 inverse kernel (L5d `body87_run`) is proved from its header stack `hdrStk87`: six constants on
   top of seven zeros (its seven PUSH0). In the generic matrix kernel the same code runs with the seven registers
   of the dot groups in place of the zeros. `depthOK P n` checks statically (by `decide`) that every instruction of
   P finds its operands within the items pushed since the start plus the n items on top at the start; then
   `run_floor`: running P on `st ++ S` (st of length n) is running it on st, with S kept below. -/
import MLDSA.KS.Inv.InlineInv
set_option autoImplicit false

namespace L17d
open MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Inv

/-- The number of stack items an instruction reads (or moves); `none`: not handled. -/
def need : Op → Option Nat
  | .push _ _ => some 0
  | .dup k => if 1 ≤ k ∧ k ≤ 16 then some k else none
  | .swap k => if 1 ≤ k ∧ k ≤ 16 then some (k + 1) else none
  | .pop | .mload | .cdl => some 1
  | .add | .mul | .sub | .and | .or | .xor | .shl | .shr | .mod | .mstore | .ret => some 2
  | .mulmod => some 3
  | .other _ => none

/-- Every instruction finds its operands among the n items on top at the start and those pushed since. -/
def depthOK : List Op → Nat → Bool
  | [], _ => true
  | op :: P, n => match need op with
    | some k => decide (k ≤ n) && depthOK P (lenOp op n)
    | none => false

/-- The result with S put below the stack. -/
def extR (S : List Nat) : Result → Result
  | .running ⟨st, mem⟩ => .running ⟨st ++ S, mem⟩
  | r => r

theorem getElem?_app (st S : List Nat) (i : Nat) (h : i < st.length) : (st ++ S)[i]? = st[i]? :=
  List.getElem?_append_left h

theorem step_floor (cd : Nat → UInt8) (op : Op) (k : Nat) (hk : need op = some k) (st S : List Nat)
    (mem : Nat → Nat) (hn : k ≤ st.length) :
    step cd (.running ⟨st ++ S, mem⟩) op = extR S (step cd (.running ⟨st, mem⟩) op) := by
  cases op with
  | push w v => rfl
  | dup j =>
    simp only [need] at hk
    split at hk
    · rename_i hj
      have hk' : j = k := Option.some.inj hk
      subst hk'
      simp only [step, if_pos hj]
      rw [getElem?_app st S (j - 1) (by omega)]
      cases st[j-1]? <;> rfl
    · cases hk
  | swap j =>
    simp only [need] at hk
    split at hk
    · rename_i hj
      have hk' : j + 1 = k := Option.some.inj hk
      subst hk'
      rcases st with _ | ⟨a, rest⟩
      · simp at hn
      · simp only [step, if_pos hj, List.cons_append]
        have e1 : (a :: (rest ++ S))[j]? = (a :: rest)[j]? := by
          rw [← List.cons_append]; exact getElem?_app _ S j (by simp at hn ⊢; omega)
        rw [e1]
        cases h2 : (a :: rest)[j]? with
        | none => rfl
        | some b =>
          simp only [extR]
          rw [List.set_append_left _ _ (by simp at hn; omega), List.cons_append]
    · cases hk
  | other b => simp [need] at hk
  | pop =>
    rcases st with _ | ⟨a, st⟩
    · simp [need] at hk; subst hk; simp at hn
    · rfl
  | mload =>
    rcases st with _ | ⟨a, st⟩
    · simp [need] at hk; subst hk; simp at hn
    · rfl
  | cdl =>
    rcases st with _ | ⟨a, st⟩
    · simp [need] at hk; subst hk; simp at hn
    · rfl
  | mulmod =>
    simp [need] at hk; subst hk
    rcases st with _ | ⟨a, _ | ⟨b, _ | ⟨c, st⟩⟩⟩ <;> simp at hn
    rfl
  | ret =>
    simp [need] at hk; subst hk
    rcases st with _ | ⟨a, _ | ⟨b, st⟩⟩ <;> simp at hn
    rfl
  | _ =>
    simp [need] at hk; subst hk
    rcases st with _ | ⟨a, _ | ⟨b, st⟩⟩ <;> simp at hn
    rfl

theorem run_failed' (cd : Nat → UInt8) : ∀ P : List Op, run cd P .failed = .failed
  | [] => rfl
  | _ :: P => run_failed' cd P

theorem run_returned' (cd : Nat → UInt8) (o : List Nat) : ∀ P : List Op, run cd P (.returned o) = .returned o
  | [] => rfl
  | _ :: P => run_returned' cd o P

/-- **Stack floor**: a program with `depthOK P n` runs on `st ++ S` (|st| = n) as on st, S kept below. -/
theorem run_floor (cd : Nat → UInt8) : ∀ (P : List Op) (st S : List Nat) (mem : Nat → Nat),
    depthOK P st.length = true →
    run cd P (.running ⟨st ++ S, mem⟩) = extR S (run cd P (.running ⟨st, mem⟩))
  | [], st, S, mem, _ => rfl
  | op :: P, st, S, mem, h => by
    simp only [depthOK] at h
    split at h
    · rename_i k hk
      simp only [Bool.and_eq_true, decide_eq_true_eq] at h
      obtain ⟨hn, hP⟩ := h
      show run cd P (step cd (.running ⟨st ++ S, mem⟩) op) = extR S (run cd P (step cd (.running ⟨st, mem⟩) op))
      rw [step_floor cd op k hk st S mem hn]
      cases hs : step cd (.running ⟨st, mem⟩) op with
      | running s' =>
        obtain ⟨st', mem'⟩ := s'
        have hl := step_len cd op st mem ⟨st', mem'⟩ hs
        simp only at hl
        exact run_floor cd P st' S mem' (by rw [hl]; exact hP)
      | failed => simp only [extR]; rw [run_failed']
      | returned o => simp only [extR]; rw [run_returned']
    · cases h

theorem extR_returned (S : List Nat) (r : Result) (o : List Nat) (h : extR S r = .returned o) : r = .returned o := by
  rcases r with ⟨⟨st, mem⟩⟩ | o' | _ <;> simp [extR] at h
  · rw [h]

end L17d
