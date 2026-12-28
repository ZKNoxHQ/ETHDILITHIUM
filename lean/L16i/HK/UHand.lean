/- SPDX-License-Identifier: MIT
   L16i port (tools/l16i_hk.py) of L4e/UHand.lean to the helper of DFS44G3 at 1135 (pcs +5).
   L4e: the runs of the inlined helper that read the calldata size or copy the calldata at an offset held in
   memory, written out by hand (L2d's `Helper/U/Hand.lean`, relocated by +1135). The calldata size is
   `n + 32` (marker word, then the input of n bytes).
   - `dispatch_long`: pc 1389 to 1812 when the size is at least 168 and not 864 or 1120 (n not 832, 1088):
     the dispatch on the size falls through to SPONGE (1803) and past the test `size < 168`. Unlike L2's
     helper there is no 800-byte route on the SHAKE path.
   - `cont_full`, `cont_short`: from the end of the rounds (13532) with the label 1858 (CONTINUE).
   - `bridge_lo`, `bridge_hi`: the test `(size - 32) mod 136 < 56` at 14317. -/
import L16i.HK.Out
import MLDSA.KS.Helper.U.Hand

set_option autoImplicit false

namespace MLDSA.KS.Helper.GS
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

theorem k1384 : codeOK 1389 ((assemble (dEq 130 18037)).map UInt8.toNat) = true ∧ seg3OK (dEq 130 18037) = true ∧
    (assemble (dEq 130 18037)).length = 7 := by decide +kernel

def d1392 : List Op := [.push 2 864, .other 54, .sub,
  .push 32 115792089237316195423570985008687907853269984665640564039457584007913129639679, .and, .other 21, .push 2 14865]

theorem k1392 : codeOK 1397 ((assemble d1392).map UInt8.toNat) = true ∧ seg3OK d1392 = true ∧
    (assemble d1392).length = 43 := by decide +kernel

theorem k1436 : codeOK 1441 ((assemble (dEq 80 17819)).map UInt8.toNat) = true ∧ seg3OK (dEq 80 17819) = true := by
  decide +kernel
theorem k1444 : codeOK 1449 ((assemble (dEq 96 17662)).map UInt8.toNat) = true ∧ seg3OK (dEq 96 17662) = true := by
  decide +kernel
theorem k1452 : codeOK 1457 ((assemble (dEq 64 16927)).map UInt8.toNat) = true ∧ seg3OK (dEq 64 16927) = true := by
  decide +kernel
theorem k1460 : codeOK 1465 ((assemble (dLt 136 14331)).map UInt8.toNat) = true ∧ seg3OK (dLt 136 14331) = true := by
  decide +kernel

def d1468 : List Op := [.push 2 1803]

theorem k1468 : codeOK 1473 ((assemble d1468).map UInt8.toNat) = true ∧ seg3OK d1468 = true := by decide +kernel

theorem k1799 : codeOK 1804 ((assemble (dLt 168 1825)).map UInt8.toNat) = true ∧ seg3OK (dLt 168 1825) = true := by
  decide +kernel

theorem b57 : ∀ p ∈ ([1396, 1440, 1448, 1456, 1464, 1472, 1811, 1882, 14326] : List Nat), codeOK p [0x57] = true := by
  decide +kernel

theorem b5b : ∀ p ∈ ([1803, 1858, 14095] : List Nat), codeOK p [0x5b] = true := by decide +kernel

theorem b56 : ∀ p ∈ ([1476, 13533] : List Nat), codeOK p [0x56] = true := by decide +kernel

set_option maxRecDepth 100000 in
theorem r1392 (E : Env3) (st : List Nat) (mem : Nat → Nat) (m : Nat) : ∃ m',
    run1 E d1392 (.running ⟨st, mem⟩, m) = (.running ⟨14865 :: (if wand
      115792089237316195423570985008687907853269984665640564039457584007913129639679 (wsub E.cdsize 864) = 0
      then 1 else 0) :: st, mem⟩, m') := ⟨_, rfl⟩

set_option maxRecDepth 100000 in
theorem r1468 (E : Env3) (st : List Nat) (mem : Nat → Nat) (m : Nat) : ∃ m',
    run1 E d1468 (.running ⟨st, mem⟩, m) = (.running ⟨1803 :: st, mem⟩, m') := ⟨_, rfl⟩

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
    Run E ⟨1389, st, mem, rds⟩ buf ⟨1812, st, mem, rds⟩ buf := by
  have j57 := fun p hp => codeOK_byte E sJds hE p 0x57 (b57 p hp)
  have s := run_segH E sJds hE 1389 _ ⟨k1384.1, k1384.2.1⟩ st mem rds buf _ _ 1396 rfl (rEq E 130 18037 st mem)
  replace s := run_trans s (run_jumpi_no E 1396 1397 rfl _ _ _ _ _ _ (j57 1396 (by decide)) (if_neg (by omega)))
  replace s := run_trans s (run_segH E sJds hE 1397 _ ⟨k1392.1, k1392.2.1⟩ st mem rds buf _ _ 1440 rfl (r1392 E st mem))
  replace s := run_trans s (run_jumpi_no E 1440 1441 rfl _ _ _ _ _ _ (j57 1440 (by decide))
    (if_neg (mask_ne _ hn' h864 h1120)))
  replace s := run_trans s (run_segH E sJds hE 1441 _ k1436 st mem rds buf _ _ 1448 rfl (rEq E 80 17819 st mem))
  replace s := run_trans s (run_jumpi_no E 1448 1449 rfl _ _ _ _ _ _ (j57 1448 (by decide)) (if_neg (by omega)))
  replace s := run_trans s (run_segH E sJds hE 1449 _ k1444 st mem rds buf _ _ 1456 rfl (rEq E 96 17662 st mem))
  replace s := run_trans s (run_jumpi_no E 1456 1457 rfl _ _ _ _ _ _ (j57 1456 (by decide)) (if_neg (by omega)))
  replace s := run_trans s (run_segH E sJds hE 1457 _ k1452 st mem rds buf _ _ 1464 rfl (rEq E 64 16927 st mem))
  replace s := run_trans s (run_jumpi_no E 1464 1465 rfl _ _ _ _ _ _ (j57 1464 (by decide)) (if_neg (by omega)))
  replace s := run_trans s (run_segH E sJds hE 1465 _ k1460 st mem rds buf _ _ 1472 rfl (rLt E 136 14331 st mem))
  replace s := run_trans s (run_jumpi_no E 1472 1473 rfl _ _ _ _ _ _ (j57 1472 (by decide)) (if_neg (by omega)))
  replace s := run_trans s (run_segH E sJds hE 1473 _ k1468 st mem rds buf _ _ 1476 rfl (r1468 E st mem))
  replace s := run_trans s (run_jump E 1476 1803 _ _ _ _ (codeOK_byte E sJds hE 1476 0x56 (b56 1476 (by decide)))
    (jd_of E hE 1803))
  replace s := run_trans s (run_jumpdest E 1803 1804 rfl _ _ _ _ (codeOK_byte E sJds hE 1803 0x5b (b5b 1803 (by decide))))
  replace s := run_trans s (run_segH E sJds hE 1804 _ k1799 st mem rds buf _ _ 1811 rfl (rLt E 168 1825 st mem))
  exact run_trans s (run_jumpi_no E 1811 1812 rfl _ _ _ _ _ _ (j57 1811 (by decide)) (if_neg (by omega)))

/-! CONTINUE. -/

def c1854 : List Op := [.push 2 1858, .swap 7, .push 2 288, .mload, .push 1 136, .dup 2, .push 1 80, .other 55, .dup 1,
  .push 1 136, .add, .other 54, .other 16, .push 2 14095]
def c14312 : List Op := [.push 1 32, .other 54, .sub, .mod, .other 16, .push 2 2161]

theorem k13527 : codeOK 13532 ((assemble c12397).map UInt8.toNat) = true ∧ seg3OK c12397 = true := by decide +kernel
theorem k1854 : codeOK 1859 ((assemble c1854).map UInt8.toNat) = true ∧ seg3OK c1854 = true ∧
    (assemble c1854).length = 23 := by decide +kernel
theorem k1878 : codeOK 1883 ((assemble c748).map UInt8.toNat) = true ∧ seg3OK c748 = true ∧
    (assemble c748).length = 7 := by decide +kernel
theorem k14091 : codeOK 14096 ((assemble c12961).map UInt8.toNat) = true ∧ seg3OK c12961 = true := by decide +kernel
theorem k14312 : codeOK 14317 ((assemble c14312).map UInt8.toNat) = true ∧ seg3OK c14312 = true ∧
    (assemble c14312).length = 9 := by decide +kernel

set_option maxRecDepth 100000 in
theorem r1854 (E : Env3) (w0 w1 w2 w3 w4 w5 w6 : Nat) (cs : List Nat) (mem : Nat → Nat) (m : Nat) : ∃ m',
    run1 E c1854 (.running ⟨w1 :: w2 :: w3 :: w4 :: w5 :: w6 :: w0 :: cs, mem⟩, m) =
      (.running ⟨14095 :: (if E.cdsize < wadd 136 (wordAt mem 288) then 1 else 0) :: wordAt mem 288 ::
        w0 :: w1 :: w2 :: w3 :: w4 :: w5 :: w6 :: 1858 :: cs, writeMem mem 80 (blkAt E (wordAt mem 288))⟩, m') :=
  ⟨_, rfl⟩

set_option maxRecDepth 100000 in
theorem r14312 (E : Env3) (a b : Nat) (st : List Nat) (mem : Nat → Nat) (m : Nat) : ∃ m',
    run1 E c14312 (.running ⟨a :: b :: st, mem⟩, m) =
      (.running ⟨2161 :: (if wmod (wsub E.cdsize 32) a < b then 1 else 0) :: st, mem⟩, m') := ⟨_, rfl⟩

/-- From the end of the rounds with the label 1858 to pc 1858, then the copy of the block and the test. -/
theorem cont_pre (E : Env3) (hE : HCode E sJds) (w0 w1 w2 w3 w4 w5 w6 : Nat) (cs : List Nat) (mem : Nat → Nat)
    (rds : Nat) (buf : List Nat) :
    Run E ⟨13532, w0 :: w1 :: w2 :: w3 :: w4 :: w5 :: w6 :: 1858 :: cs, mem, rds⟩ buf
      ⟨1882, 14095 :: (if E.cdsize < wadd 136 (wordAt mem 288) then 1 else 0) :: wordAt mem 288 ::
        w0 :: w1 :: w2 :: w3 :: w4 :: w5 :: w6 :: 1858 :: cs, writeMem mem 80 (blkAt E (wordAt mem 288)), rds⟩ buf := by
  have s := run_segH E sJds hE 13532 _ k13527 _ mem rds buf _ _ 13533 rfl (r12397 E w0 w1 w2 w3 w4 w5 w6 1858 cs mem)
  replace s := run_trans s (run_jump E 13533 1858 _ _ _ _ (codeOK_byte E sJds hE 13533 0x56 (b56 13533 (by decide)))
    (jd_of E hE 1858))
  replace s := run_trans s (run_jumpdest E 1858 1859 rfl _ _ _ _ (codeOK_byte E sJds hE 1858 0x5b (b5b 1858 (by decide))))
  exact run_trans s (run_segH E sJds hE 1859 _ ⟨k1854.1, k1854.2.1⟩ _ mem rds buf _ _ 1882 (by rw [k1854.2.2])
    (r1854 E w0 w1 w2 w3 w4 w5 w6 cs mem))

/-- **CONTINUE, full block.** -/
theorem cont_full (E : Env3) (hE : HCode E sJds) (w0 w1 w2 w3 w4 w5 w6 : Nat) (cs : List Nat) (mem : Nat → Nat)
    (rds : Nat) (buf : List Nat) (h : ¬ E.cdsize < wadd 136 (wordAt mem 288)) :
    Run E ⟨13532, w0 :: w1 :: w2 :: w3 :: w4 :: w5 :: w6 :: 1858 :: cs, mem, rds⟩ buf
      ⟨1890, w0 :: w1 :: w2 :: w3 :: w4 :: w5 :: w6 :: 1858 :: cs,
        mstore (writeMem mem 80 (blkAt E (wordAt mem 288))) 288 (wadd 136 (wordAt mem 288)), rds⟩ buf := by
  have s := cont_pre E hE w0 w1 w2 w3 w4 w5 w6 cs mem rds buf
  replace s := run_trans s (run_jumpi_no E 1882 1883 rfl _ _ _ _ _ _
    (codeOK_byte E sJds hE 1882 0x57 (b57 1882 (by decide))) (if_neg h))
  exact run_trans s (run_segH E sJds hE 1883 _ ⟨k1878.1, k1878.2.1⟩ _ _ rds buf _ _ 1890 (by rw [k1878.2.2])
    (r748 E _ _ _))

/-- **CONTINUE, last block.** -/
theorem cont_short (E : Env3) (hE : HCode E sJds) (w0 w1 w2 w3 w4 w5 w6 : Nat) (cs : List Nat) (mem : Nat → Nat)
    (rds : Nat) (buf : List Nat) (h : E.cdsize < wadd 136 (wordAt mem 288)) :
    Run E ⟨13532, w0 :: w1 :: w2 :: w3 :: w4 :: w5 :: w6 :: 1858 :: cs, mem, rds⟩ buf
      ⟨14098, wsub E.cdsize (wordAt mem 288) :: w0 :: w1 :: w2 :: w3 :: w4 :: w5 :: w6 :: 1858 :: cs,
        writeMem mem 80 (blkAt E (wordAt mem 288)), rds⟩ buf := by
  have s := cont_pre E hE w0 w1 w2 w3 w4 w5 w6 cs mem rds buf
  replace s := run_trans s (run_jumpi_yes E 1882 14095 _ _ _ _ _
    (codeOK_byte E sJds hE 1882 0x57 (b57 1882 (by decide))) (by rw [if_pos h]; decide) (jd_of E hE 14095))
  replace s := run_trans s (run_jumpdest E 14095 14096 rfl _ _ _ _
    (codeOK_byte E sJds hE 14095 0x5b (b5b 14095 (by decide))))
  exact run_trans s (run_segH E sJds hE 14096 _ k14091 _ _ rds buf _ _ 14098 rfl (r12961 E _ _ _))

theorem wsub32 (n : Nat) (h1 : 32 ≤ n) (h2 : n < 2 ^ 256) : wsub n 32 = n - 32 := by
  unfold wsub W
  rw [show n + (2 ^ 256 - 32 % 2 ^ 256) = (n - 32) + 2 ^ 256 by rw [Nat.mod_eq_of_lt (by decide)]; omega,
    Nat.add_mod_right, Nat.mod_eq_of_lt (by omega)]

/-- The test `(size - 32) mod 136 < 56` at 14317, taken. -/
theorem bridge_lo (E : Env3) (hE : HCode E sJds) (st : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat)
    (h1 : 32 ≤ E.cdsize) (h2 : E.cdsize < 2 ^ 256) (h : (E.cdsize - 32) % 136 < 56) :
    Run E ⟨14317, 136 :: 56 :: st, mem, rds⟩ buf ⟨2161, st, mem, rds⟩ buf := by
  have s := run_segH E sJds hE 14317 _ ⟨k14312.1, k14312.2.1⟩ _ mem rds buf _ _ 14326 (by rw [k14312.2.2])
    (r14312 E 136 56 st mem)
  have e : wmod (wsub E.cdsize 32) 136 = (E.cdsize - 32) % 136 := by rw [wmod_eq _ _ (by decide), wsub32 _ h1 h2]
  exact run_trans s (run_jumpi_yes E 14326 2161 _ _ _ _ _ (codeOK_byte E sJds hE 14326 0x57 (b57 14326 (by decide)))
    (by rw [e, if_pos h]; decide) (jd_of E hE 2161))

/-- The test `(size - 32) mod 136 < 56` at 14317, not taken. -/
theorem bridge_hi (E : Env3) (hE : HCode E sJds) (st : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat)
    (h1 : 32 ≤ E.cdsize) (h2 : E.cdsize < 2 ^ 256) (h : ¬ (E.cdsize - 32) % 136 < 56) :
    Run E ⟨14317, 136 :: 56 :: st, mem, rds⟩ buf ⟨14327, st, mem, rds⟩ buf := by
  have s := run_segH E sJds hE 14317 _ ⟨k14312.1, k14312.2.1⟩ _ mem rds buf _ _ 14326 (by rw [k14312.2.2])
    (r14312 E 136 56 st mem)
  have e : wmod (wsub E.cdsize 32) 136 = (E.cdsize - 32) % 136 := by rw [wmod_eq _ _ (by decide), wsub32 _ h1 h2]
  exact run_trans s (run_jumpi_no E 14326 14327 rfl _ _ _ _ _ _ (codeOK_byte E sJds hE 14326 0x57 (b57 14326 (by decide)))
    (by rw [e, if_neg h]))

end MLDSA.KS.Helper.GS
