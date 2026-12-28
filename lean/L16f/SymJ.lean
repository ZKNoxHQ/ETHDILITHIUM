/- SPDX-License-Identifier: MIT
   L16f: symbolic runs of straight-line pieces of a program that are joined by JUMPs (the compact key contract
   of DFS44G3C calls its subroutine `zd` with JUMP and returns with JUMP).

   A program is given as its atoms `A : List (List TI)` (the code is `asmD (A.flatten.map (TI.inst C))` at 0).
   A path is a list of `CI`: `seg k` runs atom k (straight-line, L16c's `symRun`), `jmp kj kd` is the JUMP of
   atom kj (a single JUMP) to the JUMPDEST of atom kd, whose address must be the top of the symbolic stack as a
   literal. `layJ` checks the addresses of the path (each piece starts where the previous one ends, the jump
   destinations are in a list `JDs` that the frame declares valid). `runJ_sound`: a path that both checks
   accept runs on the EVM (Evm3, `Reach3`) as its symbolic run evaluates. -/
import L16c.SlabExec
set_option autoImplicit false

namespace L16f
open MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Deep L16c

/-- Bytes of an item (a key constant is a PUSH28). -/
def lenI : TI → Nat
  | .d x => (encD x).length
  | .key _ _ _ => 29

def lenT (P : List TI) : Nat := (P.map lenI).sum

theorem asmD_cons (x : DOp) (P : List DOp) : asmD (x :: P) = encD x ++ asmD P := List.flatMap_cons

theorem asmD_len (C : Nat → Nat → Nat → Nat) (P : List TI) : (asmD (P.map (TI.inst C))).length = lenT P := by
  induction P with
  | nil => rfl
  | cons t P ih =>
    rw [List.map_cons, asmD_cons, List.length_append, ih]
    unfold lenT
    rw [List.map_cons, List.sum_cons]
    congr 1
    cases t with
    | d x => rfl
    | key n i j =>
      show (((UInt8.ofNat (0x5f + 28)) :: be 28 (C n i j)).map UInt8.toNat).length = 29
      rw [List.length_map, List.length_cons, be_length]

/-- Offset of atom k. -/
def offs (A : List (List TI)) (k : Nat) : Nat := ((A.take k).map lenT).sum

theorem codeAt_app (code : Nat → Nat) (pc : Nat) (X Y : List Nat) (h : CodeAt code pc (X ++ Y)) :
    CodeAt code pc X ∧ CodeAt code (pc + X.length) Y := by
  constructor
  · intro i hi
    rw [h i (by rw [List.length_append]; omega), List.getD_eq_getElem?_getD, List.getD_eq_getElem?_getD,
      List.getElem?_append_left hi]
  · intro i hi
    rw [Nat.add_assoc, h (X.length + i) (by rw [List.length_append]; omega), List.getD_eq_getElem?_getD,
      List.getD_eq_getElem?_getD, List.getElem?_append_right (by omega), Nat.add_sub_cancel_left]

theorem codeAt_atom (code : Nat → Nat) (C : Nat → Nat → Nat → Nat) :
    ∀ (A : List (List TI)) (pc : Nat), CodeAt code pc (asmD (A.flatten.map (TI.inst C))) →
      ∀ k, CodeAt code (pc + offs A k) (asmD ((A.getD k []).map (TI.inst C)))
  | [], _, _, k => by
    intro i hi
    simp [List.getD_eq_getElem?_getD, asmD] at hi
  | a :: A, pc, h, k => by
    rw [List.flatten_cons, List.map_append, asmD_append] at h
    obtain ⟨h1, h2⟩ := codeAt_app code pc _ _ h
    cases k with
    | zero => simpa [offs] using h1
    | succ k =>
      have := codeAt_atom code C A _ h2 k
      rw [asmD_len] at this
      have e : offs (a :: A) (k + 1) = lenT a + offs A k := by
        simp [offs, List.take_succ_cons, List.map_cons, List.sum_cons]
      rw [e, ← Nat.add_assoc]
      simpa using this

/-- A path through the atoms. -/
inductive CI where
  | seg (k : Nat)
  | jmp (kj kd : Nat)

/-- The atom is the single instruction with opcode b (JUMP 0x56, JUMPDEST 0x5b). -/
def isOne (b : Nat) : List TI → Bool
  | [.d (.op (.other c))] => c == b
  | _ => false

theorem isOne_eq (b : Nat) (P : List TI) (h : isOne b P = true) : P = [.d (.op (.other b))] := by
  match P, h with
  | [.d (.op (.other c))], h =>
    simp only [isOne, beq_iff_eq] at h
    rw [h]

def symRunJ (A : List (List TI)) (JDs : List Nat) : SS → List CI → Option SS
  | s, [] => some s
  | s, .seg k :: P =>
    match symRun s (A.getD k []) with
    | some s' => symRunJ A JDs s' P
    | none => none
  | s, .jmp _ kd :: P =>
    match s.st with
    | .k d :: r => if d = offs A kd then symRunJ A JDs ⟨r, s.sto⟩ P else none
    | _ => none

/-- The addresses of a path from pc: its end, if every piece starts where the previous one ends. -/
def layJ (A : List (List TI)) (JDs : List Nat) : Nat → List CI → Option Nat
  | pc, [] => some pc
  | pc, .seg k :: P =>
    if pc = offs A k ∧ (A.getD k []).all tiOK = true then layJ A JDs (pc + lenT (A.getD k [])) P else none
  | pc, .jmp kj kd :: P =>
    if pc = offs A kj ∧ isOne 0x56 (A.getD kj []) = true ∧ isOne 0x5b (A.getD kd []) = true ∧
      JDs.contains (offs A kd) = true then layJ A JDs (offs A kd + 1) P else none

theorem one_code (code : Nat → Nat) (C : Nat → Nat → Nat → Nat) (pc b : Nat) (hb : b < 256)
    (h : CodeAt code pc (asmD (([.d (.op (.other b))] : List TI).map (TI.inst C)))) : code pc = b := by
  have := h 0 (by simp [asmD, encD, enc, TI.inst])
  rw [Nat.add_zero] at this
  rw [this]
  show (UInt8.ofNat b).toNat = b
  rw [u8]
  exact Nat.mod_eq_of_lt hb

/-- **A checked path runs on the EVM as its symbolic run evaluates.** -/
theorem runJ_sound (E : Env3) (A : List (List TI)) (C : Nat → Nat → Nat → Nat) (hC : ∀ n i j, C n i j < 256 ^ 28)
    (hc : CodeAt E.toEnv.code 0 (asmD (A.flatten.map (TI.inst C)))) (JDs : List Nat)
    (hj : ∀ t ∈ JDs, E.toEnv.jd t = true) (V : L16c.Env) (hV : V.C = C) (m0 : Nat → Nat)
    (hcd : ∀ a, V.cdw a = cdword E.toEnv.cd a) (hmw : ∀ a, V.mw a = wordAt m0 a) (rds : Nat) :
    ∀ (P : List CI) (pc pc' : Nat) (s s' : SS), symRunJ A JDs s P = some s' → layJ A JDs pc P = some pc' →
      ∀ msz, ∃ msz', Reach3 E (.run ⟨pc, s.st.map (Ex.eval V), mstoreAll m0 (stoV V s.sto), rds⟩, msz)
        (.run ⟨pc', s'.st.map (Ex.eval V), mstoreAll m0 (stoV V s'.sto), rds⟩, msz') := by
  have hat := codeAt_atom E.toEnv.code C A 0 hc
  intro P
  induction P with
  | nil =>
    intro pc pc' s s' h1 h2 msz
    simp only [symRunJ, Option.some.injEq] at h1
    simp only [layJ, Option.some.injEq] at h2
    subst h1 h2
    exact ⟨msz, reach3_refl _ _⟩
  | cons it P ih =>
    intro pc pc' s s' h1 h2 msz
    cases it with
    | seg k =>
      simp only [symRunJ] at h1
      split at h1
      · rename_i s1 hs1
        simp only [layJ] at h2
        split at h2
        · rename_i hl
          obtain ⟨hpc, hok⟩ := hl
          have hrun := symRun_sound E.toEnv.cd V m0 hcd hmw (A.getD k []) s s1 hs1
          rw [hV] at hrun
          have hca := hat k
          rw [Nat.zero_add, ← hpc] at hca
          obtain ⟨m1, r1⟩ := reach3_segP E ((A.getD k []).map (TI.inst C)) (inst_ok C hC _ hok) pc
            (s.st.map (Ex.eval V)) (mstoreAll m0 (stoV V s.sto)) rds msz (s1.st.map (Ex.eval V))
            (mstoreAll m0 (stoV V s1.sto)) hca hrun
          rw [asmD_len] at r1
          obtain ⟨m2, r2⟩ := ih _ pc' s1 s' h1 h2 m1
          exact ⟨m2, reach3_trans r1 r2⟩
        · cases h2
      · cases h1
    | jmp kj kd =>
      simp only [symRunJ] at h1
      split at h1
      · rename_i d r hst
        split at h1
        · rename_i hd
          simp only [layJ] at h2
          split at h2
          · rename_i hl
            obtain ⟨hpc, hJ, hD, hin⟩ := hl
            have cJ := hat kj
            rw [isOne_eq _ _ hJ, Nat.zero_add, ← hpc] at cJ
            have cD := hat kd
            rw [isOne_eq _ _ hD, Nat.zero_add] at cD
            have bJ := one_code _ C _ _ (by decide) cJ
            have bD := one_code _ C _ _ (by decide) cD
            have jd := hj _ (List.contains_iff_mem.mp hin)
            have est : s.st.map (Ex.eval V) = offs A kd :: r.map (Ex.eval V) := by
              rw [hst, List.map_cons, hd]; rfl
            obtain ⟨m2, r2⟩ := ih _ pc' ⟨r, s.sto⟩ s' h1 h2 msz
            refine ⟨m2, reach3_trans ?_ r2⟩
            rw [est]
            exact reach3_trans (reach3_step (st3_jump E pc _ _ _ rds msz bJ jd))
              (reach3_step (st3_jumpdest E _ _ _ rds msz bD))
          · cases h2
        · cases h1
      · cases h1

end L16f
