/- SPDX-License-Identifier: MIT
   L23a: L2d's U/Hand.lean for the helper V20 (written from it by hand: V20's dispatch tests 1088 and 832 with
   EQ, in another order; the CONTINUE part is L2d's with the pcs moved). The runs of the helper that read the
   calldata size or copy the calldata at an offset held in memory, written out by hand (the symbolic executor
   needs both constant).
   - `dispatch_long`: pc 254 to 655 when the size n is at least 136 and not 800, 832 or 1088: the
     dispatch on the size falls through to SPONGE (646) and past the test `n < 136`.
   - `cont_full`: from the end of the rounds (12370) with the label 697 (CONTINUE): the block at the
     offset `off` read at 288 is copied to [80, 216); when `off + 136 ≤ n`, the new offset is stored at
     288 and the run reaches FULL (729).
   - `cont_short`: the same when `n < off + 136`: the run reaches SHORT and leaves `n - off` on top
     (pc 12938).
   - `bridge_lo`, `bridge_hi`: the test `n mod 136 < 56` at 13157. -/
import L23a.H.S.Out

set_option autoImplicit false

namespace MLDSA.KS.Helper.V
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

/-! The dispatch on the size (V20: six equality tests, the test `n < 104`, then the test `n ≠ 800`). -/

def dEq (v t : Nat) : List Op := [.push 1 v, .other 54, .other 20, .push 2 t]
def dEq2 (v t : Nat) : List Op := [.push 2 v, .other 54, .other 20, .push 2 t]

theorem k254 : codeOK 254 ((assemble (dEq 98 17004)).map UInt8.toNat) = true ∧ seg3OK (dEq 98 17004) = true := by
  decide +kernel
theorem k262 : codeOK 262 ((assemble (dEq2 1088 13698)).map UInt8.toNat) = true ∧ seg3OK (dEq2 1088 13698) = true := by
  decide +kernel
theorem k271 : codeOK 271 ((assemble (dEq 64 16677)).map UInt8.toNat) = true ∧ seg3OK (dEq 64 16677) = true := by
  decide +kernel
theorem k279 : codeOK 279 ((assemble (dEq2 832 13698)).map UInt8.toNat) = true ∧ seg3OK (dEq2 832 13698) = true := by
  decide +kernel
theorem k288 : codeOK 288 ((assemble (dEq 48 16841)).map UInt8.toNat) = true ∧ seg3OK (dEq 48 16841) = true := by
  decide +kernel
theorem k296 : codeOK 296 ((assemble (dEq 32 16580)).map UInt8.toNat) = true ∧ seg3OK (dEq 32 16580) = true := by
  decide +kernel

def dLt (v t : Nat) : List Op := [.push 1 v, .other 54, .other 16, .push 2 t]

theorem k304 : codeOK 304 ((assemble (dLt 104 13168)).map UInt8.toNat) = true ∧ seg3OK (dLt 104 13168) = true := by
  decide +kernel

def d312 : List Op := [.other 54, .push 2 800, .sub, .push 2 646]

theorem k312 : codeOK 312 ((assemble d312).map UInt8.toNat) = true ∧ seg3OK d312 = true := by decide +kernel

theorem k647 : codeOK 647 ((assemble (dLt 136 668)).map UInt8.toNat) = true ∧ seg3OK (dLt 136 668) = true := by
  decide +kernel

theorem b57 : ∀ p ∈ ([261, 270, 278, 287, 295, 303, 311, 320, 654, 721, 13163] : List Nat), codeOK p [0x57] = true := by
  decide +kernel

theorem b5b : ∀ p ∈ ([646, 697, 12935] : List Nat), codeOK p [0x5b] = true := by decide +kernel

theorem b56 : codeOK 12371 [0x56] = true := by decide +kernel

set_option maxRecDepth 100000 in
theorem rEq (E : Env3) (v t : Nat) (st : List Nat) (mem : Nat → Nat) (m : Nat) : ∃ m',
    run1 E (dEq v t) (.running ⟨st, mem⟩, m) = (.running ⟨t :: (if E.cdsize = v then 1 else 0) :: st, mem⟩, m') :=
  ⟨_, rfl⟩

set_option maxRecDepth 100000 in
theorem rLt (E : Env3) (v t : Nat) (st : List Nat) (mem : Nat → Nat) (m : Nat) : ∃ m',
    run1 E (dLt v t) (.running ⟨st, mem⟩, m) = (.running ⟨t :: (if E.cdsize < v then 1 else 0) :: st, mem⟩, m') :=
  ⟨_, rfl⟩

set_option maxRecDepth 100000 in
theorem rEq2 (E : Env3) (v t : Nat) (st : List Nat) (mem : Nat → Nat) (m : Nat) : ∃ m',
    run1 E (dEq2 v t) (.running ⟨st, mem⟩, m) = (.running ⟨t :: (if E.cdsize = v then 1 else 0) :: st, mem⟩, m') :=
  ⟨_, rfl⟩

set_option maxRecDepth 100000 in
theorem r312 (E : Env3) (st : List Nat) (mem : Nat → Nat) (m : Nat) : ∃ m',
    run1 E d312 (.running ⟨st, mem⟩, m) = (.running ⟨646 :: wsub 800 E.cdsize :: st, mem⟩, m') := ⟨_, rfl⟩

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

/-- **The dispatch** for an input of at least 136 bytes other than 800, 832 and 1088. -/
theorem dispatch_long (E : Env3) (hE : HCode E sJds) (hn : 136 ≤ E.cdsize) (hn' : E.cdsize < 2 ^ 256)
    (h800 : E.cdsize ≠ 800) (h832 : E.cdsize ≠ 832) (h1088 : E.cdsize ≠ 1088)
    (st : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat) :
    Run E ⟨254, st, mem, rds⟩ buf ⟨655, st, mem, rds⟩ buf := by
  have j57 := fun p hp => codeOK_byte E sJds hE p 0x57 (b57 p hp)
  have s := run_segH E sJds hE 254 _ k254 st mem rds buf _ _ 261 rfl (rEq E 98 17004 st mem)
  replace s := run_trans s (run_jumpi_no E 261 262 rfl _ _ _ _ _ _ (j57 261 (by decide)) (if_neg (by omega)))
  replace s := run_trans s (run_segH E sJds hE 262 _ k262 st mem rds buf _ _ 270 rfl (rEq2 E 1088 13698 st mem))
  replace s := run_trans s (run_jumpi_no E 270 271 rfl _ _ _ _ _ _ (j57 270 (by decide)) (if_neg (by omega)))
  replace s := run_trans s (run_segH E sJds hE 271 _ k271 st mem rds buf _ _ 278 rfl (rEq E 64 16677 st mem))
  replace s := run_trans s (run_jumpi_no E 278 279 rfl _ _ _ _ _ _ (j57 278 (by decide)) (if_neg (by omega)))
  replace s := run_trans s (run_segH E sJds hE 279 _ k279 st mem rds buf _ _ 287 rfl (rEq2 E 832 13698 st mem))
  replace s := run_trans s (run_jumpi_no E 287 288 rfl _ _ _ _ _ _ (j57 287 (by decide)) (if_neg (by omega)))
  replace s := run_trans s (run_segH E sJds hE 288 _ k288 st mem rds buf _ _ 295 rfl (rEq E 48 16841 st mem))
  replace s := run_trans s (run_jumpi_no E 295 296 rfl _ _ _ _ _ _ (j57 295 (by decide)) (if_neg (by omega)))
  replace s := run_trans s (run_segH E sJds hE 296 _ k296 st mem rds buf _ _ 303 rfl (rEq E 32 16580 st mem))
  replace s := run_trans s (run_jumpi_no E 303 304 rfl _ _ _ _ _ _ (j57 303 (by decide)) (if_neg (by omega)))
  replace s := run_trans s (run_segH E sJds hE 304 _ k304 st mem rds buf _ _ 311 rfl (rLt E 104 13168 st mem))
  replace s := run_trans s (run_jumpi_no E 311 312 rfl _ _ _ _ _ _ (j57 311 (by decide)) (if_neg (by omega)))
  replace s := run_trans s (run_segH E sJds hE 312 _ k312 st mem rds buf _ _ 320 rfl (r312 E st mem))
  replace s := run_trans s (run_jumpi_yes E 320 646 _ _ _ _ _ (j57 320 (by decide))
    (wsub_ne _ _ hn' (by decide) h800) (jd_of E hE 646))
  replace s := run_trans s (run_jumpdest E 646 647 rfl _ _ _ _ (codeOK_byte E sJds hE 646 0x5b (b5b 646 (by decide))))
  replace s := run_trans s (run_segH E sJds hE 647 _ k647 st mem rds buf _ _ 654 rfl (rLt E 136 668 st mem))
  exact run_trans s (run_jumpi_no E 654 655 rfl _ _ _ _ _ _ (j57 654 (by decide)) (if_neg (by omega)))

/-! CONTINUE. -/

def c12397 : List Op := [.swap 7]
def c724 : List Op := [.push 2 697, .swap 7, .push 2 288, .mload, .push 1 136, .dup 2, .push 1 80, .other 55, .dup 1,
  .push 1 136, .add, .other 54, .other 16, .push 2 12935]
def c748 : List Op := [.push 1 136, .add, .push 2 288, .mstore]
def c12961 : List Op := [.other 54, .sub]
def c13182 : List Op := [.other 54, .mod, .other 16, .push 2 1000]

theorem k12397 : codeOK 12370 ((assemble c12397).map UInt8.toNat) = true ∧ seg3OK c12397 = true := by decide +kernel
theorem k724 : codeOK 698 ((assemble c724).map UInt8.toNat) = true ∧ seg3OK c724 = true ∧
    (assemble c724).length = 23 := by decide +kernel
theorem k748 : codeOK 722 ((assemble c748).map UInt8.toNat) = true ∧ seg3OK c748 = true ∧
    (assemble c748).length = 7 := by decide +kernel
theorem k12961 : codeOK 12936 ((assemble c12961).map UInt8.toNat) = true ∧ seg3OK c12961 = true := by decide +kernel
theorem k13182 : codeOK 13157 ((assemble c13182).map UInt8.toNat) = true ∧ seg3OK c13182 = true ∧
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
      (.running ⟨12935 :: (if E.cdsize < wadd 136 (wordAt mem 288) then 1 else 0) :: wordAt mem 288 ::
        w0 :: w1 :: w2 :: w3 :: w4 :: w5 :: w6 :: 697 :: cs, writeMem mem 80 (blkAt E (wordAt mem 288))⟩, m') :=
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
      (.running ⟨1000 :: (if wmod E.cdsize a < b then 1 else 0) :: st, mem⟩, m') := ⟨_, rfl⟩

/-- From the end of the rounds with the label 697 to pc 697, then the copy of the block and the test. -/
theorem cont_pre (E : Env3) (hE : HCode E sJds) (w0 w1 w2 w3 w4 w5 w6 : Nat) (cs : List Nat) (mem : Nat → Nat)
    (rds : Nat) (buf : List Nat) :
    Run E ⟨12370, w0 :: w1 :: w2 :: w3 :: w4 :: w5 :: w6 :: 697 :: cs, mem, rds⟩ buf
      ⟨721, 12935 :: (if E.cdsize < wadd 136 (wordAt mem 288) then 1 else 0) :: wordAt mem 288 ::
        w0 :: w1 :: w2 :: w3 :: w4 :: w5 :: w6 :: 697 :: cs, writeMem mem 80 (blkAt E (wordAt mem 288)), rds⟩ buf := by
  have s := run_segH E sJds hE 12370 _ k12397 _ mem rds buf _ _ 12371 rfl (r12397 E w0 w1 w2 w3 w4 w5 w6 697 cs mem)
  replace s := run_trans s (run_jump E 12371 697 _ _ _ _ (codeOK_byte E sJds hE 12371 0x56 b56) (jd_of E hE 697))
  replace s := run_trans s (run_jumpdest E 697 698 rfl _ _ _ _ (codeOK_byte E sJds hE 697 0x5b (b5b 697 (by decide))))
  exact run_trans s (run_segH E sJds hE 698 _ ⟨k724.1, k724.2.1⟩ _ mem rds buf _ _ 721 (by rw [k724.2.2])
    (r724 E w0 w1 w2 w3 w4 w5 w6 cs mem))

/-- **CONTINUE, full block.** -/
theorem cont_full (E : Env3) (hE : HCode E sJds) (w0 w1 w2 w3 w4 w5 w6 : Nat) (cs : List Nat) (mem : Nat → Nat)
    (rds : Nat) (buf : List Nat) (h : ¬ E.cdsize < wadd 136 (wordAt mem 288)) :
    Run E ⟨12370, w0 :: w1 :: w2 :: w3 :: w4 :: w5 :: w6 :: 697 :: cs, mem, rds⟩ buf
      ⟨729, w0 :: w1 :: w2 :: w3 :: w4 :: w5 :: w6 :: 697 :: cs,
        mstore (writeMem mem 80 (blkAt E (wordAt mem 288))) 288 (wadd 136 (wordAt mem 288)), rds⟩ buf := by
  have s := cont_pre E hE w0 w1 w2 w3 w4 w5 w6 cs mem rds buf
  replace s := run_trans s (run_jumpi_no E 721 722 rfl _ _ _ _ _ _
    (codeOK_byte E sJds hE 721 0x57 (b57 721 (by decide))) (if_neg h))
  exact run_trans s (run_segH E sJds hE 722 _ ⟨k748.1, k748.2.1⟩ _ _ rds buf _ _ 729 (by rw [k748.2.2])
    (r748 E _ _ _))

/-- **CONTINUE, last block.** -/
theorem cont_short (E : Env3) (hE : HCode E sJds) (w0 w1 w2 w3 w4 w5 w6 : Nat) (cs : List Nat) (mem : Nat → Nat)
    (rds : Nat) (buf : List Nat) (h : E.cdsize < wadd 136 (wordAt mem 288)) :
    Run E ⟨12370, w0 :: w1 :: w2 :: w3 :: w4 :: w5 :: w6 :: 697 :: cs, mem, rds⟩ buf
      ⟨12938, wsub E.cdsize (wordAt mem 288) :: w0 :: w1 :: w2 :: w3 :: w4 :: w5 :: w6 :: 697 :: cs,
        writeMem mem 80 (blkAt E (wordAt mem 288)), rds⟩ buf := by
  have s := cont_pre E hE w0 w1 w2 w3 w4 w5 w6 cs mem rds buf
  replace s := run_trans s (run_jumpi_yes E 721 12935 _ _ _ _ _
    (codeOK_byte E sJds hE 721 0x57 (b57 721 (by decide))) (by rw [if_pos h]; decide) (jd_of E hE 12935))
  replace s := run_trans s (run_jumpdest E 12935 12936 rfl _ _ _ _
    (codeOK_byte E sJds hE 12935 0x5b (b5b 12935 (by decide))))
  exact run_trans s (run_segH E sJds hE 12936 _ k12961 _ _ rds buf _ _ 12938 rfl (r12961 E _ _ _))

/-- The test `n mod 136 < 56` at 13157, taken. -/
theorem bridge_lo (E : Env3) (hE : HCode E sJds) (st : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat)
    (h : E.cdsize % 136 < 56) :
    Run E ⟨13157, 136 :: 56 :: st, mem, rds⟩ buf ⟨1000, st, mem, rds⟩ buf := by
  have s := run_segH E sJds hE 13157 _ ⟨k13182.1, k13182.2.1⟩ _ mem rds buf _ _ 13163 (by rw [k13182.2.2])
    (r13182 E 136 56 st mem)
  have e : wmod E.cdsize 136 = E.cdsize % 136 := wmod_eq _ _ (by decide)
  exact run_trans s (run_jumpi_yes E 13163 1000 _ _ _ _ _ (codeOK_byte E sJds hE 13163 0x57 (b57 13163 (by decide)))
    (by rw [e, if_pos h]; decide) (jd_of E hE 1000))

/-- The test `n mod 136 < 56` at 13157, not taken. -/
theorem bridge_hi (E : Env3) (hE : HCode E sJds) (st : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat)
    (h : ¬ E.cdsize % 136 < 56) :
    Run E ⟨13157, 136 :: 56 :: st, mem, rds⟩ buf ⟨13164, st, mem, rds⟩ buf := by
  have s := run_segH E sJds hE 13157 _ ⟨k13182.1, k13182.2.1⟩ _ mem rds buf _ _ 13163 (by rw [k13182.2.2])
    (r13182 E 136 56 st mem)
  have e : wmod E.cdsize 136 = E.cdsize % 136 := wmod_eq _ _ (by decide)
  exact run_trans s (run_jumpi_no E 13163 13164 rfl _ _ _ _ _ _ (codeOK_byte E sJds hE 13163 0x57 (b57 13163 (by decide)))
    (by rw [e, if_neg h]))

end MLDSA.KS.Helper.V
