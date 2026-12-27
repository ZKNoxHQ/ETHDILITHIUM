/- SPDX-License-Identifier: MIT
   L5h: `verify(bytes,bytes,bytes,bytes)` of DFQ44X2 on a transcript of exactly 800 bytes (port of
   MLDSA/KS/Host/Ctx800.lean).

   The helper reads an input of 800 bytes as a raw permutation, so the host hashes such a transcript
   through its own sponge: five full blocks, the padded block of 120 bytes, and the first two words of
   output. `Host.Perm800` (unchanged from DFQ65X2) states what this path assumes: the helper answers the
   800 bytes of a state with the permuted state, the function H of `HostEnv44` is the sponge of this
   permutation on inputs of 800 bytes, and the calldata reads as zero past its end.

   blocks_run44: n full blocks.
   u1_facts44: the memory after the directory and tr are copied.
   mu_run800_44: from the end of the decode stage (21827) to the challenge stage (22040), with the root
     size test (Evm5), and the first 64 bytes of `shakeP P` of the transcript at 2496.
   mu_800_44: this run as the stage `MuRun44`. -/
import L5h.SpRun44
import L5h.CtxCore44
import MLDSA.KS.Host.Ctx800

set_option autoImplicit false

namespace MLDSA.KS.H44
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Evm5 MLDSA.KS.Q
open MLDSA.KS.Host (Perm800 absorbM absorbM_congr absorbM_lt absorbN_mem StAt encState xorBlock xorBlock_lt
  rm_getD_lt shakeP absorb map_lt getD_range_map bt_zero wsub_ne)
open MLDSA.KS.Dec (bt)

/-- n full blocks, from the head of the loop back to it. -/
theorem blocks_run44 (E : Env3) (impl helper hash fw : Nat) (C : HostCode E impl helper hash fw)
    (P : (Nat → Nat) → Nat → Nat) (hp : Nat)
    (hperm : ∀ S, (∀ i, S i < 2^64) → E.toEnv.call hp (encState S) = some (encState (P S)))
    (hPl : ∀ S, (∀ i, S i < 2^64) → ∀ i, P S i < 2^64) (fwv sg st sel : Nat) (R : List Nat) (hst : st < 2^64) :
    ∀ (n : Nat) (ptr len : Nat) (M : Nat → Nat) (rds : Nat) (buf : List Nat) (S : Nat → Nat),
      (∀ x, M x < 256) → StAt M st S → (∀ i, S i < 2^64) → ptr + 136 * n < 2^64 → len < 2^64 →
      (ptr + 136 * n ≤ st ∨ st + 800 ≤ ptr) → 136 * n ≤ len →
      ∃ M' rds' buf', Run E ⟨21906, ptr :: fwv :: hp :: st :: sg :: 0x2d00 :: len :: sel :: R, M, rds⟩ buf
          ⟨21906, (ptr + 136 * n) :: fwv :: hp :: st :: sg :: 0x2d00 :: (len - 136 * n) :: sel :: R, M', rds'⟩ buf' ∧
        StAt M' st (absorbM P n S M ptr) ∧ (∀ x, M' x < 256) ∧ (∀ x, x < st ∨ st + 800 ≤ x → M' x = M x) := by
  intro n
  induction n with
  | zero =>
    intro ptr len M rds buf S hM hSt _ _ _ _ _
    exact ⟨M, rds, buf, fun m => ⟨m, reach4_refl _ _⟩, hSt, hM, fun _ _ => rfl⟩
  | succ n ih =>
    intro ptr len M rds buf S hM hSt hS hp1 hl hd hlen
    obtain ⟨M1, r1, hSt1, hM1, hf1⟩ := block_full44 E impl helper hash fw C P hp hperm hPl ptr fwv sg st len sel R M rds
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


section
attribute [local irreducible] mstore writeMem readMem

/-- The memory after the directory and tr are copied: bytes, the root address, the directory, and what
    is left unchanged. -/
theorem u1_facts44 (E : Env3) (mem : Nat → Nat) (hmem : ∀ a, mem a < 256) (hx : ∀ i, E.extcode (E.sload 0) i < 256) :
    (∀ a, u1 E mem a < 256) ∧
    (∀ i, i < 32 → u1 E mem (2336 + i) = bt i (E.sload 0)) ∧
    (∀ i, i < 128 → u1 E mem (2368 + i) = E.extcode (E.sload 0) (17898 + i)) ∧
    ∀ a, (a < 2336 ∨ 2496 ≤ a) → (a < 13728 ∨ 13792 ≤ a) → u1 E mem a = mem a := by
  refine ⟨?_, ?_, ?_, ?_⟩
  · simp only [u1, u0]
    apply Rec.wm_lt _ _ _ _ (Rec.rm_lt _ _ _ ?_)
    · apply Rec.wm_lt _ _ _ _ (map_lt _ _ (fun i => hx _))
      exact Rec.mstore_lt _ _ _ hmem
    · apply Rec.wm_lt _ _ _ _ (map_lt _ _ (fun i => hx _))
      exact Rec.mstore_lt _ _ _ hmem
  · intro i hi
    simp only [u1, u0]
    memr
  · intro i hi
    simp only [u1, u0]
    memr
  · intro a h1 h2
    simp only [u1, u0]
    memr

end

/-- A transcript of 800 bytes: from the end of the decode stage to the challenge stage. The first 64
    bytes of the sponge of the transcript are at 2496; the memory that the stage and the tail read is
    the one of the other path. -/
theorem mu_run800_44 (E : Env3) (xs : Nat → Nat) (impl helper hash fw : Nat) (C : HostCode E impl helper hash fw)
    (H : List Nat → List Nat) (P : (Nat → Nat) → Nat → Nat) (Y : Perm800 E H helper P) (sg fwv sel : Nat)
    (R : List Nat) (M1 : Nat → Nat) (rds : Nat) (buf : List Nat) (hM1 : ∀ a, M1 a < 256)
    (hsz : xs (E.sload 0) = 18026)
    (htl : wordAt M1 0x3580 = 800) (hfp : wordAt M1 64 = 0x5de0) (hx : ∀ i, E.extcode (E.sload 0) i < 256) :
    ∃ M2 rds2 buf2, Run5 E xs ⟨21827, 0x2d00 :: helper :: sg :: fwv :: 584 :: sel :: R, M1, rds⟩ buf
        ⟨22040, 0x2d00 :: fwv :: helper :: sg :: sel :: R, M2, rds2⟩ buf2 ∧
      (∀ a, M2 a < 256) ∧ readMem M2 2496 64 = shakeP P (readMem (u1 E M1) 0x35a0 800) 64 ∧
      (∀ i, i < 32 → M2 (2336 + i) = bt i (E.sload 0)) ∧
      (∀ i, i < 128 → M2 (2368 + i) = E.extcode (E.sload 0) (17898 + i)) ∧
      (∀ a, (2272 ≤ a ∧ a < 2336) ∨ (2560 ≤ a ∧ a < 13728) → M2 a = M1 a) ∧ wordAt M2 64 = 24832 := by
  obtain ⟨hU, hUroot, hUdir, hUfr⟩ := u1_facts44 E M1 hM1 hx
  have eU1 : wordAt (u1 E M1) 0x3580 = 800 := by
    rw [← htl]
    exact Rec.wordAt_congr _ _ _ (fun j hj => hUfr _ (by omega) (by omega))
  have eU2 : wordAt (u1 E M1) 64 = 0x5de0 := by
    rw [← hfp]
    exact Rec.wordAt_congr _ _ _ (fun j hj => hUfr _ (by omega) (by omega))
  have q1 := run5_of_run E xs (pDirC E impl helper hash fw C helper sg fwv sel R M1 rds buf)
  have q2 := dir_extsize E xs impl helper hash fw C
    (0x466a :: E.sload 0 :: helper :: sg :: fwv :: 0x2d00 :: sel :: R) M1 rds buf (E.sload 0)
  have r0 := pSpInit E impl helper hash fw C (xs (E.sload 0)) (E.sload 0) helper sg fwv sel R M1 rds buf
    (by rw [hsz]; decide)
    (by show wsub (wordAt (u1 E M1) 0x3580) 800 = 0; rw [eU1]; decide)
    (by
      show wor (if 0xffffffffffffffff < wadd (wordAt (u1 E M1) 64) 800 then 1 else 0)
        (if wadd (wordAt (u1 E M1) 64) 800 < wordAt (u1 E M1) 64 then 1 else 0) = 0
      rw [eU2]; decide)
  have r0' : Run E ⟨21843, xs (E.sload 0) :: 0x466a :: E.sload 0 :: helper :: sg :: fwv :: 0x2d00 :: sel :: R, M1, rds⟩
      buf
      ⟨21906, 0x35a0 :: fwv :: helper :: wordAt (u1 E M1) 64 :: sg :: 0x2d00 ::
        wordAt (writeMem (mstore (u1 E M1) 64 (wadd (wordAt (u1 E M1) 64) 800)) (wordAt (u1 E M1) 64)
          ((List.range 800).map fun i => (E.toEnv.cd (E.cdsize + i)).toNat)) 0x3580 :: sel :: R,
        writeMem (mstore (u1 E M1) 64 (wadd (wordAt (u1 E M1) 64) 800)) (wordAt (u1 E M1) 64)
          ((List.range 800).map fun i => (E.toEnv.cd (E.cdsize + i)).toNat), rds⟩ buf := r0
  clear r0
  rw [eU2, show wadd 0x5de0 800 = 24832 by decide] at r0'
  generalize hUe : u1 E M1 = U at r0' hU hUroot hUdir hUfr eU1 eU2
  generalize hM0e : writeMem (mstore U 64 24832) 0x5de0 ((List.range 800).map fun i => (E.toEnv.cd (E.cdsize + i)).toNat)
    = M0 at r0'
  -- the memory at the head of the loop
  have hZb : ∀ v ∈ (List.range 800).map (fun i => (E.toEnv.cd (E.cdsize + i)).toNat), v < 256 :=
    map_lt _ _ (fun i => UInt8.toNat_lt _)
  have hM0 : ∀ x, M0 x < 256 := by rw [← hM0e]; exact Rec.wm_lt _ _ _ (Rec.mstore_lt _ _ _ hU) hZb
  have hf0 : ∀ x, (x < 64 ∨ 96 ≤ x) → (x < 24032 ∨ 24832 ≤ x) → M0 x = U x := by
    intro x h1 h2
    rw [← hM0e, wm_out _ _ _ _ (by simp; omega), Rec.mstore_out _ _ _ _ (by omega)]
  have hSt0 : StAt M0 24032 (fun _ => 0) := by
    intro i hi
    apply Rec.wordAt_bytes _ _ _ (Nat.two_pow_pos _)
    intro j hj
    rw [← hM0e, wm_in _ _ _ _ (by omega) (by simp; omega), getD_range_map 800 _ _ (by omega), Y.cdz _ (by omega), bt_zero]
    rfl
  have hlen0 : wordAt M0 0x3580 = 800 := by
    rw [← eU1]
    exact Rec.wordAt_congr _ _ _ (fun j hj => hf0 _ (by omega) (by omega))
  have hfp0 : wordAt M0 64 = 24832 := by
    apply Rec.wordAt_bytes _ _ _ (by decide)
    intro j hj
    rw [← hM0e, wm_out _ _ _ _ (by simp; omega), Rec.mstore_in _ _ _ _ hj]
  rw [hlen0] at r0'
  -- five full blocks
  obtain ⟨M5, rds5, buf5, r5, hSt5, hM5, hf5⟩ := blocks_run44 E impl helper hash fw C P helper Y.perm Y.lanes fwv sg
    24032 sel R (by decide) 5 0x35a0 800 M0 rds buf (fun _ => 0) hM0 hSt0 (fun _ => Nat.two_pow_pos _) (by decide)
    (by decide) (Or.inl (by decide)) (by decide)
  have hS5 := absorbM_lt P Y.lanes 5 (fun _ => 0) M0 0x35a0 hM0 (fun _ => Nat.two_pow_pos _)
  have hfp5 : wordAt M5 64 = 24832 := by
    rw [← hfp0]
    exact Rec.wordAt_congr _ _ _ (fun j hj => hf5 _ (by omega))
  -- the last block and the output
  obtain ⟨M', r6, hmu, hM', hf'⟩ := block_last44 E impl helper hash fw C P helper Y.perm Y.lanes Y.cdz
    (0x35a0 + 136 * 5) fwv sg 24032 (800 - 136 * 5) sel 24832 R M5 rds5 buf5 _ hM5 hSt5 hS5 (by decide) hfp5
    (by decide) (by decide) (by decide) (Or.inl (by decide)) (Or.inr (by decide)) (by decide)
  have toU : ∀ x, (x < 64 ∨ 96 ≤ x) → (x < 2496 ∨ 2560 ≤ x) → (x < 24032 ∨ 24968 ≤ x) → M' x = U x := by
    intro x h1 h2 h3
    rw [hf' x h2 (by omega) (by omega), hf5 x (by omega), hf0 x h1 (by omega)]
  refine ⟨M', 800, _, run5_trans q1 (run5_trans q2 (run5_of_run E xs (run_trans r0' (run_trans r5 r6)))), hM', ?_,
    ?_, ?_, ?_, ?_⟩
  · rw [hmu]
    unfold shakeP absorb
    rw [rm_length, show (800 : Nat) / 136 = 5 from rfl]
    have e := absorbN_mem P 5 (fun _ => 0) U 0x35a0 120
    rw [show 136 * 5 + 120 = 800 from rfl] at e
    rw [e, absorbM_congr P 5 (fun _ => 0) U M0 0x35a0 (fun x h1 h2 => hf0 x (by omega) (by omega)),
      rm_ext M5 U (0x35a0 + 136 * 5) (0x35a0 + 136 * 5) (800 - 136 * 5)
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

/-- A transcript of 800 bytes: the stage that computes µ is the sponge of the host. -/
theorem mu_800_44 (key : Key) (H : List Nat → List Nat) (E : Env3) (xs : Nat → Nat)
    (impl helper hash fw T : Nat) (callee : List Nat → Env3) (addr : Nat → Nat) (dir : Nat → List UInt8)
    (X : HostEnv44 E xs key H impl helper hash fw T callee addr dir) (P : (Nat → Nat) → Nat → Nat)
    (Y : Perm800 E H helper P) (so : Nat) (msg ctx : Bytes) (h800 : 66 + ctx.length + msg.length = 800) :
    MuRun44 E xs H key helper fw so msg ctx := by
  intro M1 rds buf hM1 tl hfp hT
  rw [h800] at tl hT
  obtain ⟨M2, rds2, buf2, r, hM2, hmu, hroot, hdir, hkeep, hfp2⟩ := mu_run800_44 E xs impl helper hash fw X.host H P
    Y (4 + so + 32) fw 0x67874cf [] M1 rds buf hM1 (by rw [X.root]; exact X.rootSize) tl hfp
    (by rw [X.root]; exact X.codeBytes)
  refine ⟨M2, rds2, buf2, r, hM2, ?_, hroot, hdir, hkeep, by rw [hfp2]; decide, by rw [hfp2]; decide⟩
  have hlen : ((msgN key.tr ctx msg).map UInt8.toNat).length = 800 := by
    have := congrArg List.length hT
    rw [rm_length] at this
    exact this.symm
  rw [hmu, hT, Y.link _ hlen]

end MLDSA.KS.H44
