/- SPDX-License-Identifier: MIT
   L20e: the refill routine of the challenge stage with the free pointer it leaves (Q + 12328): copies of
   `rf_absorb` (L20e/QRAbsorb.lean) and `rf_run` (L20e/QRRun.lean) with that extra conclusion, for the 800-byte
   path of the context entry, whose sponge state sits at the free pointer. -/
import L20e.QRRun

set_option autoImplicit false
set_option maxHeartbeats 400000

namespace L20e.J
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Q MLDSA.KS.Host L17b
open MLDSA.KS.Dec (bt)
open MLDSA.Ball (Packed insertE lane)

open L17g.J (tRf0 tXor0 tXor32 tRf1 tRf2 tOuter tInRej tInAcc tInLast tInDone tInMore tSqN tSqZ tRevA0 tRevA1
  tRevD0 tRevD1 tRevE0 tRevE1)

section
variable {E : Env3} {hp hh fw mx : Nat}
open L20e.J

set_option maxRecDepth 200000 in
/-- `rf_absorb` with the free pointer after it. -/
theorem rf_absorbF {Q : Nat} [hQ : L20e.QB Q] (C : VCode87 E hp hh fw mx) (P : (Nat → Nat) → Nat → Nat)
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
        (x < (Q + 11528) ∨ (Q + 12464) ≤ x) → M' x = M x) ∧ wordAt M' 64 = Q + 12328 := by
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
    ?_, ?_, ?_, ?_, ?_, ?_, ?_⟩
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
  · rw [← e4]
    apply Rec.wordAt_congr
    intro j hj
    rw [wm_out_map _ _ _ _ _ (by qo), wm_out _ _ _ _ (by qo), ← hMC, wm_out _ _ _ _ (by rw [encState_length]; qo),
      hfB _ (by qo), hfP _ (by qo)]

/-- `rf_run` with the free pointer after it. -/
theorem rf_runF {Q : Nat} [hQ : L20e.QB Q] (C : VCode87 E hp hh fw mx) (P : (Nat → Nat) → Nat → Nat)
    (hperm : ∀ S, (∀ i, S i < 2^64) → E.toEnv.call hp (encState S) = some (encState (P S)))
    (hPl : ∀ S, (∀ i, S i < 2^64) → ∀ i, P S i < 2^64)
    (cdz : ∀ i, E.cdsize ≤ i → E.toEnv.cd i = 0)
    (R : List Nat) (M : Nat → Nat) (rds : Nat) (buf : List Nat)
    (hM : Bz Q M) (hfp : wordAt M 64 = (Q + 11528)) (hlen : wordAt M Q = 64) (out : List Nat)
    (hout : E.toEnv.call hp (readMem M (Q + 32) 64) = some out) (hol : out.length = 136)
    (hob : ∀ v ∈ out, v < 256) (m : Nat) (c : Nat → Nat)
    (hc : sampleNoble .l87 (Rec.sgnOf out) (out.drop 8 ++ blocks P m (absorb P (readMem M (Q + 32) 64))) = some c) :
    ∃ M' rds' buf', Run E ⟨5742, Q :: hp :: (Q + 2016) :: 4673 :: R, M, rds⟩ buf ⟨4673, R, M', rds'⟩ buf' ∧
      Bz Q M' ∧ PolyAt M' (Q + 2048) (fun k => c (lane k)) ∧ (∀ x, 96 ≤ x → x < Q → M' x = M x) ∧
      wordAt M' 64 = Q + 12328 := by
  obtain ⟨M1, r1, hSt, hSl, hb1, hrate, hzero, hfr1, hfp1⟩ :=
    rf_absorbF (Q := Q) C P hperm hPl cdz R M rds buf hM hfp hlen out hout hol hob
  generalize hS : absorb P (readMem M (Q + 32) 64) = S at hSt hSl hc
  -- the sign register
  have r2 := rev_d C (wordAt M1 (Q + 1824)) (0x7fffffffffffffff8 :: 196 :: 4673 :: hp :: (Q + 1856) :: (Q + 2016) :: (Q + 1848) ::
    (Q + 11528) :: R) M1 136 out
  have r3 := tRf2 E hp hh fw mx C (swar (wordAt M1 (Q + 1824))) 196 4673 hp (Q + 1856) (Q + 2016) (Q + 1848) (Q + 11528) R M1 136 out
  have esr : wand (wshl 3 (swar (wordAt M1 (Q + 1824)))) 0x7fffffffffffffff8 = 8 * Rec.sgnOf out := by
    rw [sr_val, ← Nat.and_two_pow_sub_one_eq_mod]
    have := (swar_lanesZ (Q := Q) hb1 (show Q ≤ (Q + 1824) by qo)).2.2.2
    rw [show (2^64 - 1 : Nat) = 0xffffffffffffffff from rfl]
    rw [← wand]
    rw [this]
    show 8 * le64 M1 ((Q + 1824) + 24) = 8 * Rec.sgn8 (fun a => out.getD a 0)
    rw [← le64_sgn, le64_congr M1 (fun a => out.getD a 0) ((Q + 1824) + 24) 0 (fun t ht => by
      rw [show (Q + 1824) + 24 + t = (Q + 1848) + t by qo, hrate t (by qo), Nat.zero_add])]
  rw [esr] at r3
  have r4 := tOuter E hp hh fw mx C (Q + 1856) 196 4673 hp (8 * Rec.sgnOf out) (Q + 2016) (Q + 1848) (Q + 11528) R M1 136 out
  rw [show wadd (Q + 2016) 0xffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffe0 = (Q + 1984) by wq] at r4
  generalize hM2 : mstore M1 0 0x100000000007fe00000000000000000000000000000000000 = M2 at r4
  have f2 : ∀ x, 32 ≤ x → M2 x = M1 x := fun x hx => by rw [← hM2]; exact Rec.mstore_out _ _ _ _ (Or.inr (by qo))
  have b2 : Bz Q M2 := by rw [← hM2]; exact bz_mstore (Q := Q) hb1 _ _
  have p2 : PolyAt M2 (Q + 2048) (fun _ => 0) := by
    intro k hk
    apply (Hint.wordN_zero_iff 8 _ _).mpr
    intro t ht
    rw [f2 _ (by qo), show (Q + 2048) + 8 * k + t = (Q + 2048) + (8 * k + t) by qo, hzero _ (by qo)]
  have s2 : ScrAt M2 := by rw [← hM2]; exact scr_mstore M1
  have t2 : StAt M2 (Q + 11528) S := stAt_frame M1 M2 (Q + 11528) S hSt (fun x a1 a2 => f2 x (by qo))
  -- the fold over the tape
  have hT : ∀ v ∈ out.drop 8 ++ blocks P m S, v < 256 := by
    intro v hv
    rcases List.mem_append.mp hv with h | h
    · exact hob v (List.mem_of_mem_drop h)
    · exact blocks_lt P m S v h
  obtain ⟨s', hfold⟩ := MLDSA.KS.H87.sample_fy87 (Rec.sgnOf out) _ hT c hc
  have erd : readMem M2 (Q + 1856) ((Q + 1984) - (Q + 1856)) = out.drop 8 := by
    rw [show (Q + 1984) - (Q + 1856) = 128 by qo]
    apply rm_of_getD _ _ _ _ (by rw [List.length_drop, hol])
    intro t ht
    rw [f2 _ (by qo), show (Q + 1856) + t = (Q + 1848) + (8 + t) by qo, hrate _ (by qo), getD_drop']
  obtain ⟨M3, rds3, buf3, r5, u1, u2, u3⟩ := rf_blocks (Q := Q) C P hperm hPl R m (Q + 1856) 196 (8 * Rec.sgnOf out) (fun _ => 0)
    S M2 136 out (by qo) (by qo) (by wq) b2 p2 s2 t2 hSl s' (fun k => c (lane k))
    (by rw [erd, Nat.mul_div_cancel_left _ (by wq : 0 < 8)]; exact hfold)
  refine ⟨M3, rds3, buf3, run_trans r1 (run_trans r2 (run_trans r3 (run_trans r4 r5))), u2, u1, ?_, ?_⟩
  · intro x a1 a2
    rw [u3 x (by qo) (by qo) (by qo), f2 x (by qo)]
    exact hfr1 x (Or.inr a1) (by qo) (by qo) (by qo)
  · rw [← hfp1]
    apply Rec.wordAt_congr
    intro j hj
    rw [u3 _ (by qo) (by qo) (by qo), f2 _ (by qo)]

end

end L20e.J
