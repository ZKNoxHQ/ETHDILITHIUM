/- SPDX-License-Identifier: MIT
   The inverse kernel inlined in DFQ65X2 and DFQ65G2 (tail/kernels.py,
   inverse_inline with the slab rows): its bytes, and what it computes.

   inl_inverse: run from any stack S on memory M holding the 64 words of a
   row at rowsZ zs n and the hint mask at 2072, the inlined body leaves seven
   words on S, keeps memory at and above 2072, and writes the 128 bytes of
   w1 at [0, 128). Combined with nibK_noble, these are Noble's w1 bytes of
   the row. -/
import MLDSA.KS.Inv.Inline
import MLDSA.KS.Inv.Kernel
import MLDSA.KS.Inv.Noble
import MLDSA.KS.Evm2

namespace MLDSA.KS.Inv
open MLDSA MLDSA.KS MLDSA.KS.Evm

/-- Row word n in the slab layout: base zs (3360 in DFQ65X2, 3296 in
    DFQ65G2), 3312 bytes per slab of 16 quartets. -/
def rowsZ (zs n : Nat) : Nat := zs + 3312 * (n / 16) + 32 + 32 * (n % 16)

/-- Calldata offset a of the original kernel to memory offset of the inlined one. -/
def rowFZ (zs a : Nat) : Nat := if a = 2072 then 2072 else rowsZ zs ((a - 24) / 32)

def tailBody : List Op := tailOps.take (tailOps.length - 3)

def invBody : List Op := (preOps ++ colOpsAll) ++ tailBody

def inlZ (zs : Nat) : List Op := inl (rowFZ zs) invBody

set_option maxRecDepth 100000 in
theorem tail_split : tailOps = tailBody ++ [.push 1 128, .push 0 0, .ret] := by decide +kernel

/-! Shape of the stack. -/

def lenOp : Op → Nat → Nat
  | .push _ _, n => n + 1
  | .dup _, n => n + 1
  | .swap _, n => n
  | .mload, n => n
  | .cdl, n => n
  | .mulmod, n => n - 2
  | .mstore, n => n - 2
  | _, n => n - 1

theorem step_len (cd : Nat → UInt8) (op : Op) (st : List Nat) (mem : Nat → Nat) (s' : State)
    (h : step cd (.running ⟨st, mem⟩) op = .running s') : s'.stack.length = lenOp op st.length := by
  cases op with
  | push w v => simp only [step] at h; cases h; rfl
  | dup k =>
    simp only [step] at h
    split at h
    · split at h
      · cases h; rfl
      · cases h
    · cases h
  | swap k =>
    simp only [step] at h
    split at h
    · split at h
      · cases h; simp [lenOp]
      · cases h
    · cases h
  | ret => rcases st with _ | ⟨a, _ | ⟨b, st⟩⟩ <;> simp only [step] at h <;> cases h
  | other b => simp [step] at h
  | _ =>
    rcases st with _ | ⟨a, _ | ⟨b, _ | ⟨c, st⟩⟩⟩ <;> simp only [step] at h <;> (try cases h) <;> rfl

theorem run_len (cd : Nat → UInt8) (P : List Op) : ∀ (st : List Nat) (mem : Nat → Nat) (s' : State),
    run cd P (.running ⟨st, mem⟩) = .running s' → s'.stack.length = P.foldl (fun n op => lenOp op n) st.length := by
  induction P with
  | nil => intro st mem s' h; simp only [run, List.foldl] at h; cases h; rfl
  | cons op P ih =>
    intro st mem s' h
    have e : run cd (op :: P) (.running ⟨st, mem⟩) = run cd P (step cd (.running ⟨st, mem⟩) op) := rfl
    rw [e] at h
    cases hs : step cd (.running ⟨st, mem⟩) op with
    | running s1 =>
      rw [hs] at h
      rw [List.foldl_cons, ← step_len cd op st mem s1 hs]
      exact ih s1.stack s1.mem s' h
    | failed => rw [hs, run_failed] at h; cases h
    | returned o => rw [hs, run_returned] at h; cases h

/-- Without RETURN, a run never returns. -/
theorem run_noret (cd : Nat → UInt8) (P : List Op) (hP : ∀ op ∈ P, op ≠ .ret) :
    ∀ (s : State), run cd P (.running s) = .failed ∨ ∃ s', run cd P (.running s) = .running s' := by
  induction P with
  | nil => intro s; right; exact ⟨s, rfl⟩
  | cons op P ih =>
    intro s
    have hop := hP op (by simp)
    have e : run cd (op :: P) (.running s) = run cd P (step cd (.running s) op) := rfl
    rw [e]
    cases hs : step cd (.running s) op with
    | running s1 => exact ih (fun o ho => hP o (by simp [ho])) s1
    | failed => left; exact run_failed cd P
    | returned o =>
      exfalso
      obtain ⟨st, mem⟩ := s
      cases op <;> (try exact hop rfl) <;>
        rcases st with _ | ⟨a, _ | ⟨b, _ | ⟨c, st⟩⟩⟩ <;> simp only [step] at hs <;> (try split at hs) <;>
        (try split at hs) <;> cases hs

/-- Memory stays made of bytes. -/
theorem run_bytes (cd : Nat → UInt8) (P : List Op) : ∀ (st : List Nat) (mem : Nat → Nat), (∀ a, mem a < 256) →
    ∀ (s' : State), run cd P (.running ⟨st, mem⟩) = .running s' → ∀ a, s'.mem a < 256 := by
  induction P with
  | nil => intro st mem hm s' h; simp only [run, List.foldl] at h; cases h; exact hm
  | cons op P ih =>
    intro st mem hm s' h
    have e : run cd (op :: P) (.running ⟨st, mem⟩) = run cd P (step cd (.running ⟨st, mem⟩) op) := rfl
    rw [e] at h
    cases hs : step cd (.running ⟨st, mem⟩) op with
    | failed => rw [hs, run_failed] at h; cases h
    | returned o => rw [hs, run_returned] at h; cases h
    | running s1 =>
      rw [hs] at h
      apply ih s1.stack s1.mem _ s' h
      by_cases hst : op = .mstore
      · subst hst
        rcases st with _ | ⟨a, _ | ⟨b, st⟩⟩ <;> simp only [step] at hs <;> cases hs
        intro x
        show (fun a_1 => if a ≤ a_1 ∧ a_1 < a + 32 then b / 256 ^ (a + 31 - a_1) % 256 else mem a_1) x < 256
        simp only []
        split
        · exact Nat.mod_lt _ (by decide)
        · exact hm x
      · by_cases hr : op = .ret
        · subst hr; rcases st with _ | ⟨a, _ | ⟨b, st⟩⟩ <;> simp only [step] at hs <;> cases hs
        · rcases step_mem cd op ⟨st, mem⟩ hst hr with h1 | ⟨st2, h2⟩
          · rw [hs] at h1; cases h1
          · rw [hs] at h2; cases h2; exact hm

/-! Kernel checks on the inlined body. -/

def loadOK (a : Nat) : Bool := a == 2072 || (decide (24 ≤ a) && decide (a < 2072) && (a - 24) % 32 == 0)

set_option maxRecDepth 100000 in
theorem okB_body : okB invBody = true := by decide +kernel

set_option maxRecDepth 100000 in
theorem loads_body : (loadsOf invBody).all loadOK = true := by decide +kernel

set_option maxRecDepth 100000 in
theorem len_body : invBody.foldl (fun n op => lenOp op n) 0 = 7 := by decide +kernel

set_option maxRecDepth 100000 in
theorem noret_body : invBody.all (fun op => op != .ret) = true := by decide +kernel

/-- List equality, tail-recursive for the kernel. -/
def eqNL : List Nat → List Nat → Bool
  | [], [] => true
  | a :: l, b :: m => a == b && eqNL l m
  | _, _ => false

theorem eqNL_eq : ∀ (l m : List Nat), eqNL l m = true → l = m
  | [], [], _ => rfl
  | a :: l, b :: m, h => by
    simp only [eqNL, Bool.and_eq_true, beq_iff_eq] at h
    rw [h.1, eqNL_eq l m h.2]
  | [], _ :: _, h => by simp [eqNL] at h
  | _ :: _, [], h => by simp [eqNL] at h

set_option maxRecDepth 100000 in
theorem inlX_bytesB : eqNL ((assemble (inlZ 3360)).map UInt8.toNat) inlBX = true := by decide +kernel

set_option maxRecDepth 100000 in
theorem inlG_bytesB : eqNL ((assemble (inlZ 3296)).map UInt8.toNat) inlBG = true := by decide +kernel

theorem inlX_bytes : (assemble (inlZ 3360)).map UInt8.toNat = inlBX := eqNL_eq _ _ inlX_bytesB
theorem inlG_bytes : (assemble (inlZ 3296)).map UInt8.toNat = inlBG := eqNL_eq _ _ inlG_bytesB

set_option maxRecDepth 100000 in
theorem inlX_plainB : (inlZ 3360).all (fun op => plainB op && MLDSA.KS.Evm2.evm1B op) = true := by decide +kernel
set_option maxRecDepth 100000 in
theorem inlG_plainB : (inlZ 3296).all (fun op => plainB op && MLDSA.KS.Evm2.evm1B op) = true := by decide +kernel

theorem inl_plain (zs : Nat) (h : (inlZ zs).all (fun op => plainB op && MLDSA.KS.Evm2.evm1B op) = true) :
    ∀ op ∈ inlZ zs, Plain op ∧ MLDSA.KS.Evm2.evm1B op = true := by
  intro op ho
  have := List.all_eq_true.mp h op ho
  simp only [Bool.and_eq_true] at this
  exact ⟨plain_of op this.1, this.2⟩

/-! Calldata standing for the memory of the host. -/

def relocA (zs x : Nat) : Nat := if 24 ≤ x ∧ x < 2072 then rowsZ zs ((x - 24) / 32) + (x - 24) % 32 else x

def cdOf (zs : Nat) (M : Nat → Nat) : Nat → UInt8 := fun x => UInt8.ofNat (M (relocA zs x))

theorem cdOf_word (zs : Nat) (M : Nat → Nat) (hM : ∀ a, M a < 256) (n : Nat) (hn : n < 64) :
    cdword (cdOf zs M) (24 + 32 * n) = wordAt M (rowsZ zs n) := by
  rw [cdword_eq, wordAt_eq]
  apply wordN_shift
  intro i hi
  simp only [cdOf, u8, relocA]
  rw [if_pos (by omega), show (24 + 32 * n + i - 24) / 32 = n by omega,
    show (24 + 32 * n + i - 24) % 32 = i by omega, Nat.mod_eq_of_lt (hM _)]

theorem cdOf_mask (zs : Nat) (M : Nat → Nat) (hM : ∀ a, M a < 256) : cdword (cdOf zs M) 2072 = wordAt M 2072 := by
  rw [cdword_eq, wordAt_eq]
  apply wordN_congr
  intro i hi
  simp only [cdOf, u8, relocA]
  rw [if_neg (by omega), Nat.mod_eq_of_lt (hM _)]

theorem rowsZ_ge (zs n : Nat) (hz : 2040 ≤ zs) : 2072 ≤ rowsZ zs n := by unfold rowsZ; omega

theorem inl_inverse (zs : Nat) (hz : 2040 ≤ zs) (cd' : Nat → UInt8) (M : Nat → Nat) (hM : ∀ a, M a < 256)
    (y : Nat → Nat → Nat) (hy : ∀ n l, y n l < 8380417)
    (hrow : ∀ n, n < 64 → wordAt M (rowsZ zs n) = pk (y n 0) (y n 1) (y n 2) (y n 3)) (S : List Nat) :
    ∃ st mem', st.length = 7 ∧ run cd' (inlZ zs) (.running ⟨S, M⟩) = .running ⟨st ++ S, mem'⟩ ∧
      Fixed M mem' ∧ (∀ a, mem' a < 256) ∧ ∀ b, b < 128 → mem' b = w1Byte y (wordAt M 2072) b := by
  let cd := cdOf zs M
  have hcd : CdIn cd y := ⟨hy, fun n hn => by rw [cdOf_word zs M hM n hn, hrow n hn]⟩
  -- the inlined code reads what the original reads from calldata
  have hl : ∀ a ∈ loadsOf invBody, wordAt M (rowFZ zs a) = cdword cd a ∧ 2072 ≤ rowFZ zs a := by
    intro a ha
    have h := List.all_eq_true.mp loads_body a ha
    unfold loadOK at h
    simp only [Bool.or_eq_true, beq_iff_eq, Bool.and_eq_true, decide_eq_true_eq] at h
    rcases h with rfl | ⟨⟨h1, h2⟩, h3⟩
    · exact ⟨(cdOf_mask zs M hM).symm, by simp [rowFZ]⟩
    · have hn : a = 24 + 32 * ((a - 24) / 32) := by omega
      have hr : rowFZ zs a = rowsZ zs ((a - 24) / 32) := by unfold rowFZ; rw [if_neg (by omega)]
      refine ⟨?_, by rw [hr]; exact rowsZ_ge zs _ hz⟩
      rw [hr, hn, cdOf_word zs M hM _ (by omega)]
      rw [show (24 + 32 * ((a - 24) / 32) - 24) / 32 = (a - 24) / 32 by omega]
  have htr := inl_run cd cd' (rowFZ zs) M invBody.length invBody (Nat.le_refl _) okB_body hl S M (fun _ _ => rfl)
  -- the original from the empty stack
  have hpre := cols_run cd y hcd M
  have htail := tail_spec y M hM cd
  rw [tail_split, run_append] at htail
  have hnr : ∀ op ∈ tailBody, op ≠ .ret := by
    intro op ho e
    have := List.all_eq_true.mp noret_body op (by unfold invBody; simp [ho])
    rw [e] at this; simp at this
  rcases run_noret cd tailBody hnr ⟨tailStack y, memCols y M⟩ with hf | ⟨s, hs⟩
  · rw [hf, run_failed] at htail; cases htail
  · have hbody : run cd invBody (.running ⟨[], M⟩) = .running s := by
      unfold invBody; rw [run_append, hpre]; exact hs
    rw [hs] at htail
    have hout : (List.range 128).map (fun i => s.mem (0 + i)) =
        (List.range 128).map fun b => w1Byte y (cdword cd 2072) b := by
      simp only [run, List.foldl, step] at htail
      exact Result.returned.inj htail
    have hlen : s.stack.length = 7 := by
      rw [run_len cd invBody [] M s hbody]; exact len_body
    have hfix : Fixed M s.mem := okB_fixed cd M invBody.length invBody (Nat.le_refl _) okB_body [] M
      (fun _ _ => rfl) s.stack s.mem hbody
    have hext := run_ext cd invBody [] S M s.stack s.mem hbody
    refine ⟨s.stack, s.mem, hlen, ?_, hfix, run_bytes cd invBody [] M hM s hbody, ?_⟩
    · unfold inlZ; rw [htr]; exact hext
    · intro b hb
      have := congrArg (fun L => L.getD b 0) hout
      simp only [List.getD_eq_getElem?_getD, List.getElem?_map, List.getElem?_range hb, Option.map_some,
        Option.getD_some, Nat.zero_add] at this
      rw [this, cdOf_mask zs M hM]

end MLDSA.KS.Inv
