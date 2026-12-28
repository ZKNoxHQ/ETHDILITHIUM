/- SPDX-License-Identifier: MIT
   W4: the abstract execution of L6e/Exec.lean on the image of this front end; the memory also keeps
   holding bytes, as in L6f/Bytes.lean. -/
import W4.N.Abs
import W4.Base
import L6f.Bytes

set_option autoImplicit false

namespace W4.N
open L6e MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Inv MLDSA.KS.Wire MLDSA.KS.Fwd
open L6f (Bytes8 opSafe run1_bytes)

/-- The bytes of the instructions, one instruction at a time (cheap for the kernel). -/
def opsOK : Nat → List Op → Bool
  | _, [] => true
  | pc, op :: P => w4Slice pc ((enc op).map UInt8.toNat) && opsOK (pc + (enc op).length) P

def blkOK (b : Blk) : Bool :=
  opsOK b.pc b.ops && w4Slice (endPc b) [termByte b.term] && seg3OK b.ops

/-- Landing on a JUMPDEST at `p`: stop if it is the exit, otherwise step over it. -/
def landJD (exit : Nat) (k : Nat → AT → Option AT) (p : Nat) (s : AT) : Option AT :=
  if p = exit then some s else if w4Slice p [0x5b] = true then k (p + 1) s else none

/-- The terminator of a block ending at `e`. -/
def aterm (exit : Nat) (k : Nat → AT → Option AT) (t : Term) (e : Nat) (s1 : AT) : Option AT :=
  match t with
  | .fall => landJD exit k e s1
  | .jump =>
    match s1.stack with
    | .const d :: st => if d ∈ w4JD then landJD exit k d ⟨s1.vars, st, s1.cmem, s1.smem⟩ else none
    | _ => none
  | .jumpi =>
    match s1.stack with
    | .const d :: .const cv :: st =>
      if cv = 0 then k (e + 1) ⟨s1.vars, st, s1.cmem, s1.smem⟩
      else if d ∈ w4JD then landJD exit k d ⟨s1.vars, st, s1.cmem, s1.smem⟩ else none
    | _ => none

def aexec (B : List Blk) (exit : Nat) : Nat → Nat → AT → Option AT
  | 0, _, _ => none
  | fuel + 1, pc, s =>
    match B.find? (fun b => b.pc == pc) with
    | none => none
    | some b =>
      match arun s b.ops with
      | none => none
      | some s1 => aterm exit (aexec B exit fuel) b.term (endPc b) s1

theorem w4Slice_app' (pc : Nat) (L1 L2 : List Nat) (h1 : w4Slice pc L1 = true)
    (h2 : w4Slice (pc + L1.length) L2 = true) : w4Slice pc (L1 ++ L2) = true := by
  unfold w4Slice at *
  rw [List.all_eq_true] at *
  intro i hi
  have hi' := List.mem_range.mp hi
  rw [List.length_append] at hi'
  by_cases hl : i < L1.length
  · have := h1 i (List.mem_range.mpr hl)
    rw [List.getD_eq_getElem?_getD, List.getElem?_append_left hl, ← List.getD_eq_getElem?_getD]
    exact this
  · have := h2 (i - L1.length) (List.mem_range.mpr (by omega))
    rw [List.getD_eq_getElem?_getD, List.getElem?_append_right (by omega), ← List.getD_eq_getElem?_getD,
      show pc + i = pc + L1.length + (i - L1.length) by omega]
    exact this

theorem opsOK_sound : ∀ (P : List Op) (pc : Nat), opsOK pc P = true →
    w4Slice pc ((assemble P).map UInt8.toNat) = true
  | [], pc, _ => by simp [assemble, w4Slice]
  | op :: P, pc, h => by
    simp only [opsOK, Bool.and_eq_true] at h
    have e : (assemble (op :: P)).map UInt8.toNat = (enc op).map UInt8.toNat ++ (assemble P).map UInt8.toNat := by
      simp [assemble, List.flatMap_cons]
    rw [e]
    exact w4Slice_app' _ _ _ h.1 (by rw [List.length_map]; exact opsOK_sound P _ h.2)

variable {E : Env3} {K : Imms}

theorem code_of_slice (C : W4Code E K) (p t : Nat) (h : w4Slice p [t] = true) :
    E.toEnv.code p = t := by
  have := C.at p [t] h 0 (by simp)
  simpa using this

/-- A continuation that is sound from every pc. -/
def KGoodB (E : Env3) (X : Cx) (x : Nat → Nat → Int) (mem0 : Nat → Nat) (rest : List Nat) (exit rds : Nat) (buf : List Nat)
    (k : Nat → AT → Option AT) : Prop :=
  ∀ (p : Nat) (ρ : Nat → Nat → Int) (a a' : AT) (c : State), Sim X x ρ mem0 rest a c → Bytes8 c.mem → k p a = some a' →
    ∃ ρ' c', Run E ⟨p, c.stack, c.mem, rds⟩ buf ⟨exit, c'.stack, c'.mem, rds⟩ buf ∧ Sim X x ρ' mem0 rest a' c' ∧
      Bytes8 c'.mem

theorem landJD_soundB (C : W4Code E K) (X : Cx) (x : Nat → Nat → Int)
    (mem0 : Nat → Nat) (rest : List Nat) (exit rds : Nat) (buf : List Nat) (k : Nat → AT → Option AT)
    (hk : KGoodB E X x mem0 rest exit rds buf k) :
    KGoodB E X x mem0 rest exit rds buf (landJD exit k) := by
  intro p ρ a a' c hs hb h
  unfold landJD at h
  split at h
  · rename_i hp
    subst hp
    obtain rfl : a = a' := Option.some.inj h
    exact ⟨ρ, c, L6e.run_refl E _ _, hs, hb⟩
  · split at h
    · rename_i _ hj
      obtain ⟨ρ', c', hr, hs', hb'⟩ := hk (p + 1) ρ a a' c hs hb h
      exact ⟨ρ', c', run_trans (run_jumpdest E p (p + 1) rfl _ _ _ buf (code_of_slice C p 0x5b hj)) hr, hs', hb'⟩
    · cases h

theorem aterm_soundB (C : W4Code E K) (X : Cx) (x : Nat → Nat → Int)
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

theorem aexec_soundB (C : W4Code E K) (X : Cx) (hcd : E.toEnv.cd = X.cd)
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
          exact run_segC C b.pc b.ops _ ⟨hsl1, hok.2, rfl⟩ (endPc b) rfl _ _ _ _ _ _ hr1
        have hterm : E.toEnv.code (endPc b) = termByte b.term := code_of_slice C _ _ hsl2
        have hb1 : Bytes8 c1.mem := by
          obtain ⟨m1, e1⟩ := hr1 0
          exact run1_bytes E b.ops (List.all_eq_true.mp hS b hbm) c c1 0 m1 hby e1
        obtain ⟨ρ', c', hr, hs', hb'⟩ := aterm_soundB C X x mem0 rest exit rds buf _ ih b.term (endPc b) hterm ρ1 s1 a'
          c1 hsim1 hb1 h
        exact ⟨ρ', c', run_trans hseg hr, hs', hb'⟩

end W4.N
