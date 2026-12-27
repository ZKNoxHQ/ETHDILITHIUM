/- SPDX-License-Identifier: MIT
   The hint decoder of DFQ87X2 (calldata of 115 bytes): from its first
   byte, from the kernel and from the contract.

   The calldata holds the 75 index bytes at 32 and the eight running counts
   at 107. The decoder checks the counts and the unused index bytes, then
   builds for each row the 256-bit mask of its indices, which must increase
   strictly, and stores it at the end of memory. It returns the eight masks,
   or the 32-byte word 1 when a check fails. When every row has fewer than
   32 indices it takes the short rows (computed jumps into the inline tables),
   otherwise the wide path (the row subroutine and the chunk loop).

   hints87_from: the decoder from 12514. fwd87_hints: the kernel from 1009.
   dfq87x2_hints: the contract from 0, called with the selector 0xface6501. -/
import L5i.Hint87Rows

set_option autoImplicit false

namespace MLDSA.KS.L5i
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Q
open MLDSA.KS.Dec (bt rejectOps selector sizeOps size_plain size_run xor_ne)
open MLDSA.KS.Hint (alen KH RowInc orRange orRange_lt Dw grow32 least_fail)
open MLDSA.KS.L5g (Kern87 Disp87 kern87A_ok kern87B_ok kA87_byte kA87_slice kB87_byte kB87_slice entryOps87
  entry87_run x87_dispatch)

/-- First calldata byte of row i. -/
def rowA87 (cd : Nat → UInt8) (i : Nat) : Nat := 32 + (cnt87 cd i - dlt87 cd i)

/-- The indices of row i increase strictly. -/
def RowOK87 (cd : Nat → UInt8) (i : Nat) : Prop := RowInc cd (rowA87 cd i) (32 + cnt87 cd i)

/-- The mask of row i: bit p is set when p is an index of the row. -/
def rowMask87 (cd : Nat → UInt8) (i : Nat) : Nat := orRange cd (rowA87 cd i) (dlt87 cd i)

/-- The hint section is accepted. -/
def HintAcc87 (cd : Nat → UInt8) : Prop := CountsOK87 cd ∧ PadOK87 cd ∧ ∀ i, i < 8 → RowOK87 cd i

/-- The eight masks, 32 bytes each. -/
def HintOut87 (cd : Nat → UInt8) (B : List Nat) : Prop :=
  B.length = 256 ∧ ∀ i, i < 8 → wordN 32 (fun x => B.getD x 0) (32 * i) = rowMask87 cd i

/-- Memory after the masks of the rows below i. -/
def maskMem87 (cd : Nat → UInt8) (mem : Nat → Nat) : Nat → (Nat → Nat)
  | 0 => mem
  | i + 1 => mstore (maskMem87 cd mem i) (32 * i) (rowMask87 cd i)

theorem maskMem87_word (cd : Nat → UInt8) (mem : Nat → Nat) : ∀ (n i : Nat), i < n →
    wordN 32 (maskMem87 cd mem n) (32 * i) = rowMask87 cd i := by
  intro n
  induction n with
  | zero => intro i hi; exact absurd hi (by omega)
  | succ n ih =>
    intro i hi
    show wordN 32 (mstore (maskMem87 cd mem n) (32 * n) (rowMask87 cd n)) (32 * i) = _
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

/-- Eight rows that each store their mask or reach the rejection, then MSIZE, PUSH0, RETURN. -/
theorem rows87_run (E : Env3) (H : HintCode87 E) (stk : List Nat) (rds : Nat) (pcOf : Nat → Nat)
    (hrow : ∀ i, i < 8 → ∀ (mem : Nat → Nat) (m : Nat),
      (RowOK87 E.toEnv.cd i → Reach3 E (.run ⟨pcOf i, stk, mem, rds⟩, m)
        (.run ⟨pcOf (i + 1), stk, mstore mem m (rowMask87 E.toEnv.cd i), rds⟩, grow m m 32)) ∧
      (¬ RowOK87 E.toEnv.cd i → ∃ st', Reach3 E (.run ⟨pcOf i, stk, mem, rds⟩, m)
        (.run ⟨15498, st', mem, rds⟩, m)))
    (xe : Nat) (hxe : pcOf 8 = xe) (e1 : At87 xe endOps) (e2 : At87 (xe + 2) [.ret]) (mem : Nat → Nat) :
    ((∀ i, i < 8 → RowOK87 E.toEnv.cd i) →
      ∃ B m', Reach3 E (.run ⟨pcOf 0, stk, mem, rds⟩, 0) (.ret B, m') ∧ HintOut87 E.toEnv.cd B) ∧
    (¬ (∀ i, i < 8 → RowOK87 E.toEnv.cd i) →
      ∃ m', Reach3 E (.run ⟨pcOf 0, stk, mem, rds⟩, 0) (.ret (wordBytes 1), m')) := by
  have pre : ∀ i, i ≤ 8 → (∀ j, j < i → RowOK87 E.toEnv.cd j) →
      Reach3 E (.run ⟨pcOf 0, stk, mem, rds⟩, 0)
        (.run ⟨pcOf i, stk, maskMem87 E.toEnv.cd mem i, rds⟩, 32 * i) := by
    intro i
    induction i with
    | zero => intro _ _; exact reach3_refl _ _
    | succ i ih =>
      intro hi hall
      have s1 := ih (by omega) (fun j hj => hall j (by omega))
      have s2 := (hrow i (by omega) (maskMem87 E.toEnv.cd mem i) (32 * i)).1 (hall i (by omega))
      rw [grow32 _ (by omega), show 32 * i + 32 = 32 * (i + 1) by omega] at s2
      exact reach3_trans s1 s2
  constructor
  · intro hall
    have s1 := pre 8 (Nat.le_refl _) (fun j hj => hall j hj)
    rw [hxe] at s1
    have s2 := seg87 E H xe endOps e1 (by decide) 2 rfl stk (maskMem87 E.toEnv.cd mem 8) rds (32 * 8) _ _ _
      (end_run E stk (maskMem87 E.toEnv.cd mem 8) (32 * 8))
    have s3 := reach3_step (st3_return E (xe + 2) 0 (32 * 8) stk (maskMem87 E.toEnv.cd mem 8) rds (32 * 8)
      (byte87 E H _ _ 0xf3 e2 rfl))
    refine ⟨_, _, reach3_trans s1 (reach3_trans s2 s3), ?_, ?_⟩
    · exact rm_length _ _ _
    · intro i hi
      rw [← maskMem87_word E.toEnv.cd mem 8 i hi]
      apply wordN_congr
      intro j hj
      show (readMem (maskMem87 E.toEnv.cd mem 8) 0 (32 * 8)).getD (32 * i + j) 0 = _
      rw [rm_getD _ _ _ _ (by omega), Nat.zero_add]
  · intro hall
    obtain ⟨i, h1, h2, h3⟩ := least_fail _ 8 hall
    have s1 := pre i (by omega) h3
    obtain ⟨st', s2⟩ := (hrow i h1 (maskMem87 E.toEnv.cd mem i) (32 * i)).2 h2
    obtain ⟨m', s3⟩ := reject_ret E H st' (maskMem87 E.toEnv.cd mem i) rds (32 * i)
    exact ⟨m', reach3_trans s1 (reach3_trans s2 s3)⟩

theorem p_head : At87 12514 JD ∧ At87 12515 hdOps ∧ At87 12594 JI ∧ At87 12595 splitOps ∧ At87 12609 JI ∧
    At87 12610 inPre ∧ At87 14974 endOps ∧ At87 (14974 + 2) [.ret] ∧ At87 14977 JD ∧ At87 14978 widePre ∧
    At87 15130 endOps ∧ At87 (15130 + 2) [.ret] := by
  refine ⟨?_, ?_, ?_, ?_, ?_, ?_, ?_, ?_, ?_, ?_, ?_, ?_⟩ <;> decide +kernel

theorem rowA87_eq (cd : Nat → UInt8) (i : Nat) : rowA87 cd i = 32 + (cnt87 cd i - dlt87 cd i) := rfl

/-- The hint decoder from its first byte, with the memory size 0. -/
theorem hints87_from (E : Env3) (H : HintCode87 E) (hsz : E.cdsize = 115)
    (S : List Nat) (mem : Nat → Nat) (rds : Nat) :
    (HintAcc87 E.toEnv.cd →
      ∃ B m', Reach3 E (.run ⟨12514, S, mem, rds⟩, 0) (.ret B, m') ∧ HintOut87 E.toEnv.cd B) ∧
    (¬ HintAcc87 E.toEnv.cd → ∃ m', Reach3 E (.run ⟨12514, S, mem, rds⟩, 0) (.ret (wordBytes 1), m')) := by
  obtain ⟨a1, a2, a3, a4, a5, a6, a7, a8, a9, a10, a11, a12⟩ := p_head
  have s0 := reach3_step (st3_jumpdest E 12514 S mem rds 0 (jd87 E H 12514 a1))
  have s1 := seg87 E H 12515 hdOps a2 (by decide) 79 rfl S mem rds 0 _ _ 0 (hd_run E S mem 0)
  obtain ⟨j1, j2⟩ := jumpi_rej87 E H 12594 a3 (F87 E.toEnv.cd)
    (Dw (Cw87 E.toEnv.cd) :: Cw87 E.toEnv.cd :: 1 :: S) mem rds 0
  have h01 := reach3_trans s0 s1
  by_cases hF : F87 E.toEnv.cd = 0
  · obtain ⟨hC, hPad⟩ := (head87_ok E.toEnv.cd).mp hF
    have s2 := j2 hF
    have s3 := seg87 E H 12595 splitOps a4 (by decide) 14 rfl _ mem rds 0 _ _ 0
      (split_run E (Dw (Cw87 E.toEnv.cd)) (Cw87 E.toEnv.cd :: 1 :: S) mem 0)
    have h03 := reach3_trans h01 (reach3_trans s2 s3)
    have acc : HintAcc87 E.toEnv.cd ↔ ∀ i, i < 8 → RowOK87 E.toEnv.cd i :=
      ⟨fun h => h.2.2, fun h => ⟨hC, hPad, h⟩⟩
    have cl : ∀ i, i < 8 → cnt87 E.toEnv.cd i ≤ 255 := fun i _ => by have := cnt87_lt E.toEnv.cd i; omega
    by_cases hS : wand 0x6060606060606060 (Dw (Cw87 E.toEnv.cd)) = 0
    · -- every row has fewer than 32 indices: the short rows
      rw [hS] at h03
      have s4 := reach3_step (st3_jumpi_no E 12609 14977
        (Dw (Cw87 E.toEnv.cd) :: Cw87 E.toEnv.cd :: 1 :: S) mem rds 0 (ji87 E H 12609 a5))
      have s5 := seg87 E H 12610 inPre a6 (by decide) 36 rfl _ mem rds 0 _ _ 0
        (inPre_run E (Dw (Cw87 E.toEnv.cd)) (Cw87 E.toEnv.cd :: 1 :: S) mem 0)
      have small := (split87_ok E.toEnv.cd hC).mp hS
      obtain ⟨r1, r2⟩ := rows87_run E H
        (KH :: wshl 3 (Dw (Cw87 E.toEnv.cd)) :: Cw87 E.toEnv.cd :: 1 :: S) rds (fun i => 12646 + 291 * i)
        (fun i hi mem m => in_row E H i hi _ _ S mem rds m (cnt87 E.toEnv.cd i) (dlt87 E.toEnv.cd i)
          (cw87_bytes E.toEnv.cd i hi) (dw87_8_bytes E.toEnv.cd hC small i hi) (by have := small i hi; omega)
          (dlt87_le E.toEnv.cd hC i hi).2)
        14974 rfl a7 a8 mem
      have h05 := reach3_trans h03 (reach3_trans s4 s5)
      constructor
      · intro ha
        obtain ⟨B, m', hB, ho⟩ := r1 (acc.mp ha)
        exact ⟨B, m', reach3_trans h05 hB, ho⟩
      · intro ha
        obtain ⟨m', hB⟩ := r2 (fun h => ha (acc.mpr h))
        exact ⟨m', reach3_trans h05 hB⟩
    · -- a row of 32 indices or more: the wide path
      have s4 := reach3_step (st3_jumpi_yes E 12609 14977 _
        (Dw (Cw87 E.toEnv.cd) :: Cw87 E.toEnv.cd :: 1 :: S) mem rds 0 (ji87 E H 12609 a5) hS
        (H.dest 14977 (by decide)))
      have s5 := reach3_step (st3_jumpdest E 14977 (Dw (Cw87 E.toEnv.cd) :: Cw87 E.toEnv.cd :: 1 :: S) mem rds 0
        (jd87 E H 14977 a9))
      have s6 := seg87 E H 14978 widePre a10 (by decide) 8 rfl _ mem rds 0 _ _ 0
        (widePre_run E (Dw (Cw87 E.toEnv.cd)) (Cw87 E.toEnv.cd :: 1 :: S) mem 0)
      rw [kOf_eq E hsz] at s6
      obtain ⟨r1, r2⟩ := rows87_run E H
        (KH :: 15416 :: Dw (Cw87 E.toEnv.cd) :: Cw87 E.toEnv.cd :: 1 :: S) rds (fun i => 14986 + 18 * i)
        (fun i hi mem m => wide_row E H i hi _ _ S mem rds m (cnt87 E.toEnv.cd i) (dlt87 E.toEnv.cd i)
          (cw87_bytes E.toEnv.cd i hi) (dw87_bytes E.toEnv.cd hC i hi) (dlt87_le E.toEnv.cd hC i hi).1
          (dlt87_le E.toEnv.cd hC i hi).2 (cl i hi))
        15130 rfl a11 a12 mem
      have h06 := reach3_trans h03 (reach3_trans s4 (reach3_trans s5 s6))
      constructor
      · intro ha
        obtain ⟨B, m', hB, ho⟩ := r1 (acc.mp ha)
        exact ⟨B, m', reach3_trans h06 hB, ho⟩
      · intro ha
        obtain ⟨m', hB⟩ := r2 (fun h => ha (acc.mpr h))
        exact ⟨m', reach3_trans h06 hB⟩
  · have nacc : ¬ (CountsOK87 E.toEnv.cd ∧ PadOK87 E.toEnv.cd) := fun h => hF ((head87_ok E.toEnv.cd).mpr h)
    refine ⟨fun ha => absurd ⟨ha.1, ha.2.1⟩ nacc, fun _ => ?_⟩
    obtain ⟨m', r⟩ := reject_ret E H (Dw (Cw87 E.toEnv.cd) :: Cw87 E.toEnv.cd :: 1 :: S) mem rds 0
    exact ⟨m', reach3_trans h01 (reach3_trans (j1 hF) r)⟩

/-- The forward kernel of DFQ87X2 (at 1009) on a hint section. -/
theorem fwd87_hints (E : Env3) (K : Kern87 E.toEnv) (hd : ∀ p, p ∈ hint87Dests → E.toEnv.jd p = true)
    (hsz : E.cdsize = 115) (S : List Nat) (mem : Nat → Nat) (rds : Nat) :
    (HintAcc87 E.toEnv.cd → ∃ B m', Reach3 E (.run ⟨1009, S, mem, rds⟩, 0) (.ret B, m') ∧ HintOut87 E.toEnv.cd B) ∧
    (¬ HintAcc87 E.toEnv.cd → ∃ m', Reach3 E (.run ⟨1009, S, mem, rds⟩, 0) (.ret (wordBytes 1), m')) := by
  have H := hintCode87_of E K hd
  obtain ⟨-, b0, sE, b9, -⟩ := kern87A_ok
  obtain ⟨-, -, b10, sH, b18, -, -, -, -, -, -, -⟩ := kern87B_ok
  have s0 := reach3_step (st3_jumpdest E 1009 S mem rds 0 (kA87_byte E.toEnv K 0 _ (by decide) b0))
  have s1 := reach3_seg E entryOps87 (seg3OK_sound _ (by decide)) (1009 + 1) S mem rds 0 _ _ 0
    (kA87_slice E.toEnv K 1 _ sE) (entry87_run E S mem)
  rw [show (assemble entryOps87).length = 8 from rfl] at s1
  have s2 := reach3_step (st3_jumpi_yes E (1009 + 1 + 8) 11012 _ S mem rds 0 (kA87_byte E.toEnv K 9 _ (by decide) b9)
    (xor_ne 644 E.cdsize (by rw [hsz]; decide)) K.jdOther)
  have s3 := reach3_step (st3_jumpdest E 11012 S mem rds 0 (kB87_byte E.toEnv K 10 _ (by decide) b10))
  have s4 := reach3_seg E (sizeOps 115 12514) (size_plain _ _ (by decide) (by decide)) (11012 + 1) S mem rds 0
    _ _ 0 (kB87_slice E.toEnv K 11 _ sH) (size_run E _ _ S mem 0)
  rw [show (assemble (sizeOps 115 12514)).length = 7 from rfl, if_pos hsz.symm] at s4
  have s5 := reach3_step (st3_jumpi_yes E (11012 + 1 + 7) 12514 1 S mem rds 0 (kB87_byte E.toEnv K 18 _ (by decide) b18)
    (by decide) (H.dest 12514 (by decide)))
  have h := reach3_trans s0 (reach3_trans s1 (reach3_trans s2 (reach3_trans s3 (reach3_trans s4 s5))))
  obtain ⟨r1, r2⟩ := hints87_from E H hsz S mem rds
  exact ⟨fun ha => by obtain ⟨B, m', hB, ho⟩ := r1 ha; exact ⟨B, m', reach3_trans h hB, ho⟩,
    fun ha => by obtain ⟨m', hB⟩ := r2 ha; exact ⟨m', reach3_trans h hB⟩⟩

/-- DFQ87X2 called with the selector 0xface6501 and a hint section of 115 bytes. -/
theorem dfq87x2_hints (E : Env3) (D : Disp87 E) (K : Kern87 E.toEnv)
    (hd : ∀ p, p ∈ hint87Dests → E.toEnv.jd p = true)
    (hsel : selector E.toEnv.cd = 0xface6501) (hsz : E.cdsize = 115) (mem : Nat → Nat) (rds : Nat) :
    (HintAcc87 E.toEnv.cd → ∃ B m', Reach3 E (.run ⟨0, [], mem, rds⟩, 0) (.ret B, m') ∧ HintOut87 E.toEnv.cd B) ∧
    (¬ HintAcc87 E.toEnv.cd → ∃ m', Reach3 E (.run ⟨0, [], mem, rds⟩, 0) (.ret (wordBytes 1), m')) := by
  have d := x87_dispatch E D hsel mem rds
  obtain ⟨r1, r2⟩ := fwd87_hints E K hd hsz [] mem rds
  exact ⟨fun ha => by obtain ⟨B, m', hB, ho⟩ := r1 ha; exact ⟨B, m', reach3_trans d hB, ho⟩,
    fun ha => by obtain ⟨m', hB⟩ := r2 ha; exact ⟨m', reach3_trans d hB⟩⟩

end MLDSA.KS.L5i
