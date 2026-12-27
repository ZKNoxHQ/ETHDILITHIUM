/- SPDX-License-Identifier: MIT
   L4e: the runs of the inlined helper that read the calldata size or copy the calldata at an offset held in
   memory, written out by hand (L2d's `Helper/U/Hand.lean`, relocated by +1130). The calldata size is
   `n + 32` (marker word, then the input of n bytes).
   - `dispatch_long`: pc 1384 to 1807 when the size is at least 168 and not 864 or 1120 (n not 832, 1088):
     the dispatch on the size falls through to SPONGE (1798) and past the test `size < 168`. Unlike L2's
     helper there is no 800-byte route on the SHAKE path.
   - `cont_full`, `cont_short`: from the end of the rounds (13527) with the label 1853 (CONTINUE).
   - `bridge_lo`, `bridge_hi`: the test `(size - 32) mod 136 < 56` at 14312. -/
import L4e.Out
import MLDSA.KS.Helper.U.Hand

set_option autoImplicit false

namespace MLDSA.KS.Helper.G
open MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4

attribute [local irreducible] wadd wsub wand wmod wordAt cdword writeMem mstore

/-- A straight segment of the image. -/
theorem run_segH (E : Env3) (jds : List Nat) (hE : HCode E jds) (pc : Nat) (P : List Op)
    (hc : codeOK pc ((assemble P).map UInt8.toNat) = true ∧ seg3OK P = true)
    (st : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat) (st' : List Nat) (mem' : Nat → Nat)
    (pc' : Nat) (hpc : pc + (assemble P).length = pc')
    (h : ∀ m, ∃ m', run1 E P (.running ⟨st, mem⟩, m) = (.running ⟨st', mem'⟩, m')) :
    Run E ⟨pc, st, mem, rds⟩ buf ⟨pc', st', mem', rds⟩ buf := by
  intro m
  obtain ⟨m', e⟩ := h m
  subst hpc
  exact ⟨m', P.length, seg4_run E P (seg3OK_sound _ hc.2) pc st mem rds m st' mem' m' buf
    (codeOK_at _ hE.code _ pc hc.1) e⟩

/-! The dispatch on the size. -/

theorem k1384 : codeOK 1384 ((assemble (dEq 130 18032)).map UInt8.toNat) = true ∧ seg3OK (dEq 130 18032) = true ∧
    (assemble (dEq 130 18032)).length = 7 := by decide +kernel

def d1392 : List Op := [.push 2 864, .other 54, .sub,
  .push 32 115792089237316195423570985008687907853269984665640564039457584007913129639679, .and, .other 21, .push 2 14860]

theorem k1392 : codeOK 1392 ((assemble d1392).map UInt8.toNat) = true ∧ seg3OK d1392 = true ∧
    (assemble d1392).length = 43 := by decide +kernel

theorem k1436 : codeOK 1436 ((assemble (dEq 80 17814)).map UInt8.toNat) = true ∧ seg3OK (dEq 80 17814) = true := by
  decide +kernel
theorem k1444 : codeOK 1444 ((assemble (dEq 96 17657)).map UInt8.toNat) = true ∧ seg3OK (dEq 96 17657) = true := by
  decide +kernel
theorem k1452 : codeOK 1452 ((assemble (dEq 64 16922)).map UInt8.toNat) = true ∧ seg3OK (dEq 64 16922) = true := by
  decide +kernel
theorem k1460 : codeOK 1460 ((assemble (dLt 136 14326)).map UInt8.toNat) = true ∧ seg3OK (dLt 136 14326) = true := by
  decide +kernel

def d1468 : List Op := [.push 2 1798]

theorem k1468 : codeOK 1468 ((assemble d1468).map UInt8.toNat) = true ∧ seg3OK d1468 = true := by decide +kernel

theorem k1799 : codeOK 1799 ((assemble (dLt 168 1820)).map UInt8.toNat) = true ∧ seg3OK (dLt 168 1820) = true := by
  decide +kernel

theorem b57 : ∀ p ∈ ([1391, 1435, 1443, 1451, 1459, 1467, 1806, 1877, 14321] : List Nat), codeOK p [0x57] = true := by
  decide +kernel

theorem b5b : ∀ p ∈ ([1798, 1853, 14090] : List Nat), codeOK p [0x5b] = true := by decide +kernel

theorem b56 : ∀ p ∈ ([1471, 13528] : List Nat), codeOK p [0x56] = true := by decide +kernel

set_option maxRecDepth 100000 in
theorem r1392 (E : Env3) (st : List Nat) (mem : Nat → Nat) (m : Nat) : ∃ m',
    run1 E d1392 (.running ⟨st, mem⟩, m) = (.running ⟨14860 :: (if wand
      115792089237316195423570985008687907853269984665640564039457584007913129639679 (wsub E.cdsize 864) = 0
      then 1 else 0) :: st, mem⟩, m') := ⟨_, rfl⟩

set_option maxRecDepth 100000 in
theorem r1468 (E : Env3) (st : List Nat) (mem : Nat → Nat) (m : Nat) : ∃ m',
    run1 E d1468 (.running ⟨st, mem⟩, m) = (.running ⟨1798 :: st, mem⟩, m') := ⟨_, rfl⟩

theorem jd_of (E : Env3) (hE : HCode E sJds) (d : Nat) (h : d ∈ sJds := by decide) : E.toEnv.jd d = true :=
  hE.jd d h

theorem mask_ne (n : Nat) (hn : n < 2 ^ 256) (h1 : n ≠ 864) (h2 : n ≠ 1120) :
    wand 115792089237316195423570985008687907853269984665640564039457584007913129639679 (wsub n 864) ≠ 0 := by
  generalize hd : wsub n 864 = d
  have hdlt : d < 2 ^ 256 := by rw [← hd]; unfold wsub W; exact Nat.mod_lt _ (by decide)
  have hd2 : d ≠ 0 ∧ d ≠ 256 := by
    rw [← hd]; unfold wsub W
    by_cases hb : 864 ≤ n
    · rw [show n + (2 ^ 256 - 864 % 2 ^ 256) = (n - 864) + 2 ^ 256 by rw [Nat.mod_eq_of_lt (by decide)]; omega,
        Nat.add_mod_right, Nat.mod_eq_of_lt (by omega)]
      omega
    · rw [Nat.mod_eq_of_lt (by rw [Nat.mod_eq_of_lt (by decide)]; omega), Nat.mod_eq_of_lt (by decide)]
      omega
  have key := maskG d hdlt hd2.1 hd2.2
  have hM : (2 ^ 256 - 1) ^^^ 2 ^ 8 = (115792089237316195423570985008687907853269984665640564039457584007913129639679 : Nat) := by
    decide
  rw [hM] at key
  rw [wand_eq]
  exact key

/-- **The dispatch** for a size of at least 168 other than 864 and 1120. -/
theorem dispatch_long (E : Env3) (hE : HCode E sJds) (hn : 168 ≤ E.cdsize) (hn' : E.cdsize < 2 ^ 256)
    (h864 : E.cdsize ≠ 864) (h1120 : E.cdsize ≠ 1120)
    (st : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat) :
    Run E ⟨1384, st, mem, rds⟩ buf ⟨1807, st, mem, rds⟩ buf := by
  have j57 := fun p hp => codeOK_byte E sJds hE p 0x57 (b57 p hp)
  have s := run_segH E sJds hE 1384 _ ⟨k1384.1, k1384.2.1⟩ st mem rds buf _ _ 1391 rfl (rEq E 130 18032 st mem)
  replace s := run_trans s (run_jumpi_no E 1391 1392 rfl _ _ _ _ _ _ (j57 1391 (by decide)) (if_neg (by omega)))
  replace s := run_trans s (run_segH E sJds hE 1392 _ ⟨k1392.1, k1392.2.1⟩ st mem rds buf _ _ 1435 rfl (r1392 E st mem))
  replace s := run_trans s (run_jumpi_no E 1435 1436 rfl _ _ _ _ _ _ (j57 1435 (by decide))
    (if_neg (mask_ne _ hn' h864 h1120)))
  replace s := run_trans s (run_segH E sJds hE 1436 _ k1436 st mem rds buf _ _ 1443 rfl (rEq E 80 17814 st mem))
  replace s := run_trans s (run_jumpi_no E 1443 1444 rfl _ _ _ _ _ _ (j57 1443 (by decide)) (if_neg (by omega)))
  replace s := run_trans s (run_segH E sJds hE 1444 _ k1444 st mem rds buf _ _ 1451 rfl (rEq E 96 17657 st mem))
  replace s := run_trans s (run_jumpi_no E 1451 1452 rfl _ _ _ _ _ _ (j57 1451 (by decide)) (if_neg (by omega)))
  replace s := run_trans s (run_segH E sJds hE 1452 _ k1452 st mem rds buf _ _ 1459 rfl (rEq E 64 16922 st mem))
  replace s := run_trans s (run_jumpi_no E 1459 1460 rfl _ _ _ _ _ _ (j57 1459 (by decide)) (if_neg (by omega)))
  replace s := run_trans s (run_segH E sJds hE 1460 _ k1460 st mem rds buf _ _ 1467 rfl (rLt E 136 14326 st mem))
  replace s := run_trans s (run_jumpi_no E 1467 1468 rfl _ _ _ _ _ _ (j57 1467 (by decide)) (if_neg (by omega)))
  replace s := run_trans s (run_segH E sJds hE 1468 _ k1468 st mem rds buf _ _ 1471 rfl (r1468 E st mem))
  replace s := run_trans s (run_jump E 1471 1798 _ _ _ _ (codeOK_byte E sJds hE 1471 0x56 (b56 1471 (by decide)))
    (jd_of E hE 1798))
  replace s := run_trans s (run_jumpdest E 1798 1799 rfl _ _ _ _ (codeOK_byte E sJds hE 1798 0x5b (b5b 1798 (by decide))))
  replace s := run_trans s (run_segH E sJds hE 1799 _ k1799 st mem rds buf _ _ 1806 rfl (rLt E 168 1820 st mem))
  exact run_trans s (run_jumpi_no E 1806 1807 rfl _ _ _ _ _ _ (j57 1806 (by decide)) (if_neg (by omega)))

/-! CONTINUE. -/

def c1854 : List Op := [.push 2 1853, .swap 7, .push 2 288, .mload, .push 1 136, .dup 2, .push 1 80, .other 55, .dup 1,
  .push 1 136, .add, .other 54, .other 16, .push 2 14090]
def c14312 : List Op := [.push 1 32, .other 54, .sub, .mod, .other 16, .push 2 2156]

theorem k13527 : codeOK 13527 ((assemble c12397).map UInt8.toNat) = true ∧ seg3OK c12397 = true := by decide +kernel
theorem k1854 : codeOK 1854 ((assemble c1854).map UInt8.toNat) = true ∧ seg3OK c1854 = true ∧
    (assemble c1854).length = 23 := by decide +kernel
theorem k1878 : codeOK 1878 ((assemble c748).map UInt8.toNat) = true ∧ seg3OK c748 = true ∧
    (assemble c748).length = 7 := by decide +kernel
theorem k14091 : codeOK 14091 ((assemble c12961).map UInt8.toNat) = true ∧ seg3OK c12961 = true := by decide +kernel
theorem k14312 : codeOK 14312 ((assemble c14312).map UInt8.toNat) = true ∧ seg3OK c14312 = true ∧
    (assemble c14312).length = 9 := by decide +kernel

set_option maxRecDepth 100000 in
theorem r1854 (E : Env3) (w0 w1 w2 w3 w4 w5 w6 : Nat) (cs : List Nat) (mem : Nat → Nat) (m : Nat) : ∃ m',
    run1 E c1854 (.running ⟨w1 :: w2 :: w3 :: w4 :: w5 :: w6 :: w0 :: cs, mem⟩, m) =
      (.running ⟨14090 :: (if E.cdsize < wadd 136 (wordAt mem 288) then 1 else 0) :: wordAt mem 288 ::
        w0 :: w1 :: w2 :: w3 :: w4 :: w5 :: w6 :: 1853 :: cs, writeMem mem 80 (blkAt E (wordAt mem 288))⟩, m') :=
  ⟨_, rfl⟩

set_option maxRecDepth 100000 in
theorem r14312 (E : Env3) (a b : Nat) (st : List Nat) (mem : Nat → Nat) (m : Nat) : ∃ m',
    run1 E c14312 (.running ⟨a :: b :: st, mem⟩, m) =
      (.running ⟨2156 :: (if wmod (wsub E.cdsize 32) a < b then 1 else 0) :: st, mem⟩, m') := ⟨_, rfl⟩

/-- From the end of the rounds with the label 1853 to pc 1853, then the copy of the block and the test. -/
theorem cont_pre (E : Env3) (hE : HCode E sJds) (w0 w1 w2 w3 w4 w5 w6 : Nat) (cs : List Nat) (mem : Nat → Nat)
    (rds : Nat) (buf : List Nat) :
    Run E ⟨13527, w0 :: w1 :: w2 :: w3 :: w4 :: w5 :: w6 :: 1853 :: cs, mem, rds⟩ buf
      ⟨1877, 14090 :: (if E.cdsize < wadd 136 (wordAt mem 288) then 1 else 0) :: wordAt mem 288 ::
        w0 :: w1 :: w2 :: w3 :: w4 :: w5 :: w6 :: 1853 :: cs, writeMem mem 80 (blkAt E (wordAt mem 288)), rds⟩ buf := by
  have s := run_segH E sJds hE 13527 _ k13527 _ mem rds buf _ _ 13528 rfl (r12397 E w0 w1 w2 w3 w4 w5 w6 1853 cs mem)
  replace s := run_trans s (run_jump E 13528 1853 _ _ _ _ (codeOK_byte E sJds hE 13528 0x56 (b56 13528 (by decide)))
    (jd_of E hE 1853))
  replace s := run_trans s (run_jumpdest E 1853 1854 rfl _ _ _ _ (codeOK_byte E sJds hE 1853 0x5b (b5b 1853 (by decide))))
  exact run_trans s (run_segH E sJds hE 1854 _ ⟨k1854.1, k1854.2.1⟩ _ mem rds buf _ _ 1877 (by rw [k1854.2.2])
    (r1854 E w0 w1 w2 w3 w4 w5 w6 cs mem))

/-- **CONTINUE, full block.** -/
theorem cont_full (E : Env3) (hE : HCode E sJds) (w0 w1 w2 w3 w4 w5 w6 : Nat) (cs : List Nat) (mem : Nat → Nat)
    (rds : Nat) (buf : List Nat) (h : ¬ E.cdsize < wadd 136 (wordAt mem 288)) :
    Run E ⟨13527, w0 :: w1 :: w2 :: w3 :: w4 :: w5 :: w6 :: 1853 :: cs, mem, rds⟩ buf
      ⟨1885, w0 :: w1 :: w2 :: w3 :: w4 :: w5 :: w6 :: 1853 :: cs,
        mstore (writeMem mem 80 (blkAt E (wordAt mem 288))) 288 (wadd 136 (wordAt mem 288)), rds⟩ buf := by
  have s := cont_pre E hE w0 w1 w2 w3 w4 w5 w6 cs mem rds buf
  replace s := run_trans s (run_jumpi_no E 1877 1878 rfl _ _ _ _ _ _
    (codeOK_byte E sJds hE 1877 0x57 (b57 1877 (by decide))) (if_neg h))
  exact run_trans s (run_segH E sJds hE 1878 _ ⟨k1878.1, k1878.2.1⟩ _ _ rds buf _ _ 1885 (by rw [k1878.2.2])
    (r748 E _ _ _))

/-- **CONTINUE, last block.** -/
theorem cont_short (E : Env3) (hE : HCode E sJds) (w0 w1 w2 w3 w4 w5 w6 : Nat) (cs : List Nat) (mem : Nat → Nat)
    (rds : Nat) (buf : List Nat) (h : E.cdsize < wadd 136 (wordAt mem 288)) :
    Run E ⟨13527, w0 :: w1 :: w2 :: w3 :: w4 :: w5 :: w6 :: 1853 :: cs, mem, rds⟩ buf
      ⟨14093, wsub E.cdsize (wordAt mem 288) :: w0 :: w1 :: w2 :: w3 :: w4 :: w5 :: w6 :: 1853 :: cs,
        writeMem mem 80 (blkAt E (wordAt mem 288)), rds⟩ buf := by
  have s := cont_pre E hE w0 w1 w2 w3 w4 w5 w6 cs mem rds buf
  replace s := run_trans s (run_jumpi_yes E 1877 14090 _ _ _ _ _
    (codeOK_byte E sJds hE 1877 0x57 (b57 1877 (by decide))) (by rw [if_pos h]; decide) (jd_of E hE 14090))
  replace s := run_trans s (run_jumpdest E 14090 14091 rfl _ _ _ _
    (codeOK_byte E sJds hE 14090 0x5b (b5b 14090 (by decide))))
  exact run_trans s (run_segH E sJds hE 14091 _ k14091 _ _ rds buf _ _ 14093 rfl (r12961 E _ _ _))

theorem wsub32 (n : Nat) (h1 : 32 ≤ n) (h2 : n < 2 ^ 256) : wsub n 32 = n - 32 := by
  unfold wsub W
  rw [show n + (2 ^ 256 - 32 % 2 ^ 256) = (n - 32) + 2 ^ 256 by rw [Nat.mod_eq_of_lt (by decide)]; omega,
    Nat.add_mod_right, Nat.mod_eq_of_lt (by omega)]

/-- The test `(size - 32) mod 136 < 56` at 14312, taken. -/
theorem bridge_lo (E : Env3) (hE : HCode E sJds) (st : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat)
    (h1 : 32 ≤ E.cdsize) (h2 : E.cdsize < 2 ^ 256) (h : (E.cdsize - 32) % 136 < 56) :
    Run E ⟨14312, 136 :: 56 :: st, mem, rds⟩ buf ⟨2156, st, mem, rds⟩ buf := by
  have s := run_segH E sJds hE 14312 _ ⟨k14312.1, k14312.2.1⟩ _ mem rds buf _ _ 14321 (by rw [k14312.2.2])
    (r14312 E 136 56 st mem)
  have e : wmod (wsub E.cdsize 32) 136 = (E.cdsize - 32) % 136 := by rw [wmod_eq _ _ (by decide), wsub32 _ h1 h2]
  exact run_trans s (run_jumpi_yes E 14321 2156 _ _ _ _ _ (codeOK_byte E sJds hE 14321 0x57 (b57 14321 (by decide)))
    (by rw [e, if_pos h]; decide) (jd_of E hE 2156))

/-- The test `(size - 32) mod 136 < 56` at 14312, not taken. -/
theorem bridge_hi (E : Env3) (hE : HCode E sJds) (st : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat)
    (h1 : 32 ≤ E.cdsize) (h2 : E.cdsize < 2 ^ 256) (h : ¬ (E.cdsize - 32) % 136 < 56) :
    Run E ⟨14312, 136 :: 56 :: st, mem, rds⟩ buf ⟨14322, st, mem, rds⟩ buf := by
  have s := run_segH E sJds hE 14312 _ ⟨k14312.1, k14312.2.1⟩ _ mem rds buf _ _ 14321 (by rw [k14312.2.2])
    (r14312 E 136 56 st mem)
  have e : wmod (wsub E.cdsize 32) 136 = (E.cdsize - 32) % 136 := by rw [wmod_eq _ _ (by decide), wsub32 _ h1 h2]
  exact run_trans s (run_jumpi_no E 14321 14322 rfl _ _ _ _ _ _ (codeOK_byte E sJds hE 14321 0x57 (b57 14321 (by decide)))
    (by rw [e, if_neg h]))

end MLDSA.KS.Helper.G
