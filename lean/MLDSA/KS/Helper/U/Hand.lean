/- SPDX-License-Identifier: MIT
   L2d: the runs of the helper that read the calldata size or copy the calldata at an offset held in
   memory, written out by hand (the symbolic executor needs both constant).
   - `dispatch_long`: pc 254 to 681 when the size n is at least 136 and not 800, 832 or 1088: the
     dispatch on the size falls through to SPONGE (672) and past the test `n < 136`.
   - `cont_full`: from the end of the rounds (12397) with the label 723 (CONTINUE): the block at the
     offset `off` read at 288 is copied to [80, 216); when `off + 136 ≤ n`, the new offset is stored at
     288 and the run reaches FULL (755).
   - `cont_short`: the same when `n < off + 136`: the run reaches SHORT and leaves `n - off` on top
     (pc 12963).
   - `bridge_lo`, `bridge_hi`: the test `n mod 136 < 56` at 13182. -/
import MLDSA.KS.Helper.S.Out

set_option autoImplicit false

namespace MLDSA.KS.Helper
open MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4

theorem wand_eq (a b : Nat) : wand a b = a &&& b := rfl
theorem wmod_eq (a b : Nat) (hb : b ≠ 0) : wmod a b = a % b := by unfold wmod; rw [if_neg hb]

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

def dEq (v t : Nat) : List Op := [.push 1 v, .other 54, .other 20, .push 2 t]

theorem k254 : codeOK 254 ((assemble (dEq 98 16898)).map UInt8.toNat) = true ∧ seg3OK (dEq 98 16898) = true ∧
    (assemble (dEq 98 16898)).length = 7 := by decide +kernel

def d262 : List Op := [.push 2 832, .other 54, .sub,
  .push 32 115792089237316195423570985008687907853269984665640564039457584007913129639679, .and, .other 21, .push 2 13723]

theorem k262 : codeOK 262 ((assemble d262).map UInt8.toNat) = true ∧ seg3OK d262 = true ∧
    (assemble d262).length = 43 := by decide +kernel

theorem k306 : codeOK 306 ((assemble (dEq 48 16678)).map UInt8.toNat) = true ∧ seg3OK (dEq 48 16678) = true := by
  decide +kernel
theorem k314 : codeOK 314 ((assemble (dEq 64 16519)).map UInt8.toNat) = true ∧ seg3OK (dEq 64 16519) = true := by
  decide +kernel
theorem k322 : codeOK 322 ((assemble (dEq 32 15784)).map UInt8.toNat) = true ∧ seg3OK (dEq 32 15784) = true := by
  decide +kernel

def dLt (v t : Nat) : List Op := [.push 1 v, .other 54, .other 16, .push 2 t]

theorem k330 : codeOK 330 ((assemble (dLt 104 13193)).map UInt8.toNat) = true ∧ seg3OK (dLt 104 13193) = true := by
  decide +kernel

def d338 : List Op := [.other 54, .push 2 800, .sub, .push 2 672]

theorem k338 : codeOK 338 ((assemble d338).map UInt8.toNat) = true ∧ seg3OK d338 = true := by decide +kernel

theorem k673 : codeOK 673 ((assemble (dLt 136 694)).map UInt8.toNat) = true ∧ seg3OK (dLt 136 694) = true := by
  decide +kernel

theorem b57 : ∀ p ∈ ([261, 305, 313, 321, 329, 337, 346, 680, 747, 13188] : List Nat), codeOK p [0x57] = true := by
  decide +kernel

theorem b5b : ∀ p ∈ ([672, 723, 12960] : List Nat), codeOK p [0x5b] = true := by decide +kernel

theorem b56 : codeOK 12398 [0x56] = true := by decide +kernel

set_option maxRecDepth 100000 in
theorem rEq (E : Env3) (v t : Nat) (st : List Nat) (mem : Nat → Nat) (m : Nat) : ∃ m',
    run1 E (dEq v t) (.running ⟨st, mem⟩, m) = (.running ⟨t :: (if E.cdsize = v then 1 else 0) :: st, mem⟩, m') :=
  ⟨_, rfl⟩

set_option maxRecDepth 100000 in
theorem rLt (E : Env3) (v t : Nat) (st : List Nat) (mem : Nat → Nat) (m : Nat) : ∃ m',
    run1 E (dLt v t) (.running ⟨st, mem⟩, m) = (.running ⟨t :: (if E.cdsize < v then 1 else 0) :: st, mem⟩, m') :=
  ⟨_, rfl⟩

set_option maxRecDepth 100000 in
theorem r262 (E : Env3) (st : List Nat) (mem : Nat → Nat) (m : Nat) : ∃ m',
    run1 E d262 (.running ⟨st, mem⟩, m) = (.running ⟨13723 :: (if wand
      115792089237316195423570985008687907853269984665640564039457584007913129639679 (wsub E.cdsize 832) = 0
      then 1 else 0) :: st, mem⟩, m') := ⟨_, rfl⟩

set_option maxRecDepth 100000 in
theorem r338 (E : Env3) (st : List Nat) (mem : Nat → Nat) (m : Nat) : ∃ m',
    run1 E d338 (.running ⟨st, mem⟩, m) = (.running ⟨672 :: wsub 800 E.cdsize :: st, mem⟩, m') := ⟨_, rfl⟩

theorem jd_of (E : Env3) (hE : HCode E sJds) (d : Nat) (h : d ∈ sJds := by decide) : E.toEnv.jd d = true :=
  hE.jd d h

theorem wsub_ne (n c : Nat) (hn : n < 2 ^ 256) (hc : c < 2 ^ 256) (h : n ≠ c) : wsub c n ≠ 0 := by
  unfold wsub W
  rw [Nat.mod_eq_of_lt hn]
  intro h0
  have := Nat.dvd_of_mod_eq_zero h0
  obtain ⟨q, hq⟩ := this
  rcases q with _ | _ | q
  · omega
  · omega
  · have : 2 ^ 256 * (q + 2) ≥ 2 * 2 ^ 256 := by
      have := Nat.mul_le_mul_left (2 ^ 256) (show 2 ≤ q + 2 by omega); omega
    omega

theorem hbG (N k d i : Nat) (h0 : ((2 ^ N - 1) ^^^ 2 ^ k) &&& d = 0) (hi : i ≠ k) (h2 : i < N) : d.testBit i = false := by
  have h := congrArg (fun x => Nat.testBit x i) h0
  simp only [Nat.testBit_and, Nat.testBit_xor, Nat.testBit_two_pow_sub_one, Nat.testBit_two_pow, Nat.zero_testBit,
    decide_eq_true h2, decide_eq_false (Ne.symm hi)] at h
  revert h
  cases d.testBit i <;> decide

theorem maskG (d : Nat) (hdlt : d < 2 ^ 256) (hd0 : d ≠ 0) (hd1 : d ≠ 256) :
    ((2 ^ 256 - 1) ^^^ 2 ^ 8) &&& d ≠ 0 := by
  intro h0
  have hbits : ∀ i, i ≠ 8 → d.testBit i = false := by
    intro i hi
    by_cases h2 : i < 256
    · exact hbG 256 8 d i h0 hi h2
    · exact Nat.testBit_lt_two_pow (Nat.lt_of_lt_of_le hdlt (Nat.pow_le_pow_right (by decide) (by omega)))
  cases hb : d.testBit 8
  · apply hd0
    apply Nat.eq_of_testBit_eq
    intro i
    by_cases hi : i = 8
    · subst hi; rw [hb, Nat.zero_testBit]
    · rw [hbits i hi, Nat.zero_testBit]
  · apply hd1
    apply Nat.eq_of_testBit_eq
    intro i
    rw [show (256 : Nat) = 2 ^ 8 from rfl, Nat.testBit_two_pow]
    by_cases hi : i = 8
    · subst hi; rw [hb]; rfl
    · rw [hbits i hi]; exact (decide_eq_false (Ne.symm hi)).symm

theorem mask_ne (n : Nat) (hn : n < 2 ^ 256) (h1 : n ≠ 832) (h2 : n ≠ 1088) :
    wand 115792089237316195423570985008687907853269984665640564039457584007913129639679 (wsub n 832) ≠ 0 := by
  generalize hd : wsub n 832 = d
  have hdlt : d < 2 ^ 256 := by rw [← hd]; unfold wsub W; exact Nat.mod_lt _ (by decide)
  have hd2 : d ≠ 0 ∧ d ≠ 256 := by
    rw [← hd]; unfold wsub W
    by_cases hb : 832 ≤ n
    · rw [show n + (2 ^ 256 - 832 % 2 ^ 256) = (n - 832) + 2 ^ 256 by rw [Nat.mod_eq_of_lt (by decide)]; omega,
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

/-- **The dispatch** for an input of at least 136 bytes other than 800, 832 and 1088. -/
theorem dispatch_long (E : Env3) (hE : HCode E sJds) (hn : 136 ≤ E.cdsize) (hn' : E.cdsize < 2 ^ 256)
    (h800 : E.cdsize ≠ 800) (h832 : E.cdsize ≠ 832) (h1088 : E.cdsize ≠ 1088)
    (st : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat) :
    Run E ⟨254, st, mem, rds⟩ buf ⟨681, st, mem, rds⟩ buf := by
  have j57 := fun p hp => codeOK_byte E sJds hE p 0x57 (b57 p hp)
  have s := run_segH E sJds hE 254 _ ⟨k254.1, k254.2.1⟩ st mem rds buf _ _ 261 rfl (rEq E 98 16898 st mem)
  replace s := run_trans s (run_jumpi_no E 261 262 rfl _ _ _ _ _ _ (j57 261 (by decide)) (if_neg (by omega)))
  replace s := run_trans s (run_segH E sJds hE 262 _ ⟨k262.1, k262.2.1⟩ st mem rds buf _ _ 305 rfl (r262 E st mem))
  replace s := run_trans s (run_jumpi_no E 305 306 rfl _ _ _ _ _ _ (j57 305 (by decide))
    (if_neg (mask_ne _ hn' h832 h1088)))
  replace s := run_trans s (run_segH E sJds hE 306 _ k306 st mem rds buf _ _ 313 rfl (rEq E 48 16678 st mem))
  replace s := run_trans s (run_jumpi_no E 313 314 rfl _ _ _ _ _ _ (j57 313 (by decide)) (if_neg (by omega)))
  replace s := run_trans s (run_segH E sJds hE 314 _ k314 st mem rds buf _ _ 321 rfl (rEq E 64 16519 st mem))
  replace s := run_trans s (run_jumpi_no E 321 322 rfl _ _ _ _ _ _ (j57 321 (by decide)) (if_neg (by omega)))
  replace s := run_trans s (run_segH E sJds hE 322 _ k322 st mem rds buf _ _ 329 rfl (rEq E 32 15784 st mem))
  replace s := run_trans s (run_jumpi_no E 329 330 rfl _ _ _ _ _ _ (j57 329 (by decide)) (if_neg (by omega)))
  replace s := run_trans s (run_segH E sJds hE 330 _ k330 st mem rds buf _ _ 337 rfl (rLt E 104 13193 st mem))
  replace s := run_trans s (run_jumpi_no E 337 338 rfl _ _ _ _ _ _ (j57 337 (by decide)) (if_neg (by omega)))
  replace s := run_trans s (run_segH E sJds hE 338 _ k338 st mem rds buf _ _ 346 rfl (r338 E st mem))
  replace s := run_trans s (run_jumpi_yes E 346 672 _ _ _ _ _ (j57 346 (by decide))
    (wsub_ne _ _ hn' (by decide) h800) (jd_of E hE 672))
  replace s := run_trans s (run_jumpdest E 672 673 rfl _ _ _ _ (codeOK_byte E sJds hE 672 0x5b (b5b 672 (by decide))))
  replace s := run_trans s (run_segH E sJds hE 673 _ k673 st mem rds buf _ _ 680 rfl (rLt E 136 694 st mem))
  exact run_trans s (run_jumpi_no E 680 681 rfl _ _ _ _ _ _ (j57 680 (by decide)) (if_neg (by omega)))

/-! CONTINUE. -/

def c12397 : List Op := [.swap 7]
def c724 : List Op := [.push 2 723, .swap 7, .push 2 288, .mload, .push 1 136, .dup 2, .push 1 80, .other 55, .dup 1,
  .push 1 136, .add, .other 54, .other 16, .push 2 12960]
def c748 : List Op := [.push 1 136, .add, .push 2 288, .mstore]
def c12961 : List Op := [.other 54, .sub]
def c13182 : List Op := [.other 54, .mod, .other 16, .push 2 1026]

theorem k12397 : codeOK 12397 ((assemble c12397).map UInt8.toNat) = true ∧ seg3OK c12397 = true := by decide +kernel
theorem k724 : codeOK 724 ((assemble c724).map UInt8.toNat) = true ∧ seg3OK c724 = true ∧
    (assemble c724).length = 23 := by decide +kernel
theorem k748 : codeOK 748 ((assemble c748).map UInt8.toNat) = true ∧ seg3OK c748 = true ∧
    (assemble c748).length = 7 := by decide +kernel
theorem k12961 : codeOK 12961 ((assemble c12961).map UInt8.toNat) = true ∧ seg3OK c12961 = true := by decide +kernel
theorem k13182 : codeOK 13182 ((assemble c13182).map UInt8.toNat) = true ∧ seg3OK c13182 = true ∧
    (assemble c13182).length = 6 := by decide +kernel

set_option maxRecDepth 100000 in
theorem r12397 (E : Env3) (w0 w1 w2 w3 w4 w5 w6 l : Nat) (cs : List Nat) (mem : Nat → Nat) (m : Nat) : ∃ m',
    run1 E c12397 (.running ⟨w0 :: w1 :: w2 :: w3 :: w4 :: w5 :: w6 :: l :: cs, mem⟩, m) =
      (.running ⟨l :: w1 :: w2 :: w3 :: w4 :: w5 :: w6 :: w0 :: cs, mem⟩, m') := ⟨_, rfl⟩

/-- The block at the offset read at 288. -/
def blkAt (E : Env3) (off : Nat) : List Nat := (List.range 136).map fun i => (E.toEnv.cd (off + i)).toNat

set_option maxRecDepth 100000 in
theorem r724 (E : Env3) (w0 w1 w2 w3 w4 w5 w6 : Nat) (cs : List Nat) (mem : Nat → Nat) (m : Nat) : ∃ m',
    run1 E c724 (.running ⟨w1 :: w2 :: w3 :: w4 :: w5 :: w6 :: w0 :: cs, mem⟩, m) =
      (.running ⟨12960 :: (if E.cdsize < wadd 136 (wordAt mem 288) then 1 else 0) :: wordAt mem 288 ::
        w0 :: w1 :: w2 :: w3 :: w4 :: w5 :: w6 :: 723 :: cs, writeMem mem 80 (blkAt E (wordAt mem 288))⟩, m') :=
  ⟨_, rfl⟩

set_option maxRecDepth 100000 in
theorem r748 (E : Env3) (off : Nat) (st : List Nat) (mem : Nat → Nat) (m : Nat) : ∃ m',
    run1 E c748 (.running ⟨off :: st, mem⟩, m) = (.running ⟨st, mstore mem 288 (wadd 136 off)⟩, m') := ⟨_, rfl⟩

set_option maxRecDepth 100000 in
theorem r12961 (E : Env3) (off : Nat) (st : List Nat) (mem : Nat → Nat) (m : Nat) : ∃ m',
    run1 E c12961 (.running ⟨off :: st, mem⟩, m) = (.running ⟨wsub E.cdsize off :: st, mem⟩, m') := ⟨_, rfl⟩

set_option maxRecDepth 100000 in
theorem r13182 (E : Env3) (a b : Nat) (st : List Nat) (mem : Nat → Nat) (m : Nat) : ∃ m',
    run1 E c13182 (.running ⟨a :: b :: st, mem⟩, m) =
      (.running ⟨1026 :: (if wmod E.cdsize a < b then 1 else 0) :: st, mem⟩, m') := ⟨_, rfl⟩

/-- From the end of the rounds with the label 723 to pc 723, then the copy of the block and the test. -/
theorem cont_pre (E : Env3) (hE : HCode E sJds) (w0 w1 w2 w3 w4 w5 w6 : Nat) (cs : List Nat) (mem : Nat → Nat)
    (rds : Nat) (buf : List Nat) :
    Run E ⟨12397, w0 :: w1 :: w2 :: w3 :: w4 :: w5 :: w6 :: 723 :: cs, mem, rds⟩ buf
      ⟨747, 12960 :: (if E.cdsize < wadd 136 (wordAt mem 288) then 1 else 0) :: wordAt mem 288 ::
        w0 :: w1 :: w2 :: w3 :: w4 :: w5 :: w6 :: 723 :: cs, writeMem mem 80 (blkAt E (wordAt mem 288)), rds⟩ buf := by
  have s := run_segH E sJds hE 12397 _ k12397 _ mem rds buf _ _ 12398 rfl (r12397 E w0 w1 w2 w3 w4 w5 w6 723 cs mem)
  replace s := run_trans s (run_jump E 12398 723 _ _ _ _ (codeOK_byte E sJds hE 12398 0x56 b56) (jd_of E hE 723))
  replace s := run_trans s (run_jumpdest E 723 724 rfl _ _ _ _ (codeOK_byte E sJds hE 723 0x5b (b5b 723 (by decide))))
  exact run_trans s (run_segH E sJds hE 724 _ ⟨k724.1, k724.2.1⟩ _ mem rds buf _ _ 747 (by rw [k724.2.2])
    (r724 E w0 w1 w2 w3 w4 w5 w6 cs mem))

/-- **CONTINUE, full block.** -/
theorem cont_full (E : Env3) (hE : HCode E sJds) (w0 w1 w2 w3 w4 w5 w6 : Nat) (cs : List Nat) (mem : Nat → Nat)
    (rds : Nat) (buf : List Nat) (h : ¬ E.cdsize < wadd 136 (wordAt mem 288)) :
    Run E ⟨12397, w0 :: w1 :: w2 :: w3 :: w4 :: w5 :: w6 :: 723 :: cs, mem, rds⟩ buf
      ⟨755, w0 :: w1 :: w2 :: w3 :: w4 :: w5 :: w6 :: 723 :: cs,
        mstore (writeMem mem 80 (blkAt E (wordAt mem 288))) 288 (wadd 136 (wordAt mem 288)), rds⟩ buf := by
  have s := cont_pre E hE w0 w1 w2 w3 w4 w5 w6 cs mem rds buf
  replace s := run_trans s (run_jumpi_no E 747 748 rfl _ _ _ _ _ _
    (codeOK_byte E sJds hE 747 0x57 (b57 747 (by decide))) (if_neg h))
  exact run_trans s (run_segH E sJds hE 748 _ ⟨k748.1, k748.2.1⟩ _ _ rds buf _ _ 755 (by rw [k748.2.2])
    (r748 E _ _ _))

/-- **CONTINUE, last block.** -/
theorem cont_short (E : Env3) (hE : HCode E sJds) (w0 w1 w2 w3 w4 w5 w6 : Nat) (cs : List Nat) (mem : Nat → Nat)
    (rds : Nat) (buf : List Nat) (h : E.cdsize < wadd 136 (wordAt mem 288)) :
    Run E ⟨12397, w0 :: w1 :: w2 :: w3 :: w4 :: w5 :: w6 :: 723 :: cs, mem, rds⟩ buf
      ⟨12963, wsub E.cdsize (wordAt mem 288) :: w0 :: w1 :: w2 :: w3 :: w4 :: w5 :: w6 :: 723 :: cs,
        writeMem mem 80 (blkAt E (wordAt mem 288)), rds⟩ buf := by
  have s := cont_pre E hE w0 w1 w2 w3 w4 w5 w6 cs mem rds buf
  replace s := run_trans s (run_jumpi_yes E 747 12960 _ _ _ _ _
    (codeOK_byte E sJds hE 747 0x57 (b57 747 (by decide))) (by rw [if_pos h]; decide) (jd_of E hE 12960))
  replace s := run_trans s (run_jumpdest E 12960 12961 rfl _ _ _ _
    (codeOK_byte E sJds hE 12960 0x5b (b5b 12960 (by decide))))
  exact run_trans s (run_segH E sJds hE 12961 _ k12961 _ _ rds buf _ _ 12963 rfl (r12961 E _ _ _))

/-- The test `n mod 136 < 56` at 13182, taken. -/
theorem bridge_lo (E : Env3) (hE : HCode E sJds) (st : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat)
    (h : E.cdsize % 136 < 56) :
    Run E ⟨13182, 136 :: 56 :: st, mem, rds⟩ buf ⟨1026, st, mem, rds⟩ buf := by
  have s := run_segH E sJds hE 13182 _ ⟨k13182.1, k13182.2.1⟩ _ mem rds buf _ _ 13188 (by rw [k13182.2.2])
    (r13182 E 136 56 st mem)
  have e : wmod E.cdsize 136 = E.cdsize % 136 := wmod_eq _ _ (by decide)
  exact run_trans s (run_jumpi_yes E 13188 1026 _ _ _ _ _ (codeOK_byte E sJds hE 13188 0x57 (b57 13188 (by decide)))
    (by rw [e, if_pos h]; decide) (jd_of E hE 1026))

/-- The test `n mod 136 < 56` at 13182, not taken. -/
theorem bridge_hi (E : Env3) (hE : HCode E sJds) (st : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat)
    (h : ¬ E.cdsize % 136 < 56) :
    Run E ⟨13182, 136 :: 56 :: st, mem, rds⟩ buf ⟨13189, st, mem, rds⟩ buf := by
  have s := run_segH E sJds hE 13182 _ ⟨k13182.1, k13182.2.1⟩ _ mem rds buf _ _ 13188 (by rw [k13182.2.2])
    (r13182 E 136 56 st mem)
  have e : wmod E.cdsize 136 = E.cdsize % 136 := wmod_eq _ _ (by decide)
  exact run_trans s (run_jumpi_no E 13188 13189 rfl _ _ _ _ _ _ (codeOK_byte E sJds hE 13188 0x57 (b57 13188 (by decide)))
    (by rw [e, if_neg h]))

end MLDSA.KS.Helper
