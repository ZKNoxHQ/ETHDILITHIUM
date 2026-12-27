/- SPDX-License-Identifier: MIT
   The inverse kernel inlined in the host frame (tail/kernels.py,
   inverse_inline): every CALLDATALOAD at a constant offset a becomes MLOAD
   at f a. In the slab layouts (DFQ65X2, DFQ65G2) the 64 row words sit at
   rows n above the work area, the hint mask stays at 2072.

   `inl_run`: run from the same memory, the inlined code and the original
   code with calldata reach the same result, provided every store of the
   original lands below 2072 and memory at and above 2072 holds the words
   the original reads from calldata. -/
import MLDSA.KS.Inv.TailSpec
import MLDSA.KS.Inv.InlData

namespace MLDSA.KS.Inv
open MLDSA MLDSA.KS MLDSA.KS.Evm

def inl (f : Nat → Nat) : List Op → List Op
  | .push _ a :: .cdl :: rest => .push 2 (f a) :: .mload :: inl f rest
  | op :: rest => op :: inl f rest
  | [] => []

/-- Shape of the original: loads and stores at pushed constants, stores below 2072. -/
def okB : List Op → Bool
  | .push _ _ :: .cdl :: rest => okB rest
  | .push _ a :: .mstore :: rest => decide (a + 32 ≤ 2072) && okB rest
  | .cdl :: _ => false
  | .mstore :: _ => false
  | .ret :: _ => false
  | _ :: rest => okB rest
  | [] => true

/-- Offsets of the calldata loads. -/
def loadsOf : List Op → List Nat
  | .push _ a :: .cdl :: rest => a :: loadsOf rest
  | _ :: rest => loadsOf rest
  | [] => []

def Fixed (m0 mem : Nat → Nat) : Prop := ∀ x, 2072 ≤ x → mem x = m0 x

theorem fixed_word (m0 mem : Nat → Nat) (h : Fixed m0 mem) (a : Nat) (ha : 2072 ≤ a) : wordAt mem a = wordAt m0 a := by
  rw [wordAt_eq, wordAt_eq]
  exact wordN_congr 32 _ _ a (fun i _ => h _ (by omega))

theorem fixed_store (m0 mem : Nat → Nat) (h : Fixed m0 mem) (a v : Nat) (ha : a + 32 ≤ 2072) :
    Fixed m0 (mstore mem a v) := by
  intro x hx
  unfold mstore
  rw [if_neg (by omega)]
  exact h x hx

/-- One instruction other than CALLDATALOAD, MSTORE and RETURN leaves memory alone. -/
theorem step_mem (cd : Nat → UInt8) (op : Op) (s : State) (h1 : op ≠ .mstore) (h2 : op ≠ .ret) :
    step cd (.running s) op = .failed ∨ ∃ st, step cd (.running s) op = .running ⟨st, s.mem⟩ := by
  obtain ⟨st, mem⟩ := s
  cases op <;> simp only [step] <;> (repeat' split) <;>
    first | (exact absurd rfl h1) | (exact absurd rfl h2) | (left; rfl) | (right; exact ⟨_, rfl⟩) | contradiction | (left; simp [step])

theorem run_failed (cd : Nat → UInt8) (P : List Op) : run cd P .failed = .failed := by
  induction P with
  | nil => rfl
  | cons op P ih => exact ih

/-- A generic instruction: the same step in both programs. -/
theorem generic_step (cd cd' : Nat → UInt8) (op : Op) (s : State) (h0 : op ≠ .cdl) (h2 : op ≠ .ret) :
    step cd' (.running s) op = step cd (.running s) op := by
  rcases s with ⟨_ | ⟨a, _ | ⟨b, _ | ⟨c, st⟩⟩⟩, mem⟩ <;> cases op <;>
    first | exact absurd rfl h0 | exact absurd rfl h2 | rfl

def isPushCdl : List Op → Bool
  | .push _ _ :: .cdl :: _ => true
  | _ => false

def isPushStore : List Op → Bool
  | .push _ _ :: .mstore :: _ => true
  | _ => false

theorem inl_generic (f : Nat → Nat) (op : Op) (rest : List Op) (h : isPushCdl (op :: rest) = false) :
    inl f (op :: rest) = op :: inl f rest := by
  cases op <;> (try rfl)
  rcases rest with _ | ⟨op2, rest2⟩
  · rfl
  · cases op2 <;> first | rfl | simp [isPushCdl] at h

theorem okB_generic (op : Op) (rest : List Op) (h1 : isPushCdl (op :: rest) = false)
    (h2 : isPushStore (op :: rest) = false) (hok : okB (op :: rest) = true) :
    okB rest = true ∧ op ≠ .cdl ∧ op ≠ .mstore ∧ op ≠ .ret := by
  cases op <;> (try simp [okB] at hok)
  all_goals (try exact ⟨hok, by simp, by simp, by simp⟩)
  rcases rest with _ | ⟨op2, rest2⟩
  · exact ⟨rfl, by simp, by simp, by simp⟩
  · cases op2 <;> first | exact ⟨hok, by simp, by simp, by simp⟩ | simp [isPushCdl, isPushStore] at h1 h2

theorem loads_generic (op : Op) (rest : List Op) (h1 : isPushCdl (op :: rest) = false) :
    loadsOf (op :: rest) = loadsOf rest := by
  cases op <;> (try rfl)
  rcases rest with _ | ⟨op2, rest2⟩
  · rfl
  · cases op2 <;> first | rfl | simp [isPushCdl] at h1

theorem inl_run (cd cd' : Nat → UInt8) (f : Nat → Nat) (m0 : Nat → Nat) (n : Nat) :
    ∀ (P : List Op), P.length ≤ n → okB P = true → (∀ a ∈ loadsOf P, wordAt m0 (f a) = cdword cd a ∧ 2072 ≤ f a) →
    ∀ (S : List Nat) (mem : Nat → Nat), Fixed m0 mem →
    run cd' (inl f P) (.running ⟨S, mem⟩) = run cd P (.running ⟨S, mem⟩) := by
  induction n with
  | zero =>
    intro P hP _ _ S mem _
    have : P = [] := List.eq_nil_of_length_eq_zero (by omega)
    subst this; simp only [inl, run, List.foldl]
  | succ n ih =>
    intro P hP hok hl S mem hf
    rcases P with _ | ⟨op, rest⟩
    · simp only [inl, run, List.foldl]
    by_cases hc : isPushCdl (op :: rest) = true
    · -- CALLDATALOAD at a pushed offset
      rcases op with _ | _ | _ | _ | _ | _ | _ | _ | _ | _ | _ | _ | _ | _ | _ | _ | _ | _ | _ | _ <;>
        simp [isPushCdl] at hc
      rename_i w a
      rcases rest with _ | ⟨op2, rest2⟩
      · simp [isPushCdl] at hc
      cases op2 <;> simp [isPushCdl] at hc
      have hl1 := hl a (by simp [loadsOf])
      have e1 : run cd' (inl f (.push w a :: .cdl :: rest2)) (.running ⟨S, mem⟩) =
          run cd' (inl f rest2) (.running ⟨wordAt mem (f a) :: S, mem⟩) := rfl
      have e2 : run cd (.push w a :: .cdl :: rest2) (.running ⟨S, mem⟩) =
          run cd rest2 (.running ⟨cdword cd a :: S, mem⟩) := rfl
      rw [e1, e2, fixed_word m0 mem hf _ hl1.2, hl1.1]
      exact ih rest2 (by simp at hP; omega) hok (fun b hb => hl b (by simp [loadsOf, hb])) _ mem hf
    have hc' : isPushCdl (op :: rest) = false := by simpa using hc
    by_cases hs : isPushStore (op :: rest) = true
    · -- MSTORE at a pushed offset
      rcases op with _ | _ | _ | _ | _ | _ | _ | _ | _ | _ | _ | _ | _ | _ | _ | _ | _ | _ | _ | _ <;>
        simp [isPushStore] at hs
      rename_i w a
      rcases rest with _ | ⟨op2, rest2⟩
      · simp [isPushStore] at hs
      cases op2 <;> simp [isPushStore] at hs
      simp only [okB, Bool.and_eq_true, decide_eq_true_eq] at hok
      have e1 : inl f (.push w a :: .mstore :: rest2) = .push w a :: .mstore :: inl f rest2 := rfl
      rw [e1]
      cases S with
      | nil =>
        show run cd' (inl f rest2) .failed = run cd rest2 .failed
        rw [run_failed, run_failed]
      | cons v S =>
        show run cd' (inl f rest2) (.running ⟨S, mstore mem a v⟩) = run cd rest2 (.running ⟨S, mstore mem a v⟩)
        exact ih rest2 (by simp at hP; omega) hok.2 (fun b hb => hl b (by simp [loadsOf, hb])) _ _
          (fixed_store m0 mem hf a v hok.1)
    have hs' : isPushStore (op :: rest) = false := by simpa using hs
    obtain ⟨hok', h0, h1, h2⟩ := okB_generic op rest hc' hs' hok
    rw [inl_generic f op rest hc']
    show run cd' (inl f rest) (step cd' (.running ⟨S, mem⟩) op) = run cd rest (step cd (.running ⟨S, mem⟩) op)
    rw [generic_step cd cd' op ⟨S, mem⟩ h0 h2]
    rcases step_mem cd op ⟨S, mem⟩ h1 h2 with hf' | ⟨st, hst⟩
    · rw [hf', run_failed, run_failed]
    · rw [hst]
      exact ih rest (by simp at hP; omega) hok' (fun b hb => hl b (by rw [loads_generic op rest hc']; exact hb)) _ _ hf

/-! Stores stay below 2072. -/

theorem okB_fixed (cd : Nat → UInt8) (m0 : Nat → Nat) (n : Nat) :
    ∀ (P : List Op), P.length ≤ n → okB P = true → ∀ (S : List Nat) (mem : Nat → Nat), Fixed m0 mem →
    ∀ S' mem', run cd P (.running ⟨S, mem⟩) = .running ⟨S', mem'⟩ → Fixed m0 mem' := by
  induction n with
  | zero =>
    intro P hP _ S mem hf S' mem' h
    have : P = [] := List.eq_nil_of_length_eq_zero (by omega)
    subst this; simp only [run, List.foldl] at h; cases h; exact hf
  | succ n ih =>
    intro P hP hok S mem hf S' mem' h
    rcases P with _ | ⟨op, rest⟩
    · simp only [run, List.foldl] at h; cases h; exact hf
    by_cases hc : isPushCdl (op :: rest) = true
    · rcases op with _ | _ | _ | _ | _ | _ | _ | _ | _ | _ | _ | _ | _ | _ | _ | _ | _ | _ | _ | _ <;>
        simp [isPushCdl] at hc
      rename_i w a
      rcases rest with _ | ⟨op2, rest2⟩
      · simp [isPushCdl] at hc
      cases op2 <;> simp [isPushCdl] at hc
      have e : run cd (.push w a :: .cdl :: rest2) (.running ⟨S, mem⟩) =
          run cd rest2 (.running ⟨cdword cd a :: S, mem⟩) := rfl
      rw [e] at h
      exact ih rest2 (by simp at hP; omega) hok _ mem hf S' mem' h
    have hc' : isPushCdl (op :: rest) = false := by simpa using hc
    by_cases hs : isPushStore (op :: rest) = true
    · rcases op with _ | _ | _ | _ | _ | _ | _ | _ | _ | _ | _ | _ | _ | _ | _ | _ | _ | _ | _ | _ <;>
        simp [isPushStore] at hs
      rename_i w a
      rcases rest with _ | ⟨op2, rest2⟩
      · simp [isPushStore] at hs
      cases op2 <;> simp [isPushStore] at hs
      simp only [okB, Bool.and_eq_true, decide_eq_true_eq] at hok
      cases S with
      | nil =>
        have e : run cd (.push w a :: .mstore :: rest2) (.running ⟨[], mem⟩) = .failed := by
          show run cd rest2 .failed = .failed; exact run_failed _ _
        rw [e] at h; cases h
      | cons v S =>
        have e : run cd (.push w a :: .mstore :: rest2) (.running ⟨v :: S, mem⟩) =
            run cd rest2 (.running ⟨S, mstore mem a v⟩) := rfl
        rw [e] at h
        exact ih rest2 (by simp at hP; omega) hok.2 _ _ (fixed_store m0 mem hf a v hok.1) S' mem' h
    have hs' : isPushStore (op :: rest) = false := by simpa using hs
    obtain ⟨hok', h0, h1, h2⟩ := okB_generic op rest hc' hs' hok
    have e : run cd (op :: rest) (.running ⟨S, mem⟩) = run cd rest (step cd (.running ⟨S, mem⟩) op) := rfl
    rw [e] at h
    rcases step_mem cd op ⟨S, mem⟩ h1 h2 with hf' | ⟨st, hst⟩
    · rw [hf', run_failed] at h; cases h
    · rw [hst] at h
      exact ih rest (by simp at hP; omega) hok' _ _ hf S' mem' h

/-! Extra stack items below the program's own. -/

theorem step_ext (cd : Nat → UInt8) (op : Op) (st S : List Nat) (mem : Nat → Nat) (st' : List Nat) (mem' : Nat → Nat)
    (h : step cd (.running ⟨st, mem⟩) op = .running ⟨st', mem'⟩) :
    step cd (.running ⟨st ++ S, mem⟩) op = .running ⟨st' ++ S, mem'⟩ := by
  cases op with
  | push w v => simp only [step] at h ⊢; cases h; rfl
  | dup k =>
    simp only [step] at h ⊢
    split at h
    · rename_i hk
      rw [if_pos hk]
      cases hv : st[k-1]? with
      | none => rw [hv] at h; cases h
      | some v =>
        rw [hv] at h; cases h
        rw [List.getElem?_append_left (by
          rcases List.getElem?_eq_some_iff.mp hv with ⟨hi, _⟩; exact hi), hv]
        rfl
    · cases h
  | swap k =>
    simp only [step] at h ⊢
    split at h
    · rename_i hk
      rw [if_pos hk]
      cases st with
      | nil => cases h
      | cons a rest =>
        cases hb : (a :: rest)[k]? with
        | none => rw [hb] at h; cases h
        | some b =>
          rw [hb] at h; cases h
          have hi : k < (a :: rest).length := by rcases List.getElem?_eq_some_iff.mp hb with ⟨hi, _⟩; exact hi
          have hb' : (a :: (rest ++ S))[k]? = some b := by
            rw [← List.cons_append, List.getElem?_append_left hi, hb]
          show (match a :: (rest ++ S), (a :: (rest ++ S))[k]? with
            | a :: rest, some b => Result.running ⟨b :: rest.set (k-1) a, mem⟩
            | _, _ => .failed) = _
          rw [hb']
          simp only [List.cons_append]
          congr 2
          rw [List.set_append_left]
          simp at hi; omega
    · cases h
  | ret => rcases st with _ | ⟨a, _ | ⟨b, st⟩⟩ <;> simp only [step] at h <;> cases h
  | other b => simp [step] at h
  | _ =>
    rcases st with _ | ⟨a, _ | ⟨b, _ | ⟨c, st⟩⟩⟩ <;> simp only [step, List.cons_append, List.nil_append] at h ⊢ <;>
      (try cases h) <;> rfl

theorem run_ext (cd : Nat → UInt8) (P : List Op) : ∀ (st S : List Nat) (mem : Nat → Nat) (st' : List Nat)
    (mem' : Nat → Nat), run cd P (.running ⟨st, mem⟩) = .running ⟨st', mem'⟩ →
    run cd P (.running ⟨st ++ S, mem⟩) = .running ⟨st' ++ S, mem'⟩ := by
  induction P with
  | nil => intro st S mem st' mem' h; simp only [run, List.foldl] at h ⊢; cases h; rfl
  | cons op P ih =>
    intro st S mem st' mem' h
    have e (s : List Nat) : run cd (op :: P) (.running ⟨s, mem⟩) = run cd P (step cd (.running ⟨s, mem⟩) op) := rfl
    rw [e] at h ⊢
    cases hs : step cd (.running ⟨st, mem⟩) op with
    | running s2 =>
      rw [hs] at h
      rw [step_ext cd op st S mem s2.stack s2.mem hs]
      exact ih s2.stack S s2.mem st' mem' h
    | failed => rw [hs, run_failed] at h; cases h
    | returned o =>
      rw [hs] at h
      have : run cd P (.returned o) = .returned o := by
        clear h ih e hs; induction P with
        | nil => rfl
        | cons _ _ ih2 => exact ih2
      rw [this] at h; cases h

end MLDSA.KS.Inv
