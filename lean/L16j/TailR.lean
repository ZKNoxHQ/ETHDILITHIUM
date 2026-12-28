/- SPDX-License-Identifier: MIT
   L16j: L16g's tail of DFS44G3 / DFS44G3C in the 2048-byte raw mode: the same four response calls, guard, forward
   kernel on the 64 loaded words, key call and rows as L16g/Tail.lean, with the challenge memory of the raw copy
   loop (`rawMem`, L16j/Raw.lean) in place of the slot copies of the 128-byte mode (`chMem`). -/
import L16j.Raw
import L16g.Tail
import L16j.RespR

set_option autoImplicit false

namespace L16j
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Deep
open L16b (Arg aval decIn fwdIn fwdOut fwdE residVals fwdVal guardVal accAfter guardWords zfM failReply Code44)
open L16g.T (TCode ldW ρC ldStack_eq drop128_split pLdM pRcF rows_run colSt tailReply finAddr finIn
  word_congr)

/-- The values that the forward kernel on the raw challenge leaves. -/
def fCR (f : Arg → Nat) (mem : Nat → Nat) : Arg → Nat := fwdVal (ρC f (rawMem mem)) (ldW (rawMem mem))

/-- The memory before the call of the key contract (raw mode). -/
def kMemR (f : Arg → Nat) (mem : Nat → Nat) : Nat → Nat := mstoreAll (rawMem mem) (colSt 4 (fCR f mem))

/-- The memory after the call of the key contract (raw mode). -/
def kOutR (f : Arg → Nat) (mem : Nat → Nat) (out : List Nat) : Nat → Nat :=
  writeMem (kMemR f mem) 0xcc0 (List.take 0x2000 out)

/-- From the challenge stage's end to the JUMPDEST of s_inv on row 0, raw mode. -/
theorem ch_key_runR (E : Env3) (TC : TCode E) (C44 : Code44 E) (f : Arg → Nat)
    (hf : ∀ i, i < 24 → f (.v i) = residVals.getD i 0) (M : Nat → Nat) (S : List Nat) (rds : Nat) (buf : List Nat)
    (hsz : wordAt M 0x860 = 2048) (out1 : List Nat)
    (hc1 : E.toEnv.call (wordAt (kMemR f M) 0x920) (readMem (kMemR f M) 0xcc0 0x2800) = some out1)
    (hl1 : out1.length = 8192) :
    Run E ⟨21192, (fwdOut.tail.drop 128).map f ++ S, M, rds⟩ buf
      ⟨39897, wordAt (kOutR f M out1) 0xc40 :: 0x59ed :: ((fwdOut.tail.drop 128).map (fCR f M) ++ S),
        kOutR f M out1, out1.length⟩ out1 := by
  have c := raw_run E TC ((fwdOut.tail.drop 128).map f ++ S) M rds buf hsz
  have l := pLdM E TC f S (rawMem M) rds buf
  rw [ldStack_eq] at l
  have fw := L16b.fwd_entry E C44 (ρC f (rawMem M)) (rawMem M) S rds buf (ldW (rawMem M))
    (fun i hi => by unfold ρC; rw [if_pos (by omega)]; exact hf i hi)
    (fun v hv => by unfold ρC; rw [if_neg (by omega), if_neg (by omega)]; congr 1; omega)
    (TC.jd 22660 (by decide))
  have e28 : ρC f (rawMem M) 28 = 22660 := rfl
  rw [e28] at fw
  have k := pRcF E TC (fCR f M) S (rawMem M) rds buf out1 hc1 (by rw [hl1]; rfl)
  exact run_trans c (run_trans l (run_trans fw k))

theorem fCR_res (f : Arg → Nat) (hf : ∀ i, i < 24 → f (.v i) = residVals.getD i 0) (M : Nat → Nat) :
    ∀ i, i < 24 → fCR f M (.v i) = residVals.getD i 0 := by
  intro i hi
  show (if i < 93 then ρC f (rawMem M) i else _) = _
  rw [if_pos (by omega)]; unfold ρC; rw [if_pos (by omega)]; exact hf i hi

/-- **The tail of DFS44G3 in the raw mode, on the bytecode** (L16g's `tail_run` with the record size 2048 and any
    returndata size at the entry). -/
theorem tail_runR (E : Env3) (TC : TCode E) (C44 : Code44 E) (CI : CodeAt E.toEnv.code 39897 L16c.invB)
    (M : Nat → Nat) (S buf : List Nat) (rds : Nat)
    (hb : ∀ x, M x < 256) (hz : ∀ x, 154 ≤ x → x < 160 → M x = 0) (hsz : wordAt M 0x860 = 2048) :
    ∃ (w : Nat → Nat → Nat) (D : Nat → Nat → Nat) (M4 : Nat → Nat) (f3 : Arg → Nat),
      (∀ r, r < 4 → ((∀ j, j < 4 → w r j &&& guardWords.getD j 0 = 0) ↔
        ∀ F, F < 256 → MLDSA.KS.L5e.InR (zfM (D r) F))) ∧
      (∀ r, r < 4 → ∀ i, i < 576 → D r (10912 + i) = M (10912 + 576 * r + i)) ∧
      (∀ r n, r < 4 → n < 64 →
        wordAt M4 (3264 + 2048 * r + 32 * n) = L16b.S16a.fwdE (L16b.S16a.xword (L16b.liftF (D r))) n) ∧
      (∀ x, (x < 160 ∨ 213 ≤ x) → (x < 3264 ∨ 11520 ≤ x) → M4 x = M x) ∧ (∀ x, M4 x < 256) ∧
      (∀ i, i < 24 → f3 (.v i) = residVals.getD i 0) ∧
      (guardVal (accAfter w 0) (accAfter w 1) (accAfter w 2) (accAfter w 3) ≠ 0 →
        RunEnd E ⟨19049, S, M, rds⟩ buf (.ret (failReply M4))) ∧
      (guardVal (accAfter w 0) (accAfter w 1) (accAfter w 2) (accAfter w 3) = 0 →
        ∀ (out1 out2 : List Nat),
          E.toEnv.call (wordAt (kMemR f3 M4) 0x920) (readMem (kMemR f3 M4) 0xcc0 0x2800) = some out1 →
          out1.length = 8192 →
          E.toEnv.call (finAddr (kOutR f3 M4 out1)) (finIn (kOutR f3 M4 out1)) = some out2 → out2.length = 136 →
          RunEnd E ⟨19049, S, M, rds⟩ buf (.ret (tailReply (kOutR f3 M4 out1) out2))) := by
  obtain ⟨w, D, M4, f3, hg, hD, hE, hfr, hb4, hacc, hres, R⟩ := L16g.T.resp_runR E TC C44 M S buf rds hb hz
  refine ⟨w, D, M4, f3, hg, hD, hE, hfr, hb4, hres, ?_, ?_⟩
  · intro hne
    rw [drop128_split, hacc 3 (by omega), hacc 2 (by omega), hacc 1 (by omega), hacc 0 (by omega)] at R
    exact run_end R (L16b.guard_reject E C44 _ _ _ _ _ M4 rds buf hne)
  · intro heq out1 out2 hc1 hl1 hc2 hl2
    have G := L16b.guard_ok E C44 _ _ _ _ ((fwdOut.tail.drop 132).map f3 ++ S) M4 rds buf heq
    rw [← hacc 3 (by omega), ← hacc 2 (by omega), ← hacc 1 (by omega), ← hacc 0 (by omega), ← drop128_split] at G
    have hsz4 : wordAt M4 0x860 = 2048 := by
      rw [← hsz]; exact word_congr _ _ _ (fun i h1 h2 => hfr _ (by omega) (by omega))
    have K := ch_key_runR E TC C44 f3 hres M4 S rds buf hsz4 out1 hc1 hl1
    have W := rows_run E TC CI (fCR f3 M4) (fCR_res f3 hres M4) (kOutR f3 M4 out1) S out1.length out1 out2 hc2 hl2
    have G' := run_trans R G
    exact run_end G' (run_end K W)

end L16j
