/- SPDX-License-Identifier: MIT
   L21b: the absorb loop of `_shake256Prefix64Compact` of the generic ML-DSA-44 verifier on the 800-byte transcript
   at 160, on a memory whose cells are bytes on `L20e.S.In8 st e` only (the transcript [160, 960) and the state
   [st, e)); the clamp lemmas are L20e's (L20e/SMem.lean, level-generic). The loop head is the byte reversal of the
   first word of a block (pc 4473, return 4321):
   * `block_full`: a full block followed by a full block (`xNext`);
   * `blocks_run`: n of them;
   * `block_pad`: a full block followed by the padded rest, built above the state at st + 800 (`xPad`);
   * `block_last`: the padded block, the end of the absorption (`xExit`), the squeeze of μ into the two words at
     q, and the helper on the 832 bytes at q (`sq32`, `sq0`), to pc 2419. -/
import L21b.SRun
import L20e.SBlock

set_option autoImplicit false
set_option maxHeartbeats 1000000

namespace L21b
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Q MLDSA.KS.Host L17a
open L20e.S (B8 In8 xorblock_mem8 stAt_read8 rm_getD_lt8 in8_tx b8_wm pad_mem8 wadd_m136 nx32)

section
variable {E : Env3} {hp hh fw mx : Nat}

/-- A full block followed by a full block: from the loop head on the block at ptr to the loop head on the next
    block; the state words at st hold the permutation of the state XORed with the block. -/
theorem block_full (C : VCode44 E hp hh fw mx) (Pf : (Nat → Nat) → Nat → Nat)
    (hperm : ∀ S, (∀ i, S i < 2^64) → E.toEnv.call hp (encState S) = some (encState (Pf S)))
    (hPl : ∀ S, (∀ i, S i < 2^64) → ∀ i, Pf S i < 2^64)
    (st ptr rem q sg sel : Nat) (R : List Nat) (M : Nat → Nat) (rds : Nat) (buf : List Nat) (S : Nat → Nat)
    (hM : B8 st (st + 800) M) (hSt : StAt M st S) (hS : ∀ i, S i < 2^64) (hst1 : 960 ≤ st) (hst2 : st < 2^32)
    (hp1 : 160 ≤ ptr) (hp2 : ptr + 136 ≤ 960) (hl : rem < 2^64) (hlen : 272 ≤ rem) :
    ∃ M', Run E ⟨4473, wordAt M ptr :: 4321 :: 0 :: rem :: st :: ptr :: 0x1056 :: 0 :: ptr :: st :: 0x8e0 :: hp ::
          rem :: hp :: q :: sg :: 573 :: st :: sel :: R, M, rds⟩ buf
        ⟨4473, wordAt M' (ptr + 136) :: 4321 :: 0 :: (rem - 136) :: st :: (ptr + 136) :: 0x1056 :: 0 :: (ptr + 136) ::
          st :: 0x8e0 :: hp :: (rem - 136) :: hp :: q :: sg :: 573 :: st :: sel :: R, M', 800⟩
        (encState (Pf (xorBlock S (readMem M ptr 136)))) ∧
      StAt M' st (Pf (xorBlock S (readMem M ptr 136))) ∧ B8 st (st + 800) M' ∧
      (∀ x, x < st ∨ st + 800 ≤ x → M' x = M x) := by
  have hpR : ∀ j, j < 136 → In8 st (st + 800) (ptr + j) := fun j hj => in8_tx ptr 136 j hp1 hp2 hj
  obtain ⟨hstB, hbB, hfB⟩ := xorblock_mem8 (Nat.le_refl _) M hM ptr hpR (Or.inl (by omega)) S hSt hS
  have hX := xorBlock_lt S hS (readMem M ptr 136) (rm_getD_lt8 hM hpR)
  have hread : readMem (blockMem M st ptr) st 800 = encState (xorBlock S (readMem M ptr 136)) :=
    stAt_read8 (by omega) hbB hstB
  have r1 := xor_chain 0x1056 0 ptr st 0x8e0 hp rem hp q sg 573 st sel C rem st ptr R M rds buf (by omega) (by omega)
    (by omega)
  have r2 := L20d.T.xNext E hp hh fw mx C (swar (wordAt (blockMem4 M st ptr) (ptr + 104))) 0xffffffffffffffff 512 st
    0 ptr st 0x8e0 hp rem hp q sg 573 st sel R (blockMem4 M st ptr) rds buf
    (encState (Pf (xorBlock S (readMem M ptr 136))))
    (by
      rw [Rec.wadd_small st 512 (by omega)]
      show E.toEnv.call hp (readMem (blockMem M st ptr) st 800) = _
      rw [hread]
      exact hperm _ hX)
    (by rw [encState_length]; decide) rfl
    (by rw [wadd_m136 rem (by omega) hl, if_neg (by omega)])
  rw [Rec.wadd_small st 512 (by omega), Rec.wadd_small ptr 136 (by omega), wadd_m136 rem (by omega) hl,
    Rec.wadd_small (ptr + 136) 0 (by omega), Nat.add_zero, if_neg (show ¬ rem - 136 < 136 by omega),
    List.take_of_length_le (by rw [encState_length]; exact Nat.le_refl _), encState_length] at r2
  refine ⟨writeMem (blockMem M st ptr) st (encState (Pf (xorBlock S (readMem M ptr 136)))),
    run_trans r1 r2, ?_, ?_, ?_⟩
  · exact stAt_write _ st _ (fun i => Nat.lt_of_lt_of_le (hPl _ hX i) (by decide))
  · exact b8_wm hbB _ _ (encState_lt _)
  · intro x hx
    rw [wm_out _ _ _ _ (by rw [encState_length]; omega)]
    exact hfB x (by omega)

/-- n full blocks, each followed by a full block. -/
theorem blocks_run (C : VCode44 E hp hh fw mx) (Pf : (Nat → Nat) → Nat → Nat)
    (hperm : ∀ S, (∀ i, S i < 2^64) → E.toEnv.call hp (encState S) = some (encState (Pf S)))
    (hPl : ∀ S, (∀ i, S i < 2^64) → ∀ i, Pf S i < 2^64) (st q sg sel : Nat) (R : List Nat) (hst1 : 960 ≤ st)
    (hst2 : st < 2^32) :
    ∀ (n : Nat) (ptr rem : Nat) (M : Nat → Nat) (rds : Nat) (buf : List Nat) (S : Nat → Nat),
      B8 st (st + 800) M → StAt M st S → (∀ i, S i < 2^64) → 160 ≤ ptr → ptr + 136 * n ≤ 960 → rem < 2^64 →
      136 * n + 136 ≤ rem →
      ∃ M' rds' buf', Run E ⟨4473, wordAt M ptr :: 4321 :: 0 :: rem :: st :: ptr :: 0x1056 :: 0 :: ptr :: st :: 0x8e0 ::
            hp :: rem :: hp :: q :: sg :: 573 :: st :: sel :: R, M, rds⟩ buf
          ⟨4473, wordAt M' (ptr + 136 * n) :: 4321 :: 0 :: (rem - 136 * n) :: st :: (ptr + 136 * n) :: 0x1056 :: 0 ::
            (ptr + 136 * n) :: st :: 0x8e0 :: hp :: (rem - 136 * n) :: hp :: q :: sg :: 573 :: st :: sel :: R, M',
            rds'⟩ buf' ∧
        StAt M' st (absorbM Pf n S M ptr) ∧ B8 st (st + 800) M' ∧ (∀ x, x < st ∨ st + 800 ≤ x → M' x = M x) := by
  intro n
  induction n with
  | zero =>
    intro ptr rem M rds buf S hM hSt _ _ _ _ _
    exact ⟨M, rds, buf, fun m => ⟨m, reach4_refl _ _⟩, hSt, hM, fun _ _ => rfl⟩
  | succ n ih =>
    intro ptr rem M rds buf S hM hSt hS hp1 hp2 hl hlen
    obtain ⟨M1, r1, hSt1, hM1, hf1⟩ := block_full C Pf hperm hPl st ptr rem q sg sel R M rds buf S hM hSt hS hst1
      hst2 hp1 (by omega) hl (by omega)
    obtain ⟨M2, rds2, buf2, r2, hSt2, hM2, hf2⟩ := ih (ptr + 136) (rem - 136) M1 800 _
      (Pf (xorBlock S (readMem M ptr 136))) hM1 hSt1
      (hPl _ (xorBlock_lt S hS _ (rm_getD_lt8 hM (fun j hj => in8_tx ptr 136 j hp1 (by omega) hj))))
      (by omega) (by omega) (by omega) (by omega)
    refine ⟨M2, rds2, buf2, ?_, ?_, hM2, fun x hx => by rw [hf2 x hx, hf1 x hx]⟩
    · have r := run_trans r1 r2
      rw [show ptr + 136 + 136 * n = ptr + 136 * (n + 1) by omega,
        show rem - 136 - 136 * n = rem - 136 * (n + 1) by omega] at r
      exact r
    · rw [absorbM_congr Pf n _ M M1 (ptr + 136) (fun x h1 h2 => hf1 x (by omega))] at hSt2
      exact hSt2

/-- A full block followed by the padded rest (fewer than 136 bytes): the rest is copied with its padding above the
    state, at the free pointer st + 800, and the loop head is on that padded block. -/
theorem block_pad (C : VCode44 E hp hh fw mx) (Pf : (Nat → Nat) → Nat → Nat)
    (hperm : ∀ S, (∀ i, S i < 2^64) → E.toEnv.call hp (encState S) = some (encState (Pf S)))
    (hPl : ∀ S, (∀ i, S i < 2^64) → ∀ i, Pf S i < 2^64)
    (cdz : ∀ i, E.cdsize ≤ i → E.toEnv.cd i = 0)
    (st ptr rem q sg sel : Nat) (R : List Nat) (M : Nat → Nat) (rds : Nat) (buf : List Nat) (S : Nat → Nat)
    (hM : B8 st (st + 800) M) (hSt : StAt M st S) (hS : ∀ i, S i < 2^64) (hst1 : 960 ≤ st) (hst2 : st < 2^32)
    (hfp : wordAt M 64 = st + 800)
    (hp1 : 160 ≤ ptr) (hp2 : ptr + rem ≤ 960) (hlen1 : 136 ≤ rem) (hlen2 : rem < 272) :
    ∃ M', Run E ⟨4473, wordAt M ptr :: 4321 :: 0 :: rem :: st :: ptr :: 0x1056 :: 0 :: ptr :: st :: 0x8e0 :: hp ::
          rem :: hp :: q :: sg :: 573 :: st :: sel :: R, M, rds⟩ buf
        ⟨4473, wordAt M' (st + 800) :: 4321 :: 0 :: (rem - 136) :: st :: (st + 800) :: 0x1056 :: 1 :: (st + 800) ::
          st :: 0x8e0 :: hp :: (rem - 136) :: hp :: q :: sg :: 573 :: st :: sel :: R, M', 800⟩
        (encState (Pf (xorBlock S (readMem M ptr 136)))) ∧
      StAt M' st (Pf (xorBlock S (readMem M ptr 136))) ∧ B8 st (st + 936) M' ∧
      readMem M' (st + 800) 136 = padBlock (readMem M (ptr + 136) (rem - 136)) ∧
      (∀ x, x < st ∨ st + 936 ≤ x → M' x = M x) := by
  have hpR : ∀ j, j < 136 → In8 st (st + 800) (ptr + j) := fun j hj => in8_tx ptr 136 j hp1 (by omega) hj
  obtain ⟨hstB, hbB, hfB⟩ := xorblock_mem8 (Nat.le_refl _) M hM ptr hpR (Or.inl (by omega)) S hSt hS
  have hX := xorBlock_lt S hS (readMem M ptr 136) (rm_getD_lt8 hM hpR)
  have hread : readMem (blockMem M st ptr) st 800 = encState (xorBlock S (readMem M ptr 136)) :=
    stAt_read8 (by omega) hbB hstB
  have r1 := xor_chain 0x1056 0 ptr st 0x8e0 hp rem hp q sg 573 st sel C rem st ptr R M rds buf (by omega) (by omega)
    (by omega)
  have r2 := L20d.T.xPad E hp hh fw mx C (swar (wordAt (blockMem4 M st ptr) (ptr + 104))) 0xffffffffffffffff 512 st
    0 ptr st 0x8e0 hp rem hp q sg 573 st sel R (blockMem4 M st ptr) rds buf
    (encState (Pf (xorBlock S (readMem M ptr 136))))
    (by
      rw [Rec.wadd_small st 512 (by omega)]
      show E.toEnv.call hp (readMem (blockMem M st ptr) st 800) = _
      rw [hread]
      exact hperm _ hX)
    (by rw [encState_length]; decide) rfl
    (by rw [wadd_m136 rem hlen1 (by omega), if_pos (by omega)]; decide)
  rw [Rec.wadd_small st 512 (by omega),
    List.take_of_length_le (by rw [encState_length]; exact Nat.le_refl _), encState_length] at r2
  generalize hBM : mstore (blockMem4 M st ptr) (st + 512) (wxor (wordAt (blockMem4 M st ptr) (st + 512))
    (wand (swar (wordAt (blockMem4 M st ptr) (ptr + 104))) 0xffffffffffffffff)) = BM at r2
  have eBM : BM = blockMem M st ptr := by rw [← hBM]; rfl
  subst eBM
  generalize hS1 : Pf (xorBlock S (readMem M ptr 136)) = S1 at r2 ⊢
  have hS1l : ∀ i, S1 i < 2^64 := by rw [← hS1]; exact hPl _ hX
  generalize hM1 : writeMem (blockMem M st ptr) st (encState S1) = M1 at r2
  have hf1 : ∀ x, x < st ∨ st + 800 ≤ x → M1 x = M x := by
    intro x hx
    rw [← hM1, wm_out _ _ _ _ (by rw [encState_length]; omega)]
    exact hfB x (by omega)
  have hSt1 : StAt M1 st S1 := by
    rw [← hM1]; exact stAt_write _ st _ (fun i => Nat.lt_of_lt_of_le (hS1l i) (by decide))
  have hb1 : B8 st (st + 800) M1 := by rw [← hM1]; exact b8_wm hbB _ _ (encState_lt _)
  have hfp1 : wordAt M1 64 = st + 800 := by
    rw [← hfp]; exact Rec.wordAt_congr _ _ _ (fun j hj => hf1 _ (by omega))
  rw [hfp1, Rec.wadd_small ptr 136 (by omega), wadd_m136 rem hlen1 (by omega),
    Rec.wadd_small (st + 800) (rem - 136) (by omega), Rec.wadd_small (st + 800) 104 (by omega),
    Rec.wadd_small (st + 800) 0 (by omega), Nat.add_zero, if_pos (show rem - 136 < 136 by omega)] at r2
  simp only [Nat.reduceMod] at r2
  have hZl : ((List.range 136).map fun i => (E.toEnv.cd (E.cdsize + i)).toNat).length = 136 := by simp
  have hZ : ∀ i, i < 136 → ((List.range 136).map fun i => (E.toEnv.cd (E.cdsize + i)).toNat).getD i 0 = 0 :=
    fun i hi => zeros_cd E cdz 136 i hi
  obtain ⟨hpad, hbP, hfP⟩ := pad_mem8 M1 hb1 (ptr + 136) (rem - 136) _ hZl hZ (by omega) (by omega) (by omega)
    (by omega)
  have r2' : Run E ⟨4462, swar (wordAt (blockMem4 M st ptr) (ptr + 104)) :: 0xffffffffffffffff :: 512 :: st ::
        0x1056 :: 0 :: ptr :: st :: 0x8e0 :: hp :: rem :: hp :: q :: sg :: 573 :: st :: sel :: R, blockMem4 M st ptr,
        rds⟩ buf
      ⟨4473, wordAt (padMem M1 (st + 800) (ptr + 136) (rem - 136)
          ((List.range 136).map fun i => (E.toEnv.cd (E.cdsize + i)).toNat)) (st + 800) :: 4321 :: 0 :: (rem - 136) ::
          st :: (st + 800) :: 0x1056 :: 1 :: (st + 800) :: st :: 0x8e0 :: hp :: (rem - 136) :: hp :: q :: sg :: 573 ::
          st :: sel :: R,
        padMem M1 (st + 800) (ptr + 136) (rem - 136) ((List.range 136).map fun i => (E.toEnv.cd (E.cdsize + i)).toNat),
        800⟩ (encState S1) := r2
  have eR : readMem M1 (ptr + 136) (rem - 136) = readMem M (ptr + 136) (rem - 136) :=
    rm_ext _ _ _ _ _ (fun j hj => hf1 _ (by omega))
  refine ⟨_, run_trans r1 r2', ?_, hbP, by rw [hpad, eR], ?_⟩
  · exact stAt_frame M1 _ st S1 hSt1 (fun x h1 h2 => hfP x (by omega))
  · intro x hx
    rw [hfP x (by omega), hf1 x (by omega)]

/-- The padded block (at st + 800, 96 ≤ rem < 136 bytes of input left), the end of the absorption, the two output
    words at q + 32 and q (μ), and the helper on the 832 bytes at q, to pc 2419. `hcall` is the helper's answer on
    every memory that holds μ at q and agrees with M outside [q, q + 64) and [st, st + 800). -/
theorem block_last (C : VCode44 E hp hh fw mx) (Pf : (Nat → Nat) → Nat → Nat)
    (hperm : ∀ S, (∀ i, S i < 2^64) → E.toEnv.call hp (encState S) = some (encState (Pf S)))
    (hPl : ∀ S, (∀ i, S i < 2^64) → ∀ i, Pf S i < 2^64)
    (st rem q sg sel : Nat) (R : List Nat) (M : Nat → Nat) (rds : Nat) (buf : List Nat) (S : Nat → Nat)
    (hM : B8 st (st + 936) M) (hSt : StAt M st S) (hS : ∀ i, S i < 2^64) (hst1 : q + 64 ≤ st) (hst2 : st < 2^32)
    (hlen1 : 96 ≤ rem) (out : List Nat)
    (hcall : ∀ N : Nat → Nat, readMem N q 64 = squeeze (Pf (xorBlock S (readMem M (st + 800) 136))) 64 →
      (∀ x, (x < q ∨ q + 64 ≤ x) → (x < st ∨ st + 800 ≤ x) → N x = M x) →
      E.toEnv.call hp (readMem N q 832) = some out) :
    ∃ N, Run E ⟨4473, wordAt M (st + 800) :: 4321 :: 0 :: rem :: st :: (st + 800) :: 0x1056 :: 1 :: (st + 800) :: st ::
          0x8e0 :: hp :: rem :: hp :: q :: sg :: 573 :: st :: sel :: R, M, rds⟩ buf
        ⟨2419, 1 :: sg :: 573 :: sel :: R, writeMem N 0 (out.take 32), out.length⟩ out ∧
      readMem N q 64 = squeeze (Pf (xorBlock S (readMem M (st + 800) 136))) 64 ∧
      (∀ x, (x < q ∨ q + 64 ≤ x) → (x < st ∨ st + 800 ≤ x) → N x = M x) := by
  have hpR : ∀ j, j < 136 → In8 st (st + 936) (st + 800 + j) := fun j hj => Or.inr ⟨by omega, by omega⟩
  obtain ⟨hstB, hbB, hfB⟩ := xorblock_mem8 (by omega) M hM (st + 800) hpR (Or.inr (Nat.le_refl _)) S hSt hS
  have hX := xorBlock_lt S hS (readMem M (st + 800) 136) (rm_getD_lt8 hM hpR)
  have hread : readMem (blockMem M st (st + 800)) st 800 = encState (xorBlock S (readMem M (st + 800) 136)) :=
    stAt_read8 (by omega) hbB hstB
  have r1 := xor_chain 0x1056 1 (st + 800) st 0x8e0 hp rem hp q sg 573 st sel C rem st (st + 800) R M rds buf
    (by omega) (by omega) hlen1
  generalize hS' : Pf (xorBlock S (readMem M (st + 800) 136)) = S' at hcall ⊢
  have hS'l : ∀ i, S' i < 2^64 := by rw [← hS']; exact hPl _ hX
  have r2 := L20d.T.xExit E hp hh fw mx C (swar (wordAt (blockMem4 M st (st + 800)) (st + 800 + 104)))
    0xffffffffffffffff 512 st 1 (st + 800) st hp rem hp q sg 573 st sel R (blockMem4 M st (st + 800)) rds buf
    (encState S')
    (by
      rw [Rec.wadd_small st 512 (by omega)]
      show E.toEnv.call hp (readMem (blockMem M st (st + 800)) st 800) = _
      rw [hread, ← hS']
      exact hperm _ hX)
    (by rw [encState_length]; decide) (by decide)
  rw [Rec.wadd_small st 512 (by omega),
    List.take_of_length_le (by rw [encState_length]; exact Nat.le_refl _), encState_length] at r2
  generalize hBM : mstore (blockMem4 M st (st + 800)) (st + 512) (wxor (wordAt (blockMem4 M st (st + 800)) (st + 512))
    (wand (swar (wordAt (blockMem4 M st (st + 800)) (st + 800 + 104))) 0xffffffffffffffff)) = BM at r2
  have eBM : BM = blockMem M st (st + 800) := by rw [← hBM]; rfl
  subst eBM
  generalize hMf : writeMem (blockMem M st (st + 800)) st (encState S') = Mf at r2
  simp (disch := omega) only [ws32, Rec.wadd_small] at r2
  have hStF : StAt Mf st S' := by
    rw [← hMf]; exact stAt_write _ st _ (fun i => Nat.lt_of_lt_of_le (hS'l i) (by decide))
  have hfF : ∀ x, x < st ∨ st + 800 ≤ x → Mf x = M x := by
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
  rw [e4, e5, e6, e7] at r2
  -- the second output word
  have r3 := rev_g C (pack (S' 4) (S' 5) (S' 6) (S' 7)) (32 :: hp :: q :: sg :: 573 :: st :: sel :: R) Mf 800
    (encState S')
  have r4 := L20d.T.sq32 E hp hh fw mx C (swar (pack (S' 4) (S' 5) (S' 6) (S' 7))) hp q sg 573 st sel R Mf 800
    (encState S')
  rw [nx32] at r4
  simp (disch := omega) only [ws0, Rec.wadd_small, Nat.add_zero] at r4
  generalize hMg : mstore Mf (q + 32) (swar (pack (S' 4) (S' 5) (S' 6) (S' 7))) = Mg at r4
  have hStG : StAt Mg st S' :=
    stAt_frame Mf Mg st S' hStF (fun x h1 h2 => by rw [← hMg]; exact Rec.mstore_out _ _ _ _ (by omega))
  have g0 : wordAt Mg st = S' 0 := by have := hStG 0 (by decide); rwa [Nat.mul_zero, Nat.add_zero] at this
  have g1 : wordAt Mg (st + 32) = S' 1 := hStG 1 (by decide)
  have g2 : wordAt Mg (st + 32 + 32) = S' 2 := by
    have := hStG 2 (by decide); rwa [show st + 32 * 2 = st + 32 + 32 by omega] at this
  have g3 : wordAt Mg (st + 32 + 64) = S' 3 := by
    have := hStG 3 (by decide); rwa [show st + 32 * 3 = st + 32 + 64 by omega] at this
  rw [g0, g1, g2, g3] at r4
  -- the first output word and the helper on μ ‖ w1
  have r5 := rev_g C (pack (S' 0) (S' 1) (S' 2) (S' 3)) (0 :: hp :: q :: sg :: 573 :: st :: sel :: R) Mg 800
    (encState S')
  have hfr : ∀ x, (x < q ∨ q + 64 ≤ x) → (x < st ∨ st + 800 ≤ x) →
      mstore Mg q (swar (pack (S' 0) (S' 1) (S' 2) (S' 3))) x = M x := by
    intro x h1 h2
    rw [Rec.mstore_out _ _ _ _ (by omega), ← hMg, Rec.mstore_out _ _ _ _ (by omega), hfF x h2]
  have hmu : readMem (mstore Mg q (swar (pack (S' 0) (S' 1) (S' 2) (S' 3)))) q 64 = squeeze S' 64 := by
    rw [← hMg]; exact sq_mem Mf S' hS'l q
  have r6 := L20d.T.sq0 E hp hh fw mx C (swar (pack (S' 0) (S' 1) (S' 2) (S' 3))) hp q sg 573 st sel R Mg 800
    (encState S') out
    (by rw [Rec.wadd_small q 0 (by omega), Nat.add_zero]; exact hcall _ hmu hfr)
  rw [Rec.wadd_small q 0 (by omega), Nat.add_zero] at r6
  exact ⟨_, run_trans r1 (run_trans r2 (run_trans r3 (run_trans r4 (run_trans r5 r6)))), hmu, hfr⟩

end

end L21b
