/- SPDX-License-Identifier: MIT
   The abstract interpreter of the forward kernels (Fwd/Abs.lean) with DUPN, SWAPN and EXCHANGE,
   and the frame of the straight-line model.

   `astepD` runs an instruction of `Evm.step` as `Fwd.astep` and the three EIP-8024 instructions on
   the abstract stack; `astepD_sound`, `arunD_sound`: it simulates `stepP`, `runP`.
   `runP_frame`: a straight-line run that does not fail on a stack ws runs the same way on
   ws ++ R and leaves R below its result. The forward kernel of DFQ65G3 starts its transform with
   the 64 words of a polynomial on top of the stack and never reads below them. -/
import MLDSA.KS.Deep.Eip8024
import MLDSA.KS.Fwd.Abs
import MLDSA.KS.Inv.Inline

namespace MLDSA.KS.Deep
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm3 MLDSA.KS.Fwd

/-! Frame. -/

theorem getElem?_app {α : Type} (l R : List α) (i : Nat) (v : α) (h : l[i]? = some v) : (l ++ R)[i]? = some v := by
  have hi : i < l.length := by
    rcases Nat.lt_or_ge i l.length with h1 | h1
    · exact h1
    · rw [List.getElem?_eq_none h1] at h; cases h
  rw [List.getElem?_append_left hi, h]

theorem getD_app (l R : List Nat) (i : Nat) (h : i < l.length) : (l ++ R).getD i 0 = l.getD i 0 := by
  rw [List.getD_eq_getElem?_getD, List.getD_eq_getElem?_getD, List.getElem?_append_left h]

theorem set_app {α : Type} (l R : List α) (i : Nat) (v : α) (h : i < l.length) : (l ++ R).set i v = l.set i v ++ R := by
  rw [List.set_append, if_pos h]

theorem swapAt_app (l R : List Nat) (i j : Nat) (hi : i < l.length) (hj : j < l.length) :
    swapAt (l ++ R) i j = swapAt l i j ++ R := by
  unfold swapAt
  rw [getD_app l R j hj, getD_app l R i hi, set_app l R i _ hi, set_app _ R j _ (by rw [List.length_set]; exact hj)]

theorem stepP_frame (cd : Nat → UInt8) (d : DOp) (ws R : List Nat) (mem : Nat → Nat) (c : State)
    (h : stepP cd (.running ⟨ws, mem⟩) d = .running c) :
    stepP cd (.running ⟨ws ++ R, mem⟩) d = .running ⟨c.stack ++ R, c.mem⟩ := by
  cases d with
  | op o => exact Inv.step_ext cd o ws R mem c.stack c.mem h
  | dupn x =>
    simp only [stepP] at h ⊢
    split at h
    · rename_i hok
      rw [if_pos hok]
      split at h
      · rename_i v hv
        cases h
        rw [getElem?_app ws R _ v hv]
        rfl
      · cases h
    · cases h
  | swapn x =>
    simp only [stepP] at h ⊢
    split at h
    · rename_i hok
      rw [if_pos hok]
      split at h
      · rename_i v hv
        cases h
        have hl := lt_of_getElem? ws _ v hv
        rw [getElem?_app ws R _ v hv]
        show Result.running (State.mk (swapAt (ws ++ R) 0 (decodeSingle x)) mem) = _
        rw [swapAt_app ws R _ _ (by omega) hl]
      · cases h
    · cases h
  | exch x =>
    simp only [stepP] at h ⊢
    split at h
    · rename_i hok
      rw [if_pos hok]
      split at h
      · rename_i u v hu hv
        cases h
        rw [getElem?_app ws R _ u hu, getElem?_app ws R _ v hv]
        show Result.running (State.mk (swapAt (ws ++ R) (decodePair x).1 (decodePair x).2) mem) = _
        rw [swapAt_app ws R _ _ (lt_of_getElem? ws _ u hu) (lt_of_getElem? ws _ v hv)]
      · cases h
    · cases h

theorem runP_frame (cd : Nat → UInt8) (P : List DOp) : ∀ (ws R : List Nat) (mem : Nat → Nat) (c : State),
    runP cd P (.running ⟨ws, mem⟩) = .running c → runP cd P (.running ⟨ws ++ R, mem⟩) = .running ⟨c.stack ++ R, c.mem⟩ := by
  induction P with
  | nil => intro ws R mem c h; cases h; rfl
  | cons d P ih =>
    intro ws R mem c h
    have e : ∀ s, runP cd (d :: P) (.running s) = runP cd P (stepP cd (.running s) d) := fun _ => rfl
    rw [e] at h ⊢
    cases hs : stepP cd (.running ⟨ws, mem⟩) d with
    | failed => rw [hs, runP_failed] at h; cases h
    | returned o => rw [hs, runP_returned] at h; cases h
    | running s1 =>
      rw [hs] at h
      rw [stepP_frame cd d ws R mem s1 hs]
      exact ih s1.stack R s1.mem c h

/-! The abstract interpreter. -/

/-- The abstract stack with positions i and j exchanged. -/
def swapAV (l : List AV) (i j : Nat) : Option (List AV) :=
  match l[i]?, l[j]? with
  | some u, some w => some ((l.set i w).set j u)
  | _, _ => none

def astepD (s : AS) : DOp → Option AS
  | .op o => astep s o
  | .dupn x =>
    if singleOK x then
      match s.stack[decodeSingle x - 1]? with
      | some v => some ⟨s.vars, v :: s.stack, s.mem⟩
      | none => none
    else none
  | .swapn x =>
    if singleOK x then
      match swapAV s.stack 0 (decodeSingle x) with
      | some st => some ⟨s.vars, st, s.mem⟩
      | none => none
    else none
  | .exch x =>
    if pairOK x then
      match swapAV s.stack (decodePair x).1 (decodePair x).2 with
      | some st => some ⟨s.vars, st, s.mem⟩
      | none => none
    else none

def arunD : AS → List DOp → Option AS
  | s, [] => some s
  | s, d :: P =>
    match astepD s d with
    | some s' => arunD s' P
    | none => none

theorem swapAV_sound (ρ : Nat → Nat → Int) (as : List AV) (ws : List Nat) (hr : RepL ρ as ws) (i j : Nat)
    (st : List AV) (h : swapAV as i j = some st) :
    i < ws.length ∧ j < ws.length ∧ RepL ρ st (swapAt ws i j) := by
  unfold swapAV at h
  split at h
  · rename_i u w hu hw
    cases h
    have hl := RepL_length ρ as ws hr
    have hi := lt_of_getElem? as i u hu
    have hj := lt_of_getElem? as j w hw
    refine ⟨by omega, by omega, ?_⟩
    have gi := RepL_get ρ as ws hr i hi (by omega)
    have gj := RepL_get ρ as ws hr j hj (by omega)
    have eu : as[i] = u := by rw [List.getElem?_eq_getElem hi] at hu; exact Option.some.inj hu
    have ew : as[j] = w := by rw [List.getElem?_eq_getElem hj] at hw; exact Option.some.inj hw
    rw [eu] at gi; rw [ew] at gj
    unfold swapAt
    rw [List.getD_eq_getElem?_getD, List.getElem?_eq_getElem (by omega), Option.getD_some,
      List.getD_eq_getElem?_getD, List.getElem?_eq_getElem (by omega), Option.getD_some]
    exact RepL_set ρ _ _ (RepL_set ρ as ws hr i w _ gj) j u _ gi
  · cases h

theorem astepD_sound (x ρ : Nat → Nat → Int) (cd : Nat → UInt8) (a a' : AS) (c : State) (d : DOp)
    (hs : Sim x ρ a c) (h : astepD a d = some a') :
    ∃ ρ' c', stepP cd (.running c) d = .running c' ∧ Sim x ρ' a' c' := by
  cases d with
  | op o => exact astep_sound x ρ cd a a' c o hs h
  | dupn y =>
    simp only [astepD] at h
    split at h
    · rename_i hh
      split at h
      · rename_i v hv
        cases h
        have hl := RepL_length ρ a.stack c.stack hs.stack
        have hi := lt_of_getElem? _ _ v hv
        refine ⟨ρ, ⟨c.stack[decodeSingle y - 1]'(by omega) :: c.stack, c.mem⟩, ?_, ?_⟩
        · show (if singleOK y then _ else _) = _
          rw [if_pos hh]
          simp only [List.getElem?_eq_getElem (show decodeSingle y - 1 < c.stack.length by omega)]
        · refine ⟨hs.valid, ⟨?_, hs.stack⟩, hs.mem⟩
          have g := RepL_get ρ a.stack c.stack hs.stack _ hi (by omega)
          rw [List.getElem?_eq_getElem hi] at hv
          rw [Option.some.inj hv] at g
          exact g
      · cases h
    · cases h
  | swapn y =>
    simp only [astepD] at h
    split at h
    · rename_i hh
      split at h
      · rename_i st hst
        cases h
        obtain ⟨_, hj, hr⟩ := swapAV_sound ρ a.stack c.stack hs.stack _ _ st hst
        refine ⟨ρ, ⟨swapAt c.stack 0 (decodeSingle y), c.mem⟩, ?_, ⟨hs.valid, hr, hs.mem⟩⟩
        show (if singleOK y then _ else _) = _
        rw [if_pos hh]
        simp only [List.getElem?_eq_getElem hj]
      · cases h
    · cases h
  | exch y =>
    simp only [astepD] at h
    split at h
    · rename_i hh
      split at h
      · rename_i st hst
        cases h
        obtain ⟨hi, hj, hr⟩ := swapAV_sound ρ a.stack c.stack hs.stack _ _ st hst
        refine ⟨ρ, ⟨swapAt c.stack (decodePair y).1 (decodePair y).2, c.mem⟩, ?_, ⟨hs.valid, hr, hs.mem⟩⟩
        show (if pairOK y then _ else _) = _
        rw [if_pos hh]
        simp only [List.getElem?_eq_getElem hi, List.getElem?_eq_getElem hj]
      · cases h
    · cases h

theorem arunD_sound (x : Nat → Nat → Int) (cd : Nat → UInt8) (P : List DOp) :
    ∀ (ρ : Nat → Nat → Int) (a a' : AS) (c : State), Sim x ρ a c → arunD a P = some a' →
    ∃ ρ' c', runP cd P (.running c) = .running c' ∧ Sim x ρ' a' c' := by
  induction P with
  | nil =>
    intro ρ a a' c hs h
    simp only [arunD] at h
    cases h
    exact ⟨ρ, c, rfl, hs⟩
  | cons d P ih =>
    intro ρ a a' c hs h
    simp only [arunD] at h
    split at h
    · rename_i s1 h1
      obtain ⟨ρ1, c1, hc1, hs1⟩ := astepD_sound x ρ cd a s1 c d hs h1
      obtain ⟨ρ2, c2, hc2, hs2⟩ := ih ρ1 s1 a' c1 hs1 h
      refine ⟨ρ2, c2, ?_, hs2⟩
      show runP cd P (stepP cd (.running c) d) = _
      rw [hc1]; exact hc2
    · cases h

end MLDSA.KS.Deep
