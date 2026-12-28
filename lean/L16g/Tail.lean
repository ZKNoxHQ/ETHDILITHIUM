/- SPDX-License-Identifier: MIT
   L16g: the whole tail of DFS44G3 / DFS44G3C on the bytecode, from 19049 to the reply: the four response calls
   (`resp_run`), the guard (L16b), the challenge stage (`pChM`), the loads of the 64 challenge words (`pLdF`), the
   forward kernel on them (L16b `fwd_entry`), the call of the key contract (`pRcF`), the four rows and the
   helper call (`rows_run`). -/
import L16g.Rows

set_option autoImplicit false

namespace L16g.T
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Deep
open L16b (Arg aval decIn fwdIn fwdOut fwdE residVals fwdVal guardVal accAfter guardWords zfM failReply Code44)

/-- The challenge word X_v as the loads of the tail read it: the 28-byte window at 252 + 28 v, shifted. -/
def ldW (mem : Nat → Nat) (v : Nat) : Nat :=
  match v % 8 with
  | 0 => wordAt mem (252 + 28 * v)
  | 1 => wshr 14 (wordAt mem (252 + 28 * v))
  | 2 => wshr 28 (wordAt mem (252 + 28 * v))
  | 3 => wshl 6 (wordAt mem (252 + 28 * v))
  | 4 => wshr 24 (wordAt mem (252 + 28 * v))
  | 5 => wshl 2 (wordAt mem (252 + 28 * v))
  | 6 => wshr 12 (wordAt mem (252 + 28 * v))
  | _ => wshr 26 (wordAt mem (252 + 28 * v))

/-- The environment of the forward kernel on the challenge: the residents f, the return label of s_rc, the
    64 loaded words. -/
def ρC (f : Arg → Nat) (mem : Nat → Nat) (i : Nat) : Nat :=
  if i < 28 then f (.v i) else if i = 28 then 22660 else ldW mem (i - 29)

/-- The values that the forward kernel on the challenge leaves. -/
def fC (f : Arg → Nat) (mem : Nat → Nat) : Arg → Nat := fwdVal (ρC f (chMem mem)) (ldW (chMem mem))

/-- The memory before the call of the key contract (column 4: the challenge's forward outputs). -/
def kMem (f : Arg → Nat) (mem : Nat → Nat) : Nat → Nat := mstoreAll (chMem mem) (colSt 4 (fC f mem))

/-- The memory after the call of the key contract. -/
def kOut (f : Arg → Nat) (mem : Nat → Nat) (out : List Nat) : Nat → Nat :=
  writeMem (kMem f mem) 0xcc0 (List.take 0x2000 out)

theorem drop128_split (f : Arg → Nat) (S : List Nat) :
    (fwdOut.tail.drop 128).map f ++ S = f (.v 27) :: f (.v 26) :: f (.v 25) :: f (.v 24) :: ((fwdOut.tail.drop 132).map f ++ S) :=
  rfl

theorem ldStack_eq (f : Arg → Nat) (mem : Nat → Nat) (S : List Nat) :
    ldStack mem ((fwdOut.tail.drop 128).map f ++ S) = fwdIn.map (aval (ρC f mem)) ++ S := by
  rw [drop128_eq]
  simp [ldStack, fwdIn, ρC, ldW, aval, List.range_succ]

/-- From the challenge stage's end to the JUMPDEST of s_inv on row 0. -/
theorem ch_key_run (E : Env3) (TC : TCode E) (C44 : Code44 E) (f : Arg → Nat)
    (hf : ∀ i, i < 24 → f (.v i) = residVals.getD i 0) (M : Nat → Nat) (S : List Nat) (rds : Nat) (buf : List Nat)
    (hsz : wordAt M 0x860 = 128) (out1 : List Nat)
    (hc1 : E.toEnv.call (wordAt (kMem f M) 0x920) (readMem (kMem f M) 0xcc0 0x2800) = some out1)
    (hl1 : out1.length = 8192) :
    Run E ⟨21192, (fwdOut.tail.drop 128).map f ++ S, M, rds⟩ buf
      ⟨39897, wordAt (kOut f M out1) 0xc40 :: 0x59ed :: ((fwdOut.tail.drop 128).map (fC f M) ++ S),
        kOut f M out1, out1.length⟩ out1 := by
  have c := pChM E TC f S M rds buf (by rw [hsz]; rfl)
  have l := pLdM E TC f S (chMem M) rds buf
  rw [ldStack_eq] at l
  have fw := L16b.fwd_entry E C44 (ρC f (chMem M)) (chMem M) S rds buf (ldW (chMem M))
    (fun i hi => by unfold ρC; rw [if_pos (by omega)]; exact hf i hi)
    (fun v hv => by unfold ρC; rw [if_neg (by omega), if_neg (by omega)]; congr 1; omega)
    (TC.jd 22660 (by decide))
  have e28 : ρC f (chMem M) 28 = 22660 := rfl
  rw [e28] at fw
  have k := pRcF E TC (fC f M) S (chMem M) rds buf out1 hc1 (by rw [hl1]; rfl)
  exact run_trans c (run_trans l (run_trans fw k))

theorem fC_res (f : Arg → Nat) (hf : ∀ i, i < 24 → f (.v i) = residVals.getD i 0) (M : Nat → Nat) :
    ∀ i, i < 24 → fC f M (.v i) = residVals.getD i 0 := by
  intro i hi
  show (if i < 93 then ρC f (chMem M) i else _) = _
  rw [if_pos (by omega)]; unfold ρC; rw [if_pos (by omega)]; exact hf i hi

/-- The reply of the tail on an accepted guard: the word at 2272 or 2304 after the helper's output. -/
abbrev tailReply (W0 : Nat → Nat) (out : List Nat) : List Nat :=
  readMem (mstore (finMem W0 out) 0
    (wordAt (finMem W0 out) (if wordAt (finMem W0 out) 0 = wordAt (finMem W0 out) 0x8a0 then 0x8e0 else 0x900))) 0 32

/-- The address of the helper as the final call reads it. -/
abbrev finAddr (W0 : Nat → Nat) : Nat :=
  wordAt (mstore (mcopyM (invMem (rowW W0 3) (wordAt (rowW W0 3) 3232)) 0xc00 0 192) 0x960
    0xface650400000000000000000000000000000000000000000000000000000000) 0x880

/-- **The tail of DFS44G3 on the bytecode.** From 19049 with a memory of bytes (zero on 154..159, the record
    size 128 at 0x860): either the guard rejects (some coefficient of z out of range) and the tail returns the
    failure word, or it accepts, and with the key contract's output (8192 bytes) and the helper's output (136
    bytes) the tail returns `tailReply`. -/
theorem tail_run (E : Env3) (TC : TCode E) (C44 : Code44 E) (CI : CodeAt E.toEnv.code 39897 L16c.invB)
    (M : Nat → Nat) (S buf : List Nat)
    (hb : ∀ x, M x < 256) (hz : ∀ x, 154 ≤ x → x < 160 → M x = 0) (hsz : wordAt M 0x860 = 128) :
    ∃ (w : Nat → Nat → Nat) (D : Nat → Nat → Nat) (M4 : Nat → Nat) (f3 : Arg → Nat),
      (∀ r, r < 4 → ((∀ j, j < 4 → w r j &&& guardWords.getD j 0 = 0) ↔
        ∀ F, F < 256 → MLDSA.KS.L5e.InR (zfM (D r) F))) ∧
      (∀ r, r < 4 → ∀ i, i < 576 → D r (10912 + i) = M (10912 + 576 * r + i)) ∧
      (∀ r n, r < 4 → n < 64 →
        wordAt M4 (3264 + 2048 * r + 32 * n) = L16b.S16a.fwdE (L16b.S16a.xword (L16b.liftF (D r))) n) ∧
      (∀ x, (x < 160 ∨ 213 ≤ x) → (x < 3264 ∨ 11520 ≤ x) → M4 x = M x) ∧ (∀ x, M4 x < 256) ∧
      (∀ i, i < 24 → f3 (.v i) = residVals.getD i 0) ∧
      (guardVal (accAfter w 0) (accAfter w 1) (accAfter w 2) (accAfter w 3) ≠ 0 →
        RunEnd E ⟨19049, S, M, 136⟩ buf (.ret (failReply M4))) ∧
      (guardVal (accAfter w 0) (accAfter w 1) (accAfter w 2) (accAfter w 3) = 0 →
        ∀ (out1 out2 : List Nat),
          E.toEnv.call (wordAt (kMem f3 M4) 0x920) (readMem (kMem f3 M4) 0xcc0 0x2800) = some out1 →
          out1.length = 8192 →
          E.toEnv.call (finAddr (kOut f3 M4 out1)) (finIn (kOut f3 M4 out1)) = some out2 → out2.length = 136 →
          RunEnd E ⟨19049, S, M, 136⟩ buf (.ret (tailReply (kOut f3 M4 out1) out2))) := by
  obtain ⟨w, D, M4, f3, hg, hD, hE, hfr, hb4, hacc, hres, R⟩ := resp_run E TC C44 M S buf hb hz
  refine ⟨w, D, M4, f3, hg, hD, hE, hfr, hb4, hres, ?_, ?_⟩
  · intro hne
    rw [drop128_split, hacc 3 (by omega), hacc 2 (by omega), hacc 1 (by omega), hacc 0 (by omega)] at R
    exact run_end R (L16b.guard_reject E C44 _ _ _ _ _ M4 136 buf hne)
  · intro heq out1 out2 hc1 hl1 hc2 hl2
    have G := L16b.guard_ok E C44 _ _ _ _ ((fwdOut.tail.drop 132).map f3 ++ S) M4 136 buf heq
    rw [← hacc 3 (by omega), ← hacc 2 (by omega), ← hacc 1 (by omega), ← hacc 0 (by omega), ← drop128_split] at G
    have hsz4 : wordAt M4 0x860 = 128 := by
      rw [← hsz]; exact word_congr _ _ _ (fun i h1 h2 => hfr _ (by omega) (by omega))
    have K := ch_key_run E TC C44 f3 hres M4 S 136 buf hsz4 out1 hc1 hl1
    have W := rows_run E TC CI (fC f3 M4) (fC_res f3 hres M4) (kOut f3 M4 out1) S out1.length out1 out2 hc2 hl2
    have G' := run_trans R G
    exact run_end G' (run_end K W)

end L16g.T
