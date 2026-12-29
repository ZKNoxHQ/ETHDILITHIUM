/- SPDX-License-Identifier: MIT
   Derived from L18a/H3Rows.lean, with the addresses moved by 91.
   The rows of the hint decoder of DFQ87G3H.

   The wide part (L5e/Hint44Rows at other addresses):
   core87: the order test of one word, the shared chain of ORs and the return.
   chunk87_call: the row subroutine at 50532 (one word, entered by a JUMP).
   loop87: the loop at 50826 over windows of 31 bytes that overlap by one byte,
   for rows of 32 to 75 indices.
   sub87_call / wide_row: one row through `long` at 15416.

   The short rows (new in DFQ87G3H):
   chain6_run: an inline table of 31 steps entered 8n bytes before its end ORs the
   one-hot words of the last n bytes of the word.
   in_row: short row i (at 48045 + 291 i): the order test, the computed jump
   PUSH2 t_i, SUB, JUMP to t_i - 8n, the n last steps of its inline table, and
   the store of the mask. -/
import L5i.Hint87Counts
import H4.K87G3Frame
import L5e.Hint44Rows

set_option autoImplicit false

namespace MLDSA.KS.H4.H3G87
open MLDSA.KS.L5i (cnt87 cnt87_lt CountsOK87 PadOK87 dlt87 val8 cw87_eq bt24 bytes8 cases8 bt8_of cw87_bytes dlt87_all dw_eq87 cw87_lt dw87_expand dlt87_le dw87_bytes dw87_8_bytes mask_zero8 m80_bits8 m80_only8 m20_bits8 m20_only8 m40_bits8 m40_only8 expand8 digits8 f1_core f1_zero87 and_or_split8 split87_ok pad_lo87 pad_mid87 pad_hi87 head87_ok)
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Q
open MLDSA.KS.Dec (bt rejectOps)
open MLDSA.KS.Hint (alen chainAcc gE KH Dec RowInc orRange orRange_bit chain_or dec_iff small_row g_zero gE_kh
  cdword_lt shl3 wsub30 blk_plain)

/-- A JUMPI to the rejection. -/
theorem jumpi_rej87 (E : Env3) (H : HintCode87 E) (x : Nat) (hp : At87 x JI) (c : Nat)
    (st : List Nat) (mem : Nat → Nat) (rds m : Nat) :
    (c ≠ 0 → Reach3 E (.run ⟨x, 50897 :: c :: st, mem, rds⟩, m) (.run ⟨50897, st, mem, rds⟩, m)) ∧
    (c = 0 → Reach3 E (.run ⟨x, 50897 :: c :: st, mem, rds⟩, m) (.run ⟨x + 1, st, mem, rds⟩, m)) := by
  have hj := ji87 E H x hp
  constructor
  · intro hc
    exact reach3_step (st3_jumpi_yes E x 50897 c st mem rds m hj hc (H.dest 50897 (by decide)))
  · intro hc
    subst hc
    exact reach3_step (st3_jumpi_no E x 50897 st mem rds m hj)

/-- From the JUMPI that follows the order test to the return address. -/
theorem core87 (E : Env3) (H : HintCode87 E) (xj xt xJ : Nat)
    (hpj : At87 xj JI) (P : List Op) (hpt : At87 xt P) (hxt : xt = xj + 1)
    (hpl : seg3OK P = true) (nP : Nat) (hnP : alen P = nP)
    (hpJ : At87 xJ JP) (hxJ : xJ = xt + nP)
    (n acc w r a5 a6 a7 : Nat) (T : List Nat) (mem : Nat → Nat) (rds m : Nat)
    (hrun : run1 E P (.running ⟨8 * n :: acc :: w :: r :: KH :: a5 :: a6 :: a7 :: 1 :: T, mem⟩, m) =
      (.running ⟨wsub 50812 (8 * n) :: acc :: w :: r :: KH :: a5 :: a6 :: a7 :: 1 :: T, mem⟩, m))
    (hn : n ≤ 31) (hw : w < 2^256) (hr : E.toEnv.jd r = true) :
    (Dec w (n - 1) →
      Reach3 E (.run ⟨xj, 50897 :: gE KH w (8 * n) :: 8 * n :: acc :: w :: r :: KH :: a5 :: a6 :: a7 :: 1 :: T,
          mem, rds⟩, m)
        (.run ⟨r, w :: chainAcc w acc n :: KH :: a5 :: a6 :: a7 :: 1 :: T, mem, rds⟩, m)) ∧
    (¬ Dec w (n - 1) → ∃ st',
      Reach3 E (.run ⟨xj, 50897 :: gE KH w (8 * n) :: 8 * n :: acc :: w :: r :: KH :: a5 :: a6 :: a7 :: 1 :: T,
          mem, rds⟩, m)
        (.run ⟨50897, st', mem, rds⟩, m)) := by
  have gz := g_zero w n hw (by omega)
  rw [← gE_kh] at gz
  obtain ⟨j1, j2⟩ := jumpi_rej87 E H xj hpj (gE KH w (8 * n))
    (8 * n :: acc :: w :: r :: KH :: a5 :: a6 :: a7 :: 1 :: T) mem rds m
  constructor
  · intro hd
    have s1 := j2 (gz.mpr hd)
    subst hxt
    have s2 := seg87 E H (xj + 1) P hpt hpl nP hnP _ mem rds m _ _ m hrun
    subst hxJ
    have s3 := into_chain E H (xj + 1 + nP) (jp87 E H _ hpJ) n acc w r KH a5 a6 a7 T mem rds m hn hr
    exact reach3_trans s1 (reach3_trans s2 s3)
  · intro hd
    exact ⟨_, j1 (fun h => hd (gz.mp h))⟩

theorem p_chunk87 : At87 50532 JD ∧ At87 50533 chunkA ∧ At87 50558 JI ∧ At87 50559 chunkB ∧ At87 50563 JP := by
  refine ⟨?_, ?_, ?_, ?_, ?_⟩ <;> decide +kernel

/-- The subroutine at 50532: one word, entered by a JUMP. -/
theorem chunk87_call (E : Env3) (H : HintCode87 E) (pj : Nat)
    (hj : E.toEnv.code pj = 0x56) (off acc n r a5 a6 a7 : Nat) (T : List Nat) (mem : Nat → Nat) (rds m : Nat)
    (hn : n ≤ 31) (hr : E.toEnv.jd r = true) :
    (Dec (cdword E.toEnv.cd off) (n - 1) →
      Reach3 E (.run ⟨pj, 50532 :: off :: acc :: 8 * n :: r :: KH :: a5 :: a6 :: a7 :: 1 :: T, mem, rds⟩, m)
        (.run ⟨r, cdword E.toEnv.cd off :: chainAcc (cdword E.toEnv.cd off) acc n :: KH :: a5 :: a6 :: a7 :: 1 :: T,
          mem, rds⟩, m)) ∧
    (¬ Dec (cdword E.toEnv.cd off) (n - 1) → ∃ st',
      Reach3 E (.run ⟨pj, 50532 :: off :: acc :: 8 * n :: r :: KH :: a5 :: a6 :: a7 :: 1 :: T, mem, rds⟩, m)
        (.run ⟨50897, st', mem, rds⟩, m)) := by
  obtain ⟨c1, c2, c3, c4, c5⟩ := p_chunk87
  have s1 := reach3_step (st3_jump E pj 50532
    (off :: acc :: 8 * n :: r :: KH :: a5 :: a6 :: a7 :: 1 :: T) mem rds m hj (H.dest 50532 (by decide)))
  have s2 := reach3_step (st3_jumpdest E 50532
    (off :: acc :: 8 * n :: r :: KH :: a5 :: a6 :: a7 :: 1 :: T) mem rds m (jd87 E H 50532 c1))
  have s3 := seg87 E H 50533 chunkA c2 (by decide) 25 (by decide +kernel) _ mem rds m _ _ m
    (chunkA_run E off acc (8 * n) r KH a5 a6 a7 (1 :: T) mem m)
  obtain ⟨k1, k2⟩ := core87 E H 50558 50559 50563 c3 chunkB c4 rfl (by decide) 4 (by decide +kernel) c5 rfl
    n acc (cdword E.toEnv.cd off) r a5 a6 a7 T mem rds m (chunkB_run E (8 * n) _ mem m) hn (cdword_lt _ _) hr
  constructor
  · intro hd
    exact reach3_trans s1 (reach3_trans s2 (reach3_trans s3 (k1 hd)))
  · intro hd
    obtain ⟨st', h⟩ := k2 hd
    exact ⟨st', reach3_trans s1 (reach3_trans s2 (reach3_trans s3 h))⟩

/-! The loop over windows, for rows of 32 to 75 indices. -/

theorem p_loop87 : At87 50826 JD ∧ At87 50827 bigA2 ∧ At87 50840 JP ∧ At87 50841 JD ∧ At87 50842 bigB1 ∧
    At87 50863 JI ∧ At87 50864 bigB2 ∧ At87 50877 JP ∧ At87 50878 JD ∧ At87 50879 bigC ∧ At87 50886 JP := by
  refine ⟨?_, ?_, ?_, ?_, ?_, ?_, ?_, ?_, ?_, ?_, ?_⟩ <;> decide +kernel

/-- The loop at 50826: d indices that end at the count c, the accumulator acc. -/
theorem loop87 (E : Env3) (H : HintCode87 E) (R : Nat) (hR : E.toEnv.jd R = true) (U : List Nat)
    (mem : Nat → Nat) (rds m : Nat) : ∀ (k d c acc : Nat), d ≤ 30 * k + 31 → 32 ≤ d → d ≤ c → c ≤ 255 →
    (RowInc E.toEnv.cd (32 + (c - d)) (32 + c) →
      Reach3 E (.run ⟨50826, d :: c :: acc :: 1 :: R :: KH :: U, mem, rds⟩, m)
        (.run ⟨R, 1 :: (acc ||| orRange E.toEnv.cd (32 + (c - d)) d) :: KH :: U, mem, rds⟩, m)) ∧
    (¬ RowInc E.toEnv.cd (32 + (c - d)) (32 + c) → ∃ st',
      Reach3 E (.run ⟨50826, d :: c :: acc :: 1 :: R :: KH :: U, mem, rds⟩, m)
        (.run ⟨50897, st', mem, rds⟩, m)) := by
  obtain ⟨c1, c2, c3, c4, c5, c6, c7, c8, c9, c10, c11⟩ := p_loop87
  intro k
  induction k with
  | zero => intro d c acc hk h32; omega
  | succ k ih =>
    intro d c acc hk h32 hdc hc
    -- the first window: 31 bytes ending at the count
    have s1 := reach3_step (st3_jumpdest E 50826 (d :: c :: acc :: 1 :: R :: KH :: U) mem rds m (jd87 E H 50826 c1))
    have s2 := seg87 E H 50827 bigA2 c2 (by decide) 13 rfl _ mem rds m _ _ m
      (bigA2_run E d c acc 1 R KH U mem m)
    obtain ⟨k1, k2⟩ := chunk87_call E H 50840 (jp87 E H 50840 c3) c 0 31 50841 acc d c (R :: KH :: U) mem rds m
      (by decide) (H.dest 50841 (by decide))
    have h1 := reach3_trans s1 s2
    have e1 := dec_iff E.toEnv.cd c 31 (by decide)
    rw [show 31 - 1 = 30 from rfl, show c + 32 - 31 = c + 1 by omega] at e1
    have ch1 := chain_or E.toEnv.cd c 31 0 (by decide)
    rw [Nat.zero_or, show c + 32 - 31 = c + 1 by omega] at ch1
    rw [ch1] at k1
    have sp := L5e.rowinc_split E.toEnv.cd c d h32 hdc
    have u1 := reach3_step (st3_jumpdest E 50841
      (cdword E.toEnv.cd c :: orRange E.toEnv.cd (c + 1) 31 :: KH :: acc :: d :: c :: 1 :: R :: KH :: U) mem rds m
      (jd87 E H 50841 c4))
    have u2 := seg87 E H 50842 bigB1 c5 (by decide) 21 rfl _ mem rds m _ _ m
      (bigB1_run E (cdword E.toEnv.cd c) (orRange E.toEnv.cd (c + 1) 31) KH acc d c 1 R (KH :: U) mem m)
    rw [L5e.wsub30' d (by omega) (by omega), L5e.wsub30' c (by omega) (by omega)] at u2
    by_cases hbig : 31 < d - 30
    · -- another window
      rw [if_pos hbig] at u2
      have v1 := reach3_step (st3_jumpi_yes E 50863 50826 1
        ((d - 30) :: (c - 30) :: wor (orRange E.toEnv.cd (c + 1) 31) acc :: 1 :: R :: KH :: U) mem rds m
        (ji87 E H 50863 c6) (by decide) (H.dest 50826 (by decide)))
      obtain ⟨i1, i2⟩ := ih (d - 30) (c - 30) (wor (orRange E.toEnv.cd (c + 1) 31) acc) (by omega) (by omega)
        (by omega) (by omega)
      rw [show 32 + (c - 30 - (d - 30)) = 32 + (c - d) by omega, show 32 + (c - 30) = 2 + c by omega] at i1 i2
      constructor
      · intro hr
        obtain ⟨hA, hB⟩ := sp.mp hr
        have r := i1 hB
        have eo : wor (orRange E.toEnv.cd (c + 1) 31) acc ||| orRange E.toEnv.cd (32 + (c - d)) (d - 30) =
            acc ||| orRange E.toEnv.cd (32 + (c - d)) d := L5e.or_split E.toEnv.cd c d acc h32 hdc
        rw [eo] at r
        exact reach3_trans h1 (reach3_trans (k1 (e1.mpr hA)) (reach3_trans u1 (reach3_trans u2 (reach3_trans v1 r))))
      · intro hr
        by_cases hA : RowInc E.toEnv.cd (c + 1) (c + 32)
        · obtain ⟨st', r⟩ := i2 (fun hB => hr (sp.mpr ⟨hA, hB⟩))
          exact ⟨st', reach3_trans h1 (reach3_trans (k1 (e1.mpr hA)) (reach3_trans u1 (reach3_trans u2
            (reach3_trans v1 r))))⟩
        · obtain ⟨st', r⟩ := k2 (fun h => hA (e1.mp h))
          exact ⟨st', reach3_trans h1 r⟩
    · -- the last window
      rw [if_neg hbig] at u2
      have v1 := reach3_step (st3_jumpi_no E 50863 50826
        ((d - 30) :: (c - 30) :: wor (orRange E.toEnv.cd (c + 1) 31) acc :: 1 :: R :: KH :: U) mem rds m
        (ji87 E H 50863 c6))
      have v2 := seg87 E H 50864 bigB2 c7 (by decide) 13 rfl _ mem rds m _ _ m
        (bigB2_run E (d - 30) (c - 30) (wor (orRange E.toEnv.cd (c + 1) 31) acc) 1 R KH U mem m)
      rw [shl3 (d - 30) (by omega)] at v2
      obtain ⟨q1, q2⟩ := chunk87_call E H 50877 (jp87 E H 50877 c8) (c - 30) 0 (d - 30) 50878 (d - 30) (c - 30)
        (wor (orRange E.toEnv.cd (c + 1) 31) acc) (R :: KH :: U) mem rds m (by omega) (H.dest 50878 (by decide))
      obtain ⟨r1, r2⟩ := small_row E.toEnv.cd (c - 30) (d - 30) (by omega) (by omega)
      rw [show 32 + (c - 30 - (d - 30)) = 32 + (c - d) by omega] at r1 r2
      rw [show 32 + (c - 30) = 2 + c by omega] at r1
      rw [r2] at q1
      have w1 := reach3_step (st3_jumpdest E 50878
        (cdword E.toEnv.cd (c - 30) :: orRange E.toEnv.cd (32 + (c - d)) (d - 30) :: KH :: (d - 30) :: (c - 30) ::
          wor (orRange E.toEnv.cd (c + 1) 31) acc :: 1 :: R :: KH :: U) mem rds m (jd87 E H 50878 c9))
      have w2 := seg87 E H 50879 bigC c10 (by decide) 7 rfl _ mem rds m _ _ m
        (bigC_run E (cdword E.toEnv.cd (c - 30)) (orRange E.toEnv.cd (32 + (c - d)) (d - 30)) KH (d - 30) (c - 30)
          (wor (orRange E.toEnv.cd (c + 1) 31) acc) 1 R (KH :: U) mem m)
      have w3 := reach3_step (st3_jump E 50886 R
        (1 :: wor (orRange E.toEnv.cd (32 + (c - d)) (d - 30)) (wor (orRange E.toEnv.cd (c + 1) 31) acc) :: KH :: U)
        mem rds m (jp87 E H 50886 c11) hR)
      have eo : wor (orRange E.toEnv.cd (32 + (c - d)) (d - 30)) (wor (orRange E.toEnv.cd (c + 1) 31) acc) =
          acc ||| orRange E.toEnv.cd (32 + (c - d)) d := by
        rw [← L5e.or_split E.toEnv.cd c d acc h32 hdc]
        exact Nat.or_comm _ _
      rw [eo] at w2 w3
      constructor
      · intro hr
        obtain ⟨hA, hB⟩ := sp.mp hr
        exact reach3_trans h1 (reach3_trans (k1 (e1.mpr hA)) (reach3_trans u1 (reach3_trans u2 (reach3_trans v1
          (reach3_trans v2 (reach3_trans (q1 (r1.mpr hB)) (reach3_trans w1 (reach3_trans w2 w3))))))))
      · intro hr
        by_cases hA : RowInc E.toEnv.cd (c + 1) (c + 32)
        · obtain ⟨st', r⟩ := q2 (fun h => hr (sp.mpr ⟨hA, r1.mp h⟩))
          exact ⟨st', reach3_trans h1 (reach3_trans (k1 (e1.mpr hA)) (reach3_trans u1 (reach3_trans u2
            (reach3_trans v1 (reach3_trans v2 r)))))⟩
        · obtain ⟨st', r⟩ := k2 (fun h => hA (e1.mp h))
          exact ⟨st', reach3_trans h1 r⟩

/-! The subroutine at 50815: one row of any size. -/

theorem p_sub87 : At87 50815 JD ∧ At87 50816 subT ∧ At87 50823 JI ∧ At87 50824 bigA1 ∧
    At87 50887 JD ∧ At87 50888 smallA ∧ At87 50896 JP := by
  refine ⟨?_, ?_, ?_, ?_, ?_, ?_, ?_⟩ <;> decide +kernel

/-- One row through the subroutine at 50815, entered by a JUMP: c is the running count, d the size. -/
theorem sub87_call (E : Env3) (H : HintCode87 E) (pj : Nat)
    (hj : E.toEnv.code pj = 0x56) (c d R D C : Nat) (T : List Nat) (mem : Nat → Nat) (rds m : Nat)
    (hd80 : d ≤ 75) (hdc : d ≤ c) (hc : c ≤ 255) (hR : E.toEnv.jd R = true) :
    (RowInc E.toEnv.cd (32 + (c - d)) (32 + c) → ∃ x,
      Reach3 E (.run ⟨pj, 50815 :: c :: 0 :: d :: R :: KH :: 50815 :: D :: C :: 1 :: T, mem, rds⟩, m)
        (.run ⟨R, x :: orRange E.toEnv.cd (32 + (c - d)) d :: KH :: 50815 :: D :: C :: 1 :: T, mem, rds⟩, m)) ∧
    (¬ RowInc E.toEnv.cd (32 + (c - d)) (32 + c) → ∃ st',
      Reach3 E (.run ⟨pj, 50815 :: c :: 0 :: d :: R :: KH :: 50815 :: D :: C :: 1 :: T, mem, rds⟩, m)
        (.run ⟨50897, st', mem, rds⟩, m)) := by
  obtain ⟨c1, c2, c3, c4, c5, c6, c7⟩ := p_sub87
  have s1 := reach3_step (st3_jump E pj 50815
    (c :: 0 :: d :: R :: KH :: 50815 :: D :: C :: 1 :: T) mem rds m hj (H.dest 50815 (by decide)))
  have s2 := reach3_step (st3_jumpdest E 50815
    (c :: 0 :: d :: R :: KH :: 50815 :: D :: C :: 1 :: T) mem rds m (jd87 E H 50815 c1))
  have s3 := seg87 E H 50816 subT c2 (by decide) 7 rfl _ mem rds m _ _ m
    (subT_run E c 0 d (R :: KH :: 50815 :: D :: C :: 1 :: T) mem m)
  have h0 := reach3_trans s1 (reach3_trans s2 s3)
  by_cases hd : d < 32
  · -- one word
    rw [if_pos hd] at h0
    have t1 := reach3_step (st3_jumpi_yes E 50823 50887 1
      (c :: 0 :: d :: R :: KH :: 50815 :: D :: C :: 1 :: T) mem rds m (ji87 E H 50823 c3)
      (by decide) (H.dest 50887 (by decide)))
    have t2 := reach3_step (st3_jumpdest E 50887
      (c :: 0 :: d :: R :: KH :: 50815 :: D :: C :: 1 :: T) mem rds m (jd87 E H 50887 c5))
    have t3 := seg87 E H 50888 smallA c6 (by decide) 8 rfl _ mem rds m _ _ m
      (smallA_run E c 0 d (R :: KH :: 50815 :: D :: C :: 1 :: T) mem m)
    rw [shl3 d (by omega)] at t3
    obtain ⟨k1, k2⟩ := chunk87_call E H 50896 (jp87 E H 50896 c7) c 0 d R 50815 D C T mem rds m (by omega) hR
    obtain ⟨r1, r2⟩ := small_row E.toEnv.cd c d (by omega) hdc
    rw [r1, r2] at k1
    rw [r1] at k2
    have h1 := reach3_trans h0 (reach3_trans t1 (reach3_trans t2 t3))
    exact ⟨fun hr => ⟨_, reach3_trans h1 (k1 hr)⟩, fun hr => by
      obtain ⟨st', h⟩ := k2 hr
      exact ⟨st', reach3_trans h1 h⟩⟩
  · -- windows
    rw [if_neg hd] at h0
    have t1 := reach3_step (st3_jumpi_no E 50823 50887
      (c :: 0 :: d :: R :: KH :: 50815 :: D :: C :: 1 :: T) mem rds m (ji87 E H 50823 c3))
    have t2 := seg87 E H 50824 bigA1 c4 (by decide) 2 rfl _ mem rds m _ _ m
      (bigA1_run E c 0 d R KH 50815 D C 1 T mem m)
    obtain ⟨l1, l2⟩ := loop87 E H R hR (50815 :: D :: C :: 1 :: T) mem rds m 2 d c 0 (by omega) (by omega) hdc hc
    rw [Nat.zero_or] at l1
    have h1 := reach3_trans h0 (reach3_trans t1 t2)
    exact ⟨fun hr => ⟨1, reach3_trans h1 (l1 hr)⟩, fun hr => by
      obtain ⟨st', h⟩ := l2 hr
      exact ⟨st', reach3_trans h1 h⟩⟩

theorem wide_row_gen (E : Env3) (H : HintCode87 E) (i x0 : Nat)
    (a1 : At87 x0 (wideA i)) (a2 : At87 (x0 + 13) JP) (a3 : At87 (x0 + 14) JD)
    (a4 : At87 (x0 + 15) storeOps) (l1 : alen (wideA i) = 13)
    (hpl : seg3OK (wideA i) = true) (hR : 50399 + 18 * i = x0 + 14) (hjd : E.toEnv.jd (x0 + 14) = true)
    (D C : Nat) (T : List Nat) (mem : Nat → Nat) (rds m c d : Nat) (hc : bt (24 + i) C = c) (hd : bt (24 + i) D = d)
    (hd80 : d ≤ 75) (hdc : d ≤ c) (hc255 : c ≤ 255) :
    (RowInc E.toEnv.cd (32 + (c - d)) (32 + c) →
      Reach3 E (.run ⟨x0, KH :: 50815 :: D :: C :: 1 :: T, mem, rds⟩, m)
        (.run ⟨x0 + 18, KH :: 50815 :: D :: C :: 1 :: T,
          mstore mem m (orRange E.toEnv.cd (32 + (c - d)) d), rds⟩, grow m m 32)) ∧
    (¬ RowInc E.toEnv.cd (32 + (c - d)) (32 + c) → ∃ st',
      Reach3 E (.run ⟨x0, KH :: 50815 :: D :: C :: 1 :: T, mem, rds⟩, m)
        (.run ⟨50897, st', mem, rds⟩, m)) := by
  have s1 := seg87 E H x0 (wideA i) a1 hpl 13 l1 _ mem rds m _ _ m
    (wideA_run E i KH 50815 D C 1 T mem m)
  rw [hc, hd, hR] at s1
  obtain ⟨k1, k2⟩ := sub87_call E H (x0 + 13) (jp87 E H _ a2) c d (x0 + 14) D C T mem rds m
    hd80 hdc hc255 hjd
  constructor
  · intro hr
    obtain ⟨x, s2⟩ := k1 hr
    have s3 := reach3_step (st3_jumpdest E (x0 + 14)
      (x :: orRange E.toEnv.cd (32 + (c - d)) d :: KH :: 50815 :: D :: C :: 1 :: T) mem rds m (jd87 E H _ a3))
    have s4 := seg87 E H (x0 + 15) storeOps a4 (by decide) 3 rfl _ mem rds m _ _ _
      (store_run E x (orRange E.toEnv.cd (32 + (c - d)) d) (KH :: 50815 :: D :: C :: 1 :: T) mem m)
    rw [show x0 + 15 + 3 = x0 + 18 by omega] at s4
    exact reach3_trans s1 (reach3_trans s2 (reach3_trans s3 s4))
  · intro hr
    obtain ⟨st', h⟩ := k2 hr
    exact ⟨st', reach3_trans s1 h⟩

theorem wide_dests : ∀ i, i < 8 → (50399 + 18 * i) ∈ hint87Dests := by decide

theorem wide_row (E : Env3) (H : HintCode87 E) (i : Nat) (hi : i < 8)
    (D C : Nat) (T : List Nat) (mem : Nat → Nat) (rds m c d : Nat) (hc : bt (24 + i) C = c) (hd : bt (24 + i) D = d)
    (hd80 : d ≤ 75) (hdc : d ≤ c) (hc255 : c ≤ 255) :
    (RowInc E.toEnv.cd (32 + (c - d)) (32 + c) →
      Reach3 E (.run ⟨50385 + 18 * i, KH :: 50815 :: D :: C :: 1 :: T, mem, rds⟩, m)
        (.run ⟨50385 + 18 * (i + 1), KH :: 50815 :: D :: C :: 1 :: T,
          mstore mem m (orRange E.toEnv.cd (32 + (c - d)) d), rds⟩, grow m m 32)) ∧
    (¬ RowInc E.toEnv.cd (32 + (c - d)) (32 + c) → ∃ st',
      Reach3 E (.run ⟨50385 + 18 * i, KH :: 50815 :: D :: C :: 1 :: T, mem, rds⟩, m)
        (.run ⟨50897, st', mem, rds⟩, m)) := by
  have jd := H.dest _ (wide_dests i hi)
  rw [show 50385 + 18 * (i + 1) = 50385 + 18 * i + 18 by omega]
  rcases cases8 i hi with rfl | rfl | rfl | rfl | rfl | rfl | rfl | rfl <;>
    exact wide_row_gen E H _ _ (by decide +kernel) (by decide +kernel) (by decide +kernel) (by decide +kernel)
      (by decide +kernel) (by decide) rfl jd D C T mem rds m c d hc hd hd80 hdc hc255


/-! The inline tables of the short rows. -/

/-- The bytes of one inline table. -/
def chainB6 : List Nat := Hint.asmN chain6

theorem chainB6_len : chainB6.length = 248 := by decide +kernel

set_option maxRecDepth 100000 in
theorem chain6_blk : ∀ k, k < 31 → ∀ i, i < 8 →
    chainB6.getD (8 * k + i) 0 = (0x5b :: Hint.asmN (blk6 (k + 1))).getD i 0 := by decide +kernel

theorem blk6_plain (k : Nat) (hk : k < 256) : ∀ op ∈ blk6 k, Plain3 op := by
  intro op hop
  simp only [blk6, List.mem_cons, List.mem_nil_iff, or_false] at hop
  rcases hop with rfl | rfl | rfl | rfl | rfl | rfl
  · exact Or.inl ⟨⟨by decide, by decide⟩, rfl⟩
  · exact Or.inl ⟨⟨by decide, by decide⟩, rfl⟩
  · exact Or.inl ⟨⟨by decide, by rw [Nat.pow_one]; exact hk⟩, rfl⟩
  · exact Or.inr ⟨0x1a, rfl, by decide⟩
  · exact Or.inl ⟨trivial, rfl⟩
  · exact Or.inl ⟨trivial, rfl⟩

theorem blk6_run (E : Env3) (k acc w K a b one : Nat) (T : List Nat) (mem : Nat → Nat) (m : Nat) :
    run1 E (blk6 k) (.running ⟨acc :: w :: K :: a :: b :: one :: T, mem⟩, m) =
      (.running ⟨wor (wshl (bt k w) one) acc :: w :: K :: a :: b :: one :: T, mem⟩, m) := rfl

/-- Entered 8n bytes before its end, an inline table ORs the one-hot words of the last n bytes of w. -/
theorem chain6_run (E : Env3) (cb : Nat) (hB : CodeAt E.toEnv.code cb chainB6) (w K a b : Nat) (T : List Nat)
    (mem : Nat → Nat) (rds m : Nat) : ∀ (n acc : Nat), n ≤ 31 →
    Reach3 E (.run ⟨cb + (248 - 8 * n), acc :: w :: K :: a :: b :: 1 :: T, mem, rds⟩, m)
      (.run ⟨cb + 248, chainAcc w acc n :: w :: K :: a :: b :: 1 :: T, mem, rds⟩, m) := by
  intro n
  induction n with
  | zero => intro acc _; exact reach3_refl _ _
  | succ n ih =>
    intro acc hn
    have ho : 248 - 8 * (n + 1) = 8 * (30 - n) := by omega
    have hj : E.toEnv.code (cb + 8 * (30 - n)) = 0x5b := by
      have h1 := hB (8 * (30 - n)) (by rw [chainB6_len]; omega)
      have h2 := chain6_blk (30 - n) (by omega) 0 (by decide)
      rw [Nat.add_zero] at h2
      rw [h1, h2]; rfl
    have hc : CodeAt E.toEnv.code (cb + 8 * (30 - n) + 1) ((assemble (blk6 (30 - n + 1))).map UInt8.toNat) := by
      intro i hi
      have hi7 : i < 7 := hi
      have h1 := hB (8 * (30 - n) + (i + 1)) (by rw [chainB6_len]; omega)
      have h2 := chain6_blk (30 - n) (by omega) (i + 1) (by omega)
      rw [show cb + 8 * (30 - n) + 1 + i = cb + (8 * (30 - n) + (i + 1)) by omega, h1, h2]
      rfl
    rw [ho]
    have s1 := reach3_step (st3_jumpdest E (cb + 8 * (30 - n))
      (acc :: w :: K :: a :: b :: 1 :: T) mem rds m hj)
    have s2 := reach3_seg E (blk6 (30 - n + 1)) (blk6_plain _ (by omega)) (cb + 8 * (30 - n) + 1) _ mem rds m _ _ m hc
      (blk6_run E _ acc w K a b 1 T mem m)
    have l : (assemble (blk6 (30 - n + 1))).length = 7 := rfl
    rw [l, show cb + 8 * (30 - n) + 1 + 7 = cb + (248 - 8 * n) by omega, show 30 - n + 1 = 31 - n by omega] at s2
    exact reach3_trans s1 (reach3_trans s2 (ih _ (by omega)))

theorem in_dests : ∀ i, i < 8 → ∀ n, n ≤ 31 → (tgt i - 8 * n) ∈ hint87Dests := by decide

theorem wsub_tgt (i n : Nat) (hi : i < 8) (hn : n ≤ 31) : wsub (tgt i) (8 * n) = tgt i - 8 * n := by
  unfold tgt
  show (48332 + 291 * i + (2^256 - (8 * n) % 2^256)) % 2^256 = _
  omega

/-- Short row i, its instructions at x0 (the computed jump into the inline table). -/
theorem in_row_gen (E : Env3) (H : HintCode87 E) (i x0 : Nat) (hi : i < 8)
    (a1 : At87 x0 (inA i)) (a2 : At87 (x0 + 33) JI) (a3 : At87 (x0 + 34) (inB i)) (a4 : At87 (x0 + 38) JP)
    (a5 : At87 (x0 + 39) chain6) (a6 : At87 (x0 + 287) JD) (a7 : At87 (x0 + 288) inStore)
    (l1 : alen (inA i) = 33) (hpl : seg3OK (inA i) = true) (hpl2 : seg3OK (inB i) = true) (ht : tgt i = x0 + 287)
    (D8 C : Nat) (T : List Nat) (mem : Nat → Nat) (rds m n : Nat) (hn : n ≤ 31) (hs : bt (24 + i) D8 = 8 * n) :
    (Dec (cdword E.toEnv.cd (bt (24 + i) C)) (n - 1) →
      Reach3 E (.run ⟨x0, KH :: D8 :: C :: 1 :: T, mem, rds⟩, m)
        (.run ⟨x0 + 291, KH :: D8 :: C :: 1 :: T,
          mstore mem m (chainAcc (cdword E.toEnv.cd (bt (24 + i) C)) 0 n), rds⟩, grow m m 32)) ∧
    (¬ Dec (cdword E.toEnv.cd (bt (24 + i) C)) (n - 1) → ∃ st',
      Reach3 E (.run ⟨x0, KH :: D8 :: C :: 1 :: T, mem, rds⟩, m)
        (.run ⟨50897, st', mem, rds⟩, m)) := by
  have s1 := seg87 E H x0 (inA i) a1 hpl 33 l1 _ mem rds m _ _ m (inA_run E i KH D8 C 1 T mem m)
  rw [hs] at s1
  have hw := cdword_lt E.toEnv.cd (bt (24 + i) C)
  generalize cdword E.toEnv.cd (bt (24 + i) C) = w at s1 hw ⊢
  have gz := g_zero w n hw (by omega)
  rw [← gE_kh] at gz
  obtain ⟨j1, j2⟩ := jumpi_rej87 E H (x0 + 33) a2 (gE KH w (8 * n))
    (8 * n :: 0 :: w :: KH :: D8 :: C :: 1 :: T) mem rds m
  constructor
  · intro hd
    have s2 := j2 (gz.mpr hd)
    have s3 := seg87 E H (x0 + 34) (inB i) a3 hpl2 4 rfl _ mem rds m _ _ m
      (inB_run E i (8 * n) (0 :: w :: KH :: D8 :: C :: 1 :: T) mem m)
    rw [wsub_tgt i n hi hn] at s3
    have s4 := reach3_step (st3_jump E (x0 + 38) (tgt i - 8 * n) (0 :: w :: KH :: D8 :: C :: 1 :: T)
      mem rds m (jp87 E H _ a4) (H.dest _ (in_dests i hi n hn)))
    have hB : CodeAt E.toEnv.code (x0 + 39) chainB6 := codeOf87 E H (x0 + 39) chain6 a5
    have s5 := chain6_run E (x0 + 39) hB w KH D8 C T mem rds m n 0 hn
    rw [show x0 + 39 + (248 - 8 * n) = tgt i - 8 * n by omega, show x0 + 39 + 248 = x0 + 287 by omega] at s5
    have s6 := reach3_step (st3_jumpdest E (x0 + 287) (chainAcc w 0 n :: w :: KH :: D8 :: C :: 1 :: T)
      mem rds m (jd87 E H _ a6))
    have s7 := seg87 E H (x0 + 288) inStore a7 (by decide) 3 rfl _ mem rds m _ _ _
      (inStore_run E (chainAcc w 0 n) w (KH :: D8 :: C :: 1 :: T) mem m)
    rw [show x0 + 288 + 3 = x0 + 291 by omega] at s7
    rw [show x0 + 33 + 1 = x0 + 34 by omega] at s2
    rw [show x0 + 34 + 4 = x0 + 38 by omega] at s3
    exact reach3_trans s1 (reach3_trans s2 (reach3_trans s3 (reach3_trans s4 (reach3_trans s5
      (reach3_trans s6 s7)))))
  · intro hd
    exact ⟨_, reach3_trans s1 (j1 (fun h => hd (gz.mp h)))⟩

theorem p_in (i : Nat) (hi : i < 8) : At87 (48045 + 291 * i) (inA i) ∧ At87 (48045 + 291 * i + 33) JI ∧
    At87 (48045 + 291 * i + 34) (inB i) ∧ At87 (48045 + 291 * i + 38) JP ∧ At87 (48045 + 291 * i + 39) chain6 ∧
    At87 (48045 + 291 * i + 287) JD ∧ At87 (48045 + 291 * i + 288) inStore := by
  rcases cases8 i hi with rfl | rfl | rfl | rfl | rfl | rfl | rfl | rfl <;>
    exact ⟨by decide +kernel, by decide +kernel, by decide +kernel, by decide +kernel, by decide +kernel,
      by decide +kernel, by decide +kernel⟩

theorem inA_ok (i : Nat) (hi : i < 8) : alen (inA i) = 33 ∧ seg3OK (inA i) = true ∧ seg3OK (inB i) = true := by
  rcases cases8 i hi with rfl | rfl | rfl | rfl | rfl | rfl | rfl | rfl <;> exact ⟨rfl, by decide, by decide⟩

/-- Short row i: the d ≤ 31 indices that end at the count c. -/
theorem in_row (E : Env3) (H : HintCode87 E) (i : Nat) (hi : i < 8)
    (D8 C : Nat) (T : List Nat) (mem : Nat → Nat) (rds m c d : Nat) (hc : bt (24 + i) C = c)
    (hs : bt (24 + i) D8 = 8 * d) (hd : d ≤ 31) (hdc : d ≤ c) :
    (RowInc E.toEnv.cd (32 + (c - d)) (32 + c) →
      Reach3 E (.run ⟨48045 + 291 * i, KH :: D8 :: C :: 1 :: T, mem, rds⟩, m)
        (.run ⟨48045 + 291 * (i + 1), KH :: D8 :: C :: 1 :: T,
          mstore mem m (orRange E.toEnv.cd (32 + (c - d)) d), rds⟩, grow m m 32)) ∧
    (¬ RowInc E.toEnv.cd (32 + (c - d)) (32 + c) → ∃ st',
      Reach3 E (.run ⟨48045 + 291 * i, KH :: D8 :: C :: 1 :: T, mem, rds⟩, m)
        (.run ⟨50897, st', mem, rds⟩, m)) := by
  obtain ⟨r1, r2⟩ := small_row E.toEnv.cd c d hd hdc
  obtain ⟨a1, a2, a3, a4, a5, a6, a7⟩ := p_in i hi
  obtain ⟨l1, p1, p2⟩ := inA_ok i hi
  have f := in_row_gen E H i (48045 + 291 * i) hi a1 a2 a3 a4 a5 a6 a7 l1 p1 p2 (by unfold tgt; omega)
    D8 C T mem rds m d hd hs
  rw [hc, r1, r2, show 48045 + 291 * i + 291 = 48045 + 291 * (i + 1) by omega] at f
  exact f

end MLDSA.KS.H4.H3G87
