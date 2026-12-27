/- SPDX-License-Identifier: MIT
   L17g (port of L12j and L17e): the refill routine of the generic ML-DSA-87 verifier from its entry (5742) to the byte reversal of the
   sign bytes: the state taken at the free pointer 34434 and cleared, c~ (64 bytes at 22938) absorbed as one
   padded block of three words (L14c `short_block3`), the permutation, the helper on c~ (the first 136 bytes of the tape, at 24754)
   and the polynomial cleared (2048 bytes at 24954). Port of KS `Host/RfRun.lean` `rf_absorb` on the pieces of
   L12j/Paths.lean, for a memory whose cells are bytes outside [96, 22906) only (L12j/Mem.lean). -/
import L17g.RMem

set_option autoImplicit false

namespace L17g.J
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Q MLDSA.KS.Host L17b
open MLDSA.KS.Dec (bt)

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

/-- The first word of the padded block (at 35234) is XORed into the four lanes of the state at 34434. -/
theorem xor_step0 (C : VCode87 E hp hh fw mx) (G : Nat) (R : List Nat) (M : Nat → Nat) (rds : Nat)
    (buf : List Nat) :
    Run E ⟨6526, G :: 0 :: 64 :: 34434 :: 35234 :: R, M, rds⟩ buf
      ⟨6678, wordAt (xor4 M 34434 G) 35266 :: 6526 :: 32 :: 64 :: 34434 :: 35234 :: R, xor4 M 34434 G, rds⟩ buf := by
  have r := tXor0 E hp hh fw mx C G 64 34434 35234 R M rds buf (by decide)
  simp only [show wshl 2 0 = 0 by decide, show wadd 34434 0 = 34434 by decide, show wadd 34434 32 = 34466 by decide,
    show wadd 34434 64 = 34498 by decide, show wadd 34434 96 = 34530 by decide, show wadd 32 0 = 32 by decide,
    show wadd 35234 32 = 35266 by decide] at r
  exact r

/-- The second word of the padded block (at 35266) is XORed into the lanes 4 to 7 of the state (at 34562). -/
theorem xor_step32 (C : VCode87 E hp hh fw mx) (G : Nat) (R : List Nat) (M : Nat → Nat) (rds : Nat)
    (buf : List Nat) :
    Run E ⟨6526, G :: 32 :: 64 :: 34434 :: 35234 :: R, M, rds⟩ buf
      ⟨6678, wordAt (xor4 M 34562 G) 35298 :: 6526 :: 64 :: 64 :: 34434 :: 35234 :: R, xor4 M 34562 G, rds⟩ buf := by
  have r := tXor32 E hp hh fw mx C G 64 34434 35234 R M rds buf (by decide)
  simp only [show wshl 2 32 = 128 by decide, show wadd 34434 128 = 34562 by decide,
    show wadd 34562 32 = 34594 by decide, show wadd 34562 64 = 34626 by decide, show wadd 34562 96 = 34658 by decide,
    show wadd 32 32 = 64 by decide, show wadd 35234 64 = 35298 by decide] at r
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

/-- **From the entry of the refill routine to the byte reversal of the sign bytes.** The state at 34434 holds the
    sponge after c~ (64 bytes at 22938) is absorbed, the first 136 bytes of the tape are at 24754, the 2048 bytes of
    the polynomial at 24954 are zero; only [64, 96), the block [24754, 24890), the polynomial and [34434, 35370) are
    written. -/
theorem rf_absorb (C : VCode87 E hp hh fw mx) (P : (Nat → Nat) → Nat → Nat)
    (hperm : ∀ S, (∀ i, S i < 2^64) → E.toEnv.call hp (encState S) = some (encState (P S)))
    (hPl : ∀ S, (∀ i, S i < 2^64) → ∀ i, P S i < 2^64)
    (cdz : ∀ i, E.cdsize ≤ i → E.toEnv.cd i = 0)
    (R : List Nat) (M : Nat → Nat) (rds : Nat) (buf : List Nat)
    (hM : Bz M) (hfp : wordAt M 64 = 34434) (hlen : wordAt M 22906 = 64) (out : List Nat)
    (hout : E.toEnv.call hp (readMem M 22938 64) = some out) (hol : out.length = 136)
    (hob : ∀ v ∈ out, v < 256) :
    ∃ M', Run E ⟨5742, 22906 :: hp :: 24922 :: 4673 :: R, M, rds⟩ buf
        ⟨6678, wordAt M' 24730 :: 5940 :: 0x7fffffffffffffff8 :: 196 :: 4673 :: hp :: 24762 :: 24922 :: 24754 ::
          34434 :: R, M', 136⟩ out ∧
      StAt M' 34434 (absorb P (readMem M 22938 64)) ∧ (∀ i, absorb P (readMem M 22938 64) i < 2^64) ∧
      Bz M' ∧
      (∀ j, j < 136 → M' (24754 + j) = out.getD j 0) ∧ (∀ j, j < 2048 → M' (24954 + j) = 0) ∧
      (∀ x, (x < 64 ∨ 96 ≤ x) → (x < 24754 ∨ 24890 ≤ x) → (x < 24954 ∨ 27002 ≤ x) →
        (x < 34434 ∨ 35370 ≤ x) → M' x = M x) := by
  -- the state taken at the free pointer and cleared
  generalize hM3 : writeMem (mstore M 64 35234) 34434
    ((List.range 800).map fun i => (E.toEnv.cd (E.cdsize + i)).toNat) = M3
  have b3 : Bz M3 := by
    rw [← hM3]
    exact bz_wm (bz_mstore hM _ _) _ _ (zeros_byte E 800)
  have f3 : ∀ x, (x < 64 ∨ 96 ≤ x) → (x < 34434 ∨ 35234 ≤ x) → M3 x = M x := by
    intro x h1 h3
    rw [← hM3, wm_out_map _ _ _ _ _ (by omega), Rec.mstore_out _ _ _ _ (by omega)]
  have z3 : ∀ j, j < 800 → M3 (34434 + j) = 0 := by
    intro j hj
    rw [← hM3, wm_in_map _ _ _ _ _ (by omega) (by omega), Nat.add_sub_cancel_left, cdz _ (by omega)]
    rfl
  have e3 : wordAt M3 22906 = 64 := by
    rw [← hlen]
    exact Rec.wordAt_congr _ _ _ (fun j hj => f3 _ (by omega) (by omega))
  have e4 : wordAt M3 64 = 35234 := by
    apply Rec.wordAt_bytes _ _ _ (by decide)
    intro j hj
    rw [← hM3, wm_out_map _ _ _ _ _ (by omega), Rec.mstore_in _ _ _ _ hj]
  have hSt3 : StAt M3 34434 (fun _ => 0) := by
    intro i hi
    apply Rec.wordAt_bytes _ _ _ (Nat.two_pow_pos 256)
    intro j hj
    rw [show 34434 + 32 * i + j = 34434 + (32 * i + j) by omega, z3 _ (by omega), bt_zero]
  -- the first piece
  have r0 := tRf0 E hp hh fw mx C 22906 hp 24922 4673 R M rds buf
    (by rw [hlen]; decide) (by rw [hfp]; decide) (by rw [hfp, show wadd 800 34434 = 35234 by decide, hM3, e3]; decide)
  rw [hfp, show wadd 800 34434 = 35234 by decide, hM3, e3, e4] at r0
  simp only [show wadd 35234 64 = 35298 by decide, show wadd 32 22906 = 22938 by decide,
    show wadd 35234 104 = 35338 by decide, show wadd 35234 0 = 35234 by decide, Nat.reduceMod] at r0
  have r0' : Run E ⟨5742, 22906 :: hp :: 24922 :: 4673 :: R, M, rds⟩ buf
      ⟨6678, wordAt (padMem M3 35234 22938 64 ((List.range 136).map fun i => (E.toEnv.cd (E.cdsize + i)).toNat)) 35234 ::
        6526 :: 0 :: 64 :: 34434 :: 35234 :: 6387 :: (if 64 < 136 then 1 else 0) :: 35234 :: 34434 :: 5774 :: hp :: 64 :: 4673 :: hp :: 24922 :: 22906 :: 34434 :: R,
        padMem M3 35234 22938 64 ((List.range 136).map fun i => (E.toEnv.cd (E.cdsize + i)).toNat), rds⟩ buf := r0
  clear r0
  -- the padded block
  obtain ⟨hpad, hbP, hfP⟩ := pad_memZ M3 b3 35234 22938 64 _ (by simp) (fun i hi => zeros_cd E cdz 136 i hi)
    (by decide) (Or.inl (by omega)) (by omega) (by omega)
  generalize hPM : padMem M3 35234 22938 64 ((List.range 136).map fun i => (E.toEnv.cd (E.cdsize + i)).toNat)
    = PM at r0' hpad hbP hfP
  have ect : readMem M3 22938 64 = readMem M 22938 64 :=
    rm_ext _ _ _ _ _ (fun j hj => f3 _ (by omega) (by omega))
  rw [ect] at hpad
  generalize hct : readMem M 22938 64 = ct at hpad hout
  have hctl : ct.length = 64 := by rw [← hct, rm_length]
  have pb : ∀ t, t < 136 → PM (35234 + t) = (padBlock ct).getD t 0 := by
    intro t ht
    rw [← hpad, rm_getD _ _ _ _ ht]
  have h0 : ∀ t, 96 ≤ t → t < 135 → PM (35234 + t) = 0 := by
    intro t h1 h2
    rw [pb t (by omega)]
    unfold padBlock
    rw [getD_range_map 136 _ t (by omega), hctl, if_neg (by omega), if_neg (by omega), if_neg (by omega)]
    rfl
  have h1 : PM (35234 + 135) = 128 := by
    rw [pb 135 (by decide)]
    unfold padBlock
    rw [getD_range_map 136 _ 135 (by decide), hctl, if_neg (by decide), if_neg (by decide), if_pos rfl]
    rfl
  have hStP : StAt PM 34434 (fun _ => 0) := stAt_frame M3 PM 34434 _ hSt3 (fun x h1 h2 => hfP x (by omega))
  -- the three words of the block
  have r1 := rev_a C (wordAt PM 35234) (0 :: 64 :: 34434 :: 35234 :: 6387 :: (if 64 < 136 then 1 else 0) :: 35234 :: 34434 :: 5774 :: hp :: 64 :: 4673 :: hp :: 24922 :: 22906 :: 34434 :: R) PM rds buf
  have r2 := xor_step0 C (swar (wordAt PM 35234)) (6387 :: (if 64 < 136 then 1 else 0) :: 35234 :: 34434 :: 5774 :: hp :: 64 :: 4673 :: hp :: 24922 :: 22906 :: 34434 :: R) PM rds buf
  generalize hM1 : xor4 PM 34434 (swar (wordAt PM 35234)) = M1 at r2
  have r3 := rev_a C (wordAt M1 35266) (32 :: 64 :: 34434 :: 35234 :: 6387 :: (if 64 < 136 then 1 else 0) :: 35234 :: 34434 :: 5774 :: hp :: 64 :: 4673 :: hp :: 24922 :: 22906 :: 34434 :: R) M1 rds buf
  have r3b := xor_step32 C (swar (wordAt M1 35266)) (6387 :: (if 64 < 136 then 1 else 0) :: 35234 :: 34434 :: 5774 :: hp :: 64 :: 4673 :: hp :: 24922 :: 22906 :: 34434 :: R) M1 rds buf
  generalize hM2 : xor4 M1 34562 (swar (wordAt M1 35266)) = M2 at r3b
  have r3c := rev_a C (wordAt M2 35298) (64 :: 64 :: 34434 :: 35234 :: 6387 :: (if 64 < 136 then 1 else 0) :: 35234 :: 34434 :: 5774 :: hp :: 64 :: 4673 :: hp :: 24922 :: 22906 :: 34434 :: R) M2 rds buf
  generalize hG2 : swar (wordAt M2 35298) = G2 at r3c
  generalize hMB : MLDSA.KS.H87.shortMem3 M2 34434 G2 = MB
  obtain ⟨hstB, hbB, hfB⟩ := short_block3Z PM hbP 34434 35234 (fun _ => 0) hStP (fun _ => Nat.two_pow_pos 64)
    (Or.inr (by omega)) (by omega) (by omega) h0 h1 M1 M2 MB hM1 hM2
    (by show MLDSA.KS.H87.shortMem3 M2 34434 (swar (wordAt M2 35298)) = MB; rw [hG2]; exact hMB)
  rw [hpad] at hstB
  have hX : ∀ i, xorBlock (fun _ => 0) (padBlock ct) i < 2^64 := by
    rw [← hpad]
    exact xorBlock_lt _ (fun _ => Nat.two_pow_pos 64) (readMem PM 35234 136) (rm_getD_ltZ hbP (by omega) 136)
  generalize hS1 : P (xorBlock (fun _ => 0) (padBlock ct)) = S1
  have hS1l : ∀ i, S1 i < 2^64 := by rw [← hS1]; exact hPl _ hX
  have hread : readMem MB 34434 800 = encState (xorBlock (fun _ => 0) (padBlock ct)) :=
    stAt_readZ hbB (by omega) hstB
  -- the memory after the permutation, and the bytes of c~ in it
  generalize hMC : writeMem MB 34434 (encState S1) = MC
  have hbC : Bz MC := by rw [← hMC]; exact bz_wm hbB _ _ (encState_lt _)
  have hfC : ∀ x, (x < 64 ∨ 96 ≤ x) → (x < 34434 ∨ 35370 ≤ x) → MC x = M x := by
    intro x h1 h3
    rw [← hMC, wm_out _ _ _ _ (by rw [encState_length]; omega), hfB x (by omega), hfP x (by omega)]
    exact f3 x h1 (by omega)
  have ecl : wordAt MC 22906 = 64 := by
    rw [← hlen]
    exact Rec.wordAt_congr _ _ _ (fun j hj => hfC _ (by omega) (by omega))
  have ecc : readMem MC 22938 64 = ct := by
    rw [← hct]
    exact rm_ext _ _ _ _ _ (fun j hj => hfC _ (by omega) (by omega))
  have eMB : shortMem3G M2 34434 G2 = MB := by rw [shortMem3G_eq _ _ _ (by decide), hMB]
  have r4 := tRf1 E hp hh fw mx C G2 64 34434 35234 (if 64 < 136 then 1 else 0) 35234 34434 hp 64 4673 hp 24922 22906
    34434 R M2 rds buf (encState S1) out
  simp only [show wshl 2 64 = 256 by decide, show wadd 34434 256 = 34690 by decide, show wadd 64 32 = 96 by decide,
    show wadd 22906 32 = 22938 by decide] at r4
  have r4' := r4 (by decide)
    (by
      show E.toEnv.call hp (readMem (shortMem3G M2 34434 G2) 34434 800) = _
      rw [eMB, hread, ← hS1]
      exact hperm _ hX)
    (by rw [encState_length]; decide) (by decide)
    (by
      show E.toEnv.call hp (readMem (writeMem (shortMem3G M2 34434 G2) 34434 (List.take 800 (encState S1))) 22938
        (wordAt (writeMem (shortMem3G M2 34434 G2) 34434 (List.take 800 (encState S1))) 22906)) = _
      rw [List.take_of_length_le (by rw [encState_length]; exact Nat.le_refl _), eMB, hMC, ecl, ecc]
      exact hout)
    (by rw [hol]; decide)
  clear r4
  simp only [show wadd 24922 115792089237316195423570985008687907853269984665640564039457584007913129639768 = 24754
      by decide,
    show wadd 24922 115792089237316195423570985008687907853269984665640564039457584007913129639744 = 24730 by decide,
    show wadd 24922 115792089237316195423570985008687907853269984665640564039457584007913129639776 = 24762 by decide,
    show wadd 24922 32 = 24954 by decide, hol,
    List.take_of_length_le (Nat.le_of_eq (encState_length S1)),
    List.take_of_length_le (Nat.le_of_eq hol)] at r4'
  have r4'' : Run E ⟨6526, G2 :: 64 :: 64 :: 34434 :: 35234 :: 6387 :: (if 64 < 136 then 1 else 0) :: 35234 :: 34434 :: 5774 :: hp :: 64 :: 4673 :: hp :: 24922 :: 22906 :: 34434 :: R, M2, rds⟩ buf
      ⟨6678, wordAt (writeMem (writeMem (writeMem (shortMem3G M2 34434 G2) 34434 (encState S1)) 24754 out) 24954
          ((List.range 2048).map fun i => (E.toEnv.cd (E.cdsize + i)).toNat)) 24730 ::
        5940 :: 0x7fffffffffffffff8 :: 196 :: 4673 :: hp :: 24762 :: 24922 :: 24754 :: 34434 :: R,
        writeMem (writeMem (writeMem (shortMem3G M2 34434 G2) 34434 (encState S1)) 24754 out) 24954
          ((List.range 2048).map fun i => (E.toEnv.cd (E.cdsize + i)).toNat), 136⟩ out := r4'
  clear r4'
  rw [eMB, hMC] at r4''
  have hS : absorb P ct = S1 := by
    rw [← hS1]
    show absorbN P (ct.length / 136) (fun _ => 0) ct = _
    rw [hctl]
    rfl
  refine ⟨_, run_trans r0' (run_trans r1 (run_trans r2 (run_trans r3 (run_trans r3b (run_trans r3c r4''))))),
    ?_, ?_, ?_, ?_, ?_, ?_⟩
  · rw [hS]
    have hStC : StAt MC 34434 S1 := by
      rw [← hMC]; exact stAt_write _ 34434 _ (fun i => Nat.lt_of_lt_of_le (hS1l i) (by decide))
    exact stAt_frame MC _ 34434 S1 hStC (fun x h1 h2 => by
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

end

end L17g.J
