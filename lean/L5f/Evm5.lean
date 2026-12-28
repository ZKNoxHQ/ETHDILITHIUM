/- SPDX-License-Identifier: MIT
   EXTCODESIZE on top of Evm4.

   The host of DFQ44X2 tests the code size of the root key contract (`extcodesize(root) = 18026`).
   Evm3 has no EXTCODESIZE (0x3b): the instruction falls through to Evm2, where it fails. This file adds
   it as one more layer, with the code sizes of the accounts as a parameter `xs`, without touching
   Env3: every instruction other than 0x3b runs as in Evm4 (`step5`).

   run5_of_run, end5_of_end: a run of Evm4 that does not fail is a run of Evm5 (it never meets 0x3b,
   on which Evm4 fails), for every `xs`. So the path pieces of the host (Evm4) and the kernel theorems
   (Evm3) carry over.
   run5_extsize: the instruction itself. -/
import MLDSA.KS.Evm4

set_option autoImplicit false

namespace MLDSA.KS.Evm5
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4

/-- One instruction: EXTCODESIZE pushes the code size of the account on top of the stack; any other
    instruction runs as in Evm4. -/
def step5 (E : Env3) (xs : Nat → Nat) : (Res × Nat) × List Nat → (Res × Nat) × List Nat
  | ((.run s, m), buf) =>
    if E.toEnv.code s.pc = 0x3b then
      match s.stack with
      | a :: st => ((.run ⟨s.pc + 1, xs a :: st, s.mem, s.rds⟩, m), buf)
      | _ => ((.fail, m), buf)
    else step4 E ((.run s, m), buf)
  | x => x

def runN5 (E : Env3) (xs : Nat → Nat) : Nat → (Res × Nat) × List Nat → (Res × Nat) × List Nat
  | 0, r => r
  | n + 1, r => runN5 E xs n (step5 E xs r)

theorem runN5_add (E : Env3) (xs : Nat → Nat) (a b : Nat) (r : (Res × Nat) × List Nat) :
    runN5 E xs (a + b) r = runN5 E xs b (runN5 E xs a r) := by
  induction a generalizing r with
  | zero => simp [runN5]
  | succ a ih => rw [Nat.add_right_comm, runN5, runN5, ih]

def Reach5 (E : Env3) (xs : Nat → Nat) (r r' : (Res × Nat) × List Nat) : Prop := ∃ n, runN5 E xs n r = r'

theorem reach5_trans {E : Env3} {xs : Nat → Nat} {r1 r2 r3 : (Res × Nat) × List Nat} (h1 : Reach5 E xs r1 r2)
    (h2 : Reach5 E xs r2 r3) : Reach5 E xs r1 r3 := by
  obtain ⟨a, ha⟩ := h1; obtain ⟨b, hb⟩ := h2
  exact ⟨a + b, by rw [runN5_add, ha, hb]⟩

/-! Evm4 inside Evm5. -/

theorem runN4_failed (E : Env3) : ∀ (n m : Nat) (buf : List Nat), runN4 E n ((.fail, m), buf) = ((.fail, m), buf)
  | 0, _, _ => rfl
  | n + 1, m, buf => runN4_failed E n m buf

/-- EXTCODESIZE fails in Evm4. -/
theorem step4_extsize (E : Env3) (s : St) (m : Nat) (buf : List Nat) (h : E.toEnv.code s.pc = 0x3b) :
    (step4 E ((.run s, m), buf)).1.1 = .fail := by
  have e : ext E s m (E.toEnv.code s.pc) = none := by rw [h]; rfl
  have f : step2 E.toEnv (.run s) = .fail := by
    simp only [step2, h]
    rw [if_neg (by decide)]
    rfl
  simp only [step4, h]
  simp only [step3, e, f]
  rfl

/-- A run of Evm4 that does not end in failure is a run of Evm5. -/
theorem runN5_of_runN4 (E : Env3) (xs : Nat → Nat) :
    ∀ (n : Nat) (x : (Res × Nat) × List Nat), (runN4 E n x).1.1 ≠ .fail → runN5 E xs n x = runN4 E n x := by
  intro n
  induction n with
  | zero => intro x _; rfl
  | succ n ih =>
    intro x hx
    obtain ⟨⟨r, m⟩, buf⟩ := x
    cases r with
    | run s =>
      by_cases hc : E.toEnv.code s.pc = 0x3b
      · exfalso
        apply hx
        show (runN4 E n (step4 E ((.run s, m), buf))).1.1 = .fail
        generalize hy : step4 E ((.run s, m), buf) = y
        obtain ⟨⟨ry, my⟩, by'⟩ := y
        have := step4_extsize E s m buf hc
        rw [hy] at this
        simp only at this
        subst this
        rw [runN4_failed]
      · have e : step5 E xs ((.run s, m), buf) = step4 E ((.run s, m), buf) := by
          simp only [step5, hc, if_false]
        show runN5 E xs n (step5 E xs ((.run s, m), buf)) = runN4 E n (step4 E ((.run s, m), buf))
        rw [e]
        exact ih _ hx
    | ret b =>
      show runN5 E xs n ((.ret b, m), buf) = runN4 E n ((.ret b, m), buf)
      exact ih _ hx
    | rev b =>
      show runN5 E xs n ((.rev b, m), buf) = runN4 E n ((.rev b, m), buf)
      exact ih _ hx
    | fail =>
      show runN5 E xs n ((.fail, m), buf) = runN4 E n ((.fail, m), buf)
      exact ih _ hx

theorem reach5_of_reach4 (E : Env3) (xs : Nat → Nat) (x y : (Res × Nat) × List Nat) (h : Reach4 E x y)
    (hy : y.1.1 ≠ .fail) : Reach5 E xs x y := by
  obtain ⟨n, hn⟩ := h
  exact ⟨n, by rw [runN5_of_runN4 E xs n x (by rw [hn]; exact hy), hn]⟩

/-! Runs for any memory size. -/

def Run5 (E : Env3) (xs : Nat → Nat) (a : St) (ba : List Nat) (b : St) (bb : List Nat) : Prop :=
  ∀ m, ∃ m', Reach5 E xs ((.run a, m), ba) ((.run b, m'), bb)

def RunEnd5 (E : Env3) (xs : Nat → Nat) (a : St) (ba : List Nat) (r : Res) : Prop :=
  ∀ m, ∃ m' bb, Reach5 E xs ((.run a, m), ba) ((r, m'), bb)

theorem run5_trans {E : Env3} {xs : Nat → Nat} {a b c : St} {ba bb bc : List Nat} (h1 : Run5 E xs a ba b bb)
    (h2 : Run5 E xs b bb c bc) : Run5 E xs a ba c bc := by
  intro m
  obtain ⟨m1, r1⟩ := h1 m
  obtain ⟨m2, r2⟩ := h2 m1
  exact ⟨m2, reach5_trans r1 r2⟩

theorem run5_end {E : Env3} {xs : Nat → Nat} {a b : St} {ba bb : List Nat} {r : Res} (h1 : Run5 E xs a ba b bb)
    (h2 : RunEnd5 E xs b bb r) : RunEnd5 E xs a ba r := by
  intro m
  obtain ⟨m1, r1⟩ := h1 m
  obtain ⟨m2, bc, r2⟩ := h2 m1
  exact ⟨m2, bc, reach5_trans r1 r2⟩

theorem run5_of_run (E : Env3) (xs : Nat → Nat) {a b : St} {ba bb : List Nat} (h : Run E a ba b bb) :
    Run5 E xs a ba b bb := by
  intro m
  obtain ⟨m', r⟩ := h m
  exact ⟨m', reach5_of_reach4 E xs _ _ r (by simp)⟩

theorem end5_of_end (E : Env3) (xs : Nat → Nat) {a : St} {ba : List Nat} {r : Res} (hr : r ≠ .fail)
    (h : RunEnd E a ba r) : RunEnd5 E xs a ba r := by
  intro m
  obtain ⟨m', bb, h4⟩ := h m
  exact ⟨m', bb, reach5_of_reach4 E xs _ _ h4 hr⟩

/-- EXTCODESIZE. -/
theorem run5_extsize (E : Env3) (xs : Nat → Nat) (pc pc' : Nat) (hpc : pc + 1 = pc') (a : Nat) (st : List Nat)
    (mem : Nat → Nat) (rds : Nat) (buf : List Nat) (h : E.toEnv.code pc = 0x3b) :
    Run5 E xs ⟨pc, a :: st, mem, rds⟩ buf ⟨pc', xs a :: st, mem, rds⟩ buf := by
  subst hpc
  intro m
  refine ⟨m, 1, ?_⟩
  show step5 E xs ((.run ⟨pc, a :: st, mem, rds⟩, m), buf) = _
  simp only [step5, h, if_true]

/-! Halting. -/

/-- A run of Evm5 from the first byte, with empty memory and return data, to the end of the frame. -/
def Ends5 (E : Env3) (xs : Nat → Nat) (r : Res) : Prop :=
  ∃ m' buf', Reach5 E xs ((.run ⟨0, [], fun _ => 0, 0⟩, 0), []) ((r, m'), buf')

/-- A result that ends the frame. -/
def Halted5 (r : Res) : Prop := match r with
  | .run _ => False
  | _ => True

theorem step5_halted (E : Env3) (xs : Nat → Nat) (r : Res) (m : Nat) (buf : List Nat) (h : Halted5 r) :
    step5 E xs ((r, m), buf) = ((r, m), buf) := by
  cases r with
  | run s => exact absurd h id
  | _ => rfl

theorem runN5_halted (E : Env3) (xs : Nat → Nat) (r : Res) (m : Nat) (buf : List Nat) (h : Halted5 r) :
    ∀ n, runN5 E xs n ((r, m), buf) = ((r, m), buf)
  | 0 => rfl
  | n + 1 => by
    show runN5 E xs n (step5 E xs ((r, m), buf)) = _
    rw [step5_halted E xs r m buf h]
    exact runN5_halted E xs r m buf h n

/-- Evm5 is deterministic: a frame ends in at most one result. -/
theorem ends5_unique (E : Env3) (xs : Nat → Nat) (r1 r2 : Res) (h1 : Ends5 E xs r1) (h2 : Ends5 E xs r2)
    (e1 : Halted5 r1) (e2 : Halted5 r2) : r1 = r2 := by
  obtain ⟨m1, b1, n1, f1⟩ := h1
  obtain ⟨m2, b2, n2, f2⟩ := h2
  rcases Nat.le_total n1 n2 with h | h
  · obtain ⟨k, rfl⟩ := Nat.exists_eq_add_of_le h
    rw [runN5_add, f1, runN5_halted E xs r1 m1 b1 e1] at f2
    exact congrArg (fun x => x.1.1) f2
  · obtain ⟨k, rfl⟩ := Nat.exists_eq_add_of_le h
    rw [runN5_add, f2, runN5_halted E xs r2 m2 b2 e2] at f1
    exact (congrArg (fun x => x.1.1) f1).symm

theorem ends5_of (E : Env3) (xs : Nat → Nat) (r : Res) (h : RunEnd5 E xs ⟨0, [], fun _ => 0, 0⟩ [] r) :
    Ends5 E xs r := h 0

end MLDSA.KS.Evm5
