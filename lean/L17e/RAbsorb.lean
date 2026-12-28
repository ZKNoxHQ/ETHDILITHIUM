/- SPDX-License-Identifier: MIT
   L12j: the refill routine of the generic ML-DSA-44 verifier from its entry (3537) to the byte reversal of the
   sign bytes: the state taken at the free pointer 21794 and cleared, c~ (32 bytes at 13442) absorbed as one
   padded block (KS `short_block`), the permutation, the helper on c~ (the first 136 bytes of the tape, at 15258)
   and the polynomial cleared (2048 bytes at 15458). Port of KS `Host/RfRun.lean` `rf_absorb` on the pieces of
   L12j/Paths.lean, for a memory whose cells are bytes outside [96, 13410) only (L12j/Mem.lean). -/
import L17e.RMem

set_option autoImplicit false

namespace L17e.J
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Q MLDSA.KS.Host L17a
open MLDSA.KS.Dec (bt)

section
variable {E : Env3} {hp hh fw mx : Nat}

/-! The byte reversal at its three return sites. -/

theorem rev_a (C : VCode44 E hp hh fw mx) (w : Nat) (S : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat) :
    Run E ⟨4473, w :: 4321 :: S, mem, rds⟩ buf ⟨4321, swar w :: S, mem, rds⟩ buf := by
  by_cases h : w = 0
  · subst h
    rw [swar_zero]
    exact tRevA0 E hp hh fw mx C 0 S mem rds buf (by decide)
  · exact tRevA1 E hp hh fw mx C w S mem rds buf (by rw [if_neg h])

theorem rev_d (C : VCode44 E hp hh fw mx) (w : Nat) (S : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat) :
    Run E ⟨4473, w :: 3735 :: S, mem, rds⟩ buf ⟨3735, swar w :: S, mem, rds⟩ buf := by
  by_cases h : w = 0
  · subst h
    rw [swar_zero]
    exact tRevD0 E hp hh fw mx C 0 S mem rds buf (by decide)
  · exact tRevD1 E hp hh fw mx C w S mem rds buf (by rw [if_neg h])

theorem rev_e (C : VCode44 E hp hh fw mx) (w : Nat) (S : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat) :
    Run E ⟨4473, w :: 3881 :: S, mem, rds⟩ buf ⟨3881, swar w :: S, mem, rds⟩ buf := by
  by_cases h : w = 0
  · subst h
    rw [swar_zero]
    exact tRevE0 E hp hh fw mx C 0 S mem rds buf (by decide)
  · exact tRevE1 E hp hh fw mx C w S mem rds buf (by rw [if_neg h])

/-- The first word of the padded block (at 22594) is XORed into the four lanes of the state at 21794. -/
theorem xor_step0 (C : VCode44 E hp hh fw mx) (G : Nat) (R : List Nat) (M : Nat → Nat) (rds : Nat)
    (buf : List Nat) :
    Run E ⟨4321, G :: 0 :: 32 :: 21794 :: 22594 :: R, M, rds⟩ buf
      ⟨4473, wordAt (xor4 M 21794 G) 22626 :: 4321 :: 32 :: 32 :: 21794 :: 22594 :: R, xor4 M 21794 G, rds⟩ buf := by
  have r := tXor0 E hp hh fw mx C G 32 21794 22594 R M rds buf (by decide)
  simp only [show wshl 2 0 = 0 by decide, show wadd 21794 0 = 21794 by decide, show wadd 21794 32 = 21826 by decide,
    show wadd 21794 64 = 21858 by decide, show wadd 21794 96 = 21890 by decide, show wadd 32 0 = 32 by decide,
    show wadd 22594 32 = 22626 by decide] at r
  exact r

/-- The memory after the second word of the short block and the bit of lane 16, as the code computes it. -/
def shortMemG (M : Nat → Nat) (st G : Nat) : Nat → Nat :=
  mstore (xor4 M (st + 128) G) (wadd 512 st) (wxor 0x8000000000000000 (wordAt (xor4 M (st + 128) G) (wadd 512 st)))

theorem shortMemG_eq (M : Nat → Nat) (st G : Nat) (h : st + 512 < 2^256) : shortMemG M st G = shortMem M st G := by
  unfold shortMemG shortMem
  rw [show wadd 512 st = st + 512 by rw [Rec.wadd_small _ _ (by omega)]; omega]
  congr 1
  show 0x8000000000000000 ^^^ _ = _ ^^^ 0x8000000000000000
  exact Nat.xor_comm _ _

theorem zeros_byte (E : Env3) (n : Nat) : ∀ v ∈ (List.range n).map fun i => (E.toEnv.cd (E.cdsize + i)).toNat, v < 256 :=
  zeros_lt E n

/-- **From the entry of the refill routine to the byte reversal of the sign bytes.** The state at 21794 holds the
    sponge after c~ is absorbed, the first 136 bytes of the tape are at 15258, the 2048 bytes of the polynomial at
    15458 are zero; only [64, 96), the block [15258, 15394), the polynomial and [21794, 22730) are written. -/
theorem rf_absorb (C : VCode44 E hp hh fw mx) (P : (Nat → Nat) → Nat → Nat)
    (hperm : ∀ S, (∀ i, S i < 2^64) → E.toEnv.call hp (encState S) = some (encState (P S)))
    (hPl : ∀ S, (∀ i, S i < 2^64) → ∀ i, P S i < 2^64)
    (cdz : ∀ i, E.cdsize ≤ i → E.toEnv.cd i = 0)
    (R : List Nat) (M : Nat → Nat) (rds : Nat) (buf : List Nat)
    (hM : Bz M) (hfp : wordAt M 64 = 21794) (hlen : wordAt M 13410 = 32) (out : List Nat)
    (hout : E.toEnv.call hp (readMem M 13442 32) = some out) (hol : out.length = 136)
    (hob : ∀ v ∈ out, v < 256) :
    ∃ M', Run E ⟨3537, 13410 :: hp :: 15426 :: 2496 :: R, M, rds⟩ buf
        ⟨4473, wordAt M' 15234 :: 3735 :: 0x7fffffffffffffff8 :: 217 :: 2496 :: hp :: 15266 :: 15426 :: 15258 ::
          21794 :: R, M', 136⟩ out ∧
      StAt M' 21794 (absorb P (readMem M 13442 32)) ∧ (∀ i, absorb P (readMem M 13442 32) i < 2^64) ∧
      Bz M' ∧
      (∀ j, j < 136 → M' (15258 + j) = out.getD j 0) ∧ (∀ j, j < 2048 → M' (15458 + j) = 0) ∧
      (∀ x, (x < 64 ∨ 96 ≤ x) → (x < 15258 ∨ 15394 ≤ x) → (x < 15458 ∨ 17506 ≤ x) →
        (x < 21794 ∨ 22730 ≤ x) → M' x = M x) := by
  -- the state taken at the free pointer and cleared
  generalize hM3 : writeMem (mstore M 64 22594) 21794
    ((List.range 800).map fun i => (E.toEnv.cd (E.cdsize + i)).toNat) = M3
  have b3 : Bz M3 := by
    rw [← hM3]
    exact bz_wm (bz_mstore hM _ _) _ _ (zeros_byte E 800)
  have f3 : ∀ x, (x < 64 ∨ 96 ≤ x) → (x < 21794 ∨ 22594 ≤ x) → M3 x = M x := by
    intro x h1 h3
    rw [← hM3, wm_out_map _ _ _ _ _ (by omega), Rec.mstore_out _ _ _ _ (by omega)]
  have z3 : ∀ j, j < 800 → M3 (21794 + j) = 0 := by
    intro j hj
    rw [← hM3, wm_in_map _ _ _ _ _ (by omega) (by omega), Nat.add_sub_cancel_left, cdz _ (by omega)]
    rfl
  have e3 : wordAt M3 13410 = 32 := by
    rw [← hlen]
    exact Rec.wordAt_congr _ _ _ (fun j hj => f3 _ (by omega) (by omega))
  have e4 : wordAt M3 64 = 22594 := by
    apply Rec.wordAt_bytes _ _ _ (by decide)
    intro j hj
    rw [← hM3, wm_out_map _ _ _ _ _ (by omega), Rec.mstore_in _ _ _ _ hj]
  have hSt3 : StAt M3 21794 (fun _ => 0) := by
    intro i hi
    apply Rec.wordAt_bytes _ _ _ (Nat.two_pow_pos 256)
    intro j hj
    rw [show 21794 + 32 * i + j = 21794 + (32 * i + j) by omega, z3 _ (by omega), bt_zero]
  -- the first piece
  have r0 := tRf0 E hp hh fw mx C 13410 hp 15426 2496 R M rds buf
    (by rw [hlen]; decide) (by rw [hfp]; decide) (by rw [hfp, show wadd 800 21794 = 22594 by decide, hM3, e3]; decide)
  rw [hfp, show wadd 800 21794 = 22594 by decide, hM3, e3, e4] at r0
  simp only [show wadd 22594 32 = 22626 by decide, show wadd 32 13410 = 13442 by decide,
    show wadd 22594 104 = 22698 by decide, show wadd 22594 0 = 22594 by decide, Nat.reduceMod] at r0
  have r0' : Run E ⟨3537, 13410 :: hp :: 15426 :: 2496 :: R, M, rds⟩ buf
      ⟨4473, wordAt (padMem M3 22594 13442 32 ((List.range 136).map fun i => (E.toEnv.cd (E.cdsize + i)).toNat)) 22594 ::
        4321 :: 0 :: 32 :: 21794 :: 22594 :: 4182 :: (if 32 < 136 then 1 else 0) :: 22594 :: 21794 :: 3569 :: hp :: 32 ::
        2496 :: hp :: 15426 :: 13410 :: 21794 :: R,
        padMem M3 22594 13442 32 ((List.range 136).map fun i => (E.toEnv.cd (E.cdsize + i)).toNat), rds⟩ buf := r0
  clear r0
  -- the padded block
  obtain ⟨hpad, hbP, hfP⟩ := pad_memZ M3 b3 22594 13442 32 _ (by simp) (fun i hi => zeros_cd E cdz 136 i hi)
    (by decide) (Or.inl (by omega)) (by omega) (by omega)
  generalize hPM : padMem M3 22594 13442 32 ((List.range 136).map fun i => (E.toEnv.cd (E.cdsize + i)).toNat)
    = PM at r0' hpad hbP hfP
  have ect : readMem M3 13442 32 = readMem M 13442 32 :=
    rm_ext _ _ _ _ _ (fun j hj => f3 _ (by omega) (by omega))
  rw [ect] at hpad
  generalize hct : readMem M 13442 32 = ct at hpad hout
  have hctl : ct.length = 32 := by rw [← hct, rm_length]
  have pb : ∀ t, t < 136 → PM (22594 + t) = (padBlock ct).getD t 0 := by
    intro t ht
    rw [← hpad, rm_getD _ _ _ _ ht]
  have h0 : ∀ t, 64 ≤ t → t < 135 → PM (22594 + t) = 0 := by
    intro t h1 h2
    rw [pb t (by omega)]
    unfold padBlock
    rw [getD_range_map 136 _ t (by omega), hctl, if_neg (by omega), if_neg (by omega), if_neg (by omega)]
    rfl
  have h1 : PM (22594 + 135) = 128 := by
    rw [pb 135 (by decide)]
    unfold padBlock
    rw [getD_range_map 136 _ 135 (by decide), hctl, if_neg (by decide), if_neg (by decide), if_pos rfl]
    rfl
  have hStP : StAt PM 21794 (fun _ => 0) := stAt_frame M3 PM 21794 _ hSt3 (fun x h1 h2 => hfP x (by omega))
  obtain ⟨hstB, hbB, hfB⟩ := short_blockZ PM hbP 21794 22594 (fun _ => 0) hStP (fun _ => Nat.two_pow_pos 64)
    (Or.inr (by omega)) (by omega) (by omega) h0 h1
  rw [hpad] at hstB
  have hX : ∀ i, xorBlock (fun _ => 0) (padBlock ct) i < 2^64 := by
    rw [← hpad]
    exact xorBlock_lt _ (fun _ => Nat.two_pow_pos 64) (readMem PM 22594 136) (rm_getD_ltZ hbP (by omega) 136)
  -- the two words of the block
  have r1 := rev_a C (wordAt PM 22594)
    (0 :: 32 :: 21794 :: 22594 :: 4182 :: (if 32 < 136 then 1 else 0) :: 22594 :: 21794 :: 3569 :: hp :: 32 ::
        2496 :: hp :: 15426 :: 13410 :: 21794 :: R) PM rds buf
  have r2 := xor_step0 C (swar (wordAt PM 22594))
    (4182 :: (if 32 < 136 then 1 else 0) :: 22594 :: 21794 :: 3569 :: hp :: 32 :: 2496 :: hp :: 15426 :: 13410 ::
      21794 :: R) PM rds buf
  generalize hM1 : xor4 PM 21794 (swar (wordAt PM 22594)) = M1 at r2 hstB hbB hfB
  have r3 := rev_a C (wordAt M1 22626)
    (32 :: 32 :: 21794 :: 22594 :: 4182 :: (if 32 < 136 then 1 else 0) :: 22594 :: 21794 :: 3569 :: hp :: 32 ::
        2496 :: hp :: 15426 :: 13410 :: 21794 :: R) M1 rds buf
  generalize hG1 : swar (wordAt M1 22626) = G1 at r3 hstB hbB hfB
  generalize hMB : shortMem M1 21794 G1 = MB at hstB hbB hfB
  generalize hS1 : P (xorBlock (fun _ => 0) (padBlock ct)) = S1
  have hS1l : ∀ i, S1 i < 2^64 := by rw [← hS1]; exact hPl _ hX
  have hread : readMem MB 21794 800 = encState (xorBlock (fun _ => 0) (padBlock ct)) :=
    stAt_readZ hbB (by omega) hstB
  -- the memory after the permutation, and the bytes of c~ in it
  generalize hMC : writeMem MB 21794 (encState S1) = MC
  have hbC : Bz MC := by rw [← hMC]; exact bz_wm hbB _ _ (encState_lt _)
  have hfC : ∀ x, (x < 64 ∨ 96 ≤ x) → (x < 21794 ∨ 22730 ≤ x) → MC x = M x := by
    intro x h1 h3
    rw [← hMC, wm_out _ _ _ _ (by rw [encState_length]; omega), hfB x (by omega), hfP x (by omega)]
    exact f3 x h1 (by omega)
  have ecl : wordAt MC 13410 = 32 := by
    rw [← hlen]
    exact Rec.wordAt_congr _ _ _ (fun j hj => hfC _ (by omega) (by omega))
  have ecc : readMem MC 13442 32 = ct := by
    rw [← hct]
    exact rm_ext _ _ _ _ _ (fun j hj => hfC _ (by omega) (by omega))
  have eMB : shortMemG M1 21794 G1 = MB := by rw [shortMemG_eq _ _ _ (by decide), hMB]
  have r4 := tRf1 E hp hh fw mx C G1 32 21794 22594 (if 32 < 136 then 1 else 0) 22594 21794 hp 32 2496 hp 15426 13410
    21794 R M1 rds buf (encState S1) out
  simp only [show wshl 2 32 = 128 by decide, show wadd 21794 128 = 21922 by decide, show wadd 32 32 = 64 by decide,
    show wadd 13410 32 = 13442 by decide] at r4
  have r4' := r4 (by decide)
    (by
      show E.toEnv.call hp (readMem (shortMemG M1 21794 G1) 21794 800) = _
      rw [eMB, hread, ← hS1]
      exact hperm _ hX)
    (by rw [encState_length]; decide) (by decide)
    (by
      show E.toEnv.call hp (readMem (writeMem (shortMemG M1 21794 G1) 21794 (List.take 800 (encState S1))) 13442
        (wordAt (writeMem (shortMemG M1 21794 G1) 21794 (List.take 800 (encState S1))) 13410)) = _
      rw [List.take_of_length_le (by rw [encState_length]; exact Nat.le_refl _), eMB, hMC, ecl, ecc]
      exact hout)
    (by rw [hol]; decide)
  clear r4
  simp only [show wadd 15426 115792089237316195423570985008687907853269984665640564039457584007913129639768 = 15258
      by decide,
    show wadd 15426 115792089237316195423570985008687907853269984665640564039457584007913129639744 = 15234 by decide,
    show wadd 15426 115792089237316195423570985008687907853269984665640564039457584007913129639776 = 15266 by decide,
    show wadd 15426 32 = 15458 by decide, hol,
    List.take_of_length_le (Nat.le_of_eq (encState_length S1)),
    List.take_of_length_le (Nat.le_of_eq hol)] at r4'
  have r4'' : Run E ⟨4321, G1 :: 32 :: 32 :: 21794 :: 22594 :: 4182 :: (if 32 < 136 then 1 else 0) :: 22594 :: 21794 ::
        3569 :: hp :: 32 :: 2496 :: hp :: 15426 :: 13410 :: 21794 :: R, M1, rds⟩ buf
      ⟨4473, wordAt (writeMem (writeMem (writeMem (shortMemG M1 21794 G1) 21794 (encState S1)) 15258 out) 15458
          ((List.range 2048).map fun i => (E.toEnv.cd (E.cdsize + i)).toNat)) 15234 ::
        3735 :: 0x7fffffffffffffff8 :: 217 :: 2496 :: hp :: 15266 :: 15426 :: 15258 :: 21794 :: R,
        writeMem (writeMem (writeMem (shortMemG M1 21794 G1) 21794 (encState S1)) 15258 out) 15458
          ((List.range 2048).map fun i => (E.toEnv.cd (E.cdsize + i)).toNat), 136⟩ out := r4'
  clear r4'
  rw [eMB, hMC] at r4''
  have hS : absorb P ct = S1 := by
    rw [← hS1]
    show absorbN P (ct.length / 136) (fun _ => 0) ct = _
    rw [hctl]
    rfl
  refine ⟨_, run_trans r0' (run_trans r1 (run_trans r2 (run_trans r3 r4''))), ?_, ?_, ?_, ?_, ?_, ?_⟩
  · rw [hS]
    have hStC : StAt MC 21794 S1 := by
      rw [← hMC]; exact stAt_write _ 21794 _ (fun i => Nat.lt_of_lt_of_le (hS1l i) (by decide))
    exact stAt_frame MC _ 21794 S1 hStC (fun x h1 h2 => by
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

end L17e.J
