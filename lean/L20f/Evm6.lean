/- SPDX-License-Identifier: MIT
   L20f: the frame model of ZKNOX_ethdilithium, L5f's Evm5 (Evm4 with EXTCODESIZE, the model of L15's world
   frames) with KECCAK256 (opcode 0x20) and CREATE (0xf0).

   Extension (documented, existing statements unchanged): a frame of this model (`Env6`) is a frame of Evm4
   (`E : Env3`, whose `extcode` answers EXTCODECOPY), the code sizes `xs` (EXTCODESIZE), the hash `keccak` of the
   EVM (KECCAK256 of the memory bytes, as in Wire.Evm5) and the creations `create v I` (CREATE with value v and
   init code I: `some (a, c)` when the creation succeeds at address a and installs the code c, `none` when it
   fails; as `Deploy.Ctx.create`). KECCAK256 pops the offset and the size, pushes the hash and grows the memory
   as an access of that many bytes; CREATE pops the value, the offset and the size, pushes a (0 on failure),
   grows the memory, and empties the return data (the contract never reads the return data after a CREATE; on a
   failed CREATE the EVM would hold the revert output there, which this model does not record). Every other
   instruction runs as in L5f's Evm5, whose frames fail on 0x20 and 0xf0.

   `runN6_of_runN5`, `run6_of_run`, `end6_of_end`: a run of Evm4 (or of Evm5) that does not fail is a run of
   this model, for every `keccak` and `create`; `run6_extsize`, `run6_keccak`, `run6_create`: the three
   instructions. Gas is not modelled, as in Evm2. -/
import L5f.Evm5
set_option autoImplicit false

namespace L20f
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4

/-- A frame of the model: a frame of Evm4, the code sizes, the hash and the creations of the world. -/
structure Env6 where
  E : Env3
  xs : Nat → Nat
  keccak : List Nat → Nat
  create : Nat → List Nat → Option (Nat × List Nat)

/-- The address that a CREATE pushes. -/
def created (o : Option (Nat × List Nat)) : Nat :=
  match o with
  | some (a, _) => a
  | none => 0

def step6 (X : Env6) : (Res × Nat) × List Nat → (Res × Nat) × List Nat
  | ((.run s, m), buf) =>
    if X.E.toEnv.code s.pc = 0x20 then
      match s.stack with
      | a :: n :: st => ((.run ⟨s.pc + 1, X.keccak (readMem s.mem a n) :: st, s.mem, s.rds⟩, grow m a n), buf)
      | _ => ((.fail, m), buf)
    else if X.E.toEnv.code s.pc = 0xf0 then
      match s.stack with
      | v :: a :: n :: st =>
        ((.run ⟨s.pc + 1, created (X.create v (readMem s.mem a n)) :: st, s.mem, s.rds⟩, grow m a n), [])
      | _ => ((.fail, m), buf)
    else MLDSA.KS.Evm5.step5 X.E X.xs ((.run s, m), buf)
  | x => x

def runN6 (X : Env6) : Nat → (Res × Nat) × List Nat → (Res × Nat) × List Nat
  | 0, r => r
  | n + 1, r => runN6 X n (step6 X r)

theorem runN6_add (X : Env6) (a b : Nat) (r : (Res × Nat) × List Nat) :
    runN6 X (a + b) r = runN6 X b (runN6 X a r) := by
  induction a generalizing r with
  | zero => simp [runN6]
  | succ a ih => rw [Nat.add_right_comm, runN6, runN6, ih]

def Reach6 (X : Env6) (r r' : (Res × Nat) × List Nat) : Prop := ∃ n, runN6 X n r = r'

theorem reach6_trans {X : Env6} {r1 r2 r3 : (Res × Nat) × List Nat} (h1 : Reach6 X r1 r2) (h2 : Reach6 X r2 r3) :
    Reach6 X r1 r3 := by
  obtain ⟨a, ha⟩ := h1; obtain ⟨b, hb⟩ := h2
  exact ⟨a + b, by rw [runN6_add, ha, hb]⟩

/-! Evm5 inside this model. -/

/-- Evm5 fails on an opcode that neither Evm2, Evm3, Evm4 nor EXTCODESIZE knows. -/
theorem step5_unknown_fail (E : Env3) (xs : Nat → Nat) (s : St) (m : Nat) (buf : List Nat) (o : Nat)
    (h : E.toEnv.code s.pc = o) (h3b : o ≠ 0x3b) (h3e : o ≠ 0x3e) (h53 : o ≠ 0x53)
    (hx : ext E s m o = none) (h2 : step2 E.toEnv (.run s) = .fail) :
    (MLDSA.KS.Evm5.step5 E xs ((.run s, m), buf)).1.1 = .fail := by
  have e5 : MLDSA.KS.Evm5.step5 E xs ((.run s, m), buf) = step4 E ((.run s, m), buf) := by
    simp only [MLDSA.KS.Evm5.step5, h, if_neg h3b]
  rw [e5]
  simp only [step4, h, if_neg h3e, if_neg h53]
  simp only [step3]
  rw [h, hx, h2]

theorem step5_keccak_fail (E : Env3) (xs : Nat → Nat) (s : St) (m : Nat) (buf : List Nat)
    (h : E.toEnv.code s.pc = 0x20) : (MLDSA.KS.Evm5.step5 E xs ((.run s, m), buf)).1.1 = .fail :=
  step5_unknown_fail E xs s m buf 0x20 h (by decide) (by decide) (by decide) (by rfl)
    (by simp only [step2, h]; rw [if_neg (by decide)]; rfl)

theorem step5_create_fail (E : Env3) (xs : Nat → Nat) (s : St) (m : Nat) (buf : List Nat)
    (h : E.toEnv.code s.pc = 0xf0) : (MLDSA.KS.Evm5.step5 E xs ((.run s, m), buf)).1.1 = .fail :=
  step5_unknown_fail E xs s m buf 0xf0 h (by decide) (by decide) (by decide) (by rfl)
    (by simp only [step2, h]; rw [if_neg (by decide)]; rfl)

theorem runN5_failed (E : Env3) (xs : Nat → Nat) : ∀ (n m : Nat) (buf : List Nat),
    MLDSA.KS.Evm5.runN5 E xs n ((.fail, m), buf) = ((.fail, m), buf)
  | 0, _, _ => rfl
  | n + 1, m, buf => runN5_failed E xs n m buf

/-- A run of Evm5 that does not end in failure is a run of this model. -/
theorem runN6_of_runN5 (X : Env6) :
    ∀ (n : Nat) (x : (Res × Nat) × List Nat), (MLDSA.KS.Evm5.runN5 X.E X.xs n x).1.1 ≠ .fail →
      runN6 X n x = MLDSA.KS.Evm5.runN5 X.E X.xs n x := by
  intro n
  induction n with
  | zero => intro x _; rfl
  | succ n ih =>
    intro x hx
    obtain ⟨⟨r, m⟩, buf⟩ := x
    cases r with
    | run s =>
      have hfail : ∀ (o : Nat), X.E.toEnv.code s.pc = o →
          (MLDSA.KS.Evm5.step5 X.E X.xs ((.run s, m), buf)).1.1 = .fail → False := by
        intro o _ hf
        apply hx
        show (MLDSA.KS.Evm5.runN5 X.E X.xs n (MLDSA.KS.Evm5.step5 X.E X.xs ((.run s, m), buf))).1.1 = .fail
        generalize hy : MLDSA.KS.Evm5.step5 X.E X.xs ((.run s, m), buf) = y
        obtain ⟨⟨ry, my⟩, by'⟩ := y
        rw [hy] at hf
        simp only at hf
        subst hf
        rw [runN5_failed]
      by_cases hk : X.E.toEnv.code s.pc = 0x20
      · exact absurd (step5_keccak_fail X.E X.xs s m buf hk) (hfail _ hk)
      · by_cases hc : X.E.toEnv.code s.pc = 0xf0
        · exact absurd (step5_create_fail X.E X.xs s m buf hc) (hfail _ hc)
        · have e : step6 X ((.run s, m), buf) = MLDSA.KS.Evm5.step5 X.E X.xs ((.run s, m), buf) := by
            simp only [step6, if_neg hk, if_neg hc]
          show runN6 X n (step6 X ((.run s, m), buf)) =
            MLDSA.KS.Evm5.runN5 X.E X.xs n (MLDSA.KS.Evm5.step5 X.E X.xs ((.run s, m), buf))
          rw [e]
          exact ih _ hx
    | ret b => exact ih _ hx
    | rev b => exact ih _ hx
    | fail => exact ih _ hx

theorem reach6_of_reach5 (X : Env6) (x y : (Res × Nat) × List Nat) (h : MLDSA.KS.Evm5.Reach5 X.E X.xs x y)
    (hy : y.1.1 ≠ .fail) : Reach6 X x y := by
  obtain ⟨n, hn⟩ := h
  exact ⟨n, by rw [runN6_of_runN5 X n x (by rw [hn]; exact hy), hn]⟩

theorem reach6_of_reach4 (X : Env6) (x y : (Res × Nat) × List Nat) (h : Reach4 X.E x y)
    (hy : y.1.1 ≠ .fail) : Reach6 X x y :=
  reach6_of_reach5 X x y (MLDSA.KS.Evm5.reach5_of_reach4 X.E X.xs x y h hy) hy

/-! Runs for any memory size. -/

def Run6 (X : Env6) (a : St) (ba : List Nat) (b : St) (bb : List Nat) : Prop :=
  ∀ m, ∃ m', Reach6 X ((.run a, m), ba) ((.run b, m'), bb)

def RunEnd6 (X : Env6) (a : St) (ba : List Nat) (r : Res) : Prop :=
  ∀ m, ∃ m' bb, Reach6 X ((.run a, m), ba) ((r, m'), bb)

theorem run6_trans {X : Env6} {a b c : St} {ba bb bc : List Nat} (h1 : Run6 X a ba b bb) (h2 : Run6 X b bb c bc) :
    Run6 X a ba c bc := by
  intro m
  obtain ⟨m1, r1⟩ := h1 m
  obtain ⟨m2, r2⟩ := h2 m1
  exact ⟨m2, reach6_trans r1 r2⟩

theorem run6_end {X : Env6} {a b : St} {ba bb : List Nat} {r : Res} (h1 : Run6 X a ba b bb)
    (h2 : RunEnd6 X b bb r) : RunEnd6 X a ba r := by
  intro m
  obtain ⟨m1, r1⟩ := h1 m
  obtain ⟨m2, bc, r2⟩ := h2 m1
  exact ⟨m2, bc, reach6_trans r1 r2⟩

theorem run6_of_run (X : Env6) {a b : St} {ba bb : List Nat} (h : Run X.E a ba b bb) : Run6 X a ba b bb := by
  intro m
  obtain ⟨m', r⟩ := h m
  exact ⟨m', reach6_of_reach4 X _ _ r (by simp)⟩

theorem end6_of_end (X : Env6) {a : St} {ba : List Nat} {r : Res} (hr : r ≠ .fail) (h : RunEnd X.E a ba r) :
    RunEnd6 X a ba r := by
  intro m
  obtain ⟨m', bb, h4⟩ := h m
  exact ⟨m', bb, reach6_of_reach4 X _ _ h4 hr⟩

/-! The three instructions. -/

theorem run6_extsize (X : Env6) (pc pc' : Nat) (hpc : pc + 1 = pc') (a : Nat) (st : List Nat) (mem : Nat → Nat)
    (rds : Nat) (buf : List Nat) (h : X.E.toEnv.code pc = 0x3b) :
    Run6 X ⟨pc, a :: st, mem, rds⟩ buf ⟨pc', X.xs a :: st, mem, rds⟩ buf := by
  subst hpc
  intro m
  refine ⟨m, 1, ?_⟩
  have h20 : X.E.toEnv.code pc ≠ 0x20 := by rw [h]; decide
  have hf0 : X.E.toEnv.code pc ≠ 0xf0 := by rw [h]; decide
  show step6 X ((.run ⟨pc, a :: st, mem, rds⟩, m), buf) = _
  simp only [step6, MLDSA.KS.Evm5.step5, h]
  rfl

theorem run6_keccak (X : Env6) (pc pc' : Nat) (hpc : pc + 1 = pc') (a n : Nat) (st : List Nat) (mem : Nat → Nat)
    (rds : Nat) (buf : List Nat) (h : X.E.toEnv.code pc = 0x20) :
    Run6 X ⟨pc, a :: n :: st, mem, rds⟩ buf ⟨pc', X.keccak (readMem mem a n) :: st, mem, rds⟩ buf := by
  subst hpc
  intro m
  exact ⟨grow m a n, 1, by simp only [runN6, step6, h, if_true]⟩

theorem run6_create (X : Env6) (pc pc' : Nat) (hpc : pc + 1 = pc') (v a n : Nat) (st : List Nat) (mem : Nat → Nat)
    (rds : Nat) (buf : List Nat) (h : X.E.toEnv.code pc = 0xf0) :
    Run6 X ⟨pc, v :: a :: n :: st, mem, rds⟩ buf ⟨pc', created (X.create v (readMem mem a n)) :: st, mem, rds⟩ [] := by
  subst hpc
  intro m
  refine ⟨grow m a n, 1, ?_⟩
  simp only [runN6, step6, h]
  rfl

end L20f
