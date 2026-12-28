/- SPDX-License-Identifier: MIT
   L5h: the sponge of the host of DFQ44X2 as runs of the frame (port of MLDSA/KS/Host/SpRun.lean; the
   byte reversal at its first site and the first word of a block are `rev_a44`, `xor_step0_44` of Rf44).

   In DFQ44X2 the loop of the sponge keeps the helper in the third slot of its stack and the signature
   offset in the fifth (DFQ65X2: the other way round).

   rev_b44, rev_c44: the byte reversal returns `swar` of its argument at its two other call sites.
   xor_chain44: the four words of a block.
   block_full44: a full block, from the head of the loop (21906) back to it.
   block_last44: the last block and the two output words, to the challenge stage (22040), with the first
     64 bytes of the sponge at 2496. -/
import L5h.Rf44
import MLDSA.KS.Host.SpRun

set_option autoImplicit false

namespace MLDSA.KS.H44
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Q
open MLDSA.KS.Host (ws0 ws32 ws64 ws96 swar swar_zero xor4 blockMem4 blockMem xorblock_mem xorBlock xorBlock_lt
  rm_getD_lt wadd_sub136 StAt stAt_read stAt_write stAt_frame encState encState_length encState_lt sq_off pad_mem
  padMem padBlock pack sq_mem squeeze getD_range_map)

theorem rev_b44 (E : Env3) (impl helper hash fw : Nat) (C : HostCode E impl helper hash fw) (w : Nat) (S : List Nat)
    (mem : Nat → Nat) (rds : Nat) (buf : List Nat) :
    Run E ⟨23955, w :: 0x5d73 :: S, mem, rds⟩ buf ⟨23923, swar w :: S, mem, rds⟩ buf := by
  by_cases h : w = 0
  · subst h
    rw [swar_zero]
    exact pRevB0 E impl helper hash fw C 0 S mem rds buf (by decide)
  · exact pRevB1 E impl helper hash fw C w S mem rds buf (by rw [if_neg h])

theorem rev_c44 (E : Env3) (impl helper hash fw : Nat) (C : HostCode E impl helper hash fw) (w : Nat) (S : List Nat)
    (mem : Nat → Nat) (rds : Nat) (buf : List Nat) :
    Run E ⟨23955, w :: 0x55fa :: S, mem, rds⟩ buf ⟨22010, swar w :: S, mem, rds⟩ buf := by
  by_cases h : w = 0
  · subst h
    rw [swar_zero]
    exact pRevC0 E impl helper hash fw C 0 S mem rds buf (by decide)
  · exact pRevC1 E impl helper hash fw C w S mem rds buf (by rw [if_neg h])

theorem xor_step3244 (E : Env3) (impl helper hash fw : Nat) (C : HostCode E impl helper hash fw)
    (G rem st ptr : Nat) (R : List Nat) (M : Nat → Nat) (rds : Nat) (buf : List Nat)
    (hst : st < 2^64) (hptr : ptr < 2^64) (hrem : 64 ≤ rem) :
    Run E ⟨23781, G :: 32 :: rem :: st :: ptr :: R, M, rds⟩ buf
      ⟨23955, wordAt (xor4 M (st + 128) G) (ptr + 64) :: 0x5ce5 :: 64 :: rem :: st :: ptr :: R, xor4 M (st + 128) G,
        rds⟩ buf := by
  have r := pXor32 E impl helper hash fw C G rem st ptr R M rds buf
    (by rw [Rec.wadd_small 32 32 (by decide), if_neg (by omega)])
  simp (disch := omega) only [ws32, Rec.wadd_small, Nat.add_zero, Nat.reduceAdd] at r
  exact r

theorem xor_step6444 (E : Env3) (impl helper hash fw : Nat) (C : HostCode E impl helper hash fw)
    (G rem st ptr : Nat) (R : List Nat) (M : Nat → Nat) (rds : Nat) (buf : List Nat)
    (hst : st < 2^64) (hptr : ptr < 2^64) (hrem : 96 ≤ rem) :
    Run E ⟨23781, G :: 64 :: rem :: st :: ptr :: R, M, rds⟩ buf
      ⟨23955, wordAt (xor4 M (st + 256) G) (ptr + 96) :: 0x5ce5 :: 96 :: rem :: st :: ptr :: R, xor4 M (st + 256) G,
        rds⟩ buf := by
  have r := pXor64 E impl helper hash fw C G rem st ptr R M rds buf
    (by rw [Rec.wadd_small 64 32 (by decide), if_neg (by omega)])
  simp (disch := omega) only [ws64, Rec.wadd_small, Nat.add_zero, Nat.reduceAdd] at r
  exact r

theorem xor_step9644 (E : Env3) (impl helper hash fw : Nat) (C : HostCode E impl helper hash fw)
    (G rem st ptr : Nat) (R : List Nat) (M : Nat → Nat) (rds : Nat) (buf : List Nat)
    (hst : st < 2^64) (hptr : ptr < 2^64) :
    Run E ⟨23781, G :: 96 :: rem :: st :: ptr :: R, M, rds⟩ buf
      ⟨23955, wordAt (xor4 M (st + 384) G) (ptr + 104) :: 0x5d73 :: 0xffffffffffffffff :: 512 :: st :: R,
        xor4 M (st + 384) G, rds⟩ buf := by
  have r := pXor96 E impl helper hash fw C G rem st ptr R M rds buf
  simp (disch := omega) only [ws96, Rec.wadd_small, Nat.add_zero, Nat.reduceAdd] at r
  exact r

/-- The four words of a block: from the byte reversal of the first word to the return of the byte
    reversal of the word that holds the last lane. -/
theorem xor_chain44 (E : Env3) (impl helper hash fw : Nat) (C : HostCode E impl helper hash fw)
    (rem st ptr : Nat) (R : List Nat) (M : Nat → Nat) (rds : Nat) (buf : List Nat)
    (hst : st < 2^64) (hptr : ptr < 2^64) (hrem : 96 ≤ rem) :
    Run E ⟨23955, wordAt M ptr :: 0x5ce5 :: 0 :: rem :: st :: ptr :: R, M, rds⟩ buf
      ⟨23923, swar (wordAt (blockMem4 M st ptr) (ptr + 104)) :: 0xffffffffffffffff :: 512 :: st :: R,
        blockMem4 M st ptr, rds⟩ buf := by
  have a1 := rev_a44 E impl helper hash fw C (wordAt M ptr) (0 :: rem :: st :: ptr :: R) M rds buf
  have a2 := xor_step0_44 E impl helper hash fw C (swar (wordAt M ptr)) rem st ptr R M rds buf hst hptr (by omega)
  have a3 := rev_a44 E impl helper hash fw C (wordAt (xor4 M st (swar (wordAt M ptr))) (ptr + 32))
    (32 :: rem :: st :: ptr :: R) (xor4 M st (swar (wordAt M ptr))) rds buf
  have a4 := xor_step3244 E impl helper hash fw C (swar (wordAt (xor4 M st (swar (wordAt M ptr))) (ptr + 32))) rem st ptr
    R (xor4 M st (swar (wordAt M ptr))) rds buf hst hptr (by omega)
  exact run_trans a1 (run_trans a2 (run_trans a3 (run_trans a4
    (run_trans (rev_a44 E impl helper hash fw C _ _ _ rds buf)
      (run_trans (xor_step6444 E impl helper hash fw C _ rem st ptr R _ rds buf hst hptr hrem)
        (run_trans (rev_a44 E impl helper hash fw C _ _ _ rds buf)
          (run_trans (xor_step9644 E impl helper hash fw C _ rem st ptr R _ rds buf hst hptr)
            (rev_b44 E impl helper hash fw C _ _ _ rds buf))))))))

/-- A full block, from the head of the loop back to it: the state words hold the permutation of the
    state XORed with the block. `hp` is the address that the host calls for the permutation. -/
theorem block_full44 (E : Env3) (impl helper hash fw : Nat) (C : HostCode E impl helper hash fw)
    (P : (Nat → Nat) → Nat → Nat) (hp : Nat)
    (hperm : ∀ S, (∀ i, S i < 2^64) → E.toEnv.call hp (encState S) = some (encState (P S)))
    (hPl : ∀ S, (∀ i, S i < 2^64) → ∀ i, P S i < 2^64)
    (ptr fwv sg st len sel : Nat) (R : List Nat) (M : Nat → Nat) (rds : Nat) (buf : List Nat) (S : Nat → Nat)
    (hM : ∀ x, M x < 256) (hSt : StAt M st S) (hS : ∀ i, S i < 2^64) (hst : st < 2^64) (hptr : ptr < 2^64)
    (hl : len < 2^64) (hd : ptr + 136 ≤ st ∨ st + 800 ≤ ptr) (hlen : 136 ≤ len) :
    ∃ M', Run E ⟨21906, ptr :: fwv :: hp :: st :: sg :: 0x2d00 :: len :: sel :: R, M, rds⟩ buf
        ⟨21906, (ptr + 136) :: fwv :: hp :: st :: sg :: 0x2d00 :: (len - 136) :: sel :: R, M', 800⟩
        (encState (P (xorBlock S (readMem M ptr 136)))) ∧
      StAt M' st (P (xorBlock S (readMem M ptr 136))) ∧ (∀ x, M' x < 256) ∧
      (∀ x, x < st ∨ st + 800 ≤ x → M' x = M x) := by
  obtain ⟨hstB, hbB, hfB⟩ := xorblock_mem M hM st ptr S hSt hS hd
  have hX := xorBlock_lt S hS (readMem M ptr 136) (rm_getD_lt M hM ptr 136)
  have hread : readMem (blockMem M st ptr) st 800 = encState (xorBlock S (readMem M ptr 136)) :=
    stAt_read _ hbB st _ hstB
  have r1 := pBlkFull E impl helper hash fw C ptr fwv hp st sg len sel R M rds buf (if_neg (by omega))
  rw [Rec.wadd_small ptr 0 (by omega), Nat.add_zero] at r1
  have r2 := xor_chain44 E impl helper hash fw C len st ptr
    (0x55a7 :: (if len < 136 then 1 else 0) :: ptr :: fwv :: hp :: st :: sg :: 0x2d00 :: len :: sel :: R) M rds
    buf hst hptr (by omega)
  have r3 := pBlkNext E impl helper hash fw C (swar (wordAt (blockMem4 M st ptr) (ptr + 104))) st
    (if len < 136 then 1 else 0) ptr fwv hp st sg len sel R (blockMem4 M st ptr) rds buf
    (encState (P (xorBlock S (readMem M ptr 136))))
    (by
      rw [Rec.wadd_small st 512 (by omega)]
      show E.toEnv.call hp (readMem (blockMem M st ptr) st 800) = _
      rw [hread]
      exact hperm _ hX)
    (by rw [encState_length]; decide) (if_neg (by omega))
  rw [Rec.wadd_small st 512 (by omega), Rec.wadd_small ptr 136 (by omega), wadd_sub136 len hlen hl,
    List.take_of_length_le (by rw [encState_length]; exact Nat.le_refl _), encState_length] at r3
  refine ⟨writeMem (blockMem M st ptr) st (encState (P (xorBlock S (readMem M ptr 136)))),
    run_trans r1 (run_trans r2 r3), ?_, ?_, ?_⟩
  · exact stAt_write _ st _ (fun i => Nat.lt_of_lt_of_le (hPl _ hX i) (by decide))
  · exact Rec.wm_lt _ _ _ hbB (encState_lt _)
  · intro x hx
    rw [wm_out _ _ _ _ (by rw [encState_length]; omega)]
    exact hfB x (by omega)

/-- The last block and the two output words, from the head of the loop to the challenge stage. The
    block is built at the free pointer `d`. The first 64 bytes of the sponge are at 2496. -/
theorem block_last44 (E : Env3) (impl helper hash fw : Nat) (C : HostCode E impl helper hash fw)
    (P : (Nat → Nat) → Nat → Nat) (hp : Nat)
    (hperm : ∀ S, (∀ i, S i < 2^64) → E.toEnv.call hp (encState S) = some (encState (P S)))
    (hPl : ∀ S, (∀ i, S i < 2^64) → ∀ i, P S i < 2^64)
    (cdz : ∀ i, E.cdsize ≤ i → E.toEnv.cd i = 0)
    (ptr fwv sg st len sel d : Nat) (R : List Nat) (M : Nat → Nat) (rds : Nat) (buf : List Nat) (S : Nat → Nat)
    (hM : ∀ x, M x < 256) (hSt : StAt M st S) (hS : ∀ i, S i < 2^64) (hst : st < 2^64)
    (hfp : wordAt M 64 = d) (hdl : d < 2^64) (hlen1 : 96 ≤ len) (hlen2 : len < 136)
    (hd1 : ptr + len ≤ d ∨ d + 136 ≤ ptr) (hd2 : d + 136 ≤ st ∨ st + 800 ≤ d) (hd3 : 2560 ≤ st) :
    ∃ M', Run E ⟨21906, ptr :: fwv :: hp :: st :: sg :: 0x2d00 :: len :: sel :: R, M, rds⟩ buf
        ⟨22040, 0x2d00 :: fwv :: hp :: sg :: sel :: R, M', 800⟩
        (encState (P (xorBlock S (padBlock (readMem M ptr len))))) ∧
      readMem M' 2496 64 = squeeze (P (xorBlock S (padBlock (readMem M ptr len)))) 64 ∧ (∀ x, M' x < 256) ∧
      (∀ x, (x < 2496 ∨ 2560 ≤ x) → (x < st ∨ st + 800 ≤ x) → (x < d ∨ d + 136 ≤ x) → M' x = M x) := by
  -- the padded block at the free pointer
  have hZl : ((List.range 136).map fun i => (E.toEnv.cd (E.cdsize + i)).toNat).length = 136 := by simp
  have hZ : ∀ i, i < 136 → ((List.range 136).map fun i => (E.toEnv.cd (E.cdsize + i)).toNat).getD i 0 = 0 := by
    intro i hi
    rw [getD_range_map 136 _ i hi, cdz _ (by omega)]
    rfl
  obtain ⟨hpad, hbP, hfP⟩ := pad_mem M hM d ptr len _ hZl hZ hlen2 hd1
  have r1 := pBlkLast E impl helper hash fw C ptr fwv hp st sg len sel R M rds buf (by rw [if_pos hlen2]; decide)
  rw [hfp] at r1
  simp (disch := omega) only [Rec.wadd_small, Nat.add_zero, Nat.reduceMod] at r1
  have r1' : Run E ⟨21906, ptr :: fwv :: hp :: st :: sg :: 0x2d00 :: len :: sel :: R, M, rds⟩ buf
      ⟨23955, wordAt (padMem M d ptr len ((List.range 136).map fun i => (E.toEnv.cd (E.cdsize + i)).toNat)) d ::
        0x5ce5 :: 0 :: len :: st :: d :: 0x55a7 :: (if len < 136 then 1 else 0) :: d :: fwv :: hp :: st :: sg ::
        0x2d00 :: len :: sel :: R,
        padMem M d ptr len ((List.range 136).map fun i => (E.toEnv.cd (E.cdsize + i)).toNat), rds⟩ buf := r1
  clear r1
  generalize hPM : padMem M d ptr len ((List.range 136).map fun i => (E.toEnv.cd (E.cdsize + i)).toNat) = PM
    at r1' hpad hbP hfP
  -- the block on the state
  have hStP : StAt PM st S := stAt_frame M PM st S hSt (fun x h1 h2 => hfP x (by omega))
  obtain ⟨hstB, hbB, hfB⟩ := xorblock_mem PM hbP st d S hStP hS hd2
  rw [hpad] at hstB
  have hX : ∀ i, xorBlock S (padBlock (readMem M ptr len)) i < 2^64 := by
    rw [← hpad]
    exact xorBlock_lt S hS (readMem PM d 136) (rm_getD_lt PM hbP d 136)
  have hread : readMem (blockMem PM st d) st 800 = encState (xorBlock S (padBlock (readMem M ptr len))) :=
    stAt_read _ hbB st _ hstB
  have r2 := xor_chain44 E impl helper hash fw C len st d
    (0x55a7 :: (if len < 136 then 1 else 0) :: d :: fwv :: hp :: st :: sg :: 0x2d00 :: len :: sel :: R) PM rds
    buf hst hdl hlen1
  generalize hS' : P (xorBlock S (padBlock (readMem M ptr len))) = S'
  have hS'l : ∀ i, S' i < 2^64 := by rw [← hS']; exact hPl _ hX
  have r3 := pBlkDone E impl helper hash fw C (swar (wordAt (blockMem4 PM st d) (d + 104))) st
    (if len < 136 then 1 else 0) d fwv hp st sg len sel R (blockMem4 PM st d) rds buf (encState S')
    (by
      rw [Rec.wadd_small st 512 (by omega)]
      show E.toEnv.call hp (readMem (blockMem PM st d) st 800) = _
      rw [hread, ← hS']
      exact hperm _ hX)
    (by rw [encState_length]; decide) (by rw [if_pos hlen2]; decide)
  rw [List.take_of_length_le (by rw [encState_length]; exact Nat.le_refl _), encState_length] at r3
  simp (disch := omega) only [ws32, Rec.wadd_small] at r3
  -- the state after the last permutation
  generalize hMf : writeMem (blockMem PM st d) st (encState S') = Mf
  have r3' : Run E ⟨23923, swar (wordAt (blockMem4 PM st d) (d + 104)) :: 0xffffffffffffffff :: 512 :: st :: 0x55a7 ::
        (if len < 136 then 1 else 0) :: d :: fwv :: hp :: st :: sg :: 0x2d00 :: len :: sel :: R, blockMem4 PM st d,
        rds⟩ buf
      ⟨23955, wor (wor (wshl 192 (wordAt Mf (st + 128))) (wshl 128 (wordAt Mf (st + 128 + 32))))
          (wor (wshl 64 (wordAt Mf (st + 128 + 64))) (wordAt Mf (st + 128 + 96))) :: 0x55fa :: 32 :: 0x2d00 :: fwv ::
          hp :: st :: sg :: sel :: R, Mf, 800⟩ (encState S') := by
    rw [← hMf]; exact r3
  clear r3
  have hStF : StAt Mf st S' := by
    rw [← hMf]; exact stAt_write _ st _ (fun i => Nat.lt_of_lt_of_le (hS'l i) (by decide))
  have hbF : ∀ x, Mf x < 256 := by rw [← hMf]; exact Rec.wm_lt _ _ _ hbB (encState_lt _)
  have hfF : ∀ x, x < st ∨ st + 800 ≤ x → Mf x = PM x := by
    intro x hx
    rw [← hMf, wm_out _ _ _ _ (by rw [encState_length]; omega)]
    exact hfB x (by omega)
  have e4 : wordAt Mf (st + 128) = S' 4 := hStF 4 (by decide)
  have e5 : wordAt Mf (st + 128 + 32) = S' 5 := by
    have := hStF 5 (by decide); rwa [show st + 32 * 5 = st + 128 + 32 by omega] at this
  have e6 : wordAt Mf (st + 128 + 64) = S' 6 := by
    have := hStF 6 (by decide); rwa [show st + 32 * 6 = st + 128 + 64 by omega] at this
  have e7 : wordAt Mf (st + 128 + 96) = S' 7 := by
    have := hStF 7 (by decide); rwa [show st + 32 * 7 = st + 128 + 96 by omega] at this
  rw [e4, e5, e6, e7] at r3'
  -- the second output word
  have r4 := rev_c44 E impl helper hash fw C (pack (S' 4) (S' 5) (S' 6) (S' 7))
    (32 :: 0x2d00 :: fwv :: hp :: st :: sg :: sel :: R) Mf 800 (encState S')
  have r5 := pSq1 E impl helper hash fw C (swar (pack (S' 4) (S' 5) (S' 6) (S' 7))) fwv hp st sg sel R Mf 800
    (encState S')
  simp (disch := omega) only [sq_off, ws0, Rec.wadd_small, Nat.add_zero, Nat.reduceAdd] at r5
  generalize hMg : mstore Mf 2528 (swar (pack (S' 4) (S' 5) (S' 6) (S' 7))) = Mg at r5
  have hStG : StAt Mg st S' :=
    stAt_frame Mf Mg st S' hStF (fun x h1 h2 => by rw [← hMg]; exact Rec.mstore_out _ _ _ _ (by omega))
  have g0 : wordAt Mg st = S' 0 := hStG 0 (by decide)
  have g1 : wordAt Mg (st + 32) = S' 1 := hStG 1 (by decide)
  have g2 : wordAt Mg (st + 64) = S' 2 := hStG 2 (by decide)
  have g3 : wordAt Mg (st + 96) = S' 3 := hStG 3 (by decide)
  rw [g0, g1, g2, g3] at r5
  -- the first output word
  have r6 := rev_c44 E impl helper hash fw C (pack (S' 0) (S' 1) (S' 2) (S' 3))
    (0 :: 0x2d00 :: fwv :: hp :: st :: sg :: sel :: R) Mg 800 (encState S')
  have r7 := pSq0 E impl helper hash fw C (swar (pack (S' 0) (S' 1) (S' 2) (S' 3))) fwv hp st sg sel R Mg 800
    (encState S')
  rw [Rec.wadd_small 0x9c0 0 (by decide)] at r7
  refine ⟨mstore Mg 2496 (swar (pack (S' 0) (S' 1) (S' 2) (S' 3))),
    run_trans r1' (run_trans r2 (run_trans r3' (run_trans r4 (run_trans r5 (run_trans r6 r7))))), ?_, ?_, ?_⟩
  · rw [← hMg]
    exact sq_mem Mf S' hS'l 2496
  · rw [← hMg]
    exact Rec.mstore_lt _ _ _ (Rec.mstore_lt _ _ _ hbF)
  · intro x h1 h2 h3
    rw [Rec.mstore_out _ _ _ _ (by omega), ← hMg, Rec.mstore_out _ _ _ _ (by omega), hfF x h2]
    exact hfP x h3


end MLDSA.KS.H44
