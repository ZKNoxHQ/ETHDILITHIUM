/- SPDX-License-Identifier: MIT
   The hint decoder of DFQ44X2 (calldata of 116 bytes): from its first
   byte, from the kernel and from the contract.

   The calldata holds the 80 index bytes at 32 and the four running counts
   at 112. The decoder checks the counts and the unused index bytes, then
   builds for each row the 256-bit mask of its indices, which must increase
   strictly, and stores it at the end of memory. It returns the four masks,
   or the 32-byte word 1 when a check fails.

   hints44_from: the decoder from 12531. fwd44_hints: the kernel from 1009.
   dfq44x2_hints: the contract from 0, called with the selector 0xface6501. -/
import L5e.Hint44Rows

set_option autoImplicit false

namespace MLDSA.KS.L5e
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Q
open MLDSA.KS.Dec (bt rejectOps selector sizeOps size_plain size_run xor_ne)
open MLDSA.KS.Hint (alen KH RowInc orRange orRange_lt Dw grow32 least_fail)
open MLDSA.KS.L5c (Kern44 Disp44 kern44A_ok kern44B_ok kA_byte kA_slice kB_byte kB_slice entryOps44 entry44_run
  x44_dispatch)

/-- First calldata byte of row i. -/
def rowA44 (cd : Nat → UInt8) (i : Nat) : Nat := 32 + (cnt44 cd i - dlt44 cd i)

/-- The indices of row i increase strictly. -/
def RowOK44 (cd : Nat → UInt8) (i : Nat) : Prop := RowInc cd (rowA44 cd i) (32 + cnt44 cd i)

/-- The mask of row i: bit p is set when p is an index of the row. -/
def rowMask44 (cd : Nat → UInt8) (i : Nat) : Nat := orRange cd (rowA44 cd i) (dlt44 cd i)

/-- The hint section is accepted. -/
def HintAcc44 (cd : Nat → UInt8) : Prop := CountsOK44 cd ∧ PadOK44 cd ∧ ∀ i, i < 4 → RowOK44 cd i

/-- The four masks, 32 bytes each. -/
def HintOut44 (cd : Nat → UInt8) (B : List Nat) : Prop :=
  B.length = 128 ∧ ∀ i, i < 4 → wordN 32 (fun x => B.getD x 0) (32 * i) = rowMask44 cd i

/-- Memory after the masks of the rows below i. -/
def maskMem44 (cd : Nat → UInt8) (mem : Nat → Nat) : Nat → (Nat → Nat)
  | 0 => mem
  | i + 1 => mstore (maskMem44 cd mem i) (32 * i) (rowMask44 cd i)

theorem maskMem44_word (cd : Nat → UInt8) (mem : Nat → Nat) : ∀ (n i : Nat), i < n →
    wordN 32 (maskMem44 cd mem n) (32 * i) = rowMask44 cd i := by
  intro n
  induction n with
  | zero => intro i hi; exact absurd hi (by omega)
  | succ n ih =>
    intro i hi
    show wordN 32 (mstore (maskMem44 cd mem n) (32 * n) (rowMask44 cd n)) (32 * i) = _
    by_cases e : i = n
    · subst e
      rw [wordN_mstore_in 32 _ (32 * i) _ (32 * i) (Nat.le_refl _) (Nat.le_refl _),
        show 32 * i + 32 - 32 * i - 32 = 0 by omega, Nat.pow_zero, Nat.div_one]
      exact Nat.mod_eq_of_lt (by rw [show (256 : Nat)^32 = 2^256 by decide]; exact orRange_lt cd _ _)
    · rw [← ih i (by omega)]
      apply wordN_congr
      intro j hj
      unfold mstore
      rw [if_neg (by omega)]

/-- Four rows that each store their mask or reach the rejection, then MSIZE, PUSH0, RETURN. -/
theorem rows44_run (E : Env3) (H : HintCode44 E) (stk : List Nat) (rds : Nat) (pcOf : Nat → Nat)
    (hrow : ∀ i, i < 4 → ∀ (mem : Nat → Nat) (m : Nat),
      (RowOK44 E.toEnv.cd i → Reach3 E (.run ⟨pcOf i, stk, mem, rds⟩, m)
        (.run ⟨pcOf (i + 1), stk, mstore mem m (rowMask44 E.toEnv.cd i), rds⟩, grow m m 32)) ∧
      (¬ RowOK44 E.toEnv.cd i → ∃ st', Reach3 E (.run ⟨pcOf i, stk, mem, rds⟩, m)
        (.run ⟨13258, st', mem, rds⟩, m)))
    (xe : Nat) (hxe : pcOf 4 = xe) (e1 : At44 xe endOps44) (e2 : At44 (xe + 2) [.ret]) (mem : Nat → Nat) :
    ((∀ i, i < 4 → RowOK44 E.toEnv.cd i) →
      ∃ B m', Reach3 E (.run ⟨pcOf 0, stk, mem, rds⟩, 0) (.ret B, m') ∧ HintOut44 E.toEnv.cd B) ∧
    (¬ (∀ i, i < 4 → RowOK44 E.toEnv.cd i) →
      ∃ m', Reach3 E (.run ⟨pcOf 0, stk, mem, rds⟩, 0) (.ret (wordBytes 1), m')) := by
  have pre : ∀ i, i ≤ 4 → (∀ j, j < i → RowOK44 E.toEnv.cd j) →
      Reach3 E (.run ⟨pcOf 0, stk, mem, rds⟩, 0)
        (.run ⟨pcOf i, stk, maskMem44 E.toEnv.cd mem i, rds⟩, 32 * i) := by
    intro i
    induction i with
    | zero => intro _ _; exact reach3_refl _ _
    | succ i ih =>
      intro hi hall
      have s1 := ih (by omega) (fun j hj => hall j (by omega))
      have s2 := (hrow i (by omega) (maskMem44 E.toEnv.cd mem i) (32 * i)).1 (hall i (by omega))
      rw [grow32 _ (by omega), show 32 * i + 32 = 32 * (i + 1) by omega] at s2
      exact reach3_trans s1 s2
  constructor
  · intro hall
    have s1 := pre 4 (Nat.le_refl _) (fun j hj => hall j hj)
    rw [hxe] at s1
    have s2 := seg44 E H xe endOps44 e1 (by decide) 2 rfl stk (maskMem44 E.toEnv.cd mem 4) rds (32 * 4) _ _ _
      (end44_run E stk (maskMem44 E.toEnv.cd mem 4) (32 * 4))
    have s3 := reach3_step (st3_return E (xe + 2) 0 (32 * 4) stk (maskMem44 E.toEnv.cd mem 4) rds (32 * 4)
      (byte44 E H _ _ 0xf3 e2 rfl))
    refine ⟨_, _, reach3_trans s1 (reach3_trans s2 s3), ?_, ?_⟩
    · exact rm_length _ _ _
    · intro i hi
      rw [← maskMem44_word E.toEnv.cd mem 4 i hi]
      apply wordN_congr
      intro j hj
      show (readMem (maskMem44 E.toEnv.cd mem 4) 0 (32 * 4)).getD (32 * i + j) 0 = _
      rw [rm_getD _ _ _ _ (by omega), Nat.zero_add]
  · intro hall
    obtain ⟨i, h1, h2, h3⟩ := least_fail _ 4 hall
    have s1 := pre i (by omega) h3
    obtain ⟨st', s2⟩ := (hrow i h1 (maskMem44 E.toEnv.cd mem i) (32 * i)).2 h2
    obtain ⟨m', s3⟩ := reject44_ret E H st' (maskMem44 E.toEnv.cd mem i) rds (32 * i)
    exact ⟨m', reach3_trans s1 (reach3_trans s2 s3)⟩

theorem p_head44 : At44 12531 JD ∧ At44 12532 head44 ∧ At44 12607 JI ∧ At44 12608 split44 ∧ At44 12618 JI ∧
    At44 12619 fastPre44 ∧ At44 12806 endOps44 ∧ At44 (12806 + 2) [.ret] ∧ At44 12809 JD ∧ At44 12810 slowPre44 ∧
    At44 12890 endOps44 ∧ At44 (12890 + 2) [.ret] := by
  refine ⟨?_, ?_, ?_, ?_, ?_, ?_, ?_, ?_, ?_, ?_, ?_, ?_⟩ <;> decide +kernel

theorem rowA44_eq (cd : Nat → UInt8) (i : Nat) : rowA44 cd i = 32 + (cnt44 cd i - dlt44 cd i) := rfl

/-- The hint decoder from its first byte, with the memory size 0. -/
theorem hints44_from (E : Env3) (H : HintCode44 E) (hsz : E.cdsize = 116)
    (S : List Nat) (mem : Nat → Nat) (rds : Nat) :
    (HintAcc44 E.toEnv.cd →
      ∃ B m', Reach3 E (.run ⟨12531, S, mem, rds⟩, 0) (.ret B, m') ∧ HintOut44 E.toEnv.cd B) ∧
    (¬ HintAcc44 E.toEnv.cd → ∃ m', Reach3 E (.run ⟨12531, S, mem, rds⟩, 0) (.ret (wordBytes 1), m')) := by
  obtain ⟨a1, a2, a3, a4, a5, a6, a7, a8, a9, a10, a11, a12⟩ := p_head44
  have s0 := reach3_step (st3_jumpdest E 12531 S mem rds 0 (jd44 E H 12531 a1))
  have s1 := seg44 E H 12532 head44 a2 (by decide) 75 rfl S mem rds 0 _ _ 0 (head44_run E S mem 0)
  obtain ⟨j1, j2⟩ := jumpi_rej44 E H 12607 a3 (F44 E.toEnv.cd)
    (Dw (Cw44 E.toEnv.cd) :: Cw44 E.toEnv.cd :: 1 :: S) mem rds 0
  have h01 := reach3_trans s0 s1
  by_cases hF : F44 E.toEnv.cd = 0
  · obtain ⟨hC, hPad⟩ := (head44_ok E.toEnv.cd).mp hF
    have s2 := j2 hF
    have s3 := seg44 E H 12608 split44 a4 (by decide) 10 rfl _ mem rds 0 _ _ 0
      (split44_run E (Dw (Cw44 E.toEnv.cd)) (Cw44 E.toEnv.cd :: 1 :: S) mem 0)
    have h03 := reach3_trans h01 (reach3_trans s2 s3)
    have acc : HintAcc44 E.toEnv.cd ↔ ∀ i, i < 4 → RowOK44 E.toEnv.cd i :=
      ⟨fun h => h.2.2, fun h => ⟨hC, hPad, h⟩⟩
    have cl : ∀ i, i < 4 → cnt44 E.toEnv.cd i ≤ 255 := fun i _ => by have := cnt44_lt E.toEnv.cd i; omega
    by_cases hS : wand 0x60606060 (Dw (Cw44 E.toEnv.cd)) = 0
    · -- every row has fewer than 32 indices
      rw [hS] at h03
      have s4 := reach3_step (st3_jumpi_no E 12618 12809
        (Dw (Cw44 E.toEnv.cd) :: Cw44 E.toEnv.cd :: 1 :: S) mem rds 0 (ji44 E H 12618 a5))
      have s5 := seg44 E H 12619 fastPre44 a6 (by decide) 11 rfl _ mem rds 0 _ _ 0
        (fastPre44_run E (Dw (Cw44 E.toEnv.cd)) (Cw44 E.toEnv.cd :: 1 :: S) mem 0)
      rw [kOf44_eq E hsz] at s5
      have small := (split44_ok E.toEnv.cd hC).mp hS
      obtain ⟨r1, r2⟩ := rows44_run E H
        (KH :: 13173 :: wshl 3 (Dw (Cw44 E.toEnv.cd)) :: Cw44 E.toEnv.cd :: 1 :: S) rds (fun i => 12630 + 44 * i)
        (fun i hi mem m => fast_row44 E H i hi _ _ S mem rds m (cnt44 E.toEnv.cd i) (dlt44 E.toEnv.cd i)
          (cw44_bytes E.toEnv.cd i hi) (dw44_8_bytes E.toEnv.cd hC small i hi) (by have := small i hi; omega)
          (dlt44_le E.toEnv.cd hC i hi).2)
        12806 rfl a7 a8 mem
      have h05 := reach3_trans h03 (reach3_trans s4 s5)
      constructor
      · intro ha
        obtain ⟨B, m', hB, ho⟩ := r1 (acc.mp ha)
        exact ⟨B, m', reach3_trans h05 hB, ho⟩
      · intro ha
        obtain ⟨m', hB⟩ := r2 (fun h => ha (acc.mpr h))
        exact ⟨m', reach3_trans h05 hB⟩
    · -- a row of 32 indices or more
      have s4 := reach3_step (st3_jumpi_yes E 12618 12809 _
        (Dw (Cw44 E.toEnv.cd) :: Cw44 E.toEnv.cd :: 1 :: S) mem rds 0 (ji44 E H 12618 a5) hS
        (H.dest 12809 (by decide)))
      have s5 := reach3_step (st3_jumpdest E 12809 (Dw (Cw44 E.toEnv.cd) :: Cw44 E.toEnv.cd :: 1 :: S) mem rds 0
        (jd44 E H 12809 a9))
      have s6 := seg44 E H 12810 slowPre44 a10 (by decide) 8 rfl _ mem rds 0 _ _ 0
        (slowPre44_run E (Dw (Cw44 E.toEnv.cd)) (Cw44 E.toEnv.cd :: 1 :: S) mem 0)
      rw [kOf44_eq E hsz] at s6
      obtain ⟨r1, r2⟩ := rows44_run E H
        (KH :: 13176 :: Dw (Cw44 E.toEnv.cd) :: Cw44 E.toEnv.cd :: 1 :: S) rds (fun i => 12818 + 18 * i)
        (fun i hi mem m => slow_row44 E H i hi _ _ S mem rds m (cnt44 E.toEnv.cd i) (dlt44 E.toEnv.cd i)
          (cw44_bytes E.toEnv.cd i hi) (dw44_bytes E.toEnv.cd hC i hi) (dlt44_le E.toEnv.cd hC i hi).1
          (dlt44_le E.toEnv.cd hC i hi).2 (cl i hi))
        12890 rfl a11 a12 mem
      have h06 := reach3_trans h03 (reach3_trans s4 (reach3_trans s5 s6))
      constructor
      · intro ha
        obtain ⟨B, m', hB, ho⟩ := r1 (acc.mp ha)
        exact ⟨B, m', reach3_trans h06 hB, ho⟩
      · intro ha
        obtain ⟨m', hB⟩ := r2 (fun h => ha (acc.mpr h))
        exact ⟨m', reach3_trans h06 hB⟩
  · have nacc : ¬ (CountsOK44 E.toEnv.cd ∧ PadOK44 E.toEnv.cd) := fun h => hF ((head44_ok E.toEnv.cd).mpr h)
    refine ⟨fun ha => absurd ⟨ha.1, ha.2.1⟩ nacc, fun _ => ?_⟩
    obtain ⟨m', r⟩ := reject44_ret E H (Dw (Cw44 E.toEnv.cd) :: Cw44 E.toEnv.cd :: 1 :: S) mem rds 0
    exact ⟨m', reach3_trans h01 (reach3_trans (j1 hF) r)⟩

/-- The forward kernel of DFQ44X2 (at 1009) on a hint section. -/
theorem fwd44_hints (E : Env3) (K : Kern44 E.toEnv) (hd : ∀ p, p ∈ hint44Dests → E.toEnv.jd p = true)
    (hsz : E.cdsize = 116) (S : List Nat) (mem : Nat → Nat) (rds : Nat) :
    (HintAcc44 E.toEnv.cd → ∃ B m', Reach3 E (.run ⟨1009, S, mem, rds⟩, 0) (.ret B, m') ∧ HintOut44 E.toEnv.cd B) ∧
    (¬ HintAcc44 E.toEnv.cd → ∃ m', Reach3 E (.run ⟨1009, S, mem, rds⟩, 0) (.ret (wordBytes 1), m')) := by
  have H := hintCode44_of E K hd
  obtain ⟨-, b0, sE, b9, -⟩ := kern44A_ok
  obtain ⟨-, -, b10399, sH, b10407, -, -, -, -, -, -, -⟩ := kern44B_ok
  have s0 := reach3_step (st3_jumpdest E 1009 S mem rds 0 (kA_byte E.toEnv K 0 _ (by decide) b0))
  have s1 := reach3_seg E entryOps44 (seg3OK_sound _ (by decide)) (1009 + 1) S mem rds 0 _ _ 0
    (kA_slice E.toEnv K 1 _ sE) (entry44_run E S mem)
  rw [show (assemble entryOps44).length = 8 from rfl] at s1
  have s2 := reach3_step (st3_jumpi_yes E (1009 + 1 + 8) 11408 _ S mem rds 0 (kA_byte E.toEnv K 9 _ (by decide) b9)
    (xor_ne 582 E.cdsize (by rw [hsz]; decide)) K.jdOther)
  have s3 := reach3_step (st3_jumpdest E 11408 S mem rds 0 (kB_byte E.toEnv K 10 _ (by decide) b10399))
  have s4 := reach3_seg E (sizeOps 116 12531) (size_plain _ _ (by decide) (by decide)) (11408 + 1) S mem rds 0
    _ _ 0 (kB_slice E.toEnv K 11 _ sH) (size_run E _ _ S mem 0)
  rw [show (assemble (sizeOps 116 12531)).length = 7 from rfl, if_pos hsz.symm] at s4
  have s5 := reach3_step (st3_jumpi_yes E (11408 + 1 + 7) 12531 1 S mem rds 0 (kB_byte E.toEnv K 18 _ (by decide) b10407)
    (by decide) (H.dest 12531 (by decide)))
  have h := reach3_trans s0 (reach3_trans s1 (reach3_trans s2 (reach3_trans s3 (reach3_trans s4 s5))))
  obtain ⟨r1, r2⟩ := hints44_from E H hsz S mem rds
  exact ⟨fun ha => by obtain ⟨B, m', hB, ho⟩ := r1 ha; exact ⟨B, m', reach3_trans h hB, ho⟩,
    fun ha => by obtain ⟨m', hB⟩ := r2 ha; exact ⟨m', reach3_trans h hB⟩⟩

/-- DFQ44X2 called with the selector 0xface6501 and a hint section of 116 bytes. -/
theorem dfq44x2_hints (E : Env3) (D : Disp44 E) (K : Kern44 E.toEnv)
    (hd : ∀ p, p ∈ hint44Dests → E.toEnv.jd p = true)
    (hsel : selector E.toEnv.cd = 0xface6501) (hsz : E.cdsize = 116) (mem : Nat → Nat) (rds : Nat) :
    (HintAcc44 E.toEnv.cd → ∃ B m', Reach3 E (.run ⟨0, [], mem, rds⟩, 0) (.ret B, m') ∧ HintOut44 E.toEnv.cd B) ∧
    (¬ HintAcc44 E.toEnv.cd → ∃ m', Reach3 E (.run ⟨0, [], mem, rds⟩, 0) (.ret (wordBytes 1), m')) := by
  have d := x44_dispatch E D hsel mem rds
  obtain ⟨r1, r2⟩ := fwd44_hints E K hd hsz [] mem rds
  exact ⟨fun ha => by obtain ⟨B, m', hB, ho⟩ := r1 ha; exact ⟨B, m', reach3_trans d hB, ho⟩,
    fun ha => by obtain ⟨m', hB⟩ := r2 ha; exact ⟨m', reach3_trans d hB⟩⟩

end MLDSA.KS.L5e
