/- SPDX-License-Identifier: MIT
   L17g (port of L12j and L17e): the refill routine of the generic ML-DSA-87 verifier from its entry (5742) to the byte reversal of the
   sign bytes: the state taken at the free pointer (Q + 11528) and cleared, c~ (64 bytes at (Q + 32)) absorbed as one
   padded block of three words (L14c `short_block3`), the permutation, the helper on c~ (the first 136 bytes of the tape, at (Q + 1848))
   and the polynomial cleared (2048 bytes at (Q + 2048)). Port of KS `Host/RfRun.lean` `rf_absorb (Q := Q)` on the pieces of
   L12j/Paths.lean, for a memory whose cells are bytes outside [96, Q) only (L12j/Mem.lean). -/
import L20e.QRMem

set_option autoImplicit false
set_option maxHeartbeats 400000

namespace L20e.J
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Q MLDSA.KS.Host L17b
open MLDSA.KS.Dec (bt)

open L17g.J (tRf0 tXor0 tXor32 tRf1 tRf2 tOuter tInRej tInAcc tInLast tInDone tInMore tSqN tSqZ tRevA0 tRevA1
  tRevD0 tRevD1 tRevE0 tRevE1)

section
variable {E : Env3} {hp hh fw mx : Nat}

/-! The byte reversal at its three return sites. -/

theorem rev_a (C : VCode87 E hp hh fw mx) (w : Nat) (S : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat) :
    Run E ⟨6678, w :: 6526 :: S, mem, rds⟩ buf ⟨6526, swar w :: S, mem, rds⟩ buf := by
  by_cases h : w = 0
  · subst h
    rw [swar_zero]
    exact tRevA0 E hp hh fw mx C 0 S mem rds buf (by decide)
  · exact tRevA1 E hp hh fw mx C w S mem rds buf (by rw [if_neg h])

theorem rev_d (C : VCode87 E hp hh fw mx) (w : Nat) (S : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat) :
    Run E ⟨6678, w :: 5940 :: S, mem, rds⟩ buf ⟨5940, swar w :: S, mem, rds⟩ buf := by
  by_cases h : w = 0
  · subst h
    rw [swar_zero]
    exact tRevD0 E hp hh fw mx C 0 S mem rds buf (by decide)
  · exact tRevD1 E hp hh fw mx C w S mem rds buf (by rw [if_neg h])

theorem rev_e (C : VCode87 E hp hh fw mx) (w : Nat) (S : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat) :
    Run E ⟨6678, w :: 6086 :: S, mem, rds⟩ buf ⟨6086, swar w :: S, mem, rds⟩ buf := by
  by_cases h : w = 0
  · subst h
    rw [swar_zero]
    exact tRevE0 E hp hh fw mx C 0 S mem rds buf (by decide)
  · exact tRevE1 E hp hh fw mx C w S mem rds buf (by rw [if_neg h])

/-- The first word of the padded block (at (Q + 12328)) is XORed into the four lanes of the state at 34434. -/
theorem xor_step0 {Q : Nat} [hQ : L20e.QB Q] (C : VCode87 E hp hh fw mx) (G : Nat) (R : List Nat) (M : Nat → Nat) (rds : Nat)
    (buf : List Nat) :
    Run E ⟨6526, G :: 0 :: 64 :: (Q + 11528) :: (Q + 12328) :: R, M, rds⟩ buf
      ⟨6678, wordAt (xor4 M (Q + 11528) G) (Q + 12360) :: 6526 :: 32 :: 64 :: (Q + 11528) :: (Q + 12328) :: R, xor4 M (Q + 11528) G, rds⟩ buf := by
  have r := tXor0 E hp hh fw mx C G 64 (Q + 11528) (Q + 12328) R M rds buf (by wq)
  simp only [show wshl 2 0 = 0 by wq, show wadd (Q + 11528) 0 = (Q + 11528) by wq, show wadd (Q + 11528) 32 = (Q + 11560) by wq,
    show wadd (Q + 11528) 64 = (Q + 11592) by wq, show wadd (Q + 11528) 96 = (Q + 11624) by wq, show wadd 32 0 = 32 by wq,
    show wadd (Q + 12328) 32 = (Q + 12360) by wq] at r
  exact r

/-- The second word of the padded block (at (Q + 12360)) is XORed into the lanes 4 to 7 of the state (at (Q + 11656)). -/
theorem xor_step32 {Q : Nat} [hQ : L20e.QB Q] (C : VCode87 E hp hh fw mx) (G : Nat) (R : List Nat) (M : Nat → Nat) (rds : Nat)
    (buf : List Nat) :
    Run E ⟨6526, G :: 32 :: 64 :: (Q + 11528) :: (Q + 12328) :: R, M, rds⟩ buf
      ⟨6678, wordAt (xor4 M (Q + 11656) G) (Q + 12392) :: 6526 :: 64 :: 64 :: (Q + 11528) :: (Q + 12328) :: R, xor4 M (Q + 11656) G, rds⟩ buf := by
  have r := tXor32 E hp hh fw mx C G 64 (Q + 11528) (Q + 12328) R M rds buf (by wq)
  simp only [show wshl 2 32 = 128 by wq, show wadd (Q + 11528) 128 = (Q + 11656) by wq,
    show wadd (Q + 11656) 32 = (Q + 11688) by wq, show wadd (Q + 11656) 64 = (Q + 11720) by wq, show wadd (Q + 11656) 96 = (Q + 11752) by wq,
    show wadd 32 32 = 64 by wq, show wadd (Q + 12328) 64 = (Q + 12392) by wq] at r
  exact r

/-- The memory after the third word of the short block and the bit of lane 16, as the code computes it. -/
def shortMem3G (M : Nat → Nat) (st G : Nat) : Nat → Nat :=
  mstore (xor4 M (st + 256) G) (wadd 512 st) (wxor 0x8000000000000000 (wordAt (xor4 M (st + 256) G) (wadd 512 st)))

theorem shortMem3G_eq (M : Nat → Nat) (st G : Nat) (h : st + 512 < 2^256) :
    shortMem3G M st G = MLDSA.KS.H87.shortMem3 M st G := by
  unfold shortMem3G MLDSA.KS.H87.shortMem3
  rw [show wadd 512 st = st + 512 by rw [Rec.wadd_small _ _ (by omega)]; omega]
  congr 1
  show 0x8000000000000000 ^^^ _ = _ ^^^ 0x8000000000000000
  exact Nat.xor_comm _ _

theorem zeros_byte (E : Env3) (n : Nat) : ∀ v ∈ (List.range n).map fun i => (E.toEnv.cd (E.cdsize + i)).toNat, v < 256 :=
  zeros_lt E n

/-- **From the entry of the refill routine to the byte reversal of the sign bytes.** The state at (Q + 11528) holds the
    sponge after c~ (64 bytes at (Q + 32)) is absorbed, the first 136 bytes of the tape are at (Q + 1848), the 2048 bytes of
    the polynomial at (Q + 2048) are zero; only [64, 96), the block [(Q + 1848), (Q + 1984)), the polynomial and [(Q + 11528), (Q + 12464)) are
    written. -/
theorem rf_absorb {Q : Nat} [hQ : L20e.QB Q] (C : VCode87 E hp hh fw mx) (P : (Nat → Nat) → Nat → Nat)
    (hperm : ∀ S, (∀ i, S i < 2^64) → E.toEnv.call hp (encState S) = some (encState (P S)))
    (hPl : ∀ S, (∀ i, S i < 2^64) → ∀ i, P S i < 2^64)
    (cdz : ∀ i, E.cdsize ≤ i → E.toEnv.cd i = 0)
    (R : List Nat) (M : Nat → Nat) (rds : Nat) (buf : List Nat)
    (hM : Bz Q M) (hfp : wordAt M 64 = (Q + 11528)) (hlen : wordAt M Q = 64) (out : List Nat)
    (hout : E.toEnv.call hp (readMem M (Q + 32) 64) = some out) (hol : out.length = 136)
    (hob : ∀ v ∈ out, v < 256) :
    ∃ M', Run E ⟨5742, Q :: hp :: (Q + 2016) :: 4673 :: R, M, rds⟩ buf
        ⟨6678, wordAt M' (Q + 1824) :: 5940 :: 0x7fffffffffffffff8 :: 196 :: 4673 :: hp :: (Q + 1856) :: (Q + 2016) :: (Q + 1848) ::
          (Q + 11528) :: R, M', 136⟩ out ∧
      StAt M' (Q + 11528) (absorb P (readMem M (Q + 32) 64)) ∧ (∀ i, absorb P (readMem M (Q + 32) 64) i < 2^64) ∧
      Bz Q M' ∧
      (∀ j, j < 136 → M' ((Q + 1848) + j) = out.getD j 0) ∧ (∀ j, j < 2048 → M' ((Q + 2048) + j) = 0) ∧
      (∀ x, (x < 64 ∨ 96 ≤ x) → (x < (Q + 1848) ∨ (Q + 1984) ≤ x) → (x < (Q + 2048) ∨ (Q + 4096) ≤ x) →
        (x < (Q + 11528) ∨ (Q + 12464) ≤ x) → M' x = M x) := by
  -- the state taken at the free pointer and cleared
  generalize hM3 : writeMem (mstore M 64 (Q + 12328)) (Q + 11528)
    ((List.range 800).map fun i => (E.toEnv.cd (E.cdsize + i)).toNat) = M3
  have b3 : Bz Q M3 := by
    rw [← hM3]
    exact bz_wm (Q := Q) (bz_mstore (Q := Q) hM _ _) _ _ (zeros_byte E 800)
  have f3 : ∀ x, (x < 64 ∨ 96 ≤ x) → (x < (Q + 11528) ∨ (Q + 12328) ≤ x) → M3 x = M x := by
    intro x h1 h3
    rw [← hM3, wm_out_map _ _ _ _ _ (by qo), Rec.mstore_out _ _ _ _ (by qo)]
  have z3 : ∀ j, j < 800 → M3 ((Q + 11528) + j) = 0 := by
    intro j hj
    rw [← hM3, wm_in_map _ _ _ _ _ (by qo) (by qo), Nat.add_sub_cancel_left, cdz _ (by qo)]
    rfl
  have e3 : wordAt M3 Q = 64 := by
    rw [← hlen]
    exact Rec.wordAt_congr _ _ _ (fun j hj => f3 _ (by qo) (by qo))
  have e4 : wordAt M3 64 = (Q + 12328) := by
    apply Rec.wordAt_bytes _ _ _ (by wq)
    intro j hj
    rw [← hM3, wm_out_map _ _ _ _ _ (by qo), Rec.mstore_in _ _ _ _ hj]
  have hSt3 : StAt M3 (Q + 11528) (fun _ => 0) := by
    intro i hi
    apply Rec.wordAt_bytes _ _ _ (Nat.two_pow_pos 256)
    intro j hj
    rw [show (Q + 11528) + 32 * i + j = (Q + 11528) + (32 * i + j) by qo, z3 _ (by qo), bt_zero]
  -- the first piece
  have r0 := tRf0 E hp hh fw mx C Q hp (Q + 2016) 4673 R M rds buf
    (by rw [hlen]; wq) (by rw [hfp, show wadd 800 (Q + 11528) = (Q + 12328) by wq, if_neg (by qo), if_neg (by qo)]; rfl) (by rw [hfp, show wadd 800 (Q + 11528) = (Q + 12328) by wq, hM3, e3]; wq)
  rw [hfp, show wadd 800 (Q + 11528) = (Q + 12328) by wq, hM3, e3, e4] at r0
  simp only [show wadd (Q + 12328) 64 = (Q + 12392) by wq, show wadd 32 Q = (Q + 32) by wq,
    show wadd (Q + 12328) 104 = (Q + 12432) by wq, show wadd (Q + 12328) 0 = (Q + 12328) by wq, Nat.reduceMod] at r0
  have r0' : Run E ⟨5742, Q :: hp :: (Q + 2016) :: 4673 :: R, M, rds⟩ buf
      ⟨6678, wordAt (padMem M3 (Q + 12328) (Q + 32) 64 ((List.range 136).map fun i => (E.toEnv.cd (E.cdsize + i)).toNat)) (Q + 12328) ::
        6526 :: 0 :: 64 :: (Q + 11528) :: (Q + 12328) :: 6387 :: (if 64 < 136 then 1 else 0) :: (Q + 12328) :: (Q + 11528) :: 5774 :: hp :: 64 :: 4673 :: hp :: (Q + 2016) :: Q :: (Q + 11528) :: R,
        padMem M3 (Q + 12328) (Q + 32) 64 ((List.range 136).map fun i => (E.toEnv.cd (E.cdsize + i)).toNat), rds⟩ buf := r0
  clear r0
  -- the padded block
  obtain ⟨hpad, hbP, hfP⟩ := pad_memZ (Q := Q) M3 b3 (Q + 12328) (Q + 32) 64 _ (by simp) (fun i hi => zeros_cd E cdz 136 i hi)
    (by wq) (Or.inl (by qo)) (by qo) (by qo)
  generalize hPM : padMem M3 (Q + 12328) (Q + 32) 64 ((List.range 136).map fun i => (E.toEnv.cd (E.cdsize + i)).toNat)
    = PM at r0' hpad hbP hfP
  have ect : readMem M3 (Q + 32) 64 = readMem M (Q + 32) 64 :=
    rm_ext _ _ _ _ _ (fun j hj => f3 _ (by qo) (by qo))
  rw [ect] at hpad
  generalize hct : readMem M (Q + 32) 64 = ct at hpad hout
  have hctl : ct.length = 64 := by rw [← hct, rm_length]
  have pb : ∀ t, t < 136 → PM ((Q + 12328) + t) = (padBlock ct).getD t 0 := by
    intro t ht
    rw [← hpad, rm_getD _ _ _ _ ht]
  have h0 : ∀ t, 96 ≤ t → t < 135 → PM ((Q + 12328) + t) = 0 := by
    intro t h1 h2
    rw [pb t (by qo)]
    unfold padBlock
    rw [getD_range_map 136 _ t (by qo), hctl, if_neg (by qo), if_neg (by qo), if_neg (by qo)]
    rfl
  have h1 : PM ((Q + 12328) + 135) = 128 := by
    rw [pb 135 (by wq)]
    unfold padBlock
    rw [getD_range_map 136 _ 135 (by wq), hctl, if_neg (by wq), if_neg (by wq), if_pos rfl]
    rfl
  have hStP : StAt PM (Q + 11528) (fun _ => 0) := stAt_frame M3 PM (Q + 11528) _ hSt3 (fun x h1 h2 => hfP x (by qo))
  -- the three words of the block
  have r1 := rev_a C (wordAt PM (Q + 12328)) (0 :: 64 :: (Q + 11528) :: (Q + 12328) :: 6387 :: (if 64 < 136 then 1 else 0) :: (Q + 12328) :: (Q + 11528) :: 5774 :: hp :: 64 :: 4673 :: hp :: (Q + 2016) :: Q :: (Q + 11528) :: R) PM rds buf
  have r2 := xor_step0 (Q := Q) C (swar (wordAt PM (Q + 12328))) (6387 :: (if 64 < 136 then 1 else 0) :: (Q + 12328) :: (Q + 11528) :: 5774 :: hp :: 64 :: 4673 :: hp :: (Q + 2016) :: Q :: (Q + 11528) :: R) PM rds buf
  generalize hM1 : xor4 PM (Q + 11528) (swar (wordAt PM (Q + 12328))) = M1 at r2
  have r3 := rev_a C (wordAt M1 (Q + 12360)) (32 :: 64 :: (Q + 11528) :: (Q + 12328) :: 6387 :: (if 64 < 136 then 1 else 0) :: (Q + 12328) :: (Q + 11528) :: 5774 :: hp :: 64 :: 4673 :: hp :: (Q + 2016) :: Q :: (Q + 11528) :: R) M1 rds buf
  have r3b := xor_step32 (Q := Q) C (swar (wordAt M1 (Q + 12360))) (6387 :: (if 64 < 136 then 1 else 0) :: (Q + 12328) :: (Q + 11528) :: 5774 :: hp :: 64 :: 4673 :: hp :: (Q + 2016) :: Q :: (Q + 11528) :: R) M1 rds buf
  generalize hM2 : xor4 M1 (Q + 11656) (swar (wordAt M1 (Q + 12360))) = M2 at r3b
  have r3c := rev_a C (wordAt M2 (Q + 12392)) (64 :: 64 :: (Q + 11528) :: (Q + 12328) :: 6387 :: (if 64 < 136 then 1 else 0) :: (Q + 12328) :: (Q + 11528) :: 5774 :: hp :: 64 :: 4673 :: hp :: (Q + 2016) :: Q :: (Q + 11528) :: R) M2 rds buf
  generalize hG2 : swar (wordAt M2 (Q + 12392)) = G2 at r3c
  generalize hMB : MLDSA.KS.H87.shortMem3 M2 (Q + 11528) G2 = MB
  obtain ⟨hstB, hbB, hfB⟩ := short_block3Z (Q := Q) PM hbP (Q + 11528) (Q + 12328) (fun _ => 0) hStP (fun _ => Nat.two_pow_pos 64)
    (Or.inr (by qo)) (by qo) (by qo) h0 h1 M1 M2 MB hM1 hM2
    (by show MLDSA.KS.H87.shortMem3 M2 (Q + 11528) (swar (wordAt M2 (Q + 12392))) = MB; rw [hG2]; exact hMB)
  rw [hpad] at hstB
  have hX : ∀ i, xorBlock (fun _ => 0) (padBlock ct) i < 2^64 := by
    rw [← hpad]
    exact xorBlock_lt _ (fun _ => Nat.two_pow_pos 64) (readMem PM (Q + 12328) 136) (rm_getD_ltZ (Q := Q) hbP (by qo) 136)
  generalize hS1 : P (xorBlock (fun _ => 0) (padBlock ct)) = S1
  have hS1l : ∀ i, S1 i < 2^64 := by rw [← hS1]; exact hPl _ hX
  have hread : readMem MB (Q + 11528) 800 = encState (xorBlock (fun _ => 0) (padBlock ct)) :=
    stAt_readZ (Q := Q) hbB (by qo) hstB
  -- the memory after the permutation, and the bytes of c~ in it
  generalize hMC : writeMem MB (Q + 11528) (encState S1) = MC
  have hbC : Bz Q MC := by rw [← hMC]; exact bz_wm (Q := Q) hbB _ _ (encState_lt _)
  have hfC : ∀ x, (x < 64 ∨ 96 ≤ x) → (x < (Q + 11528) ∨ (Q + 12464) ≤ x) → MC x = M x := by
    intro x h1 h3
    rw [← hMC, wm_out _ _ _ _ (by rw [encState_length]; qo), hfB x (by qo), hfP x (by qo)]
    exact f3 x h1 (by qo)
  have ecl : wordAt MC Q = 64 := by
    rw [← hlen]
    exact Rec.wordAt_congr _ _ _ (fun j hj => hfC _ (by qo) (by qo))
  have ecc : readMem MC (Q + 32) 64 = ct := by
    rw [← hct]
    exact rm_ext _ _ _ _ _ (fun j hj => hfC _ (by qo) (by qo))
  have eMB : shortMem3G M2 (Q + 11528) G2 = MB := by rw [shortMem3G_eq _ _ _ (by wq), hMB]
  have r4 := tRf1 E hp hh fw mx C G2 64 (Q + 11528) (Q + 12328) (if 64 < 136 then 1 else 0) (Q + 12328) (Q + 11528) hp 64 4673 hp (Q + 2016) Q
    (Q + 11528) R M2 rds buf (encState S1) out
  simp only [show wshl 2 64 = 256 by decide, show wadd 64 32 = 96 by decide] at r4
  qn at r4
  have k1 : readMem (shortMem3G M2 (Q + 11528) G2) (Q + 11528) 800 = encState (xorBlock (fun _ => 0) (padBlock ct)) := by
    rw [eMB, hread]
  have k2 : readMem (writeMem (shortMem3G M2 (Q + 11528) G2) (Q + 11528) (encState S1)) (Q + 32)
      (wordAt (writeMem (shortMem3G M2 (Q + 11528) G2) (Q + 11528) (encState S1)) Q) = ct := by
    rw [eMB, hMC, ecl, ecc]
  unfold shortMem3G xor4 at k1 k2 eMB
  qn at k1
  qn at k2
  qn at eMB
  have r4' := r4 (by decide)
    (by rw [k1, ← hS1]; exact hperm _ hX)
    (by rw [encState_length]; decide) (by decide)
    (by rw [List.take_of_length_le (by rw [encState_length]; exact Nat.le_refl _), k2]; exact hout)
    (by rw [hol]; decide)
  clear r4
  simp only [show wadd (Q + 2016) 115792089237316195423570985008687907853269984665640564039457584007913129639768 = (Q + 1848)
      by wq,
    show wadd (Q + 2016) 115792089237316195423570985008687907853269984665640564039457584007913129639744 = (Q + 1824) by wq,
    show wadd (Q + 2016) 115792089237316195423570985008687907853269984665640564039457584007913129639776 = (Q + 1856) by wq,
    show wadd (Q + 2016) 32 = (Q + 2048) by wq, hol,
    List.take_of_length_le (Nat.le_of_eq (encState_length S1)),
    List.take_of_length_le (Nat.le_of_eq hol)] at r4'
  rw [eMB, hMC] at r4'
  have r4'' : Run E ⟨6526, G2 :: 64 :: 64 :: (Q + 11528) :: (Q + 12328) :: 6387 :: (if 64 < 136 then 1 else 0) :: (Q + 12328) :: (Q + 11528) :: 5774 :: hp :: 64 :: 4673 :: hp :: (Q + 2016) :: Q :: (Q + 11528) :: R, M2, rds⟩ buf
      ⟨6678, wordAt (writeMem (writeMem MC (Q + 1848) out) (Q + 2048)
          ((List.range 2048).map fun i => (E.toEnv.cd (E.cdsize + i)).toNat)) (Q + 1824) ::
        5940 :: 0x7fffffffffffffff8 :: 196 :: 4673 :: hp :: (Q + 1856) :: (Q + 2016) :: (Q + 1848) :: (Q + 11528) :: R,
        writeMem (writeMem MC (Q + 1848) out) (Q + 2048)
          ((List.range 2048).map fun i => (E.toEnv.cd (E.cdsize + i)).toNat), 136⟩ out := r4'
  clear r4'
  have hS : absorb P ct = S1 := by
    rw [← hS1]
    show absorbN P (ct.length / 136) (fun _ => 0) ct = _
    rw [hctl]
    rfl
  refine ⟨_, run_trans r0' (run_trans r1 (run_trans r2 (run_trans r3 (run_trans r3b (run_trans r3c r4''))))),
    ?_, ?_, ?_, ?_, ?_, ?_⟩
  · rw [hS]
    have hStC : StAt MC (Q + 11528) S1 := by
      rw [← hMC]; exact stAt_write _ (Q + 11528) _ (fun i => Nat.lt_of_lt_of_le (hS1l i) (by wq))
    exact stAt_frame MC _ (Q + 11528) S1 hStC (fun x h1 h2 => by
      rw [wm_out_map _ _ _ _ _ (by qo), wm_out _ _ _ _ (by qo)])
  · intro i; rw [hS]; exact hS1l i
  · exact bz_wm (Q := Q) (bz_wm (Q := Q) hbC _ _ hob) _ _ (zeros_byte E 2048)
  · intro j hj
    rw [wm_out_map _ _ _ _ _ (by qo), wm_in _ _ _ _ (by qo) (by qo), Nat.add_sub_cancel_left]
  · intro j hj
    rw [wm_in_map _ _ _ _ _ (by qo) (by qo), Nat.add_sub_cancel_left, cdz _ (by qo)]
    rfl
  · intro x h1 h2 h3 h4
    rw [wm_out_map _ _ _ _ _ (by qo), wm_out _ _ _ _ (by qo)]
    exact hfC x h1 h4

end

end L20e.J
