/- SPDX-License-Identifier: MIT
   L16b: what the forward kernel computes: its reference program (fwd.py through gen.py, `fwdRef`) on the
   residents and the 64 input words, independent of memory, of ret and of the accumulators. -/
import L16b.CheckF
set_option autoImplicit false

namespace L16b
open MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Deep

theorem evalL_old (l : List PI) : ∀ (c : CS) (i : Nat), i < c.n → (evalL c l).ρ i = c.ρ i := by
  induction l with
  | nil => intro c i _; rfl
  | cons p l ih =>
    intro c i hi
    show (evalL (evalPI c p) l).ρ i = c.ρ i
    have hn : c.n ≤ (evalPI c p).n := by cases p <;> simp [evalPI]
    rw [ih (evalPI c p) i (by omega)]
    cases p <;> simp [evalPI, upd] <;> omega

/-- Values a program may read: residents (ids < 24) and the input words (ids ≥ 29), not ret or ACC. -/
def okId (i : Nat) : Bool := decide (i < 24) || decide (29 ≤ i)

def okA (n : Nat) : Arg → Bool
  | .v i => decide (i < n) && okId i
  | .k _ => true

def okPI (n : Nat) : PI → Bool
  | .bin _ a b => okA n a && okA n b
  | .mm a b m => okA n a && okA n b && okA n m
  | _ => false

def readsB : Nat → List PI → Bool
  | _, [] => true
  | n, p :: l => okPI n p && readsB (n + defs p) l

theorem fwd_reads : readsB fwdN0 (lowerAll fwdN0 fwdRef) = true := by decide +kernel

/-- Two states agree on the readable values below their (common) next number. -/
def Agree (c c' : CS) : Prop := c.n = c'.n ∧ ∀ i, okId i = true → i < c.n → c.ρ i = c'.ρ i

theorem okA_eq (c c' : CS) (h : Agree c c') (a : Arg) (ha : okA c.n a = true) : aval c.ρ a = aval c'.ρ a := by
  cases a with
  | v i =>
    simp only [okA, Bool.and_eq_true, decide_eq_true_eq] at ha
    exact h.2 i ha.2 ha.1
  | k _ => rfl

theorem agree_upd (c c' : CS) (h : Agree c c') (x : Nat) :
    Agree ⟨upd c.ρ c.n x, c.mem, c.n + 1⟩ ⟨upd c'.ρ c'.n x, c'.mem, c'.n + 1⟩ := by
  refine ⟨by simp [h.1], ?_⟩
  intro i hi hlt
  simp only [upd]
  rw [← h.1]
  split
  · rfl
  · exact h.2 i hi (by simp at hlt; omega)

theorem readsB_agree (l : List PI) : ∀ (c c' : CS), readsB c.n l = true → Agree c c' →
    Agree (evalL c l) (evalL c' l) ∧ (evalL c l).mem = c.mem := by
  induction l with
  | nil => intro c c' _ h; exact ⟨h, rfl⟩
  | cons p l ih =>
    intro c c' hr h
    simp only [readsB, Bool.and_eq_true] at hr
    obtain ⟨hp, hl⟩ := hr
    show Agree (evalL (evalPI c p) l) (evalL (evalPI c' p) l) ∧ (evalL (evalPI c p) l).mem = c.mem
    cases p with
    | bin o a b =>
      simp only [okPI, Bool.and_eq_true] at hp
      have e : evalPI c' (.bin o a b) = ⟨upd c'.ρ c'.n (binop o (aval c.ρ a) (aval c.ρ b)), c'.mem, c'.n + 1⟩ := by
        simp only [evalPI, okA_eq c c' h a hp.1, okA_eq c c' h b hp.2]
      rw [e]
      exact ih _ _ hl (agree_upd c c' h _)
    | mm a b m =>
      simp only [okPI, Bool.and_eq_true] at hp
      have e : evalPI c' (.mm a b m) =
          ⟨upd c'.ρ c'.n (wmulmod (aval c.ρ a) (aval c.ρ b) (aval c.ρ m)), c'.mem, c'.n + 1⟩ := by
        simp only [evalPI, okA_eq c c' h a hp.1.1, okA_eq c c' h b hp.1.2, okA_eq c c' h m hp.2]
      rw [e]
      exact ih _ _ hl (agree_upd c c' h _)
    | ld a => simp [okPI] at hp
    | st a x => simp [okPI] at hp

/-- The state of the reference model: residents, zero for ret and the accumulators, X v at 29 + v. -/
def fwdEnv (X : Nat → Nat) (i : Nat) : Nat :=
  if i < 24 then residVals.getD i 0 else if i < 29 then 0 else X (i - 29)

/-- **The integer reference of the forward kernel**: value i of `fwdRef` (fwd.body of sring/fwd.py, lowered
    by gen.py) on the input words X. Output E_n is `fwdModel X (fwdE.getD n 0)`. -/
def fwdModel (X : Nat → Nat) (i : Nat) : Nat :=
  (evalL ⟨fwdEnv X, fun _ => 0, fwdN0⟩ (lowerAll fwdN0 fwdRef)).ρ i

/-- The value of a stack entry after the kernel: below 93 unchanged, above the model. -/
def fwdSel (ρ : Nat → Nat) (X : Nat → Nat) : Arg → Nat
  | .v i => if i < 93 then ρ i else fwdModel X i
  | .k c => c

theorem fwdOut_ids : fwdOut.all (fun a => match a with | .v i => decide (i < fwdN1) | .k _ => false) = true := by
  decide

theorem fwd_defs : fwdN0 + defsL (lowerAll fwdN0 fwdRef) = fwdN1 := by decide +kernel

theorem fwdE_out : fwdE.all (fun i => decide (93 ≤ i) && fwdOut.contains (.v i)) = true := by decide

/-- **The forward kernel segment** (`fwdProg`, the 2577 instructions after the JUMPDEST at 32630) on the
    stack `fwdIn` (the 64 words X v at ids 29 + v in the order `xOrder`, ret, ACC3..ACC0, residents): with
    the residents of the host (`residVals`), it leaves `fwdOut` where every new value is `fwdModel X`, and
    memory unchanged. -/
theorem fwd_run (cd : Nat → UInt8) (ρ mem : Nat → Nat) (R : List Nat) (X : Nat → Nat)
    (hres : ∀ i, i < 24 → ρ i = residVals.getD i 0) (hX : ∀ v, v < 64 → ρ (29 + v) = X v) :
    runP cd fwdProg (.running ⟨fwdIn.map (aval ρ) ++ R, mem⟩) =
      .running ⟨fwdOut.map (fwdSel ρ X) ++ R, mem⟩ := by
  have hrun := checked_run cd fwdProg fwdIn fwdN0 fwdRef fwdOut fwdN1 fwd_checked ρ mem R
  have hag : Agree ⟨ρ, mem, fwdN0⟩ ⟨fwdEnv X, fun _ => 0, fwdN0⟩ := by
    refine ⟨rfl, ?_⟩
    intro i hi hlt
    simp only [okId, Bool.or_eq_true, decide_eq_true_eq] at hi
    show ρ i = fwdEnv X i
    unfold fwdEnv
    rcases hi with hi | hi
    · rw [if_pos hi]; exact hres i hi
    · rw [if_neg (by omega), if_neg (by omega)]
      have := hX (i - 29) (by simp [fwdN0] at hlt; omega)
      rw [show 29 + (i - 29) = i by omega] at this
      exact this
  obtain ⟨hA, hM⟩ := readsB_agree _ _ _ fwd_reads hag
  have hn : (evalL ⟨ρ, mem, fwdN0⟩ (lowerAll fwdN0 fwdRef)).n = fwdN1 := by
    rw [evalL_n]; exact fwd_defs
  have hentry : ∀ a ∈ fwdOut, aval (evalL ⟨ρ, mem, fwdN0⟩ (lowerAll fwdN0 fwdRef)).ρ a = fwdSel ρ X a := by
    intro a ha
    have hid := List.all_eq_true.mp fwdOut_ids a ha
    cases a with
    | k c => simp at hid
    | v i =>
      simp only [decide_eq_true_eq] at hid
      show (evalL ⟨ρ, mem, fwdN0⟩ (lowerAll fwdN0 fwdRef)).ρ i = if i < 93 then ρ i else fwdModel X i
      split
      · rename_i h93
        exact evalL_old _ _ i (by show i < 93; exact h93)
      · rename_i h93
        exact hA.2 i (by simp [okId]; omega) (by rw [hn]; exact hid)
  have hL : fwdOut.map (aval (evalL ⟨ρ, mem, fwdN0⟩ (lowerAll fwdN0 fwdRef)).ρ) = fwdOut.map (fwdSel ρ X) :=
    List.map_congr_left hentry
  rw [hrun, hM, hL]

end L16b
