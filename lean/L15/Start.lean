/- SPDX-License-Identifier: MIT
   L15: a run never executes the bytes inside PUSH data.

   `Reachable code p t`: walking the instructions of `code` from p (each instruction is `opLen` bytes long:
   PUSHn and its n bytes of data) reaches t. `Start code t`: t is the start of an instruction
   (`Reachable code 0 t`). The EVM's JUMPDEST analysis `isJD` only accepts starts (`isJD_start`).

   `step5_start`: in a frame whose jump destinations are starts, one instruction of Evm5 (L5f) leads from
   a start to a start. (DUPN, SWAPN and EXCHANGE of EIP-8024 skip one immediate byte, which is never a
   PUSH opcode when the instruction succeeds.)

   `runN5_eq_runN4`: if no start of the code holds EXTCODESIZE (0x3b), a run of Evm5 from the start of
   the frame is a run of Evm4. The headline theorems of DFQ65X2/G2/G3 are stated in Evm4, and the world
   model runs Evm5; this lemma moves between them for their runtimes (`L15/NoExt.lean`). -/
import L15.Sem
import MLDSA.KS.Deploy.Model
set_option autoImplicit false
set_option relaxedAutoImplicit false
set_option linter.deprecated false

namespace L15
open MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Evm5
open MLDSA.KS.Deploy (opLen walk isJD)

/-- Walking the instructions from p reaches t. -/
inductive Reachable (code : Nat → Nat) (p : Nat) : Nat → Prop
  | refl : Reachable code p p
  | step (q : Nat) : Reachable code p q → Reachable code p (q + opLen (code q))

/-- t is the start of an instruction. -/
def Start (code : Nat → Nat) (t : Nat) : Prop := Reachable code 0 t

theorem reachable_trans (code : Nat → Nat) (p q t : Nat) (h1 : Reachable code p q) (h2 : Reachable code q t) :
    Reachable code p t := by
  induction h2 with
  | refl => exact h1
  | step r _ ih => exact .step r ih

theorem reachable_one (code : Nat → Nat) (p : Nat) : Reachable code p (p + opLen (code p)) := .step p .refl

theorem walk_reachable (code : Nat → Nat) : ∀ f p t, walk code f p t = true → Reachable code p t := by
  intro f
  induction f with
  | zero => intro p t h; cases h
  | succ f ih =>
    intro p t h
    simp only [walk] at h
    by_cases h1 : p = t
    · subst h1; exact .refl
    · rw [if_neg h1] at h
      by_cases h2 : t < p
      · rw [if_pos h2] at h; cases h
      · rw [if_neg h2] at h
        exact reachable_trans code _ _ _ (reachable_one code p) (ih _ t h)

theorem isJD_start (code : Nat → Nat) (d : Nat) (h : isJD code d = true) : Start code d := by
  unfold isJD at h
  simp only [Bool.and_eq_true] at h
  exact walk_reachable code _ 0 d h.1

theorem opLen_one (o : Nat) (h : ¬(0x60 ≤ o ∧ o ≤ 0x7f)) : opLen o = 1 := by
  unfold opLen; rw [if_neg h]

/-! Where one instruction leads. -/

/-- The pc after one instruction: the next instruction, a jump destination, or the instruction after the
    immediate of DUPN/SWAPN/EXCHANGE. -/
def NextPc (E : Env3) (s : St) (pc' : Nat) : Prop :=
  pc' = s.pc + opLen (E.toEnv.code s.pc) ∨ E.toEnv.jd pc' = true ∨
    (s.pc + 2 = pc' ∧ (E.toEnv.code s.pc = 0xe6 ∨ E.toEnv.code s.pc = 0xe7 ∨ E.toEnv.code s.pc = 0xe8) ∧
      (E.toEnv.code (s.pc + 1) ≤ 90 ∨ 128 ≤ E.toEnv.code (s.pc + 1)))

set_option hygiene false in
/-- Closes a case of `ext` (h : <case> = some (.run s', m')). -/
local macro "pcfin" : tactic => `(tactic| (
  (try split at h) <;> (try split at h) <;> simp at h <;> (try (obtain ⟨rfl, -⟩ := h)) <;>
  first
    | (left; simp [hx]; done)
    | (left; rfl)
    | (right
       simp only [singleOK, pairOK] at *
       refine ⟨?_, ?_, ?_⟩ <;> first | trivial | rfl | omega)))

theorem ext_pc (E : Env3) (s s' : St) (m m' : Nat) (hx : opLen (E.toEnv.code s.pc) = 1)
    (h : ext E s m (E.toEnv.code s.pc) = some (.run s', m')) :
    s'.pc = s.pc + opLen (E.toEnv.code s.pc) ∨
      (s.pc + 2 = s'.pc ∧ (E.toEnv.code s.pc = 0xe6 ∨ E.toEnv.code s.pc = 0xe7 ∨ E.toEnv.code s.pc = 0xe8) ∧
        (E.toEnv.code (s.pc + 1) ≤ 90 ∨ 128 ≤ E.toEnv.code (s.pc + 1))) := by
  generalize ho : E.toEnv.code s.pc = o at h hx ⊢
  unfold ext at h
  by_cases h0 : o = 0x59
  · rw [if_pos h0] at h; pcfin
  rw [if_neg h0] at h
  by_cases h1 : o = 0x36
  · rw [if_pos h1] at h; pcfin
  rw [if_neg h1] at h
  by_cases h2 : o = 0x30
  · rw [if_pos h2] at h; pcfin
  rw [if_neg h2] at h
  by_cases h3 : o = 0x14
  · rw [if_pos h3] at h; pcfin
  rw [if_neg h3] at h
  by_cases h4 : o = 0x10
  · rw [if_pos h4] at h; pcfin
  rw [if_neg h4] at h
  by_cases h5 : o = 0x11
  · rw [if_pos h5] at h; pcfin
  rw [if_neg h5] at h
  by_cases h6 : o = 0x19
  · rw [if_pos h6] at h; pcfin
  rw [if_neg h6] at h
  by_cases h7 : o = 0x1a
  · rw [if_pos h7] at h; pcfin
  rw [if_neg h7] at h
  by_cases h8 : o = 0x04
  · rw [if_pos h8] at h; pcfin
  rw [if_neg h8] at h
  by_cases h9 : o = 0x37
  · rw [if_pos h9] at h; pcfin
  rw [if_neg h9] at h
  by_cases h10 : o = 0x34
  · rw [if_pos h10] at h; pcfin
  rw [if_neg h10] at h
  by_cases h11 : o = 0x12
  · rw [if_pos h11] at h; pcfin
  rw [if_neg h11] at h
  by_cases h12 : o = 0x3f
  · rw [if_pos h12] at h; pcfin
  rw [if_neg h12] at h
  by_cases h13 : o = 0x54
  · rw [if_pos h13] at h; pcfin
  rw [if_neg h13] at h
  by_cases h14 : o = 0x3c
  · rw [if_pos h14] at h; pcfin
  rw [if_neg h14] at h
  by_cases h15 : o = 0xe6
  · rw [if_pos h15] at h; pcfin
  rw [if_neg h15] at h
  by_cases h16 : o = 0xe7
  · rw [if_pos h16] at h; pcfin
  rw [if_neg h16] at h
  by_cases h17 : o = 0xe8
  · rw [if_pos h17] at h; pcfin
  rw [if_neg h17] at h
  cases h

theorem ctl_pc (E : Env) (s s' : St) (b : Nat) (h : ctl E s b = .run s') : s'.pc = s.pc + 1 ∨ E.jd s'.pc = true := by
  unfold ctl at h
  repeat' split at h
  all_goals first
    | (cases h; done)
    | (injection h with h; subst h; left; rfl)
    | (injection h with h; subst h; right; assumption)
    | skip

theorem step2_pc (E : Env) (s s' : St) (h : step2 E (.run s) = .run s') :
    s'.pc = s.pc + opLen (E.code s.pc) ∨ E.jd s'.pc = true := by
  unfold step2 at h
  simp only at h
  split at h
  · rename_i hp
    injection h with h
    subst h
    left
    show s.pc + 1 + (E.code s.pc - 0x5f) = s.pc + opLen (E.code s.pc)
    unfold opLen
    split <;> omega
  · rename_i hp
    have h1 : opLen (E.code s.pc) = 1 := opLen_one _ (fun e => hp ⟨by omega, e.2⟩)
    split at h
    · rw [h1]; exact ctl_pc E s s' _ h
    · split at h <;> cases h
    · split at h
      · injection h with h; subst h; left; rw [h1]
      · cases h

theorem ext_some_mem (E : Env3) (s : St) (m o : Nat) (r : Res × Nat) (h : ext E s m o = some r) : o ∈ extOps := by
  refine Classical.byContradiction fun hn => ?_
  rw [ext_none E s m o hn] at h
  cases h

theorem extOps_short : ∀ o ∈ extOps, opLen o = 1 := by decide

theorem step3_pc (E : Env3) (s s' : St) (m m' : Nat) (h : step3 E (.run s, m) = (.run s', m')) :
    NextPc E s s'.pc := by
  unfold step3 at h
  simp only at h
  split at h
  · rename_i r hr
    subst h
    have hx := extOps_short _ (ext_some_mem E s m _ _ hr)
    rcases ext_pc E s s' m m' hx hr with e | e
    · exact Or.inl e
    · exact Or.inr (Or.inr e)
  · rename_i hr
    have e : step2 E.toEnv (.run s) = .run s' := by
      have := congrArg Prod.fst h
      exact this
    rcases step2_pc E.toEnv s s' e with e | e
    · exact Or.inl e
    · exact Or.inr (Or.inl e)

theorem step4_pc (E : Env3) (s s' : St) (m m' : Nat) (buf buf' : List Nat)
    (h : step4 E ((.run s, m), buf) = ((.run s', m'), buf')) : NextPc E s s'.pc := by
  unfold step4 at h
  simp only at h
  by_cases h1 : E.toEnv.code s.pc = 0x3e
  · rw [if_pos h1] at h
    left
    rw [h1]
    split at h
    · split at h
      · simp at h; rw [← h.1.1]; rfl
      · simp at h
    · simp at h
  · rw [if_neg h1] at h
    by_cases h2 : E.toEnv.code s.pc = 0x53
    · rw [if_pos h2] at h
      left
      rw [h2]
      split at h
      · simp at h; rw [← h.1.1]; rfl
      · simp at h
    · rw [if_neg h2] at h
      have e : step3 E (.run s, m) = (.run s', m') := congrArg Prod.fst h
      exact step3_pc E s s' m m' e

theorem step5_pc (E : Env3) (xs : Nat → Nat) (s s' : St) (m m' : Nat) (buf buf' : List Nat)
    (h : step5 E xs ((.run s, m), buf) = ((.run s', m'), buf')) : NextPc E s s'.pc := by
  unfold step5 at h
  simp only at h
  by_cases h1 : E.toEnv.code s.pc = 0x3b
  · rw [if_pos h1] at h
    left
    rw [h1]
    split at h
    · simp at h; rw [← h.1.1]; rfl
    · simp at h
  · rw [if_neg h1] at h
    exact step4_pc E s s' m m' buf buf' h

/-- A frame whose jump destinations are starts of instructions. -/
def JdStart (E : Env3) : Prop := ∀ d, E.toEnv.jd d = true → Start E.toEnv.code d

theorem nextPc_start (E : Env3) (hJ : JdStart E) (s : St) (pc' : Nat) (hs : Start E.toEnv.code s.pc)
    (h : NextPc E s pc') : Start E.toEnv.code pc' := by
  rcases h with h | h | ⟨h, ho, hb⟩
  · rw [h]; exact .step _ hs
  · exact hJ _ h
  · have h1 : opLen (E.toEnv.code s.pc) = 1 := opLen_one _ (by omega)
    have h2 : opLen (E.toEnv.code (s.pc + 1)) = 1 := opLen_one _ (by omega)
    have r1 : Start E.toEnv.code (s.pc + 1) := by
      have := Reachable.step s.pc hs
      rwa [h1] at this
    have r2 := Reachable.step (s.pc + 1) r1
    rw [h2, show s.pc + 1 + 1 = pc' by omega] at r2
    exact r2

/-- The state is running at a start, or has stopped. -/
def StartSt (E : Env3) : (Res × Nat) × List Nat → Prop
  | ((.run s, _), _) => Start E.toEnv.code s.pc
  | _ => True

/-- **No EXTCODESIZE at a start**: a run of Evm5 from a start is a run of Evm4. -/
theorem runN5_eq_runN4 (E : Env3) (xs : Nat → Nat) (hJ : JdStart E)
    (h3b : ∀ p, Start E.toEnv.code p → E.toEnv.code p ≠ 0x3b) :
    ∀ n x, StartSt E x → runN5 E xs n x = runN4 E n x := by
  intro n
  induction n with
  | zero => intro x _; rfl
  | succ n ih =>
    intro x hx
    obtain ⟨⟨r, m⟩, buf⟩ := x
    cases r with
    | run s =>
      have e : step5 E xs ((.run s, m), buf) = step4 E ((.run s, m), buf) := by
        show (if E.toEnv.code s.pc = 0x3b then _ else _) = _
        rw [if_neg (h3b _ hx)]
      show runN5 E xs n (step5 E xs ((.run s, m), buf)) = runN4 E n (step4 E ((.run s, m), buf))
      rw [e]
      apply ih
      generalize hy : step4 E ((.run s, m), buf) = y
      obtain ⟨⟨r', m'⟩, buf'⟩ := y
      cases r' with
      | run s' => exact nextPc_start E hJ s s'.pc hx (step5_pc E xs s s' m m' buf buf' (by rw [e, hy]))
      | _ => trivial
    | ret B => exact ih _ trivial
    | rev B => exact ih _ trivial
    | fail => exact ih _ trivial

/-- A run of Evm5 from the start of the frame that ends is a run of Evm4. -/
theorem reach4_of_reach5 (E : Env3) (xs : Nat → Nat) (hJ : JdStart E)
    (h3b : ∀ p, Start E.toEnv.code p → E.toEnv.code p ≠ 0x3b) (y : (Res × Nat) × List Nat)
    (h : Reach5 E xs start5 y) : Reach4 E start5 y := by
  obtain ⟨n, hn⟩ := h
  exact ⟨n, by rw [← runN5_eq_runN4 E xs hJ h3b n start5 Reachable.refl, hn]⟩

end L15
