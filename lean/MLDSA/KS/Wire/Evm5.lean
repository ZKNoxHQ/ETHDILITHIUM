/- SPDX-License-Identifier: MIT
   Evm4 with KECCAK256 (opcode 0x20), for `verify` of the wire front end, which hashes the expanded key
   before it calls the verifier.

   Extension (documented): a frame of this model is a frame of Evm4 and a function `keccak` from the
   bytes of memory to a word, the hash of the EVM (Keccak-256 of the bytes, big-endian). KECCAK256 pops
   the offset and the size, reads the memory, pushes the word and grows the memory size as an access of
   that many bytes. Every other instruction runs as in Evm4. Evm4 fails on 0x20 (it is no instruction
   of Evm2 or Evm3), so a run of Evm4 that does not fail is a run of this model (`lift5`), and the path
   theorems of Evm4 (`Run`, `RunEnd`) carry over (`run5_of_run`, `end5_of_end`).

   Gas is not modelled, as in Evm2. -/
import MLDSA.KS.Evm4

namespace MLDSA.KS.Wire
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4

/-- A frame with the hash function of the EVM. -/
structure Env5 where
  E : Env3
  keccak : List Nat → Nat

def step5 (X : Env5) : (Res × Nat) × List Nat → (Res × Nat) × List Nat
  | ((.run s, m), buf) =>
    if X.E.toEnv.code s.pc = 0x20 then
      match s.stack with
      | a :: n :: st => ((.run ⟨s.pc + 1, X.keccak (readMem s.mem a n) :: st, s.mem, s.rds⟩, grow m a n), buf)
      | _ => ((.fail, m), buf)
    else step4 X.E ((.run s, m), buf)
  | x => x

def runN5 (X : Env5) : Nat → (Res × Nat) × List Nat → (Res × Nat) × List Nat
  | 0, r => r
  | n + 1, r => runN5 X n (step5 X r)

theorem runN5_add (X : Env5) (a b : Nat) (r : (Res × Nat) × List Nat) :
    runN5 X (a + b) r = runN5 X b (runN5 X a r) := by
  induction a generalizing r with
  | zero => simp [runN5]
  | succ a ih => rw [Nat.add_right_comm, runN5, runN5, ih]

def Reach5 (X : Env5) (r r' : (Res × Nat) × List Nat) : Prop := ∃ n, runN5 X n r = r'

theorem reach5_trans {X : Env5} {r1 r2 r3 : (Res × Nat) × List Nat} (h1 : Reach5 X r1 r2) (h2 : Reach5 X r2 r3) :
    Reach5 X r1 r3 := by
  obtain ⟨a, ha⟩ := h1; obtain ⟨b, hb⟩ := h2
  exact ⟨a + b, by rw [runN5_add, ha, hb]⟩

/-- Evm4 fails on KECCAK256. -/
theorem step4_keccak_fail (E : Env3) (s : St) (m : Nat) (buf : List Nat) (h : E.toEnv.code s.pc = 0x20) :
    (step4 E ((.run s, m), buf)).1.1 = .fail := by
  simp only [step4, h]
  simp only [step3, ext, h]
  simp only [step2, h]
  rfl

theorem runN4_fail2 (E : Env3) (n : Nat) (m : Nat) (buf : List Nat) :
    runN4 E n ((.fail, m), buf) = ((.fail, m), buf) := by
  induction n with
  | zero => rfl
  | succ n ih => exact ih

theorem runN4_fail_of (E : Env3) (n : Nat) (r : (Res × Nat) × List Nat) (h : r.1.1 = .fail) :
    (runN4 E n r).1.1 = .fail := by
  obtain ⟨⟨r0, m⟩, buf⟩ := r
  simp only at h
  subst h
  rw [runN4_fail2]

/-- A run of Evm4 that does not fail is a run of this model. -/
theorem lift5 (X : Env5) : ∀ (n : Nat) (a b : (Res × Nat) × List Nat), runN4 X.E n a = b → b.1.1 ≠ .fail →
    runN5 X n a = b := by
  intro n
  induction n with
  | zero => intro a b h _; exact h
  | succ n ih =>
    intro a b h hb
    obtain ⟨⟨r0, m⟩, buf⟩ := a
    cases r0 with
    | run s =>
      by_cases hk : X.E.toEnv.code s.pc = 0x20
      · exfalso
        apply hb
        rw [← h, runN4]
        exact runN4_fail_of _ _ _ (step4_keccak_fail X.E s m buf hk)
      · have e : step5 X ((.run s, m), buf) = step4 X.E ((.run s, m), buf) := by
          simp only [step5, if_neg hk]
        rw [runN5, e]
        exact ih _ _ h hb
    | ret o => exact ih _ _ h hb
    | rev o => exact ih _ _ h hb
    | fail => exact ih _ _ h hb

/-- Runs between machine states for any memory size, as `Evm4.Run` and `Evm4.RunEnd`. -/
def Run5 (X : Env5) (a : St) (ba : List Nat) (b : St) (bb : List Nat) : Prop :=
  ∀ m, ∃ m', Reach5 X ((.run a, m), ba) ((.run b, m'), bb)

def RunEnd5 (X : Env5) (a : St) (ba : List Nat) (r : Res) : Prop :=
  ∀ m, ∃ m' bb, Reach5 X ((.run a, m), ba) ((r, m'), bb)

theorem run5_of_run {X : Env5} {a b : St} {ba bb : List Nat} (h : Run X.E a ba b bb) : Run5 X a ba b bb := by
  intro m
  obtain ⟨m', n, hn⟩ := h m
  exact ⟨m', n, lift5 X n _ _ hn (by simp)⟩

theorem end5_of_end {X : Env5} {a : St} {ba : List Nat} {r : Res} (hr : r ≠ .fail) (h : RunEnd X.E a ba r) :
    RunEnd5 X a ba r := by
  intro m
  obtain ⟨m', bb, n, hn⟩ := h m
  exact ⟨m', bb, n, lift5 X n _ _ hn (by simpa using hr)⟩

theorem run5_trans {X : Env5} {a b c : St} {ba bb bc : List Nat} (h1 : Run5 X a ba b bb) (h2 : Run5 X b bb c bc) :
    Run5 X a ba c bc := by
  intro m
  obtain ⟨m1, r1⟩ := h1 m
  obtain ⟨m2, r2⟩ := h2 m1
  exact ⟨m2, reach5_trans r1 r2⟩

theorem run5_end {X : Env5} {a b : St} {ba bb : List Nat} {r : Res} (h1 : Run5 X a ba b bb)
    (h2 : RunEnd5 X b bb r) : RunEnd5 X a ba r := by
  intro m
  obtain ⟨m1, r1⟩ := h1 m
  obtain ⟨m2, bc, r2⟩ := h2 m1
  exact ⟨m2, bc, reach5_trans r1 r2⟩

/-- KECCAK256: the hash of the memory bytes [a, a + n). -/
theorem run5_keccak (X : Env5) (pc pc' : Nat) (hpc : pc + 1 = pc') (a n : Nat) (st : List Nat) (mem : Nat → Nat)
    (rds : Nat) (buf : List Nat) (h : X.E.toEnv.code pc = 0x20) :
    Run5 X ⟨pc, a :: n :: st, mem, rds⟩ buf ⟨pc', X.keccak (readMem mem a n) :: st, mem, rds⟩ buf := by
  subst hpc
  intro m
  exact ⟨grow m a n, 1, by simp only [runN5, step5, h, if_true]⟩

end MLDSA.KS.Wire
