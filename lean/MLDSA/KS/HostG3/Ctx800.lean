/- SPDX-License-Identifier: MIT
   L4c: the transcript of exactly 800 bytes in `verify(bytes,bytes,bytes,bytes)` of DFQ65G3 (port of
   Host/SpRun.lean and Host/Ctx800.lean). The contract reads an input of 800 bytes as a raw
   permutation, so the host hashes such a transcript through its own sponge at the free pointer: five
   full blocks, the padded block of 120 bytes, and the first two words of output.

   block_fullG3, block_lastG3, blocks_runG3: the blocks of the sponge (the loop at 61715).
   mu_run800G3: from the end of the decode stage to the challenge stage, with the first 64 bytes of
   `shakeP P` of the transcript at 2464; the free pointer is then 0x5610 + 800. -/
import MLDSA.KS.HostG3.SpRun
import MLDSA.KS.HostG3.Ctx
import MLDSA.KS.Host.Ctx800

set_option autoImplicit false

namespace MLDSA.KS.Host
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Q
open MLDSA.KS.Dec (bt selector)

/-- A full block, from the head of the loop back to it: the state words hold the permutation of the
    state XORed with the block. `hp` is the address that the host calls for the permutation. -/
theorem block_fullG3 (E : Env3) (impl helper : Nat) (C : HostCodeT E impl helper)
    (P : (Nat → Nat) → Nat → Nat) (hp : Nat)
    (hperm : ∀ S, (∀ i, S i < 2^64) → E.toEnv.call hp (encState S) = some (encState (P S)))
    (hPl : ∀ S, (∀ i, S i < 2^64) → ∀ i, P S i < 2^64)
    (ptr sg st len sel x7 : Nat) (R : List Nat) (M : Nat → Nat) (rds : Nat) (buf : List Nat) (S : Nat → Nat)
    (hM : ∀ x, M x < 256) (hSt : StAt M st S) (hS : ∀ i, S i < 2^64) (hst : st < 2^64) (hptr : ptr < 2^64)
    (hl : len < 2^64) (hd : ptr + 136 ≤ st ∨ st + 800 ≤ ptr) (hlen : 136 ≤ len) :
    ∃ M', Run E ⟨61715, ptr :: sg :: st :: hp :: 0x34e0 :: len :: sel :: x7 :: R, M, rds⟩ buf
        ⟨61715, (ptr + 136) :: sg :: st :: hp :: 0x34e0 :: (len - 136) :: sel :: x7 :: R, M', 800⟩
        (encState (P (xorBlock S (readMem M ptr 136)))) ∧
      StAt M' st (P (xorBlock S (readMem M ptr 136))) ∧ (∀ x, M' x < 256) ∧
      (∀ x, x < st ∨ st + 800 ≤ x → M' x = M x) := by
  obtain ⟨hstB, hbB, hfB⟩ := xorblock_mem M hM st ptr S hSt hS hd
  have hX := xorBlock_lt S hS (readMem M ptr 136) (rm_getD_lt M hM ptr 136)
  have hread : readMem (blockMem M st ptr) st 800 = encState (xorBlock S (readMem M ptr 136)) :=
    stAt_read _ hbB st _ hstB
  have r1 := tBlkFull E impl helper C ptr sg st hp len sel x7 R M rds buf (if_neg (by omega))
  rw [Rec.wadd_small ptr 0 (by omega), Nat.add_zero] at r1
  have r2 := xor_chainG3 E impl helper C len st ptr
    (0xf128 :: (if len < 136 then 1 else 0) :: ptr :: sg :: st :: hp :: 0x34e0 :: len :: sel :: x7 :: R) M rds
    buf hst hptr (by omega)
  have r3 := tBlkNext E impl helper C (swar (wordAt (blockMem4 M st ptr) (ptr + 104))) st
    (if len < 136 then 1 else 0) ptr sg st hp len sel x7 R (blockMem4 M st ptr) rds buf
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

/-! The last block and the output. -/


/-- The last block and the two output words, from the head of the loop to the challenge stage. The
    block is built at the free pointer `d`. The first 64 bytes of the sponge are at 2464. -/
theorem block_lastG3 (E : Env3) (impl helper : Nat) (C : HostCodeT E impl helper)
    (P : (Nat → Nat) → Nat → Nat) (hp : Nat)
    (hperm : ∀ S, (∀ i, S i < 2^64) → E.toEnv.call hp (encState S) = some (encState (P S)))
    (hPl : ∀ S, (∀ i, S i < 2^64) → ∀ i, P S i < 2^64)
    (cdz : ∀ i, E.cdsize ≤ i → E.toEnv.cd i = 0)
    (ptr sg st len sel x7 d : Nat) (R : List Nat) (M : Nat → Nat) (rds : Nat) (buf : List Nat) (S : Nat → Nat)
    (hM : ∀ x, M x < 256) (hSt : StAt M st S) (hS : ∀ i, S i < 2^64) (hst : st < 2^64)
    (hfp : wordAt M 64 = d) (hdl : d < 2^64) (hlen1 : 96 ≤ len) (hlen2 : len < 136)
    (hd1 : ptr + len ≤ d ∨ d + 136 ≤ ptr) (hd2 : d + 136 ≤ st ∨ st + 800 ≤ d) (hd3 : 2528 ≤ st) :
    ∃ M', Run E ⟨61715, ptr :: sg :: st :: hp :: 0x34e0 :: len :: sel :: x7 :: R, M, rds⟩ buf
        ⟨61846, 0x34e0 :: sg :: hp :: sel :: x7 :: R, M', 800⟩
        (encState (P (xorBlock S (padBlock (readMem M ptr len))))) ∧
      readMem M' 2464 64 = squeeze (P (xorBlock S (padBlock (readMem M ptr len)))) 64 ∧ (∀ x, M' x < 256) ∧
      (∀ x, (x < 2464 ∨ 2528 ≤ x) → (x < st ∨ st + 800 ≤ x) → (x < d ∨ d + 136 ≤ x) → M' x = M x) := by
  -- the padded block at the free pointer
  have hZl : ((List.range 136).map fun i => (E.toEnv.cd (E.cdsize + i)).toNat).length = 136 := by simp
  have hZ : ∀ i, i < 136 → ((List.range 136).map fun i => (E.toEnv.cd (E.cdsize + i)).toNat).getD i 0 = 0 := by
    intro i hi
    rw [getD_range_map 136 _ i hi, cdz _ (by omega)]
    rfl
  obtain ⟨hpad, hbP, hfP⟩ := pad_mem M hM d ptr len _ hZl hZ hlen2 hd1
  have r1 := tBlkLast E impl helper C ptr sg st hp len sel x7 R M rds buf (by rw [if_pos hlen2]; decide)
  rw [hfp] at r1
  simp (disch := omega) only [Rec.wadd_small, Nat.add_zero, Nat.reduceMod] at r1
  have r1' : Run E ⟨61715, ptr :: sg :: st :: hp :: 0x34e0 :: len :: sel :: x7 :: R, M, rds⟩ buf
      ⟨63927, wordAt (padMem M d ptr len ((List.range 136).map fun i => (E.toEnv.cd (E.cdsize + i)).toNat)) d ::
        0xf909 :: 0 :: len :: st :: d :: 0xf128 :: (if len < 136 then 1 else 0) :: d :: sg :: st :: hp ::
        0x34e0 :: len :: sel :: x7 :: R,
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
  have r2 := xor_chainG3 E impl helper C len st d
    (0xf128 :: (if len < 136 then 1 else 0) :: d :: sg :: st :: hp :: 0x34e0 :: len :: sel :: x7 :: R) PM rds
    buf hst hdl hlen1
  generalize hS' : P (xorBlock S (padBlock (readMem M ptr len))) = S'
  have hS'l : ∀ i, S' i < 2^64 := by rw [← hS']; exact hPl _ hX
  have r3 := tBlkDone E impl helper C (swar (wordAt (blockMem4 PM st d) (d + 104))) st
    (if len < 136 then 1 else 0) d sg st hp len sel x7 R (blockMem4 PM st d) rds buf (encState S')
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
  have r3' : Run E ⟨63895, swar (wordAt (blockMem4 PM st d) (d + 104)) :: 0xffffffffffffffff :: 512 :: st :: 0xf128 ::
        (if len < 136 then 1 else 0) :: d :: sg :: st :: hp :: 0x34e0 :: len :: sel :: x7 :: R, blockMem4 PM st d,
        rds⟩ buf
      ⟨63927, wor (wor (wshl 192 (wordAt Mf (st + 128))) (wshl 128 (wordAt Mf (st + 128 + 32))))
          (wor (wshl 64 (wordAt Mf (st + 128 + 64))) (wordAt Mf (st + 128 + 96))) :: 0xf179 :: 32 :: 0x34e0 ::
          sg :: st :: hp :: sel :: x7 :: R, Mf, 800⟩ (encState S') := by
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
  have r4 := rev_cG3 E impl helper C (pack (S' 4) (S' 5) (S' 6) (S' 7))
    (32 :: 0x34e0 :: sg :: st :: hp :: sel :: x7 :: R) Mf 800 (encState S')
  have r5 := tSq1 E impl helper C (swar (pack (S' 4) (S' 5) (S' 6) (S' 7))) sg st hp sel x7 R Mf 800
    (encState S')
  simp (disch := omega) only [sq_off, ws0, Rec.wadd_small, Nat.add_zero, Nat.reduceAdd] at r5
  generalize hMg : mstore Mf 2496 (swar (pack (S' 4) (S' 5) (S' 6) (S' 7))) = Mg at r5
  have hStG : StAt Mg st S' :=
    stAt_frame Mf Mg st S' hStF (fun x h1 h2 => by rw [← hMg]; exact Rec.mstore_out _ _ _ _ (by omega))
  have g0 : wordAt Mg st = S' 0 := hStG 0 (by decide)
  have g1 : wordAt Mg (st + 32) = S' 1 := hStG 1 (by decide)
  have g2 : wordAt Mg (st + 64) = S' 2 := hStG 2 (by decide)
  have g3 : wordAt Mg (st + 96) = S' 3 := hStG 3 (by decide)
  rw [g0, g1, g2, g3] at r5
  -- the first output word
  have r6 := rev_cG3 E impl helper C (pack (S' 0) (S' 1) (S' 2) (S' 3))
    (0 :: 0x34e0 :: sg :: st :: hp :: sel :: x7 :: R) Mg 800 (encState S')
  have r7 := tSq0 E impl helper C (swar (pack (S' 0) (S' 1) (S' 2) (S' 3))) sg st hp sel x7 R Mg 800
    (encState S')
  rw [Rec.wadd_small 0x9a0 0 (by decide)] at r7
  refine ⟨mstore Mg 2464 (swar (pack (S' 0) (S' 1) (S' 2) (S' 3))),
    run_trans r1' (run_trans r2 (run_trans r3' (run_trans r4 (run_trans r5 (run_trans r6 r7))))), ?_, ?_, ?_⟩
  · rw [← hMg]
    exact sq_mem Mf S' hS'l 2464
  · rw [← hMg]
    exact Rec.mstore_lt _ _ _ (Rec.mstore_lt _ _ _ hbF)
  · intro x h1 h2 h3
    rw [Rec.mstore_out _ _ _ _ (by omega), ← hMg, Rec.mstore_out _ _ _ _ (by omega), hfF x h2]
    exact hfP x h3


theorem blocks_runG3 (E : Env3) (impl helper : Nat) (C : HostCodeT E impl helper)
    (P : (Nat → Nat) → Nat → Nat) (hp : Nat)
    (hperm : ∀ S, (∀ i, S i < 2^64) → E.toEnv.call hp (encState S) = some (encState (P S)))
    (hPl : ∀ S, (∀ i, S i < 2^64) → ∀ i, P S i < 2^64) (sg st sel x7 : Nat) (R : List Nat) (hst : st < 2^64) :
    ∀ (n : Nat) (ptr len : Nat) (M : Nat → Nat) (rds : Nat) (buf : List Nat) (S : Nat → Nat),
      (∀ x, M x < 256) → StAt M st S → (∀ i, S i < 2^64) → ptr + 136 * n < 2^64 → len < 2^64 →
      (ptr + 136 * n ≤ st ∨ st + 800 ≤ ptr) → 136 * n ≤ len →
      ∃ M' rds' buf', Run E ⟨61715, ptr :: sg :: st :: hp :: 0x34e0 :: len :: sel :: x7 :: R, M, rds⟩ buf
          ⟨61715, (ptr + 136 * n) :: sg :: st :: hp :: 0x34e0 :: (len - 136 * n) :: sel :: x7 :: R, M', rds'⟩ buf' ∧
        StAt M' st (absorbM P n S M ptr) ∧ (∀ x, M' x < 256) ∧ (∀ x, x < st ∨ st + 800 ≤ x → M' x = M x) := by
  intro n
  induction n with
  | zero =>
    intro ptr len M rds buf S hM hSt _ _ _ _ _
    exact ⟨M, rds, buf, fun m => ⟨m, reach4_refl _ _⟩, hSt, hM, fun _ _ => rfl⟩
  | succ n ih =>
    intro ptr len M rds buf S hM hSt hS hp1 hl hd hlen
    obtain ⟨M1, r1, hSt1, hM1, hf1⟩ := block_fullG3 E impl helper C P hp hperm hPl ptr sg st len sel x7 R M rds
      buf S hM hSt hS hst (by omega) hl (by omega) (by omega)
    obtain ⟨M2, rds2, buf2, r2, hSt2, hM2, hf2⟩ := ih (ptr + 136) (len - 136) M1 800 _
      (P (xorBlock S (readMem M ptr 136))) hM1 hSt1
      (hPl _ (xorBlock_lt S hS _ (rm_getD_lt M hM ptr 136))) (by omega) (by omega) (by omega) (by omega)
    refine ⟨M2, rds2, buf2, ?_, ?_, hM2, fun x hx => by rw [hf2 x hx, hf1 x hx]⟩
    · have r := run_trans r1 r2
      rw [show ptr + 136 + 136 * n = ptr + 136 * (n + 1) by omega,
        show len - 136 - 136 * n = len - 136 * (n + 1) by omega] at r
      exact r
    · rw [absorbM_congr P n _ M M1 (ptr + 136) (fun x h1 h2 => hf1 x (by omega))] at hSt2
      exact hSt2



/-! From the decode stage to the challenge stage. -/

/-- The memory after the directory and tr are copied: bytes, the root address, the directory, and what
    is left unchanged. -/
theorem u1G3_facts (E : Env3) (mem : Nat → Nat) (hmem : ∀ a, mem a < 256) (hx : ∀ i, E.extcode (E.sload 0) i < 256) :
    (∀ a, u1G3 E mem a < 256) ∧
    (∀ i, i < 32 → u1G3 E mem (2336 + i) = bt i (E.sload 0)) ∧
    (∀ i, i < 96 → u1G3 E mem (2368 + i) = E.extcode (E.sload 0) (44026 + i)) ∧
    ∀ a, (a < 2336 ∨ 2464 ≤ a) → (a < 15744 ∨ 15808 ≤ a) → u1G3 E mem a = mem a := by
  refine ⟨?_, ?_, ?_, ?_⟩
  · simp only [u1G3, u0G3]
    apply Rec.wm_lt _ _ _ _ (Rec.rm_lt _ _ _ ?_)
    · apply Rec.wm_lt _ _ _ _ (map_lt _ _ (fun i => hx _))
      exact Rec.mstore_lt _ _ _ hmem
    · apply Rec.wm_lt _ _ _ _ (map_lt _ _ (fun i => hx _))
      exact Rec.mstore_lt _ _ _ hmem
  · intro i hi
    simp only [u1G3, u0G3]
    memr
  · intro i hi
    simp only [u1G3, u0G3]
    memr
  · intro a h1 h2
    simp only [u1G3, u0G3]
    memr

set_option maxHeartbeats 1000000 in
/-- A transcript of 800 bytes: from the end of the decode stage to the challenge stage. The first 64
    bytes of the sponge of the transcript are at 2464; the free pointer moves by 800. -/
theorem mu_run800G3 (E : Env3) (impl helper : Nat) (C : HostCodeT E impl helper)
    (P : (Nat → Nat) → Nat → Nat) (Y : PermEnv E helper P) (sg sel x7 : Nat)
    (M1 : Nat → Nat) (rds : Nat) (buf : List Nat) (hM1 : ∀ a, M1 a < 256)
    (htl : wordAt M1 0x3d60 = 800) (hfp : wordAt M1 64 = 0x5610) (hx : ∀ i, E.extcode (E.sload 0) i < 256) :
    ∃ M2 rds2 buf2, Run E ⟨61648, 0x34e0 :: helper :: sg :: 482 :: sel :: x7 :: [], M1, rds⟩ buf
        ⟨61846, [0x34e0, sg, helper, sel, x7], M2, rds2⟩ buf2 ∧
      (∀ a, M2 a < 256) ∧ readMem M2 2464 64 = shakeP P (readMem (u1G3 E M1) 0x3d80 800) 64 ∧
      (∀ i, i < 32 → M2 (2336 + i) = bt i (E.sload 0)) ∧
      (∀ i, i < 96 → M2 (2368 + i) = E.extcode (E.sload 0) (44026 + i)) ∧
      (∀ a, (2272 ≤ a ∧ a < 2336) ∨ (2528 ≤ a ∧ a < 15712) → M2 a = M1 a) ∧ wordAt M2 64 = 22832 := by
  obtain ⟨hU, hUroot, hUdir, hUfr⟩ := u1G3_facts E M1 hM1 hx
  have eU1 : wordAt (u1G3 E M1) 0x3d60 = 800 := by
    rw [← htl]
    exact Rec.wordAt_congr _ _ _ (fun j hj => hUfr _ (by omega) (by omega))
  have eU2 : wordAt (u1G3 E M1) 64 = 0x5610 := by
    rw [← hfp]
    exact Rec.wordAt_congr _ _ _ (fun j hj => hUfr _ (by omega) (by omega))
  have r0 := tSpInit E impl helper C helper sg sel x7 [] M1 rds buf
    (by show wsub (wordAt (u1G3 E M1) 0x3d60) 800 = 0; rw [eU1]; decide)
    (by
      show wor (if 0xffffffffffffffff < wadd (wordAt (u1G3 E M1) 64) 800 then 1 else 0)
        (if wadd (wordAt (u1G3 E M1) 64) 800 < wordAt (u1G3 E M1) 64 then 1 else 0) = 0
      rw [eU2]; decide)
  have r0' : Run E ⟨61648, 0x34e0 :: helper :: sg :: 482 :: sel :: x7 :: [], M1, rds⟩ buf
      ⟨61715, 0x3d80 :: sg :: wordAt (u1G3 E M1) 64 :: helper :: 0x34e0 ::
        wordAt (writeMem (mstore (u1G3 E M1) 64 (wadd (wordAt (u1G3 E M1) 64) 800)) (wordAt (u1G3 E M1) 64)
          ((List.range 800).map fun i => (E.toEnv.cd (E.cdsize + i)).toNat)) 0x3d60 :: sel :: x7 :: [],
        writeMem (mstore (u1G3 E M1) 64 (wadd (wordAt (u1G3 E M1) 64) 800)) (wordAt (u1G3 E M1) 64)
          ((List.range 800).map fun i => (E.toEnv.cd (E.cdsize + i)).toNat), rds⟩ buf := r0
  clear r0
  rw [eU2, show wadd 0x5610 800 = 22832 by decide] at r0'
  generalize hUe : u1G3 E M1 = U at r0' hU hUroot hUdir hUfr eU1 eU2
  generalize hM0e : writeMem (mstore U 64 22832) 0x5610 ((List.range 800).map fun i => (E.toEnv.cd (E.cdsize + i)).toNat)
    = M0 at r0'
  -- the memory at the head of the loop
  have hZb : ∀ v ∈ (List.range 800).map (fun i => (E.toEnv.cd (E.cdsize + i)).toNat), v < 256 :=
    map_lt _ _ (fun i => UInt8.toNat_lt _)
  have hM0 : ∀ x, M0 x < 256 := by rw [← hM0e]; exact Rec.wm_lt _ _ _ (Rec.mstore_lt _ _ _ hU) hZb
  have hf0 : ∀ x, (x < 64 ∨ 96 ≤ x) → (x < 22032 ∨ 22832 ≤ x) → M0 x = U x := by
    intro x h1 h2
    rw [← hM0e, wm_out _ _ _ _ (by simp; omega), Rec.mstore_out _ _ _ _ (by omega)]
  have hSt0 : StAt M0 22032 (fun _ => 0) := by
    intro i hi
    apply Rec.wordAt_bytes _ _ _ (Nat.two_pow_pos _)
    intro j hj
    rw [← hM0e, wm_in _ _ _ _ (by omega) (by simp; omega), getD_range_map 800 _ _ (by omega), Y.cdz _ (by omega), bt_zero]
    rfl
  have hlen0 : wordAt M0 0x3d60 = 800 := by
    rw [← eU1]
    exact Rec.wordAt_congr _ _ _ (fun j hj => hf0 _ (by omega) (by omega))
  have hfp0 : wordAt M0 64 = 22832 := by
    apply Rec.wordAt_bytes _ _ _ (by decide)
    intro j hj
    rw [← hM0e, wm_out _ _ _ _ (by simp; omega), Rec.mstore_in _ _ _ _ hj]
  rw [hlen0] at r0'
  -- five full blocks
  obtain ⟨M5, rds5, buf5, r5, hSt5, hM5, hf5⟩ := blocks_runG3 E impl helper C P helper Y.perm Y.lanes sg 22032
    sel x7 [] (by decide) 5 0x3d80 800 M0 rds buf (fun _ => 0) hM0 hSt0 (fun _ => Nat.two_pow_pos _) (by decide) (by decide)
    (Or.inl (by decide)) (by decide)
  have hS5 := absorbM_lt P Y.lanes 5 (fun _ => 0) M0 0x3d80 hM0 (fun _ => Nat.two_pow_pos _)
  have hfp5 : wordAt M5 64 = 22832 := by
    rw [← hfp0]
    exact Rec.wordAt_congr _ _ _ (fun j hj => hf5 _ (by omega))
  -- the last block and the output
  obtain ⟨M', r6, hmu, hM', hf'⟩ := block_lastG3 E impl helper C P helper Y.perm Y.lanes Y.cdz (0x3d80 + 136 * 5)
    sg 22032 (800 - 136 * 5) sel x7 22832 [] M5 rds5 buf5 _ hM5 hSt5 hS5 (by decide) hfp5 (by decide) (by decide)
    (by decide) (Or.inl (by decide)) (Or.inr (by decide)) (by decide)
  have toU : ∀ x, (x < 64 ∨ 96 ≤ x) → (x < 2464 ∨ 2528 ≤ x) → (x < 22032 ∨ 22968 ≤ x) → M' x = U x := by
    intro x h1 h2 h3
    rw [hf' x h2 (by omega) (by omega), hf5 x (by omega), hf0 x h1 (by omega)]
  refine ⟨M', 800, _, run_trans r0' (run_trans r5 r6), hM', ?_, ?_, ?_, ?_, ?_⟩
  · rw [hmu]
    unfold shakeP absorb
    rw [rm_length, show (800 : Nat) / 136 = 5 from rfl]
    have e := absorbN_mem P 5 (fun _ => 0) U 0x3d80 120
    rw [show 136 * 5 + 120 = 800 from rfl] at e
    rw [e, absorbM_congr P 5 (fun _ => 0) U M0 0x3d80 (fun x h1 h2 => hf0 x (by omega) (by omega)),
      rm_ext M5 U (0x3d80 + 136 * 5) (0x3d80 + 136 * 5) (800 - 136 * 5)
        (fun j hj => by rw [hf5 _ (by omega), hf0 _ (by omega) (by omega)])]
  · intro i hi
    rw [toU _ (by omega) (by omega) (by omega)]
    exact hUroot i hi
  · intro i hi
    rw [toU _ (by omega) (by omega) (by omega)]
    exact hUdir i hi
  · intro a ha
    rw [toU _ (by omega) (by omega) (by omega)]
    exact hUfr a (by omega) (by omega)
  · rw [← hfp5]
    exact Rec.wordAt_congr _ _ _ (fun j hj => hf' _ (by omega) (by omega) (by omega))

end MLDSA.KS.Host
