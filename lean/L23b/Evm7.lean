/- SPDX-License-Identifier: MIT
   L23b: DELEGATECALL (0xf4) on top of L5f's Evm5, for the EIP-1167 minimal proxy of HegotaDevnet's
   `ZKNOX_mldsa65p_slab_7913` (per-key instance in front of DFQ65G3).

   `step7 E xs D`: DELEGATECALL pops gas, address a, input offset/size, output offset/size; the oracle `D a J`
   answers the delegated call of code a on input J **in the context of the calling frame** (its address, storage,
   CALLVALUE; the world model gives it in `L23b/World7.lean`): `some out` (the callee returned out) pushes 1, copies
   the first bytes of out to the output area and makes out the return data; `none` (the callee reverted, failed, or
   did not stop) pushes 0 and empties the return data. Every other instruction runs as in Evm5 (`step7_other`).
   As for STATICCALL in Evm4, the data of a revert is not kept (the model's calls answer RETURN only).

   `runN7_of_runN5`: a run of Evm5 that does not fail is a run of Evm7 (Evm5 fails on 0xf4). -/
import L5f.Evm5
set_option autoImplicit false
set_option relaxedAutoImplicit false
set_option linter.deprecated false

namespace L23b
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Evm5

/-- One instruction: DELEGATECALL answered by D; any other instruction as in Evm5. -/
def step7 (E : Env3) (xs : Nat → Nat) (D : Nat → List Nat → Option (List Nat)) :
    (Res × Nat) × List Nat → (Res × Nat) × List Nat
  | ((.run s, m), buf) =>
    if E.toEnv.code s.pc = 0xf4 then
      match s.stack with
      | _ :: a :: ao :: an :: ro :: rn :: st =>
        match D a (readMem s.mem ao an) with
        | some out => ((.run ⟨s.pc + 1, 1 :: st, writeMem s.mem ro (out.take rn), out.length⟩,
            grow (grow m ao an) ro rn), out)
        | none => ((.run ⟨s.pc + 1, 0 :: st, s.mem, 0⟩, grow (grow m ao an) ro rn), [])
      | _ => ((.fail, m), buf)
    else step5 E xs ((.run s, m), buf)
  | x => x

def runN7 (E : Env3) (xs : Nat → Nat) (D : Nat → List Nat → Option (List Nat)) :
    Nat → (Res × Nat) × List Nat → (Res × Nat) × List Nat
  | 0, r => r
  | n + 1, r => runN7 E xs D n (step7 E xs D r)

theorem runN7_add (E : Env3) (xs : Nat → Nat) (D : Nat → List Nat → Option (List Nat)) (a b : Nat)
    (r : (Res × Nat) × List Nat) : runN7 E xs D (a + b) r = runN7 E xs D b (runN7 E xs D a r) := by
  induction a generalizing r with
  | zero => simp [runN7]
  | succ a ih => rw [Nat.add_right_comm, runN7, runN7, ih]

def Reach7 (E : Env3) (xs : Nat → Nat) (D : Nat → List Nat → Option (List Nat)) (r r' : (Res × Nat) × List Nat) :
    Prop := ∃ n, runN7 E xs D n r = r'

theorem reach7_trans {E : Env3} {xs : Nat → Nat} {D : Nat → List Nat → Option (List Nat)}
    {r1 r2 r3 : (Res × Nat) × List Nat} (h1 : Reach7 E xs D r1 r2) (h2 : Reach7 E xs D r2 r3) :
    Reach7 E xs D r1 r3 := by
  obtain ⟨a, ha⟩ := h1; obtain ⟨b, hb⟩ := h2
  exact ⟨a + b, by rw [runN7_add, ha, hb]⟩

theorem reach7_step {E : Env3} {xs : Nat → Nat} {D : Nat → List Nat → Option (List Nat)}
    {r r' : (Res × Nat) × List Nat} (h : step7 E xs D r = r') : Reach7 E xs D r r' := ⟨1, h⟩

theorem runN7_halted (E : Env3) (xs : Nat → Nat) (D : Nat → List Nat → Option (List Nat)) (r : Res) (m : Nat)
    (buf : List Nat) (hr : ∀ s, r ≠ .run s) : ∀ n, runN7 E xs D n ((r, m), buf) = ((r, m), buf) := by
  intro n
  induction n with
  | zero => rfl
  | succ n ih =>
    cases r with
    | run s => exact absurd rfl (hr s)
    | ret B => exact ih
    | rev B => exact ih
    | fail => exact ih

/-- **A frame of Evm7 ends at most once**: two halted states reached from the same state are equal. -/
theorem reach7_halted_unique (E : Env3) (xs : Nat → Nat) (D : Nat → List Nat → Option (List Nat))
    (x : (Res × Nat) × List Nat) (r1 r2 : Res) (m1 m2 : Nat) (b1 b2 : List Nat)
    (h1r : ∀ s, r1 ≠ .run s) (h2r : ∀ s, r2 ≠ .run s)
    (h1 : Reach7 E xs D x ((r1, m1), b1)) (h2 : Reach7 E xs D x ((r2, m2), b2)) :
    ((r1, m1), b1) = ((r2, m2), b2) := by
  obtain ⟨n1, e1⟩ := h1
  obtain ⟨n2, e2⟩ := h2
  rcases Nat.le_total n1 n2 with h | h
  · obtain ⟨k, rfl⟩ := Nat.exists_eq_add_of_le h
    rw [runN7_add, e1, runN7_halted E xs D r1 m1 b1 h1r] at e2
    exact e2
  · obtain ⟨k, rfl⟩ := Nat.exists_eq_add_of_le h
    rw [runN7_add, e2, runN7_halted E xs D r2 m2 b2 h2r] at e1
    exact e1.symm

/-! Evm5 inside Evm7. -/

theorem step7_other (E : Env3) (xs : Nat → Nat) (D : Nat → List Nat → Option (List Nat)) (s : St) (m : Nat)
    (buf : List Nat) (h : E.toEnv.code s.pc ≠ 0xf4) : step7 E xs D ((.run s, m), buf) = step5 E xs ((.run s, m), buf) := by
  simp only [step7, if_neg h]

/-- DELEGATECALL fails in Evm5. -/
theorem step5_delegate (E : Env3) (xs : Nat → Nat) (s : St) (m : Nat) (buf : List Nat) (h : E.toEnv.code s.pc = 0xf4) :
    (step5 E xs ((.run s, m), buf)).1.1 = .fail := by
  have e : ext E s m (E.toEnv.code s.pc) = none := by rw [h]; rfl
  have f : step2 E.toEnv (.run s) = .fail := by
    simp only [step2, h]
    rw [if_neg (by decide)]
    rfl
  simp only [step5, h, step4]
  simp only [step3, e, f]
  rfl

theorem runN5_failed (E : Env3) (xs : Nat → Nat) : ∀ (n m : Nat) (buf : List Nat),
    runN5 E xs n ((.fail, m), buf) = ((.fail, m), buf)
  | 0, _, _ => rfl
  | n + 1, m, buf => runN5_failed E xs n m buf

/-- A run of Evm5 that does not end in failure is a run of Evm7, for every D. -/
theorem runN7_of_runN5 (E : Env3) (xs : Nat → Nat) (D : Nat → List Nat → Option (List Nat)) :
    ∀ (n : Nat) (x : (Res × Nat) × List Nat), (runN5 E xs n x).1.1 ≠ .fail → runN7 E xs D n x = runN5 E xs n x := by
  intro n
  induction n with
  | zero => intro x _; rfl
  | succ n ih =>
    intro x hx
    obtain ⟨⟨r, m⟩, buf⟩ := x
    cases r with
    | run s =>
      by_cases hc : E.toEnv.code s.pc = 0xf4
      · exfalso
        apply hx
        show (runN5 E xs n (step5 E xs ((.run s, m), buf))).1.1 = .fail
        generalize hy : step5 E xs ((.run s, m), buf) = y
        obtain ⟨⟨ry, my⟩, by'⟩ := y
        have := step5_delegate E xs s m buf hc
        rw [hy] at this
        simp only at this
        subst this
        rw [runN5_failed]
      · show runN7 E xs D n (step7 E xs D ((.run s, m), buf)) = runN5 E xs n (step5 E xs ((.run s, m), buf))
        rw [step7_other E xs D s m buf hc]
        exact ih _ hx
    | ret b => exact ih _ hx
    | rev b => exact ih _ hx
    | fail => exact ih _ hx

theorem reach7_of_reach5 (E : Env3) (xs : Nat → Nat) (D : Nat → List Nat → Option (List Nat))
    (x y : (Res × Nat) × List Nat) (h : Reach5 E xs x y) (hy : y.1.1 ≠ .fail) : Reach7 E xs D x y := by
  obtain ⟨n, hn⟩ := h
  exact ⟨n, by rw [runN7_of_runN5 E xs D n x (by rw [hn]; exact hy), hn]⟩

end L23b
