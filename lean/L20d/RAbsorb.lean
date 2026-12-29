/- SPDX-License-Identifier: MIT
   L12j: the refill routine of the generic ML-DSA-44 verifier from its entry (3537) to the byte reversal of the
   sign bytes: the state taken at the free pointer (s + 8384) and cleared, c~ (32 bytes at (s + 32)) absorbed as one
   padded block (KS `short_block`), the permutation, the helper on c~ (the first 136 bytes of the tape, at (s + 1848))
   and the polynomial cleared (2048 bytes at (s + 2048)). Port of KS `Host/RfRun.lean` `rf_absorb` on the pieces of
   L12j/Paths.lean, for a memory whose cells are bytes outside [96, s) only (L12j/Mem.lean). -/
import L20d.RMem
import L17e.RAbsorb

set_option autoImplicit false

namespace L20d.J
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Q MLDSA.KS.Host L17a
open MLDSA.KS.Dec (bt)
open L17e.J (tRf0 tXor0 tRf1 rev_a shortMemG shortMemG_eq zeros_byte)

section
variable {E : Env3} {hp hh fw mx : Nat} {s : Nat}

/-- The first word of the padded block (at (s + 9184)) is XORed into the four lanes of the state at 21794. -/
theorem xor_step0 (C : VCode44 E hp hh fw mx) (hs : s + 2^20 < 2^32) (G : Nat) (R : List Nat) (M : Nat → Nat) (rds : Nat)
    (buf : List Nat) :
    Run E ⟨4321, G :: 0 :: 32 :: (s + 8384) :: (s + 9184) :: R, M, rds⟩ buf
      ⟨4473, wordAt (xor4 M (s + 8384) G) (s + 9184 + 32) :: 4321 :: 32 :: 32 :: (s + 8384) :: (s + 9184) :: R, xor4 M (s + 8384) G, rds⟩ buf := by
  have r := tXor0 E hp hh fw mx C G 32 (s + 8384) (s + 9184) R M rds buf (by decide)
  simp only [show wshl 2 0 = 0 by decide, show wadd (s + 8384) 0 = (s + 8384) from wa (by omega) (by omega), show wadd (s + 8384) 32 = (s + 8384 + 32) from wa (by omega) (by omega),
    show wadd (s + 8384) 64 = (s + 8384 + 64) from wa (by omega) (by omega), show wadd (s + 8384) 96 = (s + 8384 + 96) from wa (by omega) (by omega), show wadd 32 0 = 32 from wa (by omega) (by omega),
    show wadd (s + 9184) 32 = (s + 9184 + 32) from wa (by omega) (by omega)] at r
  exact r

/-- **From the entry of the refill routine to the byte reversal of the sign bytes.** The state at (s + 8384) holds the
    sponge after c~ is absorbed, the first 136 bytes of the tape are at (s + 1848), the 2048 bytes of the polynomial at
    (s + 2048) are zero; only [64, 96), the block [(s + 1848), (s + 1984)), the polynomial and [(s + 8384), (s + 9320)) are written. -/
theorem rf_absorb (C : VCode44 E hp hh fw mx) (hs : s + 2^20 < 2^32) (hs0 : 96 ≤ s) (P : (Nat → Nat) → Nat → Nat)
    (hperm : ∀ S, (∀ i, S i < 2^64) → E.toEnv.call hp (encState S) = some (encState (P S)))
    (hPl : ∀ S, (∀ i, S i < 2^64) → ∀ i, P S i < 2^64)
    (cdz : ∀ i, E.cdsize ≤ i → E.toEnv.cd i = 0)
    (R : List Nat) (M : Nat → Nat) (rds : Nat) (buf : List Nat)
    (hM : Bz s M) (hfp : wordAt M 64 = (s + 8384)) (hlen : wordAt M s = 32) (out : List Nat)
    (hout : E.toEnv.call hp (readMem M (s + 32) 32) = some out) (hol : out.length = 136)
    (hob : ∀ v ∈ out, v < 256) :
    ∃ M', Run E ⟨3537, s :: hp :: (s + 2016) :: 2496 :: R, M, rds⟩ buf
        ⟨4473, wordAt M' (s + 1824) :: 3735 :: 0x7fffffffffffffff8 :: 217 :: 2496 :: hp :: (s + 1856) :: (s + 2016) :: (s + 1848) ::
          (s + 8384) :: R, M', 136⟩ out ∧
      StAt M' (s + 8384) (absorb P (readMem M (s + 32) 32)) ∧ (∀ i, absorb P (readMem M (s + 32) 32) i < 2^64) ∧
      Bz s M' ∧
      (∀ j, j < 136 → M' ((s + 1848) + j) = out.getD j 0) ∧ (∀ j, j < 2048 → M' ((s + 2048) + j) = 0) ∧
      (∀ x, (x < 64 ∨ 96 ≤ x) → (x < (s + 1848) ∨ (s + 1984) ≤ x) → (x < (s + 2048) ∨ (s + 4096) ≤ x) →
        (x < (s + 8384) ∨ (s + 9320) ≤ x) → M' x = M x) ∧ wordAt M' 64 = s + 9184 := by
  -- the state taken at the free pointer and cleared
  generalize hM3 : writeMem (mstore M 64 (s + 9184)) (s + 8384)
    ((List.range 800).map fun i => (E.toEnv.cd (E.cdsize + i)).toNat) = M3
  have b3 : Bz s M3 := by
    rw [← hM3]
    exact bz_wm (bz_mstore hM _ _) _ _ (zeros_byte E 800)
  have f3 : ∀ x, (x < 64 ∨ 96 ≤ x) → (x < (s + 8384) ∨ (s + 9184) ≤ x) → M3 x = M x := by
    intro x h1 h3
    rw [← hM3, wm_out_map _ _ _ _ _ (by omega), Rec.mstore_out _ _ _ _ (by omega)]
  have z3 : ∀ j, j < 800 → M3 ((s + 8384) + j) = 0 := by
    intro j hj
    rw [← hM3, wm_in_map _ _ _ _ _ (by omega) (by omega), Nat.add_sub_cancel_left, cdz _ (by omega)]
    rfl
  have e3 : wordAt M3 s = 32 := by
    rw [← hlen]
    exact Rec.wordAt_congr _ _ _ (fun j hj => f3 _ (by omega) (by omega))
  have e4 : wordAt M3 64 = (s + 9184) := by
    apply Rec.wordAt_bytes _ _ _ (by omega)
    intro j hj
    rw [← hM3, wm_out_map _ _ _ _ _ (by omega), Rec.mstore_in _ _ _ _ hj]
  have hSt3 : StAt M3 (s + 8384) (fun _ => 0) := by
    intro i hi
    apply Rec.wordAt_bytes _ _ _ (Nat.two_pow_pos 256)
    intro j hj
    rw [show (s + 8384) + 32 * i + j = (s + 8384) + (32 * i + j) by omega, z3 _ (by omega), bt_zero]
  -- the first piece
  have r0 := tRf0 E hp hh fw mx C s hp (s + 2016) 2496 R M rds buf
    (by rw [hlen]; decide) (by rw [hfp, show wadd 800 (s + 8384) = (s + 9184) from wa (by omega) (by omega), if_neg (by omega), if_neg (by omega)]; rfl) (by rw [hfp, show wadd 800 (s + 8384) = (s + 9184) from wa (by omega) (by omega), hM3, e3]; decide)
  rw [hfp, show wadd 800 (s + 8384) = (s + 9184) from wa (by omega) (by omega), hM3, e3, e4] at r0
  simp only [show wadd (s + 9184) 32 = (s + 9184 + 32) from wa (by omega) (by omega), show wadd 32 s = (s + 32) from wa (by omega) (by omega),
    show wadd (s + 9184) 104 = (s + 9184 + 104) from wa (by omega) (by omega), show wadd (s + 9184) 0 = (s + 9184) from wa (by omega) (by omega), Nat.reduceMod] at r0
  have r0' : Run E ⟨3537, s :: hp :: (s + 2016) :: 2496 :: R, M, rds⟩ buf
      ⟨4473, wordAt (padMem M3 (s + 9184) (s + 32) 32 ((List.range 136).map fun i => (E.toEnv.cd (E.cdsize + i)).toNat)) (s + 9184) ::
        4321 :: 0 :: 32 :: (s + 8384) :: (s + 9184) :: 4182 :: (if 32 < 136 then 1 else 0) :: (s + 9184) :: (s + 8384) :: 3569 :: hp :: 32 ::
        2496 :: hp :: (s + 2016) :: s :: (s + 8384) :: R,
        padMem M3 (s + 9184) (s + 32) 32 ((List.range 136).map fun i => (E.toEnv.cd (E.cdsize + i)).toNat), rds⟩ buf := r0
  clear r0
  -- the padded block
  obtain ⟨hpad, hbP, hfP⟩ := pad_memZ M3 b3 (s + 9184) (s + 32) 32 _ (by simp) (fun i hi => zeros_cd E cdz 136 i hi)
    (by decide) (Or.inl (by omega)) (by omega) (by omega)
  generalize hPM : padMem M3 (s + 9184) (s + 32) 32 ((List.range 136).map fun i => (E.toEnv.cd (E.cdsize + i)).toNat)
    = PM at r0' hpad hbP hfP
  have ect : readMem M3 (s + 32) 32 = readMem M (s + 32) 32 :=
    rm_ext _ _ _ _ _ (fun j hj => f3 _ (by omega) (by omega))
  rw [ect] at hpad
  generalize hct : readMem M (s + 32) 32 = ct at hpad hout
  have hctl : ct.length = 32 := by rw [← hct, rm_length]
  have pb : ∀ t, t < 136 → PM ((s + 9184) + t) = (padBlock ct).getD t 0 := by
    intro t ht
    rw [← hpad, rm_getD _ _ _ _ ht]
  have h0 : ∀ t, 64 ≤ t → t < 135 → PM ((s + 9184) + t) = 0 := by
    intro t h1 h2
    rw [pb t (by omega)]
    unfold padBlock
    rw [getD_range_map 136 _ t (by omega), hctl, if_neg (by omega), if_neg (by omega), if_neg (by omega)]
    rfl
  have h1 : PM ((s + 9184) + 135) = 128 := by
    rw [pb 135 (by decide)]
    unfold padBlock
    rw [getD_range_map 136 _ 135 (by decide), hctl, if_neg (by decide), if_neg (by decide), if_pos rfl]
    rfl
  have hStP : StAt PM (s + 8384) (fun _ => 0) := stAt_frame M3 PM (s + 8384) _ hSt3 (fun x h1 h2 => hfP x (by omega))
  obtain ⟨hstB, hbB, hfB⟩ := short_blockZ PM hbP (s + 8384) (s + 9184) (fun _ => 0) hStP (fun _ => Nat.two_pow_pos 64)
    (Or.inr (by omega)) (by omega) (by omega) h0 h1
  rw [hpad] at hstB
  have hX : ∀ i, xorBlock (fun _ => 0) (padBlock ct) i < 2^64 := by
    rw [← hpad]
    exact xorBlock_lt _ (fun _ => Nat.two_pow_pos 64) (readMem PM (s + 9184) 136) (rm_getD_ltZ hbP (by omega) 136)
  -- the two words of the block
  have r1 := rev_a C (wordAt PM (s + 9184))
    (0 :: 32 :: (s + 8384) :: (s + 9184) :: 4182 :: (if 32 < 136 then 1 else 0) :: (s + 9184) :: (s + 8384) :: 3569 :: hp :: 32 ::
        2496 :: hp :: (s + 2016) :: s :: (s + 8384) :: R) PM rds buf
  have r2 := xor_step0 C hs (swar (wordAt PM (s + 9184)))
    (4182 :: (if 32 < 136 then 1 else 0) :: (s + 9184) :: (s + 8384) :: 3569 :: hp :: 32 :: 2496 :: hp :: (s + 2016) :: s ::
      (s + 8384) :: R) PM rds buf
  generalize hM1 : xor4 PM (s + 8384) (swar (wordAt PM (s + 9184))) = M1 at r2 hstB hbB hfB
  have r3 := rev_a C (wordAt M1 (s + 9184 + 32))
    (32 :: 32 :: (s + 8384) :: (s + 9184) :: 4182 :: (if 32 < 136 then 1 else 0) :: (s + 9184) :: (s + 8384) :: 3569 :: hp :: 32 ::
        2496 :: hp :: (s + 2016) :: s :: (s + 8384) :: R) M1 rds buf
  generalize hG1 : swar (wordAt M1 (s + 9184 + 32)) = G1 at r3 hstB hbB hfB
  generalize hMB : shortMem M1 (s + 8384) G1 = MB at hstB hbB hfB
  generalize hS1 : P (xorBlock (fun _ => 0) (padBlock ct)) = S1
  have hS1l : ∀ i, S1 i < 2^64 := by rw [← hS1]; exact hPl _ hX
  have hread : readMem MB (s + 8384) 800 = encState (xorBlock (fun _ => 0) (padBlock ct)) :=
    stAt_readZ hbB (by omega) hstB
  -- the memory after the permutation, and the bytes of c~ in it
  generalize hMC : writeMem MB (s + 8384) (encState S1) = MC
  have hbC : Bz s MC := by rw [← hMC]; exact bz_wm hbB _ _ (encState_lt _)
  have hfC : ∀ x, (x < 64 ∨ 96 ≤ x) → (x < (s + 8384) ∨ (s + 9320) ≤ x) → MC x = M x := by
    intro x h1 h3
    rw [← hMC, wm_out _ _ _ _ (by rw [encState_length]; omega), hfB x (by omega), hfP x (by omega)]
    exact f3 x h1 (by omega)
  have hfC3 : ∀ x, x < s + 8384 → MC x = M3 x := by
    intro x h3
    rw [← hMC, wm_out _ _ _ _ (by rw [encState_length]; omega), hfB x (by omega), hfP x (by omega)]
  have ecl : wordAt MC s = 32 := by
    rw [← hlen]
    exact Rec.wordAt_congr _ _ _ (fun j hj => hfC _ (by omega) (by omega))
  have ecc : readMem MC (s + 32) 32 = ct := by
    rw [← hct]
    exact rm_ext _ _ _ _ _ (fun j hj => hfC _ (by omega) (by omega))
  have eMB : shortMemG M1 (s + 8384) G1 = MB := by rw [shortMemG_eq _ _ _ (by omega), hMB]
  have r4 := tRf1 E hp hh fw mx C G1 32 (s + 8384) (s + 9184) (if 32 < 136 then 1 else 0) (s + 9184) (s + 8384) hp 32 2496 hp (s + 2016) s
    (s + 8384) R M1 rds buf (encState S1) out
  simp only [show wshl 2 32 = 128 by decide, show wadd (s + 8384) 128 = (s + 8384 + 128) from wa (by omega) (by omega),
    show wadd (s + 8384 + 128) 32 = (s + 8384 + 128 + 32) from wa (by omega) (by omega),
    show wadd (s + 8384 + 128) 64 = (s + 8384 + 128 + 64) from wa (by omega) (by omega),
    show wadd (s + 8384 + 128) 96 = (s + 8384 + 128 + 96) from wa (by omega) (by omega), show wadd 32 32 = 64 from wa (by omega) (by omega),
    show wadd s 32 = (s + 32) from wa (by omega) (by omega)] at r4
  have r4' := r4 (by decide)
    (by
      show E.toEnv.call hp (readMem (shortMemG M1 (s + 8384) G1) (s + 8384) 800) = _
      rw [eMB, hread, ← hS1]
      exact hperm _ hX)
    (by rw [encState_length]; decide) (by decide)
    (by
      show E.toEnv.call hp (readMem (writeMem (shortMemG M1 (s + 8384) G1) (s + 8384) (List.take 800 (encState S1))) (s + 32)
        (wordAt (writeMem (shortMemG M1 (s + 8384) G1) (s + 8384) (List.take 800 (encState S1))) s)) = _
      rw [List.take_of_length_le (by rw [encState_length]; exact Nat.le_refl _), eMB, hMC, ecl, ecc]
      exact hout)
    (by rw [hol]; decide)
  clear r4
  simp only [show wadd (s + 2016) 115792089237316195423570985008687907853269984665640564039457584007913129639768 = (s + 1848) from wn 168 (by decide) (by omega) (by omega),
    show wadd (s + 2016) 115792089237316195423570985008687907853269984665640564039457584007913129639744 = (s + 1824) from wn 192 (by decide) (by omega) (by omega),
    show wadd (s + 2016) 115792089237316195423570985008687907853269984665640564039457584007913129639776 = (s + 1856) from wn 160 (by decide) (by omega) (by omega),
    show wadd (s + 2016) 32 = (s + 2048) from wa (by omega) (by omega), hol,
    List.take_of_length_le (Nat.le_of_eq (encState_length S1)),
    List.take_of_length_le (Nat.le_of_eq hol)] at r4'
  have r4'' : Run E ⟨4321, G1 :: 32 :: 32 :: (s + 8384) :: (s + 9184) :: 4182 :: (if 32 < 136 then 1 else 0) :: (s + 9184) :: (s + 8384) ::
        3569 :: hp :: 32 :: 2496 :: hp :: (s + 2016) :: s :: (s + 8384) :: R, M1, rds⟩ buf
      ⟨4473, wordAt (writeMem (writeMem (writeMem (shortMemG M1 (s + 8384) G1) (s + 8384) (encState S1)) (s + 1848) out) (s + 2048)
          ((List.range 2048).map fun i => (E.toEnv.cd (E.cdsize + i)).toNat)) (s + 1824) ::
        3735 :: 0x7fffffffffffffff8 :: 217 :: 2496 :: hp :: (s + 1856) :: (s + 2016) :: (s + 1848) :: (s + 8384) :: R,
        writeMem (writeMem (writeMem (shortMemG M1 (s + 8384) G1) (s + 8384) (encState S1)) (s + 1848) out) (s + 2048)
          ((List.range 2048).map fun i => (E.toEnv.cd (E.cdsize + i)).toNat), 136⟩ out := r4'
  clear r4'
  rw [eMB, hMC] at r4''
  have hS : absorb P ct = S1 := by
    rw [← hS1]
    show absorbN P (ct.length / 136) (fun _ => 0) ct = _
    rw [hctl]
    rfl
  refine ⟨_, run_trans r0' (run_trans r1 (run_trans r2 (run_trans r3 r4''))), ?_, ?_, ?_, ?_, ?_, ?_, ?_⟩
  · rw [hS]
    have hStC : StAt MC (s + 8384) S1 := by
      rw [← hMC]; exact stAt_write _ (s + 8384) _ (fun i => Nat.lt_of_lt_of_le (hS1l i) (by decide))
    exact stAt_frame MC _ (s + 8384) S1 hStC (fun x h1 h2 => by
      rw [wm_out_map _ _ _ _ _ (by omega), wm_out _ _ _ _ (by omega)])
  · intro i; rw [hS]; exact hS1l i
  · exact bz_wm (bz_wm hbC _ _ hob) _ _ (zeros_byte E 2048)
  · intro j hj
    rw [wm_out_map _ _ _ _ _ (by omega), wm_in _ _ _ _ (by omega) (by omega), Nat.add_sub_cancel_left]
  · intro j hj
    rw [wm_in_map _ _ _ _ _ (by omega) (by omega), Nat.add_sub_cancel_left, cdz _ (by omega)]
    rfl
  · intro x h1 h2 h3 h4
    rw [wm_out_map _ _ _ _ _ (by omega), wm_out _ _ _ _ (by omega)]
    exact hfC x h1 h4
  · rw [← e4]
    apply Rec.wordAt_congr
    intro j hj
    rw [wm_out_map _ _ _ _ _ (by omega), wm_out _ _ _ _ (by omega), hfC3 _ (by omega)]

end

end L20d.J
