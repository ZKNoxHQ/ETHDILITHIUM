/- SPDX-License-Identifier: MIT
   Derived from L16k/HRows.lean, with the addresses moved by 91.
   The rows of the hint decoder of DFS44G3H. -/
import H4.K44G3Frame
set_option autoImplicit false

namespace MLDSA.KS.H4.K44G3
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Q
open MLDSA.KS.L5e (cnt44 cnt44_lt CountsOK44 PadOK44 dlt44 cw44_eq bt28 bytes4 bt4_of cases4 cw44_bytes dlt44_all dw44_expand dlt44_le dw44_bytes dw44_8_bytes mask_zero4 m80_bits4 m80_only4 m20_bits4 m20_only4 m40_bits4 m40_only4 or_bit7' expand4 digits4 f1_zero44 and_or_split split44_ok shl3_eq pad_shl pad_lo44 pad_mid44 pad_hi44 head44_ok Cw44 F44 kOf44 kOf44_eq rowA44 RowOK44 rowMask44 HintAcc44 HintOut44 maskMem44 maskMem44_word rowA44_eq)
open MLDSA.KS.Dec (bt rejectOps)
open MLDSA.KS.Hint (alen chainAcc gE KH Dec RowInc orRange orRange_bit chain_or dec_iff small_row g_zero gE_kh
  cdword_lt shl3 wsub30)

/-- A JUMPI to the rejection. -/
theorem jumpi_rej44 (E : Env3) (H : HintCode44 E) (x : Nat) (hp : At44 x JI) (c : Nat)
    (st : List Nat) (mem : Nat → Nat) (rds m : Nat) :
    (c ≠ 0 → Reach3 E (.run ⟨x, 19131 :: c :: st, mem, rds⟩, m) (.run ⟨19131, st, mem, rds⟩, m)) ∧
    (c = 0 → Reach3 E (.run ⟨x, 19131 :: c :: st, mem, rds⟩, m) (.run ⟨x + 1, st, mem, rds⟩, m)) := by
  have hj := ji44 E H x hp
  constructor
  · intro hc
    exact reach3_step (st3_jumpi_yes E x 19131 c st mem rds m hj hc (H.dest 19131 (by decide)))
  · intro hc
    subst hc
    exact reach3_step (st3_jumpi_no E x 19131 st mem rds m hj)

/-- From the JUMPI that follows the order test to the return address. -/
theorem core44 (E : Env3) (H : HintCode44 E) (xj xt xJ : Nat)
    (hpj : At44 xj JI) (P : List Op) (hpt : At44 xt P) (hxt : xt = xj + 1)
    (hpl : seg3OK P = true) (nP : Nat) (hnP : alen P = nP)
    (hpJ : At44 xJ JP) (hxJ : xJ = xt + nP)
    (n acc w r a5 a6 a7 : Nat) (T : List Nat) (mem : Nat → Nat) (rds m : Nat)
    (hrun : run1 E P (.running ⟨8 * n :: acc :: w :: r :: KH :: a5 :: a6 :: a7 :: 1 :: T, mem⟩, m) =
      (.running ⟨wsub 19046 (8 * n) :: acc :: w :: r :: KH :: a5 :: a6 :: a7 :: 1 :: T, mem⟩, m))
    (hn : n ≤ 31) (hw : w < 2^256) (hr : E.toEnv.jd r = true) :
    (Dec w (n - 1) →
      Reach3 E (.run ⟨xj, 19131 :: gE KH w (8 * n) :: 8 * n :: acc :: w :: r :: KH :: a5 :: a6 :: a7 :: 1 :: T,
          mem, rds⟩, m)
        (.run ⟨r, w :: chainAcc w acc n :: KH :: a5 :: a6 :: a7 :: 1 :: T, mem, rds⟩, m)) ∧
    (¬ Dec w (n - 1) → ∃ st',
      Reach3 E (.run ⟨xj, 19131 :: gE KH w (8 * n) :: 8 * n :: acc :: w :: r :: KH :: a5 :: a6 :: a7 :: 1 :: T,
          mem, rds⟩, m)
        (.run ⟨19131, st', mem, rds⟩, m)) := by
  have gz := g_zero w n hw (by omega)
  rw [← gE_kh] at gz
  obtain ⟨j1, j2⟩ := jumpi_rej44 E H xj hpj (gE KH w (8 * n))
    (8 * n :: acc :: w :: r :: KH :: a5 :: a6 :: a7 :: 1 :: T) mem rds m
  constructor
  · intro hd
    have s1 := j2 (gz.mpr hd)
    subst hxt
    have s2 := seg44 E H (xj + 1) P hpt hpl nP hnP _ mem rds m _ _ m hrun
    subst hxJ
    have s3 := into_chain44 E H (xj + 1 + nP) (jp44 E H _ hpJ) n acc w r KH a5 a6 a7 T mem rds m hn hr
    exact reach3_trans s1 (reach3_trans s2 s3)
  · intro hd
    exact ⟨_, j1 (fun h => hd (gz.mp h))⟩

theorem p_chunk44 : At44 18766 JD ∧ At44 18767 chunkA44 ∧ At44 18792 JI ∧ At44 18793 chunkB44 ∧ At44 18797 JP := by
  refine ⟨?_, ?_, ?_, ?_, ?_⟩ <;> decide +kernel

/-- The subroutine at 18766: one word, entered by a JUMP. -/
theorem chunk44_call (E : Env3) (H : HintCode44 E) (pj : Nat)
    (hj : E.toEnv.code pj = 0x56) (off acc n r a5 a6 a7 : Nat) (T : List Nat) (mem : Nat → Nat) (rds m : Nat)
    (hn : n ≤ 31) (hr : E.toEnv.jd r = true) :
    (Dec (cdword E.toEnv.cd off) (n - 1) →
      Reach3 E (.run ⟨pj, 18766 :: off :: acc :: 8 * n :: r :: KH :: a5 :: a6 :: a7 :: 1 :: T, mem, rds⟩, m)
        (.run ⟨r, cdword E.toEnv.cd off :: chainAcc (cdword E.toEnv.cd off) acc n :: KH :: a5 :: a6 :: a7 :: 1 :: T,
          mem, rds⟩, m)) ∧
    (¬ Dec (cdword E.toEnv.cd off) (n - 1) → ∃ st',
      Reach3 E (.run ⟨pj, 18766 :: off :: acc :: 8 * n :: r :: KH :: a5 :: a6 :: a7 :: 1 :: T, mem, rds⟩, m)
        (.run ⟨19131, st', mem, rds⟩, m)) := by
  obtain ⟨c1, c2, c3, c4, c5⟩ := p_chunk44
  have s1 := reach3_step (st3_jump E pj 18766
    (off :: acc :: 8 * n :: r :: KH :: a5 :: a6 :: a7 :: 1 :: T) mem rds m hj (H.dest 18766 (by decide)))
  have s2 := reach3_step (st3_jumpdest E 18766
    (off :: acc :: 8 * n :: r :: KH :: a5 :: a6 :: a7 :: 1 :: T) mem rds m (jd44 E H 18766 c1))
  have s3 := seg44 E H 18767 chunkA44 c2 (by decide) 25 (by decide +kernel) _ mem rds m _ _ m
    (chunkA44_run E off acc (8 * n) r KH a5 a6 a7 (1 :: T) mem m)
  obtain ⟨k1, k2⟩ := core44 E H 18792 18793 18797 c3 chunkB44 c4 rfl (by decide) 4 (by decide +kernel) c5 rfl
    n acc (cdword E.toEnv.cd off) r a5 a6 a7 T mem rds m (chunkB44_run E (8 * n) _ mem m) hn (cdword_lt _ _) hr
  constructor
  · intro hd
    exact reach3_trans s1 (reach3_trans s2 (reach3_trans s3 (k1 hd)))
  · intro hd
    obtain ⟨st', h⟩ := k2 hd
    exact ⟨st', reach3_trans s1 (reach3_trans s2 (reach3_trans s3 h))⟩

/-! One row when every row has fewer than 32 indices. -/

theorem fast_row44_gen (E : Env3) (H : HintCode44 E) (i x0 : Nat)
    (a1 : At44 x0 (fastA44 i)) (a2 : At44 (x0 + 36) JI) (a3 : At44 (x0 + 37) fastB44)
    (a4 : At44 (x0 + 39) JP) (a5 : At44 (x0 + 40) JD) (a6 : At44 (x0 + 41) storeOps44)
    (l1 : alen (fastA44 i) = 36) (hpl : seg3OK (fastA44 i) = true) (hR : 18543 + 44 * i = x0 + 40)
    (hjd : E.toEnv.jd (18543 + 44 * i) = true)
    (D8 C : Nat) (T : List Nat) (mem : Nat → Nat) (rds m n : Nat) (hn : n ≤ 31) (hs : bt (28 + i) D8 = 8 * n) :
    (Dec (cdword E.toEnv.cd (bt (28 + i) C)) (n - 1) →
      Reach3 E (.run ⟨x0, KH :: 19046 :: D8 :: C :: 1 :: T, mem, rds⟩, m)
        (.run ⟨x0 + 44, KH :: 19046 :: D8 :: C :: 1 :: T,
          mstore mem m (chainAcc (cdword E.toEnv.cd (bt (28 + i) C)) 0 n), rds⟩, grow m m 32)) ∧
    (¬ Dec (cdword E.toEnv.cd (bt (28 + i) C)) (n - 1) → ∃ st',
      Reach3 E (.run ⟨x0, KH :: 19046 :: D8 :: C :: 1 :: T, mem, rds⟩, m)
        (.run ⟨19131, st', mem, rds⟩, m)) := by
  have s1 := seg44 E H x0 (fastA44 i) a1 hpl 36 l1 _ mem rds m _ _ m
    (fastA44_run E i KH 19046 D8 C 1 T mem m)
  rw [hs] at s1
  obtain ⟨k1, k2⟩ := core44 E H (x0 + 36) (x0 + 37) (x0 + 39) a2 fastB44 a3 rfl (by decide) 2 rfl a4 rfl
    n 0 (cdword E.toEnv.cd (bt (28 + i) C)) (18543 + 44 * i) 19046 D8 C T mem rds m
    (fastB44_run E (8 * n) 0 _ _ KH 19046 (D8 :: C :: 1 :: T) mem m) hn (cdword_lt _ _) hjd
  constructor
  · intro hd
    have s2 := k1 hd
    have s3 := reach3_step (st3_jumpdest E (x0 + 40)
      (cdword E.toEnv.cd (bt (28 + i) C) :: chainAcc (cdword E.toEnv.cd (bt (28 + i) C)) 0 n :: KH :: 19046 :: D8 ::
        C :: 1 :: T) mem rds m (jd44 E H _ a5))
    have s4 := seg44 E H (x0 + 41) storeOps44 a6 (by decide) 3 rfl _ mem rds m _ _ _
      (store44_run E (cdword E.toEnv.cd (bt (28 + i) C)) (chainAcc (cdword E.toEnv.cd (bt (28 + i) C)) 0 n)
        (KH :: 19046 :: D8 :: C :: 1 :: T) mem m)
    rw [hR] at s1 s2
    rw [show x0 + 41 + 3 = x0 + 44 by omega] at s4
    exact reach3_trans s1 (reach3_trans s2 (reach3_trans s3 s4))
  · intro hd
    obtain ⟨st', h⟩ := k2 hd
    exact ⟨st', reach3_trans s1 h⟩

theorem fast_dests44 : ∀ i, i < 4 → (18543 + 44 * i) ∈ hint44Dests := by decide

theorem fast_row44 (E : Env3) (H : HintCode44 E) (i : Nat) (hi : i < 4)
    (D8 C : Nat) (T : List Nat) (mem : Nat → Nat) (rds m c d : Nat) (hc : bt (28 + i) C = c)
    (hs : bt (28 + i) D8 = 8 * d) (hd : d ≤ 31) (hdc : d ≤ c) :
    (RowInc E.toEnv.cd (32 + (c - d)) (32 + c) →
      Reach3 E (.run ⟨18503 + 44 * i, KH :: 19046 :: D8 :: C :: 1 :: T, mem, rds⟩, m)
        (.run ⟨18503 + 44 * (i + 1), KH :: 19046 :: D8 :: C :: 1 :: T,
          mstore mem m (orRange E.toEnv.cd (32 + (c - d)) d), rds⟩, grow m m 32)) ∧
    (¬ RowInc E.toEnv.cd (32 + (c - d)) (32 + c) → ∃ st',
      Reach3 E (.run ⟨18503 + 44 * i, KH :: 19046 :: D8 :: C :: 1 :: T, mem, rds⟩, m)
        (.run ⟨19131, st', mem, rds⟩, m)) := by
  obtain ⟨r1, r2⟩ := small_row E.toEnv.cd c d hd hdc
  have f : (Dec (cdword E.toEnv.cd (bt (28 + i) C)) (d - 1) →
      Reach3 E (.run ⟨18503 + 44 * i, KH :: 19046 :: D8 :: C :: 1 :: T, mem, rds⟩, m)
        (.run ⟨18503 + 44 * i + 44, KH :: 19046 :: D8 :: C :: 1 :: T,
          mstore mem m (chainAcc (cdword E.toEnv.cd (bt (28 + i) C)) 0 d), rds⟩, grow m m 32)) ∧
      (¬ Dec (cdword E.toEnv.cd (bt (28 + i) C)) (d - 1) → ∃ st',
      Reach3 E (.run ⟨18503 + 44 * i, KH :: 19046 :: D8 :: C :: 1 :: T, mem, rds⟩, m)
        (.run ⟨19131, st', mem, rds⟩, m)) := by
    have jd := H.dest _ (fast_dests44 i hi)
    rcases cases4 i hi with rfl | rfl | rfl | rfl <;>
      exact fast_row44_gen E H _ _ (by decide +kernel) (by decide +kernel) (by decide +kernel) (by decide +kernel)
        (by decide +kernel) (by decide +kernel) (by decide +kernel) (by decide) rfl jd D8 C T mem rds m d hd hs
  rw [hc, r1, r2, show 18503 + 44 * i + 44 = 18503 + 44 * (i + 1) by omega] at f
  exact f

/-! The loop over windows, for rows of 32 to 80 indices. -/

/-- The windows of a row: the last 31 indices, then the first d - 30 (the index d - 31 is in both). -/
theorem rowinc_split (cd : Nat → UInt8) (c d : Nat) (h32 : 32 ≤ d) (hdc : d ≤ c) :
    RowInc cd (32 + (c - d)) (32 + c) ↔ RowInc cd (c + 1) (c + 32) ∧ RowInc cd (32 + (c - d)) (2 + c) := by
  constructor
  · intro h
    exact ⟨fun t h1 h2 => h t (by omega) (by omega), fun t h1 h2 => h t (by omega) (by omega)⟩
  · rintro ⟨h1, h2⟩ t ht1 ht2
    by_cases hc : t ≤ c
    · exact h2 t (by omega) (by omega)
    · exact h1 t (by omega) (by omega)

theorem or_split (cd : Nat → UInt8) (c d acc : Nat) (h32 : 32 ≤ d) (hdc : d ≤ c) :
    (orRange cd (c + 1) 31 ||| acc) ||| orRange cd (32 + (c - d)) (d - 30) = acc ||| orRange cd (32 + (c - d)) d := by
  apply Nat.eq_of_testBit_eq
  intro x
  apply Bool.eq_iff_iff.mpr
  simp only [Nat.testBit_or, Bool.or_eq_true]
  rw [orRange_bit, orRange_bit, orRange_bit]
  constructor
  · rintro ((⟨t, h1, h2, h3⟩ | h) | ⟨t, h1, h2, h3⟩)
    · exact Or.inr ⟨t, by omega, by omega, h3⟩
    · exact Or.inl h
    · exact Or.inr ⟨t, by omega, by omega, h3⟩
  · rintro (h | ⟨t, h1, h2, h3⟩)
    · exact Or.inl (Or.inr h)
    · by_cases hc : t ≤ c + 1
      · exact Or.inr ⟨t, by omega, by omega, h3⟩
      · exact Or.inl (Or.inl ⟨t, by omega, by omega, h3⟩)

theorem p_loop44 : At44 19060 JD ∧ At44 19061 bigA2 ∧ At44 19074 JP ∧ At44 19075 JD ∧ At44 19076 bigB1 ∧
    At44 19097 JI ∧ At44 19098 bigB2 ∧ At44 19111 JP ∧ At44 19112 JD ∧ At44 19113 bigC44 ∧ At44 19120 JP := by
  refine ⟨?_, ?_, ?_, ?_, ?_, ?_, ?_, ?_, ?_, ?_, ?_⟩ <;> decide +kernel

theorem wsub30' (x : Nat) (h1 : 30 ≤ x) (h2 : x < 2^256) : wsub x 30 = x - 30 := by
  show (x + (2^256 - 30 % 2^256)) % 2^256 = _
  omega

/-- The loop at 19060: d indices that end at the count c, the accumulator acc. -/
theorem loop44 (E : Env3) (H : HintCode44 E) (R : Nat) (hR : E.toEnv.jd R = true) (U : List Nat)
    (mem : Nat → Nat) (rds m : Nat) : ∀ (k d c acc : Nat), d ≤ 30 * k + 31 → 32 ≤ d → d ≤ c → c ≤ 255 →
    (RowInc E.toEnv.cd (32 + (c - d)) (32 + c) →
      Reach3 E (.run ⟨19060, d :: c :: acc :: 1 :: R :: KH :: U, mem, rds⟩, m)
        (.run ⟨R, 1 :: (acc ||| orRange E.toEnv.cd (32 + (c - d)) d) :: KH :: U, mem, rds⟩, m)) ∧
    (¬ RowInc E.toEnv.cd (32 + (c - d)) (32 + c) → ∃ st',
      Reach3 E (.run ⟨19060, d :: c :: acc :: 1 :: R :: KH :: U, mem, rds⟩, m)
        (.run ⟨19131, st', mem, rds⟩, m)) := by
  obtain ⟨c1, c2, c3, c4, c5, c6, c7, c8, c9, c10, c11⟩ := p_loop44
  intro k
  induction k with
  | zero => intro d c acc hk h32; omega
  | succ k ih =>
    intro d c acc hk h32 hdc hc
    -- the first window: 31 bytes ending at the count
    have s1 := reach3_step (st3_jumpdest E 19060 (d :: c :: acc :: 1 :: R :: KH :: U) mem rds m (jd44 E H 19060 c1))
    have s2 := seg44 E H 19061 bigA2 c2 (by decide) 13 rfl _ mem rds m _ _ m
      (bigA2_run E d c acc 1 R KH U mem m)
    obtain ⟨k1, k2⟩ := chunk44_call E H 19074 (jp44 E H 19074 c3) c 0 31 19075 acc d c (R :: KH :: U) mem rds m
      (by decide) (H.dest 19075 (by decide))
    have h1 := reach3_trans s1 s2
    have e1 := dec_iff E.toEnv.cd c 31 (by decide)
    rw [show 31 - 1 = 30 from rfl, show c + 32 - 31 = c + 1 by omega] at e1
    have ch1 := chain_or E.toEnv.cd c 31 0 (by decide)
    rw [Nat.zero_or, show c + 32 - 31 = c + 1 by omega] at ch1
    rw [ch1] at k1
    have sp := rowinc_split E.toEnv.cd c d h32 hdc
    have u1 := reach3_step (st3_jumpdest E 19075
      (cdword E.toEnv.cd c :: orRange E.toEnv.cd (c + 1) 31 :: KH :: acc :: d :: c :: 1 :: R :: KH :: U) mem rds m
      (jd44 E H 19075 c4))
    have u2 := seg44 E H 19076 bigB1 c5 (by decide) 21 rfl _ mem rds m _ _ m
      (bigB1_run E (cdword E.toEnv.cd c) (orRange E.toEnv.cd (c + 1) 31) KH acc d c 1 R (KH :: U) mem m)
    rw [wsub30' d (by omega) (by omega), wsub30' c (by omega) (by omega)] at u2
    by_cases hbig : 31 < d - 30
    · -- another window
      rw [if_pos hbig] at u2
      have v1 := reach3_step (st3_jumpi_yes E 19097 19060 1
        ((d - 30) :: (c - 30) :: wor (orRange E.toEnv.cd (c + 1) 31) acc :: 1 :: R :: KH :: U) mem rds m
        (ji44 E H 19097 c6) (by decide) (H.dest 19060 (by decide)))
      obtain ⟨i1, i2⟩ := ih (d - 30) (c - 30) (wor (orRange E.toEnv.cd (c + 1) 31) acc) (by omega) (by omega)
        (by omega) (by omega)
      rw [show 32 + (c - 30 - (d - 30)) = 32 + (c - d) by omega, show 32 + (c - 30) = 2 + c by omega] at i1 i2
      constructor
      · intro hr
        obtain ⟨hA, hB⟩ := sp.mp hr
        have r := i1 hB
        have eo : wor (orRange E.toEnv.cd (c + 1) 31) acc ||| orRange E.toEnv.cd (32 + (c - d)) (d - 30) =
            acc ||| orRange E.toEnv.cd (32 + (c - d)) d := or_split E.toEnv.cd c d acc h32 hdc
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
      have v1 := reach3_step (st3_jumpi_no E 19097 19060
        ((d - 30) :: (c - 30) :: wor (orRange E.toEnv.cd (c + 1) 31) acc :: 1 :: R :: KH :: U) mem rds m
        (ji44 E H 19097 c6))
      have v2 := seg44 E H 19098 bigB2 c7 (by decide) 13 rfl _ mem rds m _ _ m
        (bigB2_run E (d - 30) (c - 30) (wor (orRange E.toEnv.cd (c + 1) 31) acc) 1 R KH U mem m)
      rw [shl3 (d - 30) (by omega)] at v2
      obtain ⟨q1, q2⟩ := chunk44_call E H 19111 (jp44 E H 19111 c8) (c - 30) 0 (d - 30) 19112 (d - 30) (c - 30)
        (wor (orRange E.toEnv.cd (c + 1) 31) acc) (R :: KH :: U) mem rds m (by omega) (H.dest 19112 (by decide))
      obtain ⟨r1, r2⟩ := small_row E.toEnv.cd (c - 30) (d - 30) (by omega) (by omega)
      rw [show 32 + (c - 30 - (d - 30)) = 32 + (c - d) by omega] at r1 r2
      rw [show 32 + (c - 30) = 2 + c by omega] at r1
      rw [r2] at q1
      have w1 := reach3_step (st3_jumpdest E 19112
        (cdword E.toEnv.cd (c - 30) :: orRange E.toEnv.cd (32 + (c - d)) (d - 30) :: KH :: (d - 30) :: (c - 30) ::
          wor (orRange E.toEnv.cd (c + 1) 31) acc :: 1 :: R :: KH :: U) mem rds m (jd44 E H 19112 c9))
      have w2 := seg44 E H 19113 bigC44 c10 (by decide) 7 rfl _ mem rds m _ _ m
        (bigC44_run E (cdword E.toEnv.cd (c - 30)) (orRange E.toEnv.cd (32 + (c - d)) (d - 30)) KH (d - 30) (c - 30)
          (wor (orRange E.toEnv.cd (c + 1) 31) acc) 1 R (KH :: U) mem m)
      have w3 := reach3_step (st3_jump E 19120 R
        (1 :: wor (orRange E.toEnv.cd (32 + (c - d)) (d - 30)) (wor (orRange E.toEnv.cd (c + 1) 31) acc) :: KH :: U)
        mem rds m (jp44 E H 19120 c11) hR)
      have eo : wor (orRange E.toEnv.cd (32 + (c - d)) (d - 30)) (wor (orRange E.toEnv.cd (c + 1) 31) acc) =
          acc ||| orRange E.toEnv.cd (32 + (c - d)) d := by
        rw [← or_split E.toEnv.cd c d acc h32 hdc]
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

/-! The subroutine at 19049: one row of any size. -/

theorem p_sub44 : At44 19049 JD ∧ At44 19050 subT44 ∧ At44 19057 JI ∧ At44 19058 bigA1 ∧
    At44 19121 JD ∧ At44 19122 smallA44 ∧ At44 19130 JP := by
  refine ⟨?_, ?_, ?_, ?_, ?_, ?_, ?_⟩ <;> decide +kernel

/-- One row through the subroutine at 19049, entered by a JUMP: c is the running count, d the size. -/
theorem sub44_call (E : Env3) (H : HintCode44 E) (pj : Nat)
    (hj : E.toEnv.code pj = 0x56) (c d R D C : Nat) (T : List Nat) (mem : Nat → Nat) (rds m : Nat)
    (hd80 : d ≤ 80) (hdc : d ≤ c) (hc : c ≤ 255) (hR : E.toEnv.jd R = true) :
    (RowInc E.toEnv.cd (32 + (c - d)) (32 + c) → ∃ x,
      Reach3 E (.run ⟨pj, 19049 :: c :: 0 :: d :: R :: KH :: 19049 :: D :: C :: 1 :: T, mem, rds⟩, m)
        (.run ⟨R, x :: orRange E.toEnv.cd (32 + (c - d)) d :: KH :: 19049 :: D :: C :: 1 :: T, mem, rds⟩, m)) ∧
    (¬ RowInc E.toEnv.cd (32 + (c - d)) (32 + c) → ∃ st',
      Reach3 E (.run ⟨pj, 19049 :: c :: 0 :: d :: R :: KH :: 19049 :: D :: C :: 1 :: T, mem, rds⟩, m)
        (.run ⟨19131, st', mem, rds⟩, m)) := by
  obtain ⟨c1, c2, c3, c4, c5, c6, c7⟩ := p_sub44
  have s1 := reach3_step (st3_jump E pj 19049
    (c :: 0 :: d :: R :: KH :: 19049 :: D :: C :: 1 :: T) mem rds m hj (H.dest 19049 (by decide)))
  have s2 := reach3_step (st3_jumpdest E 19049
    (c :: 0 :: d :: R :: KH :: 19049 :: D :: C :: 1 :: T) mem rds m (jd44 E H 19049 c1))
  have s3 := seg44 E H 19050 subT44 c2 (by decide) 7 rfl _ mem rds m _ _ m
    (subT44_run E c 0 d (R :: KH :: 19049 :: D :: C :: 1 :: T) mem m)
  have h0 := reach3_trans s1 (reach3_trans s2 s3)
  by_cases hd : d < 32
  · -- one word
    rw [if_pos hd] at h0
    have t1 := reach3_step (st3_jumpi_yes E 19057 19121 1
      (c :: 0 :: d :: R :: KH :: 19049 :: D :: C :: 1 :: T) mem rds m (ji44 E H 19057 c3)
      (by decide) (H.dest 19121 (by decide)))
    have t2 := reach3_step (st3_jumpdest E 19121
      (c :: 0 :: d :: R :: KH :: 19049 :: D :: C :: 1 :: T) mem rds m (jd44 E H 19121 c5))
    have t3 := seg44 E H 19122 smallA44 c6 (by decide) 8 rfl _ mem rds m _ _ m
      (smallA44_run E c 0 d (R :: KH :: 19049 :: D :: C :: 1 :: T) mem m)
    rw [shl3 d (by omega)] at t3
    obtain ⟨k1, k2⟩ := chunk44_call E H 19130 (jp44 E H 19130 c7) c 0 d R 19049 D C T mem rds m (by omega) hR
    obtain ⟨r1, r2⟩ := small_row E.toEnv.cd c d (by omega) hdc
    rw [r1, r2] at k1
    rw [r1] at k2
    have h1 := reach3_trans h0 (reach3_trans t1 (reach3_trans t2 t3))
    exact ⟨fun hr => ⟨_, reach3_trans h1 (k1 hr)⟩, fun hr => by
      obtain ⟨st', h⟩ := k2 hr
      exact ⟨st', reach3_trans h1 h⟩⟩
  · -- windows
    rw [if_neg hd] at h0
    have t1 := reach3_step (st3_jumpi_no E 19057 19121
      (c :: 0 :: d :: R :: KH :: 19049 :: D :: C :: 1 :: T) mem rds m (ji44 E H 19057 c3))
    have t2 := seg44 E H 19058 bigA1 c4 (by decide) 2 rfl _ mem rds m _ _ m
      (bigA1_run E c 0 d R KH 19049 D C 1 T mem m)
    obtain ⟨l1, l2⟩ := loop44 E H R hR (19049 :: D :: C :: 1 :: T) mem rds m 2 d c 0 (by omega) (by omega) hdc hc
    rw [Nat.zero_or] at l1
    have h1 := reach3_trans h0 (reach3_trans t1 t2)
    exact ⟨fun hr => ⟨1, reach3_trans h1 (l1 hr)⟩, fun hr => by
      obtain ⟨st', h⟩ := l2 hr
      exact ⟨st', reach3_trans h1 h⟩⟩

theorem slow_row44_gen (E : Env3) (H : HintCode44 E) (i x0 : Nat)
    (a1 : At44 x0 (slowA44 i)) (a2 : At44 (x0 + 13) JP) (a3 : At44 (x0 + 14) JD)
    (a4 : At44 (x0 + 15) storeOps44) (l1 : alen (slowA44 i) = 13)
    (hpl : seg3OK (slowA44 i) = true) (hR : 18705 + 18 * i = x0 + 14) (hjd : E.toEnv.jd (x0 + 14) = true)
    (D C : Nat) (T : List Nat) (mem : Nat → Nat) (rds m c d : Nat) (hc : bt (28 + i) C = c) (hd : bt (28 + i) D = d)
    (hd80 : d ≤ 80) (hdc : d ≤ c) (hc255 : c ≤ 255) :
    (RowInc E.toEnv.cd (32 + (c - d)) (32 + c) →
      Reach3 E (.run ⟨x0, KH :: 19049 :: D :: C :: 1 :: T, mem, rds⟩, m)
        (.run ⟨x0 + 18, KH :: 19049 :: D :: C :: 1 :: T,
          mstore mem m (orRange E.toEnv.cd (32 + (c - d)) d), rds⟩, grow m m 32)) ∧
    (¬ RowInc E.toEnv.cd (32 + (c - d)) (32 + c) → ∃ st',
      Reach3 E (.run ⟨x0, KH :: 19049 :: D :: C :: 1 :: T, mem, rds⟩, m)
        (.run ⟨19131, st', mem, rds⟩, m)) := by
  have s1 := seg44 E H x0 (slowA44 i) a1 hpl 13 l1 _ mem rds m _ _ m
    (slowA44_run E i KH 19049 D C 1 T mem m)
  rw [hc, hd, hR] at s1
  obtain ⟨k1, k2⟩ := sub44_call E H (x0 + 13) (jp44 E H _ a2) c d (x0 + 14) D C T mem rds m
    hd80 hdc hc255 hjd
  constructor
  · intro hr
    obtain ⟨x, s2⟩ := k1 hr
    have s3 := reach3_step (st3_jumpdest E (x0 + 14)
      (x :: orRange E.toEnv.cd (32 + (c - d)) d :: KH :: 19049 :: D :: C :: 1 :: T) mem rds m (jd44 E H _ a3))
    have s4 := seg44 E H (x0 + 15) storeOps44 a4 (by decide) 3 rfl _ mem rds m _ _ _
      (store44_run E x (orRange E.toEnv.cd (32 + (c - d)) d) (KH :: 19049 :: D :: C :: 1 :: T) mem m)
    rw [show x0 + 15 + 3 = x0 + 18 by omega] at s4
    exact reach3_trans s1 (reach3_trans s2 (reach3_trans s3 s4))
  · intro hr
    obtain ⟨st', h⟩ := k2 hr
    exact ⟨st', reach3_trans s1 h⟩

theorem slow_dests44 : ∀ i, i < 4 → (18705 + 18 * i) ∈ hint44Dests := by decide

theorem slow_row44 (E : Env3) (H : HintCode44 E) (i : Nat) (hi : i < 4)
    (D C : Nat) (T : List Nat) (mem : Nat → Nat) (rds m c d : Nat) (hc : bt (28 + i) C = c) (hd : bt (28 + i) D = d)
    (hd80 : d ≤ 80) (hdc : d ≤ c) (hc255 : c ≤ 255) :
    (RowInc E.toEnv.cd (32 + (c - d)) (32 + c) →
      Reach3 E (.run ⟨18691 + 18 * i, KH :: 19049 :: D :: C :: 1 :: T, mem, rds⟩, m)
        (.run ⟨18691 + 18 * (i + 1), KH :: 19049 :: D :: C :: 1 :: T,
          mstore mem m (orRange E.toEnv.cd (32 + (c - d)) d), rds⟩, grow m m 32)) ∧
    (¬ RowInc E.toEnv.cd (32 + (c - d)) (32 + c) → ∃ st',
      Reach3 E (.run ⟨18691 + 18 * i, KH :: 19049 :: D :: C :: 1 :: T, mem, rds⟩, m)
        (.run ⟨19131, st', mem, rds⟩, m)) := by
  have jd := H.dest _ (slow_dests44 i hi)
  rw [show 18691 + 18 * (i + 1) = 18691 + 18 * i + 18 by omega]
  rcases cases4 i hi with rfl | rfl | rfl | rfl <;>
    exact slow_row44_gen E H _ _ (by decide +kernel) (by decide +kernel) (by decide +kernel) (by decide +kernel)
      (by decide +kernel) (by decide) rfl jd D C T mem rds m c d hc hd hd80 hdc hc255

end MLDSA.KS.H4.K44G3
