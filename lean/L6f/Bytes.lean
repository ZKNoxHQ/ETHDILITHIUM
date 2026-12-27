/- SPDX-License-Identifier: MIT
   L6f: the memory of the t1 loop of mode 1 holds bytes. L6e's `nttTurn`/`nttLoop` give the words that
   the loop writes but not that every cell of the memory stays below 256, which the reads of the result
   as bytes (`readMem_wordsAt`) and the loop over A (`mixed_loop`) need. The blocks of the turn change the
   memory with MSTORE only (`opsSafe`), so a run of them keeps bytes: `aexec_soundB` is L6e's `aexec_sound`
   with this invariant. -/
import L6e.Loop
import MLDSA.KS.Rec.Loop

set_option autoImplicit false

namespace L6f
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Inv MLDSA.KS.Wire
  MLDSA.KS.Fwd L6e

/-- Memory of bytes. -/
def Bytes8 (mem : Nat → Nat) : Prop := ∀ x, mem x < 256

/-- An instruction of a segment that changes the memory with MSTORE only. -/
def opSafe : Op → Bool
  | .other b => b == 16 || b == 20
  | .ret => false
  | _ => true

theorem step_bytes (cd : Nat → UInt8) (op : Op) (s s' : State) (hb : Bytes8 s.mem)
    (h : step cd (.running s) op = .running s') : Bytes8 s'.mem := by
  obtain ⟨st, mem⟩ := s
  cases op <;> simp only [step] at h <;> (repeat' split at h) <;> (try cases h) <;>
    first | exact hb | exact Rec.mstore_lt _ _ _ hb | skip
  all_goals (try simp at h)
  all_goals (try (obtain rfl := h; exact hb))
  all_goals (try (obtain rfl := h; exact Rec.mstore_lt _ _ _ hb))

theorem ext1_mem (E : Env3) (b : Nat) (hb : b = 16 ∨ b = 20) (s s' : State) (m m' : Nat)
    (h : Evm3.ext1 E b s m = some (s', m')) : s'.mem = s.mem := by
  obtain ⟨st, mem⟩ := s
  rcases hb with rfl | rfl <;> rcases st with _ | ⟨a, _ | ⟨c, st⟩⟩ <;>
    simp [Evm3.ext1] at h
  all_goals (obtain ⟨rfl, _⟩ := h; rfl)

theorem step1_bytes (E : Env3) (op : Op) (hop : opSafe op = true) (s s' : State) (m m' : Nat) (hb : Bytes8 s.mem)
    (h : step1 E (.running s, m) op = (.running s', m')) : Bytes8 s'.mem := by
  cases op with
  | other b =>
    simp only [opSafe, Bool.or_eq_true, beq_iff_eq] at hop
    simp only [step1] at h
    split at h
    · rename_i s1 m1 he
      injection h with h1 h2
      injection h1 with h1
      subst h1
      rw [ext1_mem E b hop s s1 m m1 he]; exact hb
    · cases h
  | ret => cases hop
  | _ =>
    simp only [step1] at h
    injection h with h1 _
    exact step_bytes E.toEnv.cd _ s s' hb h1

theorem run1_bytes (E : Env3) : ∀ (P : List Op), P.all opSafe = true → ∀ (s s' : State) (m m' : Nat),
    Bytes8 s.mem → run1 E P (.running s, m) = (.running s', m') → Bytes8 s'.mem
  | [], _, s, s', m, m', hb, h => by
    simp only [run1, List.foldl_nil, Prod.mk.injEq, Result.running.injEq] at h
    rw [← h.1]; exact hb
  | op :: P, hP, s, s', m, m', hb, h => by
    simp only [List.all_cons, Bool.and_eq_true] at hP
    change run1 E P (step1 E (.running s, m) op) = _ at h
    generalize hr : step1 E (.running s, m) op = r at h
    obtain ⟨r1, m1⟩ := r
    cases r1 with
    | running s1 => exact run1_bytes E P hP.2 s1 s' m1 m' (step1_bytes E op hP.1 s s1 m m1 hb hr) h
    | failed =>
      have := run1_failed E P m1
      rw [h] at this; cases this
    | returned o =>
      have := run1_returned E P o m1
      rw [h] at this; cases this

variable {E : Env3} {v44 v65 v87 h44 h65 h87 : Nat}

/-- A continuation that is sound from every pc. -/
def KGoodB (E : Env3) (X : Cx) (x : Nat → Nat → Int) (mem0 : Nat → Nat) (rest : List Nat) (exit rds : Nat) (buf : List Nat)
    (k : Nat → AT → Option AT) : Prop :=
  ∀ (p : Nat) (ρ : Nat → Nat → Int) (a a' : AT) (c : State), Sim X x ρ mem0 rest a c → Bytes8 c.mem → k p a = some a' →
    ∃ ρ' c', Run E ⟨p, c.stack, c.mem, rds⟩ buf ⟨exit, c'.stack, c'.mem, rds⟩ buf ∧ Sim X x ρ' mem0 rest a' c' ∧
      Bytes8 c'.mem

theorem landJD_soundB (C : WireCode E v44 v65 v87 h44 h65 h87) (X : Cx) (x : Nat → Nat → Int)
    (mem0 : Nat → Nat) (rest : List Nat) (exit rds : Nat) (buf : List Nat) (k : Nat → AT → Option AT)
    (hk : KGoodB E X x mem0 rest exit rds buf k) :
    KGoodB E X x mem0 rest exit rds buf (landJD exit k) := by
  intro p ρ a a' c hs hb h
  unfold landJD at h
  split at h
  · rename_i hp
    subst hp
    obtain rfl : a = a' := Option.some.inj h
    exact ⟨ρ, c, run_refl E _ _, hs, hb⟩
  · split at h
    · rename_i _ hj
      obtain ⟨ρ', c', hr, hs', hb'⟩ := hk (p + 1) ρ a a' c hs hb h
      exact ⟨ρ', c', run_trans (run_jumpdest E p (p + 1) rfl _ _ _ buf (code_of_slice C p 0x5b hj)) hr, hs', hb'⟩
    · cases h

theorem aterm_soundB (C : WireCode E v44 v65 v87 h44 h65 h87) (X : Cx) (x : Nat → Nat → Int)
    (mem0 : Nat → Nat) (rest : List Nat) (exit rds : Nat) (buf : List Nat) (k : Nat → AT → Option AT)
    (hk : KGoodB E X x mem0 rest exit rds buf k) (t : Term) (e : Nat) (hcode : E.toEnv.code e = termByte t)
    (ρ : Nat → Nat → Int) (s1 a' : AT) (c : State) (hs : Sim X x ρ mem0 rest s1 c) (hb : Bytes8 c.mem)
    (h : aterm exit k t e s1 = some a') :
    ∃ ρ' c', Run E ⟨e, c.stack, c.mem, rds⟩ buf ⟨exit, c'.stack, c'.mem, rds⟩ buf ∧ Sim X x ρ' mem0 rest a' c' ∧
      Bytes8 c'.mem := by
  have hL := landJD_soundB C X x mem0 rest exit rds buf k hk
  obtain ⟨ws, hcs, hrl⟩ := hs.stack
  cases t with
  | fall => exact hL e ρ s1 a' c hs hb h
  | jump =>
    simp only [aterm] at h
    split at h
    · rename_i d st hst
      split at h
      · rename_i hd
        rw [hst] at hrl
        obtain ⟨w1, ws1, rfl, hw1, hrl1⟩ := RepL_cons1 X ρ _ _ _ hrl
        have hw : w1 = d := hw1.1
        subst hw
        have hs2 := sim_same_mem X x ρ mem0 rest s1 c hs st (ws1 ++ rest) ⟨ws1, rfl, hrl1⟩
        obtain ⟨ρ', c', hr, hs', hb'⟩ := hL w1 ρ _ a' ⟨ws1 ++ rest, c.mem⟩ hs2 hb h
        refine ⟨ρ', c', run_trans ?_ hr, hs', hb'⟩
        rw [hcs]
        exact run_jump E e w1 (ws1 ++ rest) c.mem rds buf hcode (C.jd w1 hd)
      · cases h
    · cases h
  | jumpi =>
    simp only [aterm] at h
    split at h
    · rename_i d cv st hst
      rw [hst] at hrl
      obtain ⟨w1, ws1, rfl, hw1, hrl1⟩ := RepL_cons1 X ρ _ _ _ hrl
      obtain ⟨w2, ws2, rfl, hw2, hrl2⟩ := RepL_cons1 X ρ _ _ _ hrl1
      have hw : w1 = d := hw1.1
      have hw' : w2 = cv := hw2.1
      subst hw hw'
      have hs2 := sim_same_mem X x ρ mem0 rest s1 c hs st (ws2 ++ rest) ⟨ws2, rfl, hrl2⟩
      split at h
      · rename_i hc0
        obtain ⟨ρ', c', hr, hs', hb'⟩ := hk (e + 1) ρ _ a' ⟨ws2 ++ rest, c.mem⟩ hs2 hb h
        refine ⟨ρ', c', run_trans ?_ hr, hs', hb'⟩
        rw [hcs]
        exact run_jumpi_no E e (e + 1) rfl w1 w2 (ws2 ++ rest) c.mem rds buf hcode hc0
      · rename_i hc0
        split at h
        · rename_i hd
          obtain ⟨ρ', c', hr, hs', hb'⟩ := hL w1 ρ _ a' ⟨ws2 ++ rest, c.mem⟩ hs2 hb h
          refine ⟨ρ', c', run_trans ?_ hr, hs', hb'⟩
          rw [hcs]
          exact run_jumpi_yes E e w1 w2 (ws2 ++ rest) c.mem rds buf hcode hc0 (C.jd w1 hd)
        · cases h
    · cases h

theorem aexec_soundB (C : WireCode E v44 v65 v87 h44 h65 h87) (X : Cx) (hcd : E.toEnv.cd = X.cd)
    (x : Nat → Nat → Int) (mem0 : Nat → Nat) (rest : List Nat) (B : List Blk) (hB : B.all blkOK = true)
    (hS : B.all (fun b => b.ops.all opSafe) = true) (exit rds : Nat)
    (buf : List Nat) : ∀ fuel, KGoodB E X x mem0 rest exit rds buf (aexec B exit fuel) := by
  intro fuel
  induction fuel with
  | zero => intro p ρ a a' c _ _ h; cases h
  | succ fuel ih =>
    intro pc ρ a a' c hs hby h
    unfold aexec at h
    split at h
    · cases h
    · rename_i b hb
      have hbm := List.mem_of_find?_eq_some hb
      have hpc : b.pc = pc := by
        have := List.find?_some hb
        simpa using this
      have hok := List.all_eq_true.mp hB b hbm
      unfold blkOK at hok
      simp only [Bool.and_eq_true] at hok
      have hsl1 := opsOK_sound b.ops b.pc hok.1.1
      have hsl2 := hok.1.2
      split at h
      · cases h
      · rename_i s1 hs1
        obtain ⟨ρ1, c1, hr1, hsim1⟩ := arun_sound E X hcd x mem0 rest b.ops ρ a s1 c hs hs1
        have hseg : Run E ⟨pc, c.stack, c.mem, rds⟩ buf ⟨endPc b, c1.stack, c1.mem, rds⟩ buf := by
          rw [← hpc]
          exact run_segW C b.pc b.ops _ ⟨hsl1, hok.2, rfl⟩ (endPc b) rfl _ _ _ _ _ _ hr1
        have hterm : E.toEnv.code (endPc b) = termByte b.term := code_of_slice C _ _ hsl2
        have hb1 : Bytes8 c1.mem := by
          obtain ⟨m1, e1⟩ := hr1 0
          exact run1_bytes E b.ops (List.all_eq_true.mp hS b hbm) c c1 0 m1 hby e1
        obtain ⟨ρ', c', hr, hs', hb'⟩ := aterm_soundB C X x mem0 rest exit rds buf _ ih b.term (endPc b) hterm ρ1 s1 a'
          c1 hsim1 hb1 h
        exact ⟨ρ', c', run_trans hseg hr, hs', hb'⟩


set_option maxRecDepth 100000 in
theorem nttBlocks_safe : nttBlocks.all (fun b => b.ops.all opSafe) = true := by decide +kernel

end L6f
