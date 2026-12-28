/- SPDX-License-Identifier: MIT
   The hint decoder of the forward kernel (calldata of 93 bytes).

   The calldata holds the 55 index bytes at 32 and the six running counts
   at 87. The decoder checks the counts and the unused index bytes, then
   builds for each row the 256-bit mask of its indices, which must increase
   strictly, and stores it at the end of memory. It returns the six masks,
   or the 32-byte word 1 when a check fails.

   core: the order test of one word, the chain of ORs and the return.
   fast_row: one row when every row has fewer than 32 indices.
   slow_row: one row through the subroutine that also takes rows of 32 to
   55 indices in two overlapping words.
   hints_from: the decoder from its first byte. fwd_hints: the kernel on a
   hint section. dfq65x2_hints, dfq65g2_hints: the contracts. -/
import MLDSA.KS.Hint.Frame
import MLDSA.KS.Dec.Call

namespace MLDSA.KS.Hint
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Q
open MLDSA.KS.Dec (bt rejectOps)
open MLDSA.KS.Inv (eqNL eqNL_eq)

/-- First calldata byte of row i. -/
def rowA (cd : Nat → UInt8) (i : Nat) : Nat := 32 + (cnt cd i - dlt cd i)

/-- The indices of row i increase strictly. -/
def RowOK (cd : Nat → UInt8) (i : Nat) : Prop := RowInc cd (rowA cd i) (32 + cnt cd i)

/-- The mask of row i: bit p is set when p is an index of the row. -/
def rowMask (cd : Nat → UInt8) (i : Nat) : Nat := orRange cd (rowA cd i) (dlt cd i)

/-- The hint section is accepted. -/
def HintAcc (cd : Nat → UInt8) : Prop := CountsOK cd ∧ PadOK cd ∧ ∀ i, i < 6 → RowOK cd i

/-- The six masks, 32 bytes each. -/
def HintOut (cd : Nat → UInt8) (B : List Nat) : Prop :=
  B.length = 192 ∧ ∀ i, i < 6 → wordN 32 (fun x => B.getD x 0) (32 * i) = rowMask cd i

/-- A JUMPI to the rejection. -/
theorem jumpi_rej (E : Env3) (kb : Nat) (H : HintCode E kb) (x : Nat) (hp : At kb x [.other 0x57]) (c : Nat)
    (st : List Nat) (mem : Nat → Nat) (rds m : Nat) :
    (c ≠ 0 → Reach3 E (.run ⟨kb + x, (kb + 12136) :: c :: st, mem, rds⟩, m) (.run ⟨kb + 12136, st, mem, rds⟩, m)) ∧
    (c = 0 → Reach3 E (.run ⟨kb + x, (kb + 12136) :: c :: st, mem, rds⟩, m) (.run ⟨kb + (x + 1), st, mem, rds⟩, m)) := by
  have hj := byte_at E kb H x _ 0x57 hp rfl
  constructor
  · intro hc
    exact reach3_step (st3_jumpi_yes E (kb + x) (kb + 12136) c st mem rds m hj hc (H.dest 12136 (by decide)))
  · intro hc
    subst hc
    have := reach3_step (st3_jumpi_no E (kb + x) (kb + 12136) st mem rds m hj)
    rw [Nat.add_assoc] at this
    exact this

/-- From the JUMPI that follows the order test to the return address. -/
theorem core (E : Env3) (kb : Nat) (H : HintCode E kb) (hkb : kb + 12145 < 65536) (xj xt xJ : Nat)
    (hpj : At kb xj [.other 0x57]) (P : List Op) (hpt : At kb xt P) (hxt : xt = xj + 1)
    (hpl : ∀ op ∈ P, Plain3 op) (nP : Nat) (hnP : lens.getD (jOf xt) 0 = nP)
    (hpJ : At kb xJ [.other 0x56]) (hxJ : xJ = xt + nP)
    (n acc w r a5 a6 a7 : Nat) (T : List Nat) (mem : Nat → Nat) (rds m : Nat)
    (hrun : run1 E P (.running ⟨8 * n :: acc :: w :: r :: KH :: a5 :: a6 :: a7 :: 1 :: T, mem⟩, m) =
      (.running ⟨wsub (kb + 12060) (8 * n) :: acc :: w :: r :: KH :: a5 :: a6 :: a7 :: 1 :: T, mem⟩, m))
    (hn : n ≤ 31) (hw : w < 2^256) (hr : E.toEnv.jd r = true) :
    (Dec w (n - 1) →
      Reach3 E (.run ⟨kb + xj, (kb + 12136) :: gE KH w (8 * n) :: 8 * n :: acc :: w :: r :: KH :: a5 :: a6 :: a7 :: 1 :: T,
          mem, rds⟩, m)
        (.run ⟨r, w :: chainAcc w acc n :: KH :: a5 :: a6 :: a7 :: 1 :: T, mem, rds⟩, m)) ∧
    (¬ Dec w (n - 1) → ∃ st',
      Reach3 E (.run ⟨kb + xj, (kb + 12136) :: gE KH w (8 * n) :: 8 * n :: acc :: w :: r :: KH :: a5 :: a6 :: a7 :: 1 :: T,
          mem, rds⟩, m)
        (.run ⟨kb + 12136, st', mem, rds⟩, m)) := by
  have gz := g_zero w n hw (by omega)
  rw [← gE_kh] at gz
  obtain ⟨j1, j2⟩ := jumpi_rej E kb H xj hpj (gE KH w (8 * n))
    (8 * n :: acc :: w :: r :: KH :: a5 :: a6 :: a7 :: 1 :: T) mem rds m
  constructor
  · intro hd
    have s1 := j2 (gz.mpr hd)
    subst hxt
    have s2 := seg E kb H (xj + 1) P hpt hpl nP hnP _ mem rds m _ _ m hrun
    subst hxJ
    have s3 := into_chain E kb H hkb (xj + 1 + nP) (byte_at E kb H _ _ 0x56 hpJ rfl) n acc w r KH a5 a6 a7 T mem rds m hn hr
    exact reach3_trans s1 (reach3_trans s2 s3)
  · intro hd
    exact ⟨_, j1 (fun h => hd (gz.mp h))⟩

theorem p_chunk (kb : Nat) : At kb 11780 [.other 0x5b] ∧ At kb 11781 (chunkA kb) ∧ At kb 11806 [.other 0x57] ∧
    At kb 11807 (chunkB kb) ∧ At kb 11811 [.other 0x56] :=
  ⟨⟨by decide +kernel, rfl⟩, ⟨by decide +kernel, rfl⟩, ⟨by decide +kernel, rfl⟩, ⟨by decide +kernel, rfl⟩,
    ⟨by decide +kernel, rfl⟩⟩

theorem lt_of_mem2 (kb : Nat) (hkb : kb + 12145 < 65536) (a b : Nat) (ha : a ≤ 12145) (hb : b ≤ 12145) :
    ∀ v ∈ [kb + a, kb + b], v < 65536 := by
  intro v hv
  simp only [List.mem_cons, List.mem_nil_iff, or_false] at hv
  omega

/-- The subroutine at 11780: one word, entered by a JUMP. -/
theorem chunk_call (E : Env3) (kb : Nat) (H : HintCode E kb) (hkb : kb + 12145 < 65536) (pj : Nat)
    (hj : E.toEnv.code (kb + pj) = 0x56) (off acc n r a5 a6 a7 : Nat) (T : List Nat) (mem : Nat → Nat) (rds m : Nat)
    (hn : n ≤ 31) (hr : E.toEnv.jd r = true) :
    (Dec (cdword E.toEnv.cd off) (n - 1) →
      Reach3 E (.run ⟨kb + pj, (kb + 11780) :: off :: acc :: 8 * n :: r :: KH :: a5 :: a6 :: a7 :: 1 :: T, mem, rds⟩, m)
        (.run ⟨r, cdword E.toEnv.cd off :: chainAcc (cdword E.toEnv.cd off) acc n :: KH :: a5 :: a6 :: a7 :: 1 :: T,
          mem, rds⟩, m)) ∧
    (¬ Dec (cdword E.toEnv.cd off) (n - 1) → ∃ st',
      Reach3 E (.run ⟨kb + pj, (kb + 11780) :: off :: acc :: 8 * n :: r :: KH :: a5 :: a6 :: a7 :: 1 :: T, mem, rds⟩, m)
        (.run ⟨kb + 12136, st', mem, rds⟩, m)) := by
  obtain ⟨c1, c2, c3, c4, c5⟩ := p_chunk kb
  have s1 := reach3_step (st3_jump E (kb + pj) (kb + 11780)
    (off :: acc :: 8 * n :: r :: KH :: a5 :: a6 :: a7 :: 1 :: T) mem rds m hj (H.dest 11780 (by decide)))
  have s2 := reach3_step (st3_jumpdest E (kb + 11780)
    (off :: acc :: 8 * n :: r :: KH :: a5 :: a6 :: a7 :: 1 :: T) mem rds m (byte_at E kb H 11780 _ 0x5b c1 rfl))
  have s3 := seg E kb H 11781 (chunkA kb) c2
    (plainP _ [256, kb + 12136] rfl rfl (by intro v hv; simp only [List.mem_cons, List.mem_nil_iff, or_false] at hv; omega))
    25 (by decide +kernel) _ mem rds m _ _ m (chunkA_run E kb off acc (8 * n) r KH a5 a6 a7 (1 :: T) mem m)
  obtain ⟨k1, k2⟩ := core E kb H hkb 11806 11807 11811 c3 (chunkB kb) c4 rfl
    (plainP _ [kb + 12060] rfl rfl (by intro v hv; simp only [List.mem_cons, List.mem_nil_iff, or_false] at hv; omega))
    4 (by decide +kernel) c5 rfl n acc (cdword E.toEnv.cd off) r a5 a6 a7 T mem rds m
    (chunkB_run E kb (8 * n) _ mem m) hn (cdword_lt _ _) hr
  constructor
  · intro hd
    exact reach3_trans s1 (reach3_trans s2 (reach3_trans s3 (k1 hd)))
  · intro hd
    obtain ⟨st', h⟩ := k2 hd
    exact ⟨st', reach3_trans s1 (reach3_trans s2 (reach3_trans s3 h))⟩

/-! One row when every row has fewer than 32 indices. -/

theorem fast_row_gen (E : Env3) (kb : Nat) (H : HintCode E kb) (hkb : kb + 12145 < 65536) (i x0 : Nat) (hi : i < 6)
    (a1 : At kb x0 (fastA kb i)) (a2 : At kb (x0 + 36) [.other 0x57]) (a3 : At kb (x0 + 37) fastB)
    (a4 : At kb (x0 + 39) [.other 0x56]) (a5 : At kb (x0 + 40) [.other 0x5b]) (a6 : At kb (x0 + 41) storeOps)
    (l1 : lens.getD (jOf x0) 0 = 36) (l3 : lens.getD (jOf (x0 + 37)) 0 = 2) (l6 : lens.getD (jOf (x0 + 41)) 0 = 3)
    (hpl : ∀ op ∈ fastA kb i, Plain3 op) (hR : 11433 + 44 * i = x0 + 40)
    (D8 C : Nat) (T : List Nat) (mem : Nat → Nat) (rds m n : Nat) (hn : n ≤ 31) (hs : bt (26 + i) D8 = 8 * n) :
    (Dec (cdword E.toEnv.cd (bt (26 + i) C)) (n - 1) →
      Reach3 E (.run ⟨kb + x0, KH :: (kb + 12060) :: D8 :: C :: 1 :: T, mem, rds⟩, m)
        (.run ⟨kb + (x0 + 44), KH :: (kb + 12060) :: D8 :: C :: 1 :: T,
          mstore mem m (chainAcc (cdword E.toEnv.cd (bt (26 + i) C)) 0 n), rds⟩, grow m m 32)) ∧
    (¬ Dec (cdword E.toEnv.cd (bt (26 + i) C)) (n - 1) → ∃ st',
      Reach3 E (.run ⟨kb + x0, KH :: (kb + 12060) :: D8 :: C :: 1 :: T, mem, rds⟩, m)
        (.run ⟨kb + 12136, st', mem, rds⟩, m)) := by
  have s1 := seg E kb H x0 (fastA kb i) a1 hpl 36 l1 _ mem rds m _ _ m
    (fastA_run E kb i KH (kb + 12060) D8 C 1 T mem m)
  rw [hs] at s1
  have hjd : E.toEnv.jd (kb + 11433 + 44 * i) = true := by
    rw [Nat.add_assoc]; exact H.dest _ (fast_dests i hi)
  obtain ⟨k1, k2⟩ := core E kb H hkb (x0 + 36) (x0 + 37) (x0 + 39) a2 fastB a3 rfl (seg3OK_sound _ (by decide)) 2 l3 a4 rfl
    n 0 (cdword E.toEnv.cd (bt (26 + i) C)) (kb + 11433 + 44 * i) (kb + 12060) D8 C T mem rds m
    (fastB_run E (8 * n) 0 _ _ KH (kb + 12060) (D8 :: C :: 1 :: T) mem m) hn (cdword_lt _ _) hjd
  constructor
  · intro hd
    have s2 := k1 hd
    have s3 := reach3_step (st3_jumpdest E (kb + (x0 + 40))
      (cdword E.toEnv.cd (bt (26 + i) C) :: chainAcc (cdword E.toEnv.cd (bt (26 + i) C)) 0 n :: KH :: (kb + 12060) :: D8 ::
        C :: 1 :: T) mem rds m (byte_at E kb H _ _ 0x5b a5 rfl))
    have s4 := seg E kb H (x0 + 41) storeOps a6 (seg3OK_sound _ (by decide)) 3 l6 _ mem rds m _ _ _
      (store_run E (cdword E.toEnv.cd (bt (26 + i) C)) (chainAcc (cdword E.toEnv.cd (bt (26 + i) C)) 0 n)
        (KH :: (kb + 12060) :: D8 :: C :: 1 :: T) mem m)
    rw [show kb + 11433 + 44 * i = kb + (x0 + 40) by omega] at s1 s2
    rw [show kb + (x0 + 40) + 1 = kb + (x0 + 41) by omega] at s3
    rw [show kb + (x0 + 41 + 3) = kb + (x0 + 44) by omega] at s4
    exact reach3_trans s1 (reach3_trans s2 (reach3_trans s3 s4))
  · intro hd
    obtain ⟨st', h⟩ := k2 hd
    exact ⟨st', reach3_trans s1 h⟩

theorem fast_row (E : Env3) (kb : Nat) (H : HintCode E kb) (hkb : kb + 12145 < 65536) (i : Nat) (hi : i < 6)
    (D8 C : Nat) (T : List Nat) (mem : Nat → Nat) (rds m n : Nat) (hn : n ≤ 31) (hs : bt (26 + i) D8 = 8 * n) :
    (Dec (cdword E.toEnv.cd (bt (26 + i) C)) (n - 1) →
      Reach3 E (.run ⟨kb + (11393 + 44 * i), KH :: (kb + 12060) :: D8 :: C :: 1 :: T, mem, rds⟩, m)
        (.run ⟨kb + (11393 + 44 * (i + 1)), KH :: (kb + 12060) :: D8 :: C :: 1 :: T,
          mstore mem m (chainAcc (cdword E.toEnv.cd (bt (26 + i) C)) 0 n), rds⟩, grow m m 32)) ∧
    (¬ Dec (cdword E.toEnv.cd (bt (26 + i) C)) (n - 1) → ∃ st',
      Reach3 E (.run ⟨kb + (11393 + 44 * i), KH :: (kb + 12060) :: D8 :: C :: 1 :: T, mem, rds⟩, m)
        (.run ⟨kb + 12136, st', mem, rds⟩, m)) := by
  have c : i = 0 ∨ i = 1 ∨ i = 2 ∨ i = 3 ∨ i = 4 ∨ i = 5 := by omega
  rcases c with rfl | rfl | rfl | rfl | rfl | rfl <;>
    exact fast_row_gen E kb H hkb _ _ hi ⟨by decide +kernel, rfl⟩ ⟨by decide +kernel, rfl⟩ ⟨by decide +kernel, rfl⟩
      ⟨by decide +kernel, rfl⟩ ⟨by decide +kernel, rfl⟩ ⟨by decide +kernel, rfl⟩ (by decide +kernel) (by decide +kernel)
      (by decide +kernel)
      (plainP _ [_, 256, kb + 12136] rfl rfl
        (by intro v hv; simp only [List.mem_cons, List.mem_nil_iff, or_false] at hv; omega)) rfl
      D8 C T mem rds m n hn hs

/-- The fast row in terms of the calldata: c is the running count of the row and d its size. -/
theorem fast_row' (E : Env3) (kb : Nat) (H : HintCode E kb) (hkb : kb + 12145 < 65536) (i : Nat) (hi : i < 6)
    (D8 C : Nat) (T : List Nat) (mem : Nat → Nat) (rds m c d : Nat) (hc : bt (26 + i) C = c)
    (hs : bt (26 + i) D8 = 8 * d) (hd : d ≤ 31) (hdc : d ≤ c) :
    (RowInc E.toEnv.cd (32 + (c - d)) (32 + c) →
      Reach3 E (.run ⟨kb + (11393 + 44 * i), KH :: (kb + 12060) :: D8 :: C :: 1 :: T, mem, rds⟩, m)
        (.run ⟨kb + (11393 + 44 * (i + 1)), KH :: (kb + 12060) :: D8 :: C :: 1 :: T,
          mstore mem m (orRange E.toEnv.cd (32 + (c - d)) d), rds⟩, grow m m 32)) ∧
    (¬ RowInc E.toEnv.cd (32 + (c - d)) (32 + c) → ∃ st',
      Reach3 E (.run ⟨kb + (11393 + 44 * i), KH :: (kb + 12060) :: D8 :: C :: 1 :: T, mem, rds⟩, m)
        (.run ⟨kb + 12136, st', mem, rds⟩, m)) := by
  obtain ⟨r1, r2⟩ := small_row E.toEnv.cd c d hd hdc
  have f := fast_row E kb H hkb i hi D8 C T mem rds m d hd hs
  rw [hc, r1, r2] at f
  exact f

/-! The subroutine of the path for rows of 32 indices or more. -/

theorem p_sub (kb : Nat) : At kb 12063 [.other 0x5b] ∧ At kb 12064 (subT kb) ∧ At kb 12071 [.other 0x57] ∧
    At kb 12072 (bigA kb) ∧ At kb 12087 [.other 0x56] ∧ At kb 12088 [.other 0x5b] ∧ At kb 12089 (bigB kb) ∧
    At kb 12116 [.other 0x56] ∧ At kb 12117 [.other 0x5b] ∧ At kb 12118 bigC ∧ At kb 12125 [.other 0x56] ∧
    At kb 12126 [.other 0x5b] ∧ At kb 12127 (smallA kb) ∧ At kb 12135 [.other 0x56] :=
  ⟨⟨by decide +kernel, rfl⟩, ⟨by decide +kernel, rfl⟩, ⟨by decide +kernel, rfl⟩, ⟨by decide +kernel, rfl⟩,
    ⟨by decide +kernel, rfl⟩, ⟨by decide +kernel, rfl⟩, ⟨by decide +kernel, rfl⟩, ⟨by decide +kernel, rfl⟩,
    ⟨by decide +kernel, rfl⟩, ⟨by decide +kernel, rfl⟩, ⟨by decide +kernel, rfl⟩, ⟨by decide +kernel, rfl⟩,
    ⟨by decide +kernel, rfl⟩, ⟨by decide +kernel, rfl⟩⟩

theorem shl3 (d : Nat) (hd : d ≤ 255) : wshl 3 d = 8 * d := by
  show (if 3 < 256 then (d * 2^3) % 2^256 else 0) = _
  rw [if_pos (by decide)]; omega

theorem wsub30 (x : Nat) (h1 : 30 ≤ x) (h2 : x ≤ 255) : wsub x 30 = x - 30 := by
  show (x + (2^256 - 30 % 2^256)) % 2^256 = _
  omega

/-- One row through the subroutine at 12063, entered by a JUMP: c is the running count, d the size. -/
theorem sub_call (E : Env3) (kb : Nat) (H : HintCode E kb) (hkb : kb + 12145 < 65536) (pj : Nat)
    (hj : E.toEnv.code (kb + pj) = 0x56) (c d R D C : Nat) (T : List Nat) (mem : Nat → Nat) (rds m : Nat)
    (hd55 : d ≤ 55) (hdc : d ≤ c) (hc : c ≤ 255) (hR : E.toEnv.jd R = true) :
    (RowInc E.toEnv.cd (32 + (c - d)) (32 + c) → ∃ x,
      Reach3 E (.run ⟨kb + pj, (kb + 12063) :: c :: 0 :: d :: R :: KH :: (kb + 12063) :: D :: C :: 1 :: T, mem, rds⟩, m)
        (.run ⟨R, x :: orRange E.toEnv.cd (32 + (c - d)) d :: KH :: (kb + 12063) :: D :: C :: 1 :: T, mem, rds⟩, m)) ∧
    (¬ RowInc E.toEnv.cd (32 + (c - d)) (32 + c) → ∃ st',
      Reach3 E (.run ⟨kb + pj, (kb + 12063) :: c :: 0 :: d :: R :: KH :: (kb + 12063) :: D :: C :: 1 :: T, mem, rds⟩, m)
        (.run ⟨kb + 12136, st', mem, rds⟩, m)) := by
  obtain ⟨c1, c2, c3, c4, c5, c6, c7, c8, c9, c10, c11, c12, c13, c14⟩ := p_sub kb
  have s1 := reach3_step (st3_jump E (kb + pj) (kb + 12063)
    (c :: 0 :: d :: R :: KH :: (kb + 12063) :: D :: C :: 1 :: T) mem rds m hj (H.dest 12063 (by decide)))
  have s2 := reach3_step (st3_jumpdest E (kb + 12063)
    (c :: 0 :: d :: R :: KH :: (kb + 12063) :: D :: C :: 1 :: T) mem rds m (byte_at E kb H 12063 _ 0x5b c1 rfl))
  have s3 := seg E kb H 12064 (subT kb) c2
    (plainP _ [kb + 12126] rfl rfl (by intro v hv; simp only [List.mem_cons, List.mem_nil_iff, or_false] at hv; omega))
    7 (by decide +kernel) _ mem rds m _ _ m (subT_run E kb c 0 d (R :: KH :: (kb + 12063) :: D :: C :: 1 :: T) mem m)
  have h0 := reach3_trans s1 (reach3_trans s2 s3)
  by_cases hd : d < 32
  · -- one word
    rw [if_pos hd] at h0
    have t1 := reach3_step (st3_jumpi_yes E (kb + (12064 + 7)) (kb + 12126) 1
      (c :: 0 :: d :: R :: KH :: (kb + 12063) :: D :: C :: 1 :: T) mem rds m (byte_at E kb H 12071 _ 0x57 c3 rfl)
      (by decide) (H.dest 12126 (by decide)))
    have t2 := reach3_step (st3_jumpdest E (kb + 12126)
      (c :: 0 :: d :: R :: KH :: (kb + 12063) :: D :: C :: 1 :: T) mem rds m (byte_at E kb H 12126 _ 0x5b c12 rfl))
    have t3 := seg E kb H 12127 (smallA kb) c13
      (plainP _ [kb + 11780] rfl rfl (by intro v hv; simp only [List.mem_cons, List.mem_nil_iff, or_false] at hv; omega))
      8 (by decide +kernel) _ mem rds m _ _ m
      (smallA_run E kb c 0 d (R :: KH :: (kb + 12063) :: D :: C :: 1 :: T) mem m)
    rw [shl3 d (by omega)] at t3
    obtain ⟨k1, k2⟩ := chunk_call E kb H hkb 12135 (byte_at E kb H 12135 _ 0x56 c14 rfl) c 0 d R (kb + 12063) D C T
      mem rds m (by omega) hR
    obtain ⟨r1, r2⟩ := small_row E.toEnv.cd c d (by omega) hdc
    rw [r1, r2] at k1
    rw [r1] at k2
    have h1 := reach3_trans h0 (reach3_trans t1 (reach3_trans t2 t3))
    exact ⟨fun hr => ⟨_, reach3_trans h1 (k1 hr)⟩, fun hr => by
      obtain ⟨st', h⟩ := k2 hr
      exact ⟨st', reach3_trans h1 h⟩⟩
  · -- two overlapping words
    rw [if_neg hd] at h0
    have t1 := reach3_step (st3_jumpi_no E (kb + (12064 + 7)) (kb + 12126)
      (c :: 0 :: d :: R :: KH :: (kb + 12063) :: D :: C :: 1 :: T) mem rds m (byte_at E kb H 12071 _ 0x57 c3 rfl))
    have t2 := seg E kb H 12072 (bigA kb) c4
      (plainP _ [kb + 12088, kb + 11780] rfl rfl (lt_of_mem2 kb hkb _ _ (by decide) (by decide)))
      15 (by decide +kernel) _ mem rds m _ _ m (bigA_run E kb c 0 d R KH (kb + 12063) D C 1 T mem m)
    obtain ⟨k1, k2⟩ := chunk_call E kb H hkb 12087 (byte_at E kb H 12087 _ 0x56 c5 rfl) c 0 31 (kb + 12088) 0 d c
      (R :: KH :: (kb + 12063) :: D :: C :: 1 :: T) mem rds m (by decide) (H.dest 12088 (by decide))
    have h1 := reach3_trans h0 (reach3_trans t1 t2)
    obtain ⟨r1, r2⟩ := big_row E.toEnv.cd c d (by omega) hd55 hdc
    -- after the first word
    have u1 := reach3_step (st3_jumpdest E (kb + 12088)
      (cdword E.toEnv.cd c :: chainAcc (cdword E.toEnv.cd c) 0 31 :: KH :: 0 :: d :: c :: 1 :: R :: KH :: (kb + 12063) ::
        D :: C :: 1 :: T) mem rds m (byte_at E kb H 12088 _ 0x5b c6 rfl))
    have u2 := seg E kb H 12089 (bigB kb) c7
      (plainP _ [kb + 12117, kb + 11780] rfl rfl (lt_of_mem2 kb hkb _ _ (by decide) (by decide)))
      27 (by decide +kernel) _ mem rds m _ _ m
      (bigB_run E kb (cdword E.toEnv.cd c) (chainAcc (cdword E.toEnv.cd c) 0 31) KH 0 d c 1 R
        ((kb + 12063) :: D :: C :: 1 :: T) mem m)
    rw [wsub30 c (by omega) hc, wsub30 d (by omega) (by omega), shl3 (d - 30) (by omega)] at u2
    obtain ⟨q1, q2⟩ := chunk_call E kb H hkb 12116 (byte_at E kb H 12116 _ 0x56 c8 rfl) (c - 30) 0 (d - 30)
      (kb + 12117) (d - 30) (c - 30) (wor (chainAcc (cdword E.toEnv.cd c) 0 31) 0)
      (R :: KH :: (kb + 12063) :: D :: C :: 1 :: T) mem rds m (by omega) (H.dest 12117 (by decide))
    rw [show d - 30 - 1 = d - 31 by omega] at q1 q2
    have v1 := reach3_step (st3_jumpdest E (kb + 12117)
      (cdword E.toEnv.cd (c - 30) :: chainAcc (cdword E.toEnv.cd (c - 30)) 0 (d - 30) :: KH :: (d - 30) :: (c - 30) ::
        wor (chainAcc (cdword E.toEnv.cd c) 0 31) 0 :: 1 :: R :: KH :: (kb + 12063) :: D :: C :: 1 :: T) mem rds m
      (byte_at E kb H 12117 _ 0x5b c9 rfl))
    have v2 := seg E kb H 12118 bigC c10 (seg3OK_sound _ (by decide)) 7 (by decide +kernel) _ mem rds m _ _ m
      (bigC_run E (cdword E.toEnv.cd (c - 30)) (chainAcc (cdword E.toEnv.cd (c - 30)) 0 (d - 30)) KH (d - 30) (c - 30)
        (wor (chainAcc (cdword E.toEnv.cd c) 0 31) 0) 1 R (KH :: (kb + 12063) :: D :: C :: 1 :: T) mem m)
    have v3 := reach3_step (st3_jump E (kb + (12118 + 7)) R
      (1 :: wor (chainAcc (cdword E.toEnv.cd (c - 30)) 0 (d - 30)) (wor (chainAcc (cdword E.toEnv.cd c) 0 31) 0) :: KH ::
        (kb + 12063) :: D :: C :: 1 :: T) mem rds m (byte_at E kb H 12125 _ 0x56 c11 rfl) hR)
    rw [r2] at v2 v3
    constructor
    · intro hr
      obtain ⟨d1, d2⟩ := r1.mpr hr
      exact ⟨1, reach3_trans h1 (reach3_trans (k1 d1) (reach3_trans u1 (reach3_trans u2 (reach3_trans (q1 d2)
        (reach3_trans v1 (reach3_trans v2 v3))))))⟩
    · intro hr
      by_cases d1 : Dec (cdword E.toEnv.cd c) 30
      · have d2 : ¬ Dec (cdword E.toEnv.cd (c - 30)) (d - 31) := fun h => hr (r1.mp ⟨d1, h⟩)
        obtain ⟨st', h⟩ := q2 d2
        exact ⟨st', reach3_trans h1 (reach3_trans (k1 d1) (reach3_trans u1 (reach3_trans u2 h)))⟩
      · obtain ⟨st', h⟩ := k2 d1
        exact ⟨st', reach3_trans h1 h⟩

theorem slow_row_gen (E : Env3) (kb : Nat) (H : HintCode E kb) (hkb : kb + 12145 < 65536) (i x0 : Nat) (hi : i < 6)
    (a1 : At kb x0 (slowA kb i)) (a2 : At kb (x0 + 13) [.other 0x56]) (a3 : At kb (x0 + 14) [.other 0x5b])
    (a4 : At kb (x0 + 15) storeOps) (l1 : lens.getD (jOf x0) 0 = 13) (l4 : lens.getD (jOf (x0 + 15)) 0 = 3)
    (hpl : ∀ op ∈ slowA kb i, Plain3 op) (hR : 11683 + 18 * i = x0 + 14)
    (D C : Nat) (T : List Nat) (mem : Nat → Nat) (rds m c d : Nat) (hc : bt (26 + i) C = c) (hd : bt (26 + i) D = d)
    (hd55 : d ≤ 55) (hdc : d ≤ c) (hc255 : c ≤ 255) :
    (RowInc E.toEnv.cd (32 + (c - d)) (32 + c) →
      Reach3 E (.run ⟨kb + x0, KH :: (kb + 12063) :: D :: C :: 1 :: T, mem, rds⟩, m)
        (.run ⟨kb + (x0 + 18), KH :: (kb + 12063) :: D :: C :: 1 :: T,
          mstore mem m (orRange E.toEnv.cd (32 + (c - d)) d), rds⟩, grow m m 32)) ∧
    (¬ RowInc E.toEnv.cd (32 + (c - d)) (32 + c) → ∃ st',
      Reach3 E (.run ⟨kb + x0, KH :: (kb + 12063) :: D :: C :: 1 :: T, mem, rds⟩, m)
        (.run ⟨kb + 12136, st', mem, rds⟩, m)) := by
  have s1 := seg E kb H x0 (slowA kb i) a1 hpl 13 l1 _ mem rds m _ _ m
    (slowA_run E kb i KH (kb + 12063) D C 1 T mem m)
  rw [hc, hd, show kb + 11683 + 18 * i = kb + (x0 + 14) by omega] at s1
  have hjd : E.toEnv.jd (kb + (x0 + 14)) = true := by
    rw [← hR]; exact H.dest _ (slow_dests i hi)
  obtain ⟨k1, k2⟩ := sub_call E kb H hkb (x0 + 13) (byte_at E kb H _ _ 0x56 a2 rfl) c d (kb + (x0 + 14)) D C T mem rds m
    hd55 hdc hc255 hjd
  constructor
  · intro hr
    obtain ⟨x, s2⟩ := k1 hr
    have s3 := reach3_step (st3_jumpdest E (kb + (x0 + 14))
      (x :: orRange E.toEnv.cd (32 + (c - d)) d :: KH :: (kb + 12063) :: D :: C :: 1 :: T) mem rds m
      (byte_at E kb H _ _ 0x5b a3 rfl))
    have s4 := seg E kb H (x0 + 15) storeOps a4 (seg3OK_sound _ (by decide)) 3 l4 _ mem rds m _ _ _
      (store_run E x (orRange E.toEnv.cd (32 + (c - d)) d) (KH :: (kb + 12063) :: D :: C :: 1 :: T) mem m)
    rw [show kb + (x0 + 14) + 1 = kb + (x0 + 15) by omega] at s3
    rw [show kb + (x0 + 15 + 3) = kb + (x0 + 18) by omega] at s4
    exact reach3_trans s1 (reach3_trans s2 (reach3_trans s3 s4))
  · intro hr
    obtain ⟨st', h⟩ := k2 hr
    exact ⟨st', reach3_trans s1 h⟩

theorem slow_row (E : Env3) (kb : Nat) (H : HintCode E kb) (hkb : kb + 12145 < 65536) (i : Nat) (hi : i < 6)
    (D C : Nat) (T : List Nat) (mem : Nat → Nat) (rds m c d : Nat) (hc : bt (26 + i) C = c) (hd : bt (26 + i) D = d)
    (hd55 : d ≤ 55) (hdc : d ≤ c) (hc255 : c ≤ 255) :
    (RowInc E.toEnv.cd (32 + (c - d)) (32 + c) →
      Reach3 E (.run ⟨kb + (11669 + 18 * i), KH :: (kb + 12063) :: D :: C :: 1 :: T, mem, rds⟩, m)
        (.run ⟨kb + (11669 + 18 * (i + 1)), KH :: (kb + 12063) :: D :: C :: 1 :: T,
          mstore mem m (orRange E.toEnv.cd (32 + (c - d)) d), rds⟩, grow m m 32)) ∧
    (¬ RowInc E.toEnv.cd (32 + (c - d)) (32 + c) → ∃ st',
      Reach3 E (.run ⟨kb + (11669 + 18 * i), KH :: (kb + 12063) :: D :: C :: 1 :: T, mem, rds⟩, m)
        (.run ⟨kb + 12136, st', mem, rds⟩, m)) := by
  have cs : i = 0 ∨ i = 1 ∨ i = 2 ∨ i = 3 ∨ i = 4 ∨ i = 5 := by omega
  rcases cs with rfl | rfl | rfl | rfl | rfl | rfl <;>
    exact slow_row_gen E kb H hkb _ _ hi ⟨by decide +kernel, rfl⟩ ⟨by decide +kernel, rfl⟩ ⟨by decide +kernel, rfl⟩
      ⟨by decide +kernel, rfl⟩ (by decide +kernel) (by decide +kernel)
      (plainP _ [_] rfl rfl (by intro v hv; simp only [List.mem_cons, List.mem_nil_iff, or_false] at hv; omega)) rfl
      D C T mem rds m c d hc hd hd55 hdc hc255

/-! The six rows. -/

/-- Memory after the masks of the rows below i. -/
def maskMem (cd : Nat → UInt8) (mem : Nat → Nat) : Nat → (Nat → Nat)
  | 0 => mem
  | i + 1 => mstore (maskMem cd mem i) (32 * i) (rowMask cd i)

theorem maskMem_word (cd : Nat → UInt8) (mem : Nat → Nat) : ∀ (n i : Nat), i < n →
    wordN 32 (maskMem cd mem n) (32 * i) = rowMask cd i := by
  intro n
  induction n with
  | zero => intro i hi; exact absurd hi (by omega)
  | succ n ih =>
    intro i hi
    show wordN 32 (mstore (maskMem cd mem n) (32 * n) (rowMask cd n)) (32 * i) = _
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

theorem least_fail (P : Nat → Prop) : ∀ n, ¬ (∀ i, i < n → P i) → ∃ i, i < n ∧ ¬ P i ∧ ∀ j, j < i → P j := by
  intro n
  induction n with
  | zero => intro h; exact absurd (fun i hi => absurd hi (by omega)) h
  | succ n ih =>
    intro h
    by_cases hn : ∀ i, i < n → P i
    · refine ⟨n, by omega, fun hp => h (fun i hi => ?_), hn⟩
      by_cases e : i = n
      · subst e; exact hp
      · exact hn i (by omega)
    · obtain ⟨i, h1, h2, h3⟩ := ih hn
      exact ⟨i, by omega, h2, h3⟩

/-- Six rows that each store their mask or reach the rejection, then MSIZE, PUSH0, RETURN. -/
theorem rows_run (E : Env3) (kb : Nat) (H : HintCode E kb) (stk : List Nat) (rds : Nat) (pcOf : Nat → Nat)
    (hrow : ∀ i, i < 6 → ∀ (mem : Nat → Nat) (m : Nat),
      (RowOK E.toEnv.cd i → Reach3 E (.run ⟨kb + pcOf i, stk, mem, rds⟩, m)
        (.run ⟨kb + pcOf (i + 1), stk, mstore mem m (rowMask E.toEnv.cd i), rds⟩, grow m m 32)) ∧
      (¬ RowOK E.toEnv.cd i → ∃ st', Reach3 E (.run ⟨kb + pcOf i, stk, mem, rds⟩, m)
        (.run ⟨kb + 12136, st', mem, rds⟩, m)))
    (xe : Nat) (hxe : pcOf 6 = xe) (e1 : At kb xe endOps) (e2 : At kb (xe + 2) [.ret])
    (le : lens.getD (jOf xe) 0 = 2) (mem : Nat → Nat) :
    ((∀ i, i < 6 → RowOK E.toEnv.cd i) →
      ∃ B m', Reach3 E (.run ⟨kb + pcOf 0, stk, mem, rds⟩, 0) (.ret B, m') ∧ HintOut E.toEnv.cd B) ∧
    (¬ (∀ i, i < 6 → RowOK E.toEnv.cd i) →
      ∃ m', Reach3 E (.run ⟨kb + pcOf 0, stk, mem, rds⟩, 0) (.ret (wordBytes 1), m')) := by
  have pre : ∀ i, i ≤ 6 → (∀ j, j < i → RowOK E.toEnv.cd j) →
      Reach3 E (.run ⟨kb + pcOf 0, stk, mem, rds⟩, 0)
        (.run ⟨kb + pcOf i, stk, maskMem E.toEnv.cd mem i, rds⟩, 32 * i) := by
    intro i
    induction i with
    | zero => intro _ _; exact reach3_refl _ _
    | succ i ih =>
      intro hi hall
      have s1 := ih (by omega) (fun j hj => hall j (by omega))
      have s2 := (hrow i (by omega) (maskMem E.toEnv.cd mem i) (32 * i)).1 (hall i (by omega))
      rw [grow32 _ (by omega), show 32 * i + 32 = 32 * (i + 1) by omega] at s2
      exact reach3_trans s1 s2
  constructor
  · intro hall
    have s1 := pre 6 (Nat.le_refl _) (fun j hj => hall j hj)
    rw [hxe] at s1
    have s2 := seg E kb H xe endOps e1 (seg3OK_sound _ (by decide)) 2 le stk (maskMem E.toEnv.cd mem 6) rds (32 * 6) _ _ _
      (end_run E stk (maskMem E.toEnv.cd mem 6) (32 * 6))
    have s3 := reach3_step (st3_return E (kb + (xe + 2)) 0 (32 * 6) stk (maskMem E.toEnv.cd mem 6) rds (32 * 6)
      (byte_at E kb H _ _ 0xf3 e2 rfl))
    refine ⟨_, _, reach3_trans s1 (reach3_trans s2 s3), ?_, ?_⟩
    · exact rm_length _ _ _
    · intro i hi
      rw [← maskMem_word E.toEnv.cd mem 6 i hi]
      apply wordN_congr
      intro j hj
      show (readMem (maskMem E.toEnv.cd mem 6) 0 (32 * 6)).getD (32 * i + j) 0 = _
      rw [rm_getD _ _ _ _ (by omega), Nat.zero_add]
  · intro hall
    obtain ⟨i, h1, h2, h3⟩ := least_fail _ 6 hall
    have s1 := pre i (by omega) h3
    obtain ⟨st', s2⟩ := (hrow i h1 (maskMem E.toEnv.cd mem i) (32 * i)).2 h2
    obtain ⟨m', s3⟩ := reject_ret E kb H st' (maskMem E.toEnv.cd mem i) rds (32 * i)
    exact ⟨m', reach3_trans s1 (reach3_trans s2 s3)⟩

/-! The decoder. -/

theorem p_head (kb : Nat) : At kb 11305 [.other 0x5b] ∧ At kb 11306 (headOps kb) ∧ At kb 11368 [.other 0x57] ∧
    At kb 11369 (splitOps kb) ∧ At kb 11381 [.other 0x57] ∧ At kb 11382 (fastPre kb) ∧ At kb 11657 endOps ∧
    At kb (11657 + 2) [.ret] ∧ At kb 11660 [.other 0x5b] ∧ At kb 11661 (slowPre kb) ∧ At kb 11777 endOps ∧
    At kb (11777 + 2) [.ret] :=
  ⟨⟨by decide +kernel, rfl⟩, ⟨by decide +kernel, rfl⟩, ⟨by decide +kernel, rfl⟩, ⟨by decide +kernel, rfl⟩,
    ⟨by decide +kernel, rfl⟩, ⟨by decide +kernel, rfl⟩, ⟨by decide +kernel, rfl⟩, ⟨by decide +kernel, rfl⟩,
    ⟨by decide +kernel, rfl⟩, ⟨by decide +kernel, rfl⟩, ⟨by decide +kernel, rfl⟩, ⟨by decide +kernel, rfl⟩⟩

/-- The hint decoder from its first byte, with the memory size 0. -/
theorem hints_from (E : Env3) (kb : Nat) (H : HintCode E kb) (hkb : kb + 12145 < 65536) (hsz : E.cdsize = 93)
    (S : List Nat) (mem : Nat → Nat) (rds : Nat) :
    (HintAcc E.toEnv.cd →
      ∃ B m', Reach3 E (.run ⟨kb + 11305, S, mem, rds⟩, 0) (.ret B, m') ∧ HintOut E.toEnv.cd B) ∧
    (¬ HintAcc E.toEnv.cd → ∃ m', Reach3 E (.run ⟨kb + 11305, S, mem, rds⟩, 0) (.ret (wordBytes 1), m')) := by
  obtain ⟨a1, a2, a3, a4, a5, a6, a7, a8, a9, a10, a11, a12⟩ := p_head kb
  have s0 := reach3_step (st3_jumpdest E (kb + 11305) S mem rds 0 (byte_at E kb H 11305 _ 0x5b a1 rfl))
  have s1 := seg E kb H 11306 (headOps kb) a2
    (plainP _ [440, kb + 12136] rfl rfl (by intro v hv; simp only [List.mem_cons, List.mem_nil_iff, or_false] at hv; omega))
    62 (by decide +kernel) S mem rds 0 _ _ 0 (head_run E kb S mem 0)
  obtain ⟨j1, j2⟩ := jumpi_rej E kb H 11368 a3 (F3 E.toEnv.cd)
    (Dw (Cw E.toEnv.cd) :: Cw E.toEnv.cd :: 1 :: S) mem rds 0
  have h01 := reach3_trans s0 s1
  by_cases hF : F3 E.toEnv.cd = 0
  · obtain ⟨hC, hPad⟩ := (head_ok E.toEnv.cd).mp hF
    have s2 := j2 hF
    have s3 := seg E kb H 11369 (splitOps kb) a4
      (plainP _ [kb + 11660] rfl rfl (by intro v hv; simp only [List.mem_cons, List.mem_nil_iff, or_false] at hv; omega))
      12 (by decide +kernel) _ mem rds 0 _ _ 0
      (split_run E kb (Dw (Cw E.toEnv.cd)) (Cw E.toEnv.cd :: 1 :: S) mem 0)
    have h03 := reach3_trans h01 (reach3_trans s2 s3)
    have acc : HintAcc E.toEnv.cd ↔ ∀ i, i < 6 → RowOK E.toEnv.cd i :=
      ⟨fun h => h.2.2, fun h => ⟨hC, hPad, h⟩⟩
    by_cases hS : wand 0x202020202020 (Dw (Cw E.toEnv.cd)) = 0
    · -- every row has fewer than 32 indices
      rw [hS] at h03
      have s4 := reach3_step (st3_jumpi_no E (kb + (11369 + 12)) (kb + 11660)
        (Dw (Cw E.toEnv.cd) :: Cw E.toEnv.cd :: 1 :: S) mem rds 0 (byte_at E kb H 11381 _ 0x57 a5 rfl))
      have s5 := seg E kb H 11382 (fastPre kb) a6
        (plainP _ [kb + 12060] rfl rfl (by intro v hv; simp only [List.mem_cons, List.mem_nil_iff, or_false] at hv; omega))
        11 (by decide +kernel) _ mem rds 0 _ _ 0
        (fastPre_run E kb (Dw (Cw E.toEnv.cd)) (Cw E.toEnv.cd :: 1 :: S) mem 0)
      rw [kOf_eq E hsz] at s5
      have small := (split_ok E.toEnv.cd hC).mp hS
      obtain ⟨r1, r2⟩ := rows_run E kb H
        (KH :: (kb + 12060) :: wshl 3 (Dw (Cw E.toEnv.cd)) :: Cw E.toEnv.cd :: 1 :: S) rds (fun i => 11393 + 44 * i)
        (fun i hi mem m => fast_row' E kb H hkb i hi _ _ S mem rds m (cnt E.toEnv.cd i) (dlt E.toEnv.cd i)
          (cw_bytes E.toEnv.cd i hi) (dw8_bytes E.toEnv.cd hC small i hi) (by have := small i hi; omega)
          (dlt_le E.toEnv.cd hC i hi).2)
        11657 rfl a7 a8 (by decide +kernel) mem
      have h05 := reach3_trans h03 (reach3_trans s4 s5)
      constructor
      · intro ha
        obtain ⟨B, m', hB, ho⟩ := r1 (acc.mp ha)
        exact ⟨B, m', reach3_trans h05 hB, ho⟩
      · intro ha
        obtain ⟨m', hB⟩ := r2 (fun h => ha (acc.mpr h))
        exact ⟨m', reach3_trans h05 hB⟩
    · -- a row of 32 indices or more
      have s4 := reach3_step (st3_jumpi_yes E (kb + (11369 + 12)) (kb + 11660) _
        (Dw (Cw E.toEnv.cd) :: Cw E.toEnv.cd :: 1 :: S) mem rds 0 (byte_at E kb H 11381 _ 0x57 a5 rfl) hS
        (H.dest 11660 (by decide)))
      have s5 := reach3_step (st3_jumpdest E (kb + 11660) (Dw (Cw E.toEnv.cd) :: Cw E.toEnv.cd :: 1 :: S) mem rds 0
        (byte_at E kb H 11660 _ 0x5b a9 rfl))
      have s6 := seg E kb H 11661 (slowPre kb) a10
        (plainP _ [kb + 12063] rfl rfl (by intro v hv; simp only [List.mem_cons, List.mem_nil_iff, or_false] at hv; omega))
        8 (by decide +kernel) _ mem rds 0 _ _ 0
        (slowPre_run E kb (Dw (Cw E.toEnv.cd)) (Cw E.toEnv.cd :: 1 :: S) mem 0)
      rw [kOf_eq E hsz] at s6
      obtain ⟨r1, r2⟩ := rows_run E kb H
        (KH :: (kb + 12063) :: Dw (Cw E.toEnv.cd) :: Cw E.toEnv.cd :: 1 :: S) rds (fun i => 11669 + 18 * i)
        (fun i hi mem m => slow_row E kb H hkb i hi _ _ S mem rds m (cnt E.toEnv.cd i) (dlt E.toEnv.cd i)
          (cw_bytes E.toEnv.cd i hi) (dw_bytes E.toEnv.cd hC i hi) (dlt_le E.toEnv.cd hC i hi).1
          (dlt_le E.toEnv.cd hC i hi).2 (by have := cnt_lt E.toEnv.cd i; omega))
        11777 rfl a11 a12 (by decide +kernel) mem
      have h06 := reach3_trans h03 (reach3_trans s4 (reach3_trans s5 s6))
      constructor
      · intro ha
        obtain ⟨B, m', hB, ho⟩ := r1 (acc.mp ha)
        exact ⟨B, m', reach3_trans h06 hB, ho⟩
      · intro ha
        obtain ⟨m', hB⟩ := r2 (fun h => ha (acc.mpr h))
        exact ⟨m', reach3_trans h06 hB⟩
  · have nacc : ¬ (CountsOK E.toEnv.cd ∧ PadOK E.toEnv.cd) := fun h => hF ((head_ok E.toEnv.cd).mpr h)
    refine ⟨fun ha => absurd ⟨ha.1, ha.2.1⟩ nacc, fun _ => ?_⟩
    obtain ⟨m', r⟩ := reject_ret E kb H (Dw (Cw E.toEnv.cd) :: Cw E.toEnv.cd :: 1 :: S) mem rds 0
    exact ⟨m', reach3_trans h01 (reach3_trans (j1 hF) r)⟩

/-- The code of the kernel between its first byte and the hint decoder. -/
structure HintEntry (E : Env3) (kb : Nat) : Prop where
  entry : CodeAt E.toEnv.code kb ((assemble (Dec.entryOps kb)).map UInt8.toNat)
  entryJ : E.toEnv.code (kb + 8) = 0x57
  otherD : E.toEnv.jd (kb + 10002) = true
  otherJ : E.toEnv.code (kb + 10002) = 0x5b
  hint : CodeAt E.toEnv.code (kb + 10003) ((assemble (Dec.sizeOps 93 (kb + 11305))).map UInt8.toNat)
  hintJ : E.toEnv.code (kb + 10010) = 0x57

/-- The forward kernel on a hint section. -/
theorem fwd_hints (E : Env3) (kb : Nat) (hkb : kb + 12145 < 65536) (N : HintEntry E kb) (H : HintCode E kb)
    (hsz : E.cdsize = 93) (S : List Nat) (mem : Nat → Nat) (rds : Nat) :
    (HintAcc E.toEnv.cd → ∃ B m', Reach3 E (.run ⟨kb, S, mem, rds⟩, 0) (.ret B, m') ∧ HintOut E.toEnv.cd B) ∧
    (¬ HintAcc E.toEnv.cd → ∃ m', Reach3 E (.run ⟨kb, S, mem, rds⟩, 0) (.ret (wordBytes 1), m')) := by
  have s1 := reach3_seg E (Dec.entryOps kb) (Dec.entry_plain kb (by omega)) kb S mem rds 0 _ _ 0 N.entry
    (Dec.entry_run E kb S mem)
  rw [show (assemble (Dec.entryOps kb)).length = 8 from rfl] at s1
  have s2 := reach3_step (st3_jumpi_yes E (kb + 8) (kb + 10002) _ S mem rds 0 N.entryJ
    (Dec.xor_ne 644 E.cdsize (by rw [hsz]; decide)) N.otherD)
  have s3 := reach3_step (st3_jumpdest E (kb + 10002) S mem rds 0 N.otherJ)
  have s4 := reach3_seg E (Dec.sizeOps 93 (kb + 11305)) (Dec.size_plain _ _ (by decide) (by omega)) (kb + 10002 + 1)
    S mem rds 0 _ _ 0 N.hint (Dec.size_run E _ _ S mem 0)
  rw [show (assemble (Dec.sizeOps 93 (kb + 11305))).length = 7 from rfl, if_pos hsz.symm,
    show kb + 10002 + 1 + 7 = kb + 10010 by omega] at s4
  have s5 := reach3_step (st3_jumpi_yes E (kb + 10010) (kb + 11305) 1 S mem rds 0 N.hintJ (by decide)
    (H.dest 11305 (by decide)))
  have h := reach3_trans s1 (reach3_trans s2 (reach3_trans s3 (reach3_trans s4 s5)))
  obtain ⟨r1, r2⟩ := hints_from E kb H hkb hsz S mem rds
  exact ⟨fun ha => by obtain ⟨B, m', hB, ho⟩ := r1 ha; exact ⟨B, m', reach3_trans h hB, ho⟩,
    fun ha => by obtain ⟨m', hB⟩ := r2 ha; exact ⟨m', reach3_trans h hB⟩⟩

/-! The contracts. -/

/-- The decoder of DFQ65X2 from the bytes of its runtime. -/
theorem code_x2 (E : Env3) (h : CodeAt E.toEnv.code (1037 + 11305) hintBX)
    (hd : ∀ p, p ∈ hintDests → E.toEnv.jd (1037 + p) = true) : HintCode E 1037 :=
  ⟨by rw [eqNL_eq _ _ hint_code.1]; exact h, hd⟩

/-- The decoder of DFQ65G2 from the bytes of its runtime. -/
theorem code_g2 (E : Env3) (h : CodeAt E.toEnv.code (40162 + 11305) hintBG)
    (hd : ∀ p, p ∈ hintDests → E.toEnv.jd (40162 + p) = true) : HintCode E 40162 :=
  ⟨by rw [eqNL_eq _ _ hint_code.2.1]; exact h, hd⟩

/-- DFQ65X2 called with the selector 0xface6501 and a hint section. -/
theorem dfq65x2_hints (E : Env3) (D : Dec.DispX E) (N : HintEntry E 1037)
    (hcode : CodeAt E.toEnv.code (1037 + 11305) hintBX) (hd : ∀ p, p ∈ hintDests → E.toEnv.jd (1037 + p) = true)
    (hsel : Dec.selector E.toEnv.cd = 0xface6501) (hsz : E.cdsize = 93) (mem : Nat → Nat) (rds : Nat) :
    (HintAcc E.toEnv.cd → ∃ B m', Reach3 E (.run ⟨0, [], mem, rds⟩, 0) (.ret B, m') ∧ HintOut E.toEnv.cd B) ∧
    (¬ HintAcc E.toEnv.cd → ∃ m', Reach3 E (.run ⟨0, [], mem, rds⟩, 0) (.ret (wordBytes 1), m')) := by
  have d := Dec.x2_dispatch E D hsel mem rds
  obtain ⟨r1, r2⟩ := fwd_hints E 1037 (by decide) N (code_x2 E hcode hd) hsz [] mem rds
  exact ⟨fun ha => by obtain ⟨B, m', hB, ho⟩ := r1 ha; exact ⟨B, m', reach3_trans d hB, ho⟩,
    fun ha => by obtain ⟨m', hB⟩ := r2 ha; exact ⟨m', reach3_trans d hB⟩⟩

/-- DFQ65G2 called with the selector 0xface6501 and a hint section. -/
theorem dfq65g2_hints (E : Env3) (D : Dec.DispG E) (N : HintEntry E 40162)
    (hcode : CodeAt E.toEnv.code (40162 + 11305) hintBG) (hd : ∀ p, p ∈ hintDests → E.toEnv.jd (40162 + p) = true)
    (hsel : Dec.selector E.toEnv.cd = 0xface6501) (hsz : E.cdsize = 93) (mem : Nat → Nat) (rds : Nat) :
    (HintAcc E.toEnv.cd → ∃ B m', Reach3 E (.run ⟨0, [], mem, rds⟩, 0) (.ret B, m') ∧ HintOut E.toEnv.cd B) ∧
    (¬ HintAcc E.toEnv.cd → ∃ m', Reach3 E (.run ⟨0, [], mem, rds⟩, 0) (.ret (wordBytes 1), m')) := by
  have d := Dec.g2_dispatch E D hsel mem rds
  obtain ⟨r1, r2⟩ := fwd_hints E 40162 (by decide) N (code_g2 E hcode hd) hsz _ mem rds
  exact ⟨fun ha => by obtain ⟨B, m', hB, ho⟩ := r1 ha; exact ⟨B, m', reach3_trans d hB, ho⟩,
    fun ha => by obtain ⟨m', hB⟩ := r2 ha; exact ⟨m', reach3_trans d hB⟩⟩

end MLDSA.KS.Hint
