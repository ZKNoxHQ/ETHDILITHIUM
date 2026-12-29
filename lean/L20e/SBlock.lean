/- SPDX-License-Identifier: MIT
   L20e: the absorb loop of the sponge of the generic ML-DSA-87 verifier on the transcript at 160 (the 800-byte
   path), the port of KS `Host/SpRun.lean` `block_full` and `Host/Ctx800.lean` `blocks_run` to a memory whose
   cells are bytes on `In8 st` only (L20e/SMem.lean). -/
import L20e.SMem
import MLDSA.KS.Host.Ctx800

set_option autoImplicit false
set_option maxHeartbeats 400000

namespace L20e.S
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Q MLDSA.KS.Host L17b

theorem wadd_m136 (len : Nat) (h : 136 ≤ len) (hl : len < 2^64) :
    wadd len 0xffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffff78 = len - 136 := by
  show (len + 0xffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffff78) % 2^256 = len - 136
  omega

section
variable {E : Env3} {hp hh fw mx : Nat}

/-- A full block of the transcript, from the head of the absorb loop back to it: the state words at st hold the
    permutation of the state XORed with the block at ptr. -/
theorem block_full8 (C : VCode87 E hp hh fw mx) (Pf : (Nat → Nat) → Nat → Nat)
    (hperm : ∀ S, (∀ i, S i < 2^64) → E.toEnv.call hp (encState S) = some (encState (Pf S)))
    (hPl : ∀ S, (∀ i, S i < 2^64) → ∀ i, Pf S i < 2^64)
    (st ptr len : Nat) (R : List Nat) (M : Nat → Nat) (rds : Nat) (buf : List Nat) (S : Nat → Nat)
    (hM : B8 st (st + 800) M) (hSt : StAt M st S) (hS : ∀ i, S i < 2^64) (hst1 : 960 ≤ st) (hst2 : st < 2^32)
    (hp1 : 160 ≤ ptr) (hp2 : ptr + 136 ≤ 960) (hl : len < 2^64) (hlen : 136 ≤ len) :
    ∃ M', Run E ⟨6366, ptr :: st :: 3971 :: hp :: len :: R, M, rds⟩ buf
        ⟨6366, (ptr + 136) :: st :: 3971 :: hp :: (len - 136) :: R, M', 800⟩
        (encState (Pf (xorBlock S (readMem M ptr 136)))) ∧
      StAt M' st (Pf (xorBlock S (readMem M ptr 136))) ∧ B8 st (st + 800) M' ∧
      (∀ x, x < st ∨ st + 800 ≤ x → M' x = M x) := by
  have hpR : ∀ j, j < 136 → In8 st (st + 800) (ptr + j) := fun j hj => in8_tx ptr 136 j hp1 hp2 hj
  obtain ⟨hstB, hbB, hfB⟩ := xorblock_mem8 (Nat.le_refl _) M hM ptr hpR (Or.inl (by omega)) S hSt hS
  have hX := xorBlock_lt S hS (readMem M ptr 136) (rm_getD_lt8 hM hpR)
  have hread : readMem (blockMem M st ptr) st 800 = encState (xorBlock S (readMem M ptr 136)) :=
    stAt_read8 (by omega) hbB hstB
  have r1 := sBlkFull E hp hh fw mx C ptr st 3971 hp len R M rds buf (if_neg (by omega))
  rw [Rec.wadd_small ptr 0 (by omega), Nat.add_zero] at r1
  have r2 := xor_chain C len st ptr 0x18f3 ((if len < 136 then 1 else 0) :: ptr :: st :: 3971 :: hp :: len :: R) M rds
    buf (by omega) (by omega) (by omega)
  have r3 := sBlkNext E hp hh fw mx C (swar (wordAt (blockMem4 M st ptr) (ptr + 104))) st
    (if len < 136 then 1 else 0) ptr st hp len R (blockMem4 M st ptr) rds buf
    (encState (Pf (xorBlock S (readMem M ptr 136))))
    (by
      rw [Rec.wadd_small st 512 (by omega)]
      show E.toEnv.call hp (readMem (blockMem M st ptr) st 800) = _
      rw [hread]
      exact hperm _ hX)
    (by rw [encState_length]; decide) (if_neg (by omega))
  rw [Rec.wadd_small st 512 (by omega), Rec.wadd_small ptr 136 (by omega), wadd_m136 len hlen hl,
    List.take_of_length_le (by rw [encState_length]; exact Nat.le_refl _), encState_length] at r3
  refine ⟨writeMem (blockMem M st ptr) st (encState (Pf (xorBlock S (readMem M ptr 136)))),
    run_trans r1 (run_trans r2 r3), ?_, ?_, ?_⟩
  · exact stAt_write _ st _ (fun i => Nat.lt_of_lt_of_le (hPl _ hX i) (by decide))
  · exact b8_wm hbB _ _ (encState_lt _)
  · intro x hx
    rw [wm_out _ _ _ _ (by rw [encState_length]; omega)]
    exact hfB x (by omega)

theorem absorbM_lt8 (Pf : (Nat → Nat) → Nat → Nat) (hPl : ∀ S, (∀ i, S i < 2^64) → ∀ i, Pf S i < 2^64) (st : Nat) :
    ∀ (n : Nat) (S : Nat → Nat) (M : Nat → Nat) (ptr : Nat), B8 st (st + 800) M → 160 ≤ ptr → ptr + 136 * n ≤ 960 →
      (∀ i, S i < 2^64) → ∀ i, absorbM Pf n S M ptr i < 2^64 := by
  intro n
  induction n with
  | zero => intro S M ptr _ _ _ hS; exact hS
  | succ n ih =>
    intro S M ptr hM h1 h2 hS
    exact ih _ M (ptr + 136) hM (by omega) (by omega)
      (hPl _ (xorBlock_lt S hS _ (rm_getD_lt8 hM (fun j hj => in8_tx ptr 136 j h1 (by omega) hj))))

/-- n full blocks, from the head of the absorb loop back to it. -/
theorem blocks_run8 (C : VCode87 E hp hh fw mx) (Pf : (Nat → Nat) → Nat → Nat)
    (hperm : ∀ S, (∀ i, S i < 2^64) → E.toEnv.call hp (encState S) = some (encState (Pf S)))
    (hPl : ∀ S, (∀ i, S i < 2^64) → ∀ i, Pf S i < 2^64) (st : Nat) (R : List Nat) (hst1 : 960 ≤ st)
    (hst2 : st < 2^32) :
    ∀ (n : Nat) (ptr len : Nat) (M : Nat → Nat) (rds : Nat) (buf : List Nat) (S : Nat → Nat),
      B8 st (st + 800) M → StAt M st S → (∀ i, S i < 2^64) → 160 ≤ ptr → ptr + 136 * n ≤ 960 → len < 2^64 → 136 * n ≤ len →
      ∃ M' rds' buf', Run E ⟨6366, ptr :: st :: 3971 :: hp :: len :: R, M, rds⟩ buf
          ⟨6366, (ptr + 136 * n) :: st :: 3971 :: hp :: (len - 136 * n) :: R, M', rds'⟩ buf' ∧
        StAt M' st (absorbM Pf n S M ptr) ∧ B8 st (st + 800) M' ∧ (∀ x, x < st ∨ st + 800 ≤ x → M' x = M x) := by
  intro n
  induction n with
  | zero =>
    intro ptr len M rds buf S hM hSt _ _ _ _ _
    exact ⟨M, rds, buf, fun m => ⟨m, reach4_refl _ _⟩, hSt, hM, fun _ _ => rfl⟩
  | succ n ih =>
    intro ptr len M rds buf S hM hSt hS hp1 hp2 hl hlen
    obtain ⟨M1, r1, hSt1, hM1, hf1⟩ := block_full8 C Pf hperm hPl st ptr len R M rds buf S hM hSt hS hst1 hst2
      hp1 (by omega) hl (by omega)
    obtain ⟨M2, rds2, buf2, r2, hSt2, hM2, hf2⟩ := ih (ptr + 136) (len - 136) M1 800 _
      (Pf (xorBlock S (readMem M ptr 136))) hM1 hSt1
      (hPl _ (xorBlock_lt S hS _ (rm_getD_lt8 hM (fun j hj => in8_tx ptr 136 j hp1 (by omega) hj))))
      (by omega) (by omega) (by omega) (by omega)
    refine ⟨M2, rds2, buf2, ?_, ?_, hM2, fun x hx => by rw [hf2 x hx, hf1 x hx]⟩
    · have r := run_trans r1 r2
      rw [show ptr + 136 + 136 * n = ptr + 136 * (n + 1) by omega,
        show len - 136 - 136 * n = len - 136 * (n + 1) by omega] at r
      exact r
    · rw [absorbM_congr Pf n _ M M1 (ptr + 136) (fun x h1 h2 => hf1 x (by omega))] at hSt2
      exact hSt2

theorem nx32 : wand 0xffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffe0 (wadd 0xffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffff 32) = 0 := by decide
theorem nx0 : wand 0xffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffe0 (wadd 0xffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffff 0) = 0xffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffe0 := by decide

/-- The last block (96 ≤ len < 136 bytes at ptr), padded at the free pointer st + 800, the two output words at P
    and P + 32 (μ), and the helper on the 1088 bytes at P, to pc 4118. `hcall` is the helper's answer on every
    memory that holds μ at P and agrees with M outside [P, P + 64) and [st, st + 936). -/
theorem block_last8 (C : VCode87 E hp hh fw mx) (Pf : (Nat → Nat) → Nat → Nat)
    (hperm : ∀ S, (∀ i, S i < 2^64) → E.toEnv.call hp (encState S) = some (encState (Pf S)))
    (hPl : ∀ S, (∀ i, S i < 2^64) → ∀ i, Pf S i < 2^64)
    (cdz : ∀ i, E.cdsize ≤ i → E.toEnv.cd i = 0)
    (st ptr len P sg sel : Nat) (R : List Nat) (M : Nat → Nat) (rds : Nat) (buf : List Nat) (S : Nat → Nat)
    (hM : B8 st (st + 800) M) (hSt : StAt M st S) (hS : ∀ i, S i < 2^64) (hst1 : P + 1088 ≤ st) (hst2 : st < 2^32)
    (hP : 960 ≤ P) (hfp : wordAt M 64 = st + 800) (hlen1 : 96 ≤ len) (hlen2 : len < 136) (hp1 : 160 ≤ ptr)
    (hp2 : ptr + len ≤ 960) (out : List Nat)
    (hcall : ∀ N : Nat → Nat, readMem N P 64 = squeeze (Pf (xorBlock S (padBlock (readMem M ptr len)))) 64 →
      (∀ x, (x < P ∨ P + 64 ≤ x) → (x < st ∨ st + 936 ≤ x) → N x = M x) →
      E.toEnv.call hp (readMem N P 0x440) = some out) :
    ∃ N, Run E ⟨6366, ptr :: st :: 3971 :: hp :: len :: hp :: P :: sg :: 576 :: st :: sel :: R, M, rds⟩ buf
        ⟨4118, 1 :: sg :: 576 :: sel :: R, writeMem N 0 (out.take 64), out.length⟩ out ∧
      readMem N P 64 = squeeze (Pf (xorBlock S (padBlock (readMem M ptr len)))) 64 ∧
      (∀ x, (x < P ∨ P + 64 ≤ x) → (x < st ∨ st + 936 ≤ x) → N x = M x) := by
  -- the padded block at the free pointer
  have hZl : ((List.range 136).map fun i => (E.toEnv.cd (E.cdsize + i)).toNat).length = 136 := by simp
  have hZ : ∀ i, i < 136 → ((List.range 136).map fun i => (E.toEnv.cd (E.cdsize + i)).toNat).getD i 0 = 0 :=
    fun i hi => zeros_cd E cdz 136 i hi
  obtain ⟨hpad, hbP, hfP⟩ := pad_mem8 M hM ptr len _ hZl hZ hlen2 hp1 hp2 (by omega)
  have r1 := sBlkLast E hp hh fw mx C ptr st 3971 hp len (hp :: P :: sg :: 576 :: st :: sel :: R) M rds buf
    (by rw [if_pos hlen2]; decide)
  rw [hfp] at r1
  simp (disch := omega) only [Rec.wadd_small, Nat.add_zero, Nat.reduceMod] at r1
  have r1' : Run E ⟨6366, ptr :: st :: 3971 :: hp :: len :: hp :: P :: sg :: 576 :: st :: sel :: R, M, rds⟩ buf
      ⟨6678, wordAt (padMem M (st + 800) ptr len ((List.range 136).map fun i => (E.toEnv.cd (E.cdsize + i)).toNat))
          (st + 800) :: 6526 :: 0 :: len :: st :: (st + 800) :: 0x18f3 :: (if len < 136 then 1 else 0) :: (st + 800) ::
          st :: 3971 :: hp :: len :: hp :: P :: sg :: 576 :: st :: sel :: R,
        padMem M (st + 800) ptr len ((List.range 136).map fun i => (E.toEnv.cd (E.cdsize + i)).toNat), rds⟩ buf := r1
  clear r1
  generalize hPM : padMem M (st + 800) ptr len ((List.range 136).map fun i => (E.toEnv.cd (E.cdsize + i)).toNat) = PM
    at r1' hpad hbP hfP
  -- the block on the state
  have hStP : StAt PM st S := stAt_frame M PM st S hSt (fun x h1 h2 => hfP x (by omega))
  obtain ⟨hstB, hbB, hfB⟩ := xorblock_mem8 (by omega) PM hbP (st + 800) (fun j hj => Or.inr ⟨by omega, by omega⟩)
    (Or.inr (Nat.le_refl _)) S hStP hS
  rw [hpad] at hstB
  have hX : ∀ i, xorBlock S (padBlock (readMem M ptr len)) i < 2^64 := by
    rw [← hpad]
    exact xorBlock_lt S hS _ (rm_getD_lt8 hbP (fun j hj => Or.inr ⟨by omega, by omega⟩))
  have hread : readMem (blockMem PM st (st + 800)) st 800 = encState (xorBlock S (padBlock (readMem M ptr len))) :=
    stAt_read8 (by omega) hbB hstB
  have r2 := xor_chain C len st (st + 800) 0x18f3
    ((if len < 136 then 1 else 0) :: (st + 800) :: st :: 3971 :: hp :: len :: hp :: P :: sg :: 576 :: st :: sel :: R)
    PM rds buf (by omega) (by omega) hlen1
  generalize hS' : Pf (xorBlock S (padBlock (readMem M ptr len))) = S' at hcall ⊢
  have hS'l : ∀ i, S' i < 2^64 := by rw [← hS']; exact hPl _ hX
  have r3 := sBlkDone E hp hh fw mx C (swar (wordAt (blockMem4 PM st (st + 800)) (st + 800 + 104))) st
    (if len < 136 then 1 else 0) (st + 800) st hp len hp P sg 576 st (sel :: R) (blockMem4 PM st (st + 800)) rds buf
    (encState S')
    (by
      rw [Rec.wadd_small st 512 (by omega)]
      show E.toEnv.call hp (readMem (blockMem PM st (st + 800)) st 800) = _
      rw [hread, ← hS']
      exact hperm _ hX)
    (by rw [encState_length]; decide) (by rw [if_pos hlen2]; decide)
  rw [List.take_of_length_le (by rw [encState_length]; exact Nat.le_refl _), encState_length] at r3
  simp (disch := omega) only [ws32, Rec.wadd_small] at r3
  generalize hMf : writeMem (blockMem PM st (st + 800)) st (encState S') = Mf
  have r3' : Run E ⟨6667, swar (wordAt (blockMem4 PM st (st + 800)) (st + 800 + 104)) :: 0xffffffffffffffff :: 512 ::
        st :: 0x18f3 :: (if len < 136 then 1 else 0) :: (st + 800) :: st :: 3971 :: hp :: len :: hp :: P :: sg :: 576 ::
        st :: sel :: R, blockMem4 PM st (st + 800), rds⟩ buf
      ⟨6678, wor (wor (wshl 192 (wordAt Mf (st + 128))) (wshl 128 (wordAt Mf (st + 128 + 32))))
          (wor (wshl 64 (wordAt Mf (st + 128 + 64))) (wordAt Mf (st + 128 + 96))) :: 0xfb2 :: 32 :: hp :: P :: sg ::
          576 :: st :: sel :: R, Mf, 800⟩ (encState S') := by
    rw [← hMf]; exact r3
  clear r3
  have hStF : StAt Mf st S' := by
    rw [← hMf]; exact stAt_write _ st _ (fun i => Nat.lt_of_lt_of_le (hS'l i) (by decide))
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
  have r4 := rev_c C (pack (S' 4) (S' 5) (S' 6) (S' 7)) (32 :: hp :: P :: sg :: 576 :: st :: sel :: R) Mf 800
    (encState S')
  have r5 := sSq1 E hp hh fw mx C (swar (pack (S' 4) (S' 5) (S' 6) (S' 7))) 32 hp P sg 576 st sel R Mf 800
    (encState S') (by decide)
  rw [nx32] at r5
  simp (disch := omega) only [ws0, Rec.wadd_small, Nat.add_zero] at r5
  generalize hMg : mstore Mf (P + 32) (swar (pack (S' 4) (S' 5) (S' 6) (S' 7))) = Mg at r5
  have hStG : StAt Mg st S' :=
    stAt_frame Mf Mg st S' hStF (fun x h1 h2 => by rw [← hMg]; exact Rec.mstore_out _ _ _ _ (by omega))
  have g0 : wordAt Mg st = S' 0 := by have := hStG 0 (by decide); rwa [Nat.mul_zero, Nat.add_zero] at this
  have g1 : wordAt Mg (st + 32) = S' 1 := hStG 1 (by decide)
  have g2 : wordAt Mg (st + 32 + 32) = S' 2 := by
    have := hStG 2 (by decide); rwa [show st + 32 * 2 = st + 32 + 32 by omega] at this
  have g3 : wordAt Mg (st + 32 + 64) = S' 3 := by
    have := hStG 3 (by decide); rwa [show st + 32 * 3 = st + 32 + 64 by omega] at this
  rw [g0, g1, g2, g3] at r5
  -- the first output word and the helper on μ ‖ w1
  have r6 := rev_c C (pack (S' 0) (S' 1) (S' 2) (S' 3)) (0 :: hp :: P :: sg :: 576 :: st :: sel :: R) Mg 800
    (encState S')
  have hfr : ∀ x, (x < P ∨ P + 64 ≤ x) → (x < st ∨ st + 936 ≤ x) →
      mstore Mg P (swar (pack (S' 0) (S' 1) (S' 2) (S' 3))) x = M x := by
    intro x h1 h2
    rw [Rec.mstore_out _ _ _ _ (by omega), ← hMg, Rec.mstore_out _ _ _ _ (by omega), hfF x (by omega)]
    exact hfP x (by omega)
  have hmu : readMem (mstore Mg P (swar (pack (S' 0) (S' 1) (S' 2) (S' 3)))) P 64 = squeeze S' 64 := by
    rw [← hMg]; exact sq_mem Mf S' hS'l P
  have r7 := sSq0 E hp hh fw mx C (swar (pack (S' 0) (S' 1) (S' 2) (S' 3))) 0 hp P sg 576 st sel R Mg 800
    (encState S') out (by decide)
    (by rw [Rec.wadd_small P 0 (by omega), Nat.add_zero]; exact hcall _ hmu hfr)
  rw [Rec.wadd_small P 0 (by omega), Nat.add_zero] at r7
  exact ⟨_, run_trans r1' (run_trans r2 (run_trans r3' (run_trans r4 (run_trans r5 (run_trans r6 r7))))), hmu, hfr⟩

end

end L20e.S
