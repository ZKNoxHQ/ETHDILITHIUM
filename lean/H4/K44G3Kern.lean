/- SPDX-License-Identifier: MIT
   Derived from L16k/HKern.lean, with the addresses moved by 91.
   The hint decoder of DFS44G3H from its first byte (`hints44_from`). -/
import H4.K44G3Rows
set_option autoImplicit false

namespace MLDSA.KS.H4.K44G3
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Q
open MLDSA.KS.L5e (cnt44 cnt44_lt CountsOK44 PadOK44 dlt44 cw44_eq bt28 bytes4 bt4_of cases4 cw44_bytes dlt44_all dw44_expand dlt44_le dw44_bytes dw44_8_bytes mask_zero4 m80_bits4 m80_only4 m20_bits4 m20_only4 m40_bits4 m40_only4 or_bit7' expand4 digits4 f1_zero44 and_or_split split44_ok shl3_eq pad_shl pad_lo44 pad_mid44 pad_hi44 head44_ok Cw44 F44 kOf44 kOf44_eq rowA44 RowOK44 rowMask44 HintAcc44 HintOut44 maskMem44 maskMem44_word rowA44_eq)
open MLDSA.KS.Dec (bt rejectOps selector sizeOps size_plain size_run xor_ne)
open MLDSA.KS.Hint (alen KH RowInc orRange orRange_lt Dw grow32 least_fail)


/-- Four rows that each store their mask or reach the rejection, then MSIZE, PUSH0, RETURN. -/
theorem rows44_run (E : Env3) (H : HintCode44 E) (stk : List Nat) (rds : Nat) (pcOf : Nat → Nat)
    (hrow : ∀ i, i < 4 → ∀ (mem : Nat → Nat) (m : Nat),
      (RowOK44 E.toEnv.cd i → Reach3 E (.run ⟨pcOf i, stk, mem, rds⟩, m)
        (.run ⟨pcOf (i + 1), stk, mstore mem m (rowMask44 E.toEnv.cd i), rds⟩, grow m m 32)) ∧
      (¬ RowOK44 E.toEnv.cd i → ∃ st', Reach3 E (.run ⟨pcOf i, stk, mem, rds⟩, m)
        (.run ⟨19131, st', mem, rds⟩, m)))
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

theorem p_head44 : At44 18404 JD ∧ At44 18405 head44 ∧ At44 18480 JI ∧ At44 18481 split44 ∧ At44 18491 JI ∧
    At44 18492 fastPre44 ∧ At44 18679 endOps44 ∧ At44 (18679 + 2) [.ret] ∧ At44 18682 JD ∧ At44 18683 slowPre44 ∧
    At44 18763 endOps44 ∧ At44 (18763 + 2) [.ret] := by
  refine ⟨?_, ?_, ?_, ?_, ?_, ?_, ?_, ?_, ?_, ?_, ?_, ?_⟩ <;> decide +kernel

theorem rowA44_eq (cd : Nat → UInt8) (i : Nat) : rowA44 cd i = 32 + (cnt44 cd i - dlt44 cd i) := rfl

/-- The hint decoder from its first byte, with the memory size 0. -/
theorem hints44_from (E : Env3) (H : HintCode44 E) (hsz : E.cdsize = 116)
    (S : List Nat) (mem : Nat → Nat) (rds : Nat) :
    (HintAcc44 E.toEnv.cd →
      ∃ B m', Reach3 E (.run ⟨18404, S, mem, rds⟩, 0) (.ret B, m') ∧ HintOut44 E.toEnv.cd B) ∧
    (¬ HintAcc44 E.toEnv.cd → ∃ m', Reach3 E (.run ⟨18404, S, mem, rds⟩, 0) (.ret (wordBytes 1), m')) := by
  obtain ⟨a1, a2, a3, a4, a5, a6, a7, a8, a9, a10, a11, a12⟩ := p_head44
  have s0 := reach3_step (st3_jumpdest E 18404 S mem rds 0 (jd44 E H 18404 a1))
  have s1 := seg44 E H 18405 head44 a2 (by decide) 75 rfl S mem rds 0 _ _ 0 (head44_run E S mem 0)
  obtain ⟨j1, j2⟩ := jumpi_rej44 E H 18480 a3 (F44 E.toEnv.cd)
    (Dw (Cw44 E.toEnv.cd) :: Cw44 E.toEnv.cd :: 1 :: S) mem rds 0
  have h01 := reach3_trans s0 s1
  by_cases hF : F44 E.toEnv.cd = 0
  · obtain ⟨hC, hPad⟩ := (head44_ok E.toEnv.cd).mp hF
    have s2 := j2 hF
    have s3 := seg44 E H 18481 split44 a4 (by decide) 10 rfl _ mem rds 0 _ _ 0
      (split44_run E (Dw (Cw44 E.toEnv.cd)) (Cw44 E.toEnv.cd :: 1 :: S) mem 0)
    have h03 := reach3_trans h01 (reach3_trans s2 s3)
    have acc : HintAcc44 E.toEnv.cd ↔ ∀ i, i < 4 → RowOK44 E.toEnv.cd i :=
      ⟨fun h => h.2.2, fun h => ⟨hC, hPad, h⟩⟩
    have cl : ∀ i, i < 4 → cnt44 E.toEnv.cd i ≤ 255 := fun i _ => by have := cnt44_lt E.toEnv.cd i; omega
    by_cases hS : wand 0x60606060 (Dw (Cw44 E.toEnv.cd)) = 0
    · -- every row has fewer than 32 indices
      rw [hS] at h03
      have s4 := reach3_step (st3_jumpi_no E 18491 18682
        (Dw (Cw44 E.toEnv.cd) :: Cw44 E.toEnv.cd :: 1 :: S) mem rds 0 (ji44 E H 18491 a5))
      have s5 := seg44 E H 18492 fastPre44 a6 (by decide) 11 rfl _ mem rds 0 _ _ 0
        (fastPre44_run E (Dw (Cw44 E.toEnv.cd)) (Cw44 E.toEnv.cd :: 1 :: S) mem 0)
      rw [kOf44_eq E hsz] at s5
      have small := (split44_ok E.toEnv.cd hC).mp hS
      obtain ⟨r1, r2⟩ := rows44_run E H
        (KH :: 19046 :: wshl 3 (Dw (Cw44 E.toEnv.cd)) :: Cw44 E.toEnv.cd :: 1 :: S) rds (fun i => 18503 + 44 * i)
        (fun i hi mem m => fast_row44 E H i hi _ _ S mem rds m (cnt44 E.toEnv.cd i) (dlt44 E.toEnv.cd i)
          (cw44_bytes E.toEnv.cd i hi) (dw44_8_bytes E.toEnv.cd hC small i hi) (by have := small i hi; omega)
          (dlt44_le E.toEnv.cd hC i hi).2)
        18679 rfl a7 a8 mem
      have h05 := reach3_trans h03 (reach3_trans s4 s5)
      constructor
      · intro ha
        obtain ⟨B, m', hB, ho⟩ := r1 (acc.mp ha)
        exact ⟨B, m', reach3_trans h05 hB, ho⟩
      · intro ha
        obtain ⟨m', hB⟩ := r2 (fun h => ha (acc.mpr h))
        exact ⟨m', reach3_trans h05 hB⟩
    · -- a row of 32 indices or more
      have s4 := reach3_step (st3_jumpi_yes E 18491 18682 _
        (Dw (Cw44 E.toEnv.cd) :: Cw44 E.toEnv.cd :: 1 :: S) mem rds 0 (ji44 E H 18491 a5) hS
        (H.dest 18682 (by decide)))
      have s5 := reach3_step (st3_jumpdest E 18682 (Dw (Cw44 E.toEnv.cd) :: Cw44 E.toEnv.cd :: 1 :: S) mem rds 0
        (jd44 E H 18682 a9))
      have s6 := seg44 E H 18683 slowPre44 a10 (by decide) 8 rfl _ mem rds 0 _ _ 0
        (slowPre44_run E (Dw (Cw44 E.toEnv.cd)) (Cw44 E.toEnv.cd :: 1 :: S) mem 0)
      rw [kOf44_eq E hsz] at s6
      obtain ⟨r1, r2⟩ := rows44_run E H
        (KH :: 19049 :: Dw (Cw44 E.toEnv.cd) :: Cw44 E.toEnv.cd :: 1 :: S) rds (fun i => 18691 + 18 * i)
        (fun i hi mem m => slow_row44 E H i hi _ _ S mem rds m (cnt44 E.toEnv.cd i) (dlt44 E.toEnv.cd i)
          (cw44_bytes E.toEnv.cd i hi) (dw44_bytes E.toEnv.cd hC i hi) (dlt44_le E.toEnv.cd hC i hi).1
          (dlt44_le E.toEnv.cd hC i hi).2 (cl i hi))
        18763 rfl a11 a12 mem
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

end MLDSA.KS.H4.K44G3
