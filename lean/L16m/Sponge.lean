/- SPDX-License-Identifier: MIT
   L16m: **the 800-byte transcript path of the host of DFS44G3 / DFS44G3C** (`_shake256Prefix64Compact`): the
   helper reads an input of 800 bytes as a raw permutation, so the host hashes such a transcript through its own
   sponge (port of L5h/SpRun44.lean and L5h/Ctx800_44.lean to the pieces of L16m/HPaths4.lean).

   * `rev_fG` / `rev_gG`: the byte reversal at its last-lane and squeeze call sites.
   * `xor_chainG`: the four words of a block (with L16j's `rev_aJ` / `xor_step0J`).
   * `block_fullG` / `blocks_runG`: n full blocks, from the loop head 48779 back to it.
   * `block_lastG`: the padded last block and the two output words, to the challenge stage 48910, with the first
     64 bytes of the sponge at 0x980. -/
import L16m.HPaths4
import L16j.RfInner
import MLDSA.KS.Host.SpRun
import MLDSA.KS.Host.Ctx800

set_option autoImplicit false

namespace L16m
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Q
open MLDSA.KS.Host (ws0 ws32 ws64 ws96 swar swar_zero xor4 blockMem4 blockMem xorblock_mem xorBlock xorBlock_lt
  rm_getD_lt wadd_sub136 StAt stAt_read stAt_write stAt_frame encState encState_length encState_lt sq_off pad_mem
  padMem padBlock pack sq_mem squeeze getD_range_map absorbM absorbM_congr absorbM_lt)
open L16d.H (HCode)
open L16j (rev_aJ xor_step0J)

theorem rev_fG (E : Env3) (impl helper fw ksz kof : Nat) (C : HCode E impl helper fw ksz kof) (w : Nat) (S : List Nat)
    (mem : Nat → Nat) (rds : Nat) (buf : List Nat) :
    Run E ⟨50891, w :: 0xc6ab :: S, mem, rds⟩ buf ⟨50859, swar w :: S, mem, rds⟩ buf := by
  by_cases h : w = 0
  · subst h
    rw [swar_zero]
    exact L16d.H.qRevF0 E impl helper fw ksz kof C 0 S mem rds buf (by decide)
  · exact L16d.H.qRevF1 E impl helper fw ksz kof C w S mem rds buf (by rw [if_neg h])

theorem rev_gG (E : Env3) (impl helper fw ksz kof : Nat) (C : HCode E impl helper fw ksz kof) (w : Nat) (S : List Nat)
    (mem : Nat → Nat) (rds : Nat) (buf : List Nat) :
    Run E ⟨50891, w :: 0xbef1 :: S, mem, rds⟩ buf ⟨48881, swar w :: S, mem, rds⟩ buf := by
  by_cases h : w = 0
  · subst h
    rw [swar_zero]
    exact L16d.H.qRevG0 E impl helper fw ksz kof C 0 S mem rds buf (by decide)
  · exact L16d.H.qRevG1 E impl helper fw ksz kof C w S mem rds buf (by rw [if_neg h])

theorem xor_step32G (E : Env3) (impl helper fw ksz kof : Nat) (C : HCode E impl helper fw ksz kof)
    (G rem st ptr : Nat) (R : List Nat) (M : Nat → Nat) (rds : Nat) (buf : List Nat)
    (hst : st < 2^64) (hptr : ptr < 2^64) (hrem : 64 ≤ rem) :
    Run E ⟨50717, G :: 32 :: rem :: st :: ptr :: R, M, rds⟩ buf
      ⟨50891, wordAt (xor4 M (st + 128) G) (ptr + 64) :: 0xc61d :: 64 :: rem :: st :: ptr :: R, xor4 M (st + 128) G,
        rds⟩ buf := by
  have r := L16d.H.qXor32 E impl helper fw ksz kof C G rem st ptr R M rds buf
    (by rw [Rec.wadd_small 32 32 (by decide), if_neg (by omega)])
  simp (disch := omega) only [ws32, Rec.wadd_small, Nat.add_zero, Nat.reduceAdd] at r
  exact r

theorem xor_step64G (E : Env3) (impl helper fw ksz kof : Nat) (C : HCode E impl helper fw ksz kof)
    (G rem st ptr : Nat) (R : List Nat) (M : Nat → Nat) (rds : Nat) (buf : List Nat)
    (hst : st < 2^64) (hptr : ptr < 2^64) (hrem : 96 ≤ rem) :
    Run E ⟨50717, G :: 64 :: rem :: st :: ptr :: R, M, rds⟩ buf
      ⟨50891, wordAt (xor4 M (st + 256) G) (ptr + 96) :: 0xc61d :: 96 :: rem :: st :: ptr :: R, xor4 M (st + 256) G,
        rds⟩ buf := by
  have r := L16d.H.qXor64 E impl helper fw ksz kof C G rem st ptr R M rds buf
    (by rw [Rec.wadd_small 64 32 (by decide), if_neg (by omega)])
  simp (disch := omega) only [ws64, Rec.wadd_small, Nat.add_zero, Nat.reduceAdd] at r
  exact r

theorem xor_step96G (E : Env3) (impl helper fw ksz kof : Nat) (C : HCode E impl helper fw ksz kof)
    (G rem st ptr : Nat) (R : List Nat) (M : Nat → Nat) (rds : Nat) (buf : List Nat)
    (hst : st < 2^64) (hptr : ptr < 2^64) :
    Run E ⟨50717, G :: 96 :: rem :: st :: ptr :: R, M, rds⟩ buf
      ⟨50891, wordAt (xor4 M (st + 384) G) (ptr + 104) :: 0xc6ab :: 0xffffffffffffffff :: 512 :: st :: R,
        xor4 M (st + 384) G, rds⟩ buf := by
  have r := L16d.H.qXor96 E impl helper fw ksz kof C G rem st ptr R M rds buf
  simp (disch := omega) only [ws96, Rec.wadd_small, Nat.add_zero, Nat.reduceAdd] at r
  exact r

/-- The four words of a block. -/
theorem xor_chainG (E : Env3) (impl helper fw ksz kof : Nat) (C : HCode E impl helper fw ksz kof)
    (rem st ptr : Nat) (R : List Nat) (M : Nat → Nat) (rds : Nat) (buf : List Nat)
    (hst : st < 2^64) (hptr : ptr < 2^64) (hrem : 96 ≤ rem) :
    Run E ⟨50891, wordAt M ptr :: 0xc61d :: 0 :: rem :: st :: ptr :: R, M, rds⟩ buf
      ⟨50859, swar (wordAt (blockMem4 M st ptr) (ptr + 104)) :: 0xffffffffffffffff :: 512 :: st :: R,
        blockMem4 M st ptr, rds⟩ buf := by
  have a1 := rev_aJ E impl helper fw ksz kof C (wordAt M ptr) (0 :: rem :: st :: ptr :: R) M rds buf
  have a2 := xor_step0J E impl helper fw ksz kof C (swar (wordAt M ptr)) rem st ptr R M rds buf hst hptr (by omega)
  have a3 := rev_aJ E impl helper fw ksz kof C (wordAt (xor4 M st (swar (wordAt M ptr))) (ptr + 32))
    (32 :: rem :: st :: ptr :: R) (xor4 M st (swar (wordAt M ptr))) rds buf
  have a4 := xor_step32G E impl helper fw ksz kof C (swar (wordAt (xor4 M st (swar (wordAt M ptr))) (ptr + 32))) rem
    st ptr R (xor4 M st (swar (wordAt M ptr))) rds buf hst hptr (by omega)
  exact run_trans a1 (run_trans a2 (run_trans a3 (run_trans a4
    (run_trans (rev_aJ E impl helper fw ksz kof C _ _ _ rds buf)
      (run_trans (xor_step64G E impl helper fw ksz kof C _ rem st ptr R _ rds buf hst hptr hrem)
        (run_trans (rev_aJ E impl helper fw ksz kof C _ _ _ rds buf)
          (run_trans (xor_step96G E impl helper fw ksz kof C _ rem st ptr R _ rds buf hst hptr)
            (rev_fG E impl helper fw ksz kof C _ _ _ rds buf))))))))

/-- A full block, from the head of the loop back to it. -/
theorem block_fullG (E : Env3) (impl helper fw ksz kof : Nat) (C : HCode E impl helper fw ksz kof)
    (P : (Nat → Nat) → Nat → Nat) (hp : Nat)
    (hperm : ∀ S, (∀ i, S i < 2^64) → E.toEnv.call hp (encState S) = some (encState (P S)))
    (hPl : ∀ S, (∀ i, S i < 2^64) → ∀ i, P S i < 2^64)
    (ptr st sg len : Nat) (R : List Nat) (M : Nat → Nat) (rds : Nat) (buf : List Nat) (S : Nat → Nat)
    (hM : ∀ x, M x < 256) (hSt : StAt M st S) (hS : ∀ i, S i < 2^64) (hst : st < 2^64) (hptr : ptr < 2^64)
    (hl : len < 2^64) (hd : ptr + 136 ≤ st ∨ st + 800 ≤ ptr) (hlen : 136 ≤ len) :
    ∃ M', Run E ⟨48779, ptr :: hp :: st :: sg :: 0x2cc0 :: len :: R, M, rds⟩ buf
        ⟨48779, (ptr + 136) :: hp :: st :: sg :: 0x2cc0 :: (len - 136) :: R, M', 800⟩
        (encState (P (xorBlock S (readMem M ptr 136)))) ∧
      StAt M' st (P (xorBlock S (readMem M ptr 136))) ∧ (∀ x, M' x < 256) ∧
      (∀ x, x < st ∨ st + 800 ≤ x → M' x = M x) := by
  obtain ⟨hstB, hbB, hfB⟩ := xorblock_mem M hM st ptr S hSt hS hd
  have hX := xorBlock_lt S hS (readMem M ptr 136) (rm_getD_lt M hM ptr 136)
  have hread : readMem (blockMem M st ptr) st 800 = encState (xorBlock S (readMem M ptr 136)) :=
    stAt_read _ hbB st _ hstB
  have r1 := L16d.H.qBlkFull E impl helper fw ksz kof C ptr hp st sg len R M rds buf (if_neg (by omega))
  rw [Rec.wadd_small ptr 0 (by omega), Nat.add_zero] at r1
  have r2 := xor_chainG E impl helper fw ksz kof C len st ptr
    (0xbea0 :: (if len < 136 then 1 else 0) :: ptr :: hp :: st :: sg :: 0x2cc0 :: len :: R) M rds
    buf hst hptr (by omega)
  have r3 := L16d.H.qBlkNext E impl helper fw ksz kof C (swar (wordAt (blockMem4 M st ptr) (ptr + 104))) st
    (if len < 136 then 1 else 0) ptr hp st sg len R (blockMem4 M st ptr) rds buf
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

/-- n full blocks, from the head of the loop back to it. -/
theorem blocks_runG (E : Env3) (impl helper fw ksz kof : Nat) (C : HCode E impl helper fw ksz kof)
    (P : (Nat → Nat) → Nat → Nat) (hp : Nat)
    (hperm : ∀ S, (∀ i, S i < 2^64) → E.toEnv.call hp (encState S) = some (encState (P S)))
    (hPl : ∀ S, (∀ i, S i < 2^64) → ∀ i, P S i < 2^64) (sg st : Nat) (R : List Nat) (hst : st < 2^64) :
    ∀ (n : Nat) (ptr len : Nat) (M : Nat → Nat) (rds : Nat) (buf : List Nat) (S : Nat → Nat),
      (∀ x, M x < 256) → StAt M st S → (∀ i, S i < 2^64) → ptr + 136 * n < 2^64 → len < 2^64 →
      (ptr + 136 * n ≤ st ∨ st + 800 ≤ ptr) → 136 * n ≤ len →
      ∃ M' rds' buf', Run E ⟨48779, ptr :: hp :: st :: sg :: 0x2cc0 :: len :: R, M, rds⟩ buf
          ⟨48779, (ptr + 136 * n) :: hp :: st :: sg :: 0x2cc0 :: (len - 136 * n) :: R, M', rds'⟩ buf' ∧
        StAt M' st (absorbM P n S M ptr) ∧ (∀ x, M' x < 256) ∧ (∀ x, x < st ∨ st + 800 ≤ x → M' x = M x) := by
  intro n
  induction n with
  | zero =>
    intro ptr len M rds buf S hM hSt _ _ _ _ _
    exact ⟨M, rds, buf, fun m => ⟨m, reach4_refl _ _⟩, hSt, hM, fun _ _ => rfl⟩
  | succ n ih =>
    intro ptr len M rds buf S hM hSt hS hp1 hl hd hlen
    obtain ⟨M1, r1, hSt1, hM1, hf1⟩ := block_fullG E impl helper fw ksz kof C P hp hperm hPl ptr st sg len R M rds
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

/-- The last block and the two output words, from the head of the loop to the challenge stage. The block is built
    at the free pointer `d`; the first 64 bytes of the sponge are at 0x980. -/
theorem block_lastG (E : Env3) (impl helper fw ksz kof : Nat) (C : HCode E impl helper fw ksz kof)
    (P : (Nat → Nat) → Nat → Nat) (hp : Nat)
    (hperm : ∀ S, (∀ i, S i < 2^64) → E.toEnv.call hp (encState S) = some (encState (P S)))
    (hPl : ∀ S, (∀ i, S i < 2^64) → ∀ i, P S i < 2^64)
    (cdz : ∀ i, E.cdsize ≤ i → E.toEnv.cd i = 0)
    (ptr st sg len d : Nat) (R : List Nat) (M : Nat → Nat) (rds : Nat) (buf : List Nat) (S : Nat → Nat)
    (hM : ∀ x, M x < 256) (hSt : StAt M st S) (hS : ∀ i, S i < 2^64) (hst : st < 2^64)
    (hfp : wordAt M 64 = d) (hdl : d < 2^64) (hlen1 : 96 ≤ len) (hlen2 : len < 136)
    (hd1 : ptr + len ≤ d ∨ d + 136 ≤ ptr) (hd2 : d + 136 ≤ st ∨ st + 800 ≤ d) (hd3 : 0x9c0 ≤ st) :
    ∃ M', Run E ⟨48779, ptr :: hp :: st :: sg :: 0x2cc0 :: len :: R, M, rds⟩ buf
        ⟨48910, 0x2cc0 :: hp :: sg :: R, M', 800⟩
        (encState (P (xorBlock S (padBlock (readMem M ptr len))))) ∧
      readMem M' 0x980 64 = squeeze (P (xorBlock S (padBlock (readMem M ptr len)))) 64 ∧ (∀ x, M' x < 256) ∧
      (∀ x, (x < 0x980 ∨ 0x9c0 ≤ x) → (x < st ∨ st + 800 ≤ x) → (x < d ∨ d + 136 ≤ x) → M' x = M x) := by
  have hZl : ((List.range 136).map fun i => (E.toEnv.cd (E.cdsize + i)).toNat).length = 136 := by simp
  have hZ : ∀ i, i < 136 → ((List.range 136).map fun i => (E.toEnv.cd (E.cdsize + i)).toNat).getD i 0 = 0 := by
    intro i hi
    rw [getD_range_map 136 _ i hi, cdz _ (by omega)]
    rfl
  obtain ⟨hpad, hbP, hfP⟩ := pad_mem M hM d ptr len _ hZl hZ hlen2 hd1
  have r1 := L16d.H.qBlkLast E impl helper fw ksz kof C ptr hp st sg len R M rds buf (by rw [if_pos hlen2]; decide)
  rw [hfp] at r1
  simp (disch := omega) only [Rec.wadd_small, Nat.add_zero, Nat.reduceMod] at r1
  have r1' : Run E ⟨48779, ptr :: hp :: st :: sg :: 0x2cc0 :: len :: R, M, rds⟩ buf
      ⟨50891, wordAt (padMem M d ptr len ((List.range 136).map fun i => (E.toEnv.cd (E.cdsize + i)).toNat)) d ::
        0xc61d :: 0 :: len :: st :: d :: 0xbea0 :: (if len < 136 then 1 else 0) :: d :: hp :: st :: sg ::
        0x2cc0 :: len :: R,
        padMem M d ptr len ((List.range 136).map fun i => (E.toEnv.cd (E.cdsize + i)).toNat), rds⟩ buf := r1
  clear r1
  generalize hPM : padMem M d ptr len ((List.range 136).map fun i => (E.toEnv.cd (E.cdsize + i)).toNat) = PM
    at r1' hpad hbP hfP
  have hStP : StAt PM st S := stAt_frame M PM st S hSt (fun x h1 h2 => hfP x (by omega))
  obtain ⟨hstB, hbB, hfB⟩ := xorblock_mem PM hbP st d S hStP hS hd2
  rw [hpad] at hstB
  have hX : ∀ i, xorBlock S (padBlock (readMem M ptr len)) i < 2^64 := by
    rw [← hpad]
    exact xorBlock_lt S hS (readMem PM d 136) (rm_getD_lt PM hbP d 136)
  have hread : readMem (blockMem PM st d) st 800 = encState (xorBlock S (padBlock (readMem M ptr len))) :=
    stAt_read _ hbB st _ hstB
  have r2 := xor_chainG E impl helper fw ksz kof C len st d
    (0xbea0 :: (if len < 136 then 1 else 0) :: d :: hp :: st :: sg :: 0x2cc0 :: len :: R) PM rds
    buf hst hdl hlen1
  generalize hS' : P (xorBlock S (padBlock (readMem M ptr len))) = S'
  have hS'l : ∀ i, S' i < 2^64 := by rw [← hS']; exact hPl _ hX
  have r3 := L16d.H.qBlkDone E impl helper fw ksz kof C (swar (wordAt (blockMem4 PM st d) (d + 104))) st
    (if len < 136 then 1 else 0) d hp st sg len R (blockMem4 PM st d) rds buf (encState S')
    (by
      rw [Rec.wadd_small st 512 (by omega)]
      show E.toEnv.call hp (readMem (blockMem PM st d) st 800) = _
      rw [hread, ← hS']
      exact hperm _ hX)
    (by rw [encState_length]; decide) (by rw [if_pos hlen2]; decide)
  rw [List.take_of_length_le (by rw [encState_length]; exact Nat.le_refl _), encState_length] at r3
  simp (disch := omega) only [ws32, Rec.wadd_small] at r3
  generalize hMf : writeMem (blockMem PM st d) st (encState S') = Mf
  have r3' : Run E ⟨50859, swar (wordAt (blockMem4 PM st d) (d + 104)) :: 0xffffffffffffffff :: 512 :: st :: 0xbea0 ::
        (if len < 136 then 1 else 0) :: d :: hp :: st :: sg :: 0x2cc0 :: len :: R, blockMem4 PM st d, rds⟩ buf
      ⟨50891, wor (wor (wshl 192 (wordAt Mf (st + 128))) (wshl 128 (wordAt Mf (st + 128 + 32))))
          (wor (wshl 64 (wordAt Mf (st + 128 + 64))) (wordAt Mf (st + 128 + 96))) :: 0xbef1 :: 32 :: 0x2cc0 ::
          hp :: st :: sg :: R, Mf, 800⟩ (encState S') := by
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
  have r4 := rev_gG E impl helper fw ksz kof C (pack (S' 4) (S' 5) (S' 6) (S' 7))
    (32 :: 0x2cc0 :: hp :: st :: sg :: R) Mf 800 (encState S')
  have r5 := L16d.H.qSq1 E impl helper fw ksz kof C (swar (pack (S' 4) (S' 5) (S' 6) (S' 7))) hp st sg R Mf 800
    (encState S')
  simp (disch := omega) only [sq_off, ws0, Rec.wadd_small, Nat.add_zero, Nat.reduceAdd] at r5
  generalize hMg : mstore Mf 0x9a0 (swar (pack (S' 4) (S' 5) (S' 6) (S' 7))) = Mg at r5
  have hStG : StAt Mg st S' :=
    stAt_frame Mf Mg st S' hStF (fun x h1 h2 => by rw [← hMg]; exact Rec.mstore_out _ _ _ _ (by omega))
  have g0 : wordAt Mg st = S' 0 := hStG 0 (by decide)
  have g1 : wordAt Mg (st + 32) = S' 1 := hStG 1 (by decide)
  have g2 : wordAt Mg (st + 64) = S' 2 := hStG 2 (by decide)
  have g3 : wordAt Mg (st + 96) = S' 3 := hStG 3 (by decide)
  rw [g0, g1, g2, g3] at r5
  have r6 := rev_gG E impl helper fw ksz kof C (pack (S' 0) (S' 1) (S' 2) (S' 3))
    (0 :: 0x2cc0 :: hp :: st :: sg :: R) Mg 800 (encState S')
  have r7 := L16d.H.qSq0 E impl helper fw ksz kof C (swar (pack (S' 0) (S' 1) (S' 2) (S' 3))) hp st sg R Mg 800
    (encState S')
  rw [Rec.wadd_small 0x980 0 (by decide)] at r7
  refine ⟨mstore Mg 0x980 (swar (pack (S' 0) (S' 1) (S' 2) (S' 3))),
    run_trans r1' (run_trans r2 (run_trans r3' (run_trans r4 (run_trans r5 (run_trans r6 r7))))), ?_, ?_, ?_⟩
  · rw [← hMg]
    exact sq_mem Mf S' hS'l 0x980
  · rw [← hMg]
    exact Rec.mstore_lt _ _ _ (Rec.mstore_lt _ _ _ hbF)
  · intro x h1 h2 h3
    rw [Rec.mstore_out _ _ _ _ (by omega), ← hMg, Rec.mstore_out _ _ _ _ (by omega), hfF x h2]
    exact hfP x h3

end L16m
