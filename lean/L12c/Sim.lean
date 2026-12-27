/- SPDX-License-Identifier: MIT
   L12c: running a straight-line program that reads its inputs with CALLDATALOAD on memory instead.

   The generic ML-DSA-65 matrix kernel's inverse part is the KS inverse kernel (formal 2.12.1, fast/inverse.hex)
   with every CALLDATALOAD of an input window replaced by MLOAD (`mOps`). `sim`: on a program whose loads are all
   `PUSH a; CALLDATALOAD` and whose stores are all `PUSH t; MSTORE`, the MLOAD version run on memory m equals the
   CALLDATALOAD version run with calldata cd0, provided every loaded address a holds the same word in cd0 and in the
   memory at the time of the load. `wf P none safe` checks this statically: `safe` is the list of addresses known to
   agree, and a store at t drops the addresses within 32 bytes of t. -/
import MLDSA.KS.Evm
import MLDSA.KS.Inv.ColBase
set_option autoImplicit false

namespace L12c
open MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Inv

/-- CALLDATALOAD becomes MLOAD. -/
def mOp : Op → Op
  | .cdl => .mload
  | o => o

def mOps (P : List Op) : List Op := P.map mOp

/-- Static check: every CALLDATALOAD reads a pushed address in `safe`; every MSTORE writes at a pushed address,
    and the addresses of `safe` within 32 bytes of it are dropped. `top` is the value just pushed, if any. -/
def wf : List Op → Option Nat → List Nat → Bool
  | [], _, _ => true
  | op :: P, top, safe =>
    match op with
    | .push _ v => wf P (some v) safe
    | .cdl => match top with
      | some a => safe.contains a && wf P none safe
      | none => false
    | .mstore => match top with
      | some t => wf P none (safe.filter fun a => decide (a + 32 ≤ t ∨ t + 32 ≤ a))
      | none => false
    | _ => wf P none safe

theorem run_cons (cd : Nat → UInt8) (op : Op) (P : List Op) (r : Result) :
    run cd (op :: P) r = run cd P (step cd r op) := rfl

theorem run_failed (cd : Nat → UInt8) (P : List Op) : run cd P .failed = .failed := by
  induction P with
  | nil => rfl
  | cons _ _ ih => exact ih

theorem run_nr (cd : Nat → UInt8) (P : List Op) (r : Result) (h : ∀ s, r ≠ .running s) : run cd P r = r := by
  induction P with
  | nil => rfl
  | cons op P ih =>
    cases r with
    | running s => exact absurd rfl (h s)
    | returned out => exact ih
    | failed => exact ih

/-- Steps other than CALLDATALOAD do not read the calldata. -/
theorem step_cd (cd cd0 : Nat → UInt8) (op : Op) (h : op ≠ .cdl) (r : Result) :
    step cd r op = step cd0 r op := by
  rcases r with ⟨⟨st, m⟩⟩ | out | _
  · cases op <;> first
      | exact absurd rfl h
      | (rcases st with _ | ⟨a, _ | ⟨b, _ | ⟨c, st⟩⟩⟩ <;> rfl)
  · rfl
  · rfl

def MemIs (m : Nat → Nat) : Result → Prop
  | .running s => s.mem = m
  | _ => True

/-- Steps other than MSTORE keep the memory. -/
theorem step_mem (cd : Nat → UInt8) (op : Op) (h : op ≠ .mstore) (st : List Nat) (m : Nat → Nat) :
    MemIs m (step cd (.running ⟨st, m⟩) op) := by
  cases op <;> first
    | exact absurd rfl h
    | (rcases st with _ | ⟨a, _ | ⟨b, _ | ⟨c, st⟩⟩⟩ <;> simp only [step] <;> (repeat' split) <;>
        first | exact rfl | trivial)

theorem other_case (cd cd0 : Nat → UInt8) (op : Op) (h1 : op ≠ .cdl) (h2 : op ≠ .mstore) (hm : mOp op = op)
    (P : List Op) (st : List Nat) (m : Nat → Nat)
    (ih : ∀ st', run cd (mOps P) (.running ⟨st', m⟩) = run cd0 P (.running ⟨st', m⟩)) :
    run cd (mOps (op :: P)) (.running ⟨st, m⟩) = run cd0 (op :: P) (.running ⟨st, m⟩) := by
  show run cd (mOps P) (step cd (.running ⟨st, m⟩) (mOp op)) = run cd0 P (step cd0 (.running ⟨st, m⟩) op)
  rw [hm, step_cd cd cd0 op h1]
  have hmem := step_mem cd0 op h2 st m
  generalize step cd0 (.running ⟨st, m⟩) op = r at hmem ⊢
  rcases r with ⟨⟨st', m'⟩⟩ | out | _
  · simp only [MemIs] at hmem
    subst hmem
    exact ih st'
  · rw [run_nr _ _ _ (by intro s hs; cases hs), run_nr _ _ _ (by intro s hs; cases hs)]
  · rw [run_failed, run_failed]

/-- **The MLOAD version of a well-formed program equals the CALLDATALOAD version** on calldata agreeing with the
    memory on the addresses of `safe`. -/
theorem sim (cd cd0 : Nat → UInt8) : ∀ (P : List Op) (top : Option Nat) (safe : List Nat) (st : List Nat)
    (m : Nat → Nat), wf P top safe = true → (∀ a, top = some a → st.head? = some a) →
    (∀ a ∈ safe, wordAt m a = cdword cd0 a) →
    run cd (mOps P) (.running ⟨st, m⟩) = run cd0 P (.running ⟨st, m⟩) := by
  intro P
  induction P with
  | nil => intros; rfl
  | cons op P ih =>
    intro top safe st m hw ht hs
    cases op
    case push w v =>
      exact ih (some v) safe (v :: st) m hw (fun a ha => by cases ha; rfl) hs
    case cdl =>
      rcases top with _ | a
      · exact absurd hw (by simp [wf])
      · have hw' : (safe.contains a && wf P none safe) = true := hw
        simp only [Bool.and_eq_true] at hw'
        obtain ⟨hc, hw'⟩ := hw'
        rcases st with _ | ⟨b, st⟩
        · exact absurd (ht a rfl) (by simp)
        · have hb : b = a := by have := ht a rfl; simp at this; exact this
          subst hb
          have he : wordAt m b = cdword cd0 b := hs b (by simpa using hc)
          show run cd (mOps P) (.running ⟨wordAt m b :: st, m⟩) = run cd0 P (.running ⟨cdword cd0 b :: st, m⟩)
          rw [he]
          exact ih none safe _ m hw' (fun _ h => by cases h) hs
    case mstore =>
      rcases top with _ | t
      · exact absurd hw (by simp [wf])
      · have hw' : wf P none (safe.filter fun a => decide (a + 32 ≤ t ∨ t + 32 ≤ a)) = true := hw
        rcases st with _ | ⟨b, st⟩
        · exact absurd (ht t rfl) (by simp)
        · have hb : b = t := by have := ht t rfl; simp at this; exact this
          subst hb
          rcases st with _ | ⟨v, st⟩
          · show run cd (mOps P) .failed = run cd0 P .failed
            rw [run_failed, run_failed]
          · show run cd (mOps P) (.running ⟨st, mstore m b v⟩) = run cd0 P (.running ⟨st, mstore m b v⟩)
            apply ih none _ st _ hw' (fun _ h => by cases h)
            intro a ha
            simp only [List.mem_filter, decide_eq_true_eq] at ha
            obtain ⟨ha1, ha2⟩ := ha
            rw [wordAt_mstore_ne m b v a (by omega)]
            exact hs a ha1
    all_goals
      exact other_case cd cd0 _ (by intro h; cases h) (by intro h; cases h) rfl P st m
        (fun st' => ih none safe st' m hw (fun _ h => by cases h) hs)

/-- A program without CALLDATALOAD does not read the calldata. -/
theorem run_nocdl (cd cd0 : Nat → UInt8) : ∀ (P : List Op) (r : Result), (∀ op ∈ P, op ≠ .cdl) →
    run cd P r = run cd0 P r := by
  intro P
  induction P with
  | nil => intros; rfl
  | cons op P ih =>
    intro r h
    rw [run_cons, run_cons, step_cd cd cd0 op (h op (by simp)) r]
    exact ih _ (fun o ho => h o (by simp [ho]))

end L12c
