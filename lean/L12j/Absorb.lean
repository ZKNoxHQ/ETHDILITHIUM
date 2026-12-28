/- SPDX-License-Identifier: MIT
   L12j: the refill routine of the generic ML-DSA-65 verifier from its entry (4151) to the byte reversal of the
   sign bytes: the state taken at the free pointer 25922 and cleared, c~ (48 bytes at 16522) absorbed as one
   padded block (KS `short_block`), the permutation, the helper on c~ (the first 136 bytes of the tape, at 18338)
   and the polynomial cleared (2048 bytes at 18538). Port of KS `Host/RfRun.lean` `rf_absorb` on the pieces of
   L12j/Paths.lean, for a memory whose cells are bytes outside [96, 16490) only (L12j/Mem.lean). -/
import L12j.Mem

set_option autoImplicit false

namespace L12j
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Q MLDSA.KS.Host L12
open MLDSA.KS.Dec (bt)

section
variable {E : Env3} {hp hh fw mx : Nat}

/-! The byte reversal at its three return sites. -/

theorem rev_a (C : VCode65 E hp hh fw mx) (w : Nat) (S : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat) :
    Run E ⟨5087, w :: 4935 :: S, mem, rds⟩ buf ⟨4935, swar w :: S, mem, rds⟩ buf := by
  by_cases h : w = 0
  · subst h
    rw [swar_zero]
    exact tRevA0 E hp hh fw mx C 0 S mem rds buf (by decide)
  · exact tRevA1 E hp hh fw mx C w S mem rds buf (by rw [if_neg h])

theorem rev_d (C : VCode65 E hp hh fw mx) (w : Nat) (S : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat) :
    Run E ⟨5087, w :: 4349 :: S, mem, rds⟩ buf ⟨4349, swar w :: S, mem, rds⟩ buf := by
  by_cases h : w = 0
  · subst h
    rw [swar_zero]
    exact tRevD0 E hp hh fw mx C 0 S mem rds buf (by decide)
  · exact tRevD1 E hp hh fw mx C w S mem rds buf (by rw [if_neg h])

theorem rev_e (C : VCode65 E hp hh fw mx) (w : Nat) (S : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat) :
    Run E ⟨5087, w :: 4495 :: S, mem, rds⟩ buf ⟨4495, swar w :: S, mem, rds⟩ buf := by
  by_cases h : w = 0
  · subst h
    rw [swar_zero]
    exact tRevE0 E hp hh fw mx C 0 S mem rds buf (by decide)
  · exact tRevE1 E hp hh fw mx C w S mem rds buf (by rw [if_neg h])

/-- The first word of the padded block (at 26722) is XORed into the four lanes of the state at 25922. -/
theorem xor_step0 (C : VCode65 E hp hh fw mx) (G : Nat) (R : List Nat) (M : Nat → Nat) (rds : Nat)
    (buf : List Nat) :
    Run E ⟨4935, G :: 0 :: 48 :: 25922 :: 26722 :: R, M, rds⟩ buf
      ⟨5087, wordAt (xor4 M 25922 G) 26754 :: 4935 :: 32 :: 48 :: 25922 :: 26722 :: R, xor4 M 25922 G, rds⟩ buf := by
  have r := tXor0 E hp hh fw mx C G 48 25922 26722 R M rds buf (by decide)
  simp only [show wshl 2 0 = 0 by decide, show wadd 25922 0 = 25922 by decide, show wadd 25922 32 = 25954 by decide,
    show wadd 25922 64 = 25986 by decide, show wadd 25922 96 = 26018 by decide, show wadd 32 0 = 32 by decide,
    show wadd 26722 32 = 26754 by decide] at r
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

/-- **From the entry of the refill routine to the byte reversal of the sign bytes.** The state at 25922 holds the
    sponge after c~ is absorbed, the first 136 bytes of the tape are at 18338, the 2048 bytes of the polynomial at
    18538 are zero; only [64, 96), the block [18338, 18474), the polynomial and [25922, 26858) are written. -/
theorem rf_absorb (C : VCode65 E hp hh fw mx) (P : (Nat → Nat) → Nat → Nat)
    (hperm : ∀ S, (∀ i, S i < 2^64) → E.toEnv.call hp (encState S) = some (encState (P S)))
    (hPl : ∀ S, (∀ i, S i < 2^64) → ∀ i, P S i < 2^64)
    (cdz : ∀ i, E.cdsize ≤ i → E.toEnv.cd i = 0)
    (R : List Nat) (M : Nat → Nat) (rds : Nat) (buf : List Nat)
    (hM : Bz M) (hfp : wordAt M 64 = 25922) (hlen : wordAt M 16490 = 48) (out : List Nat)
    (hout : E.toEnv.call hp (readMem M 16522 48) = some out) (hol : out.length = 136)
    (hob : ∀ v ∈ out, v < 256) :
    ∃ M', Run E ⟨4151, 16490 :: hp :: 18506 :: 3039 :: R, M, rds⟩ buf
        ⟨5087, wordAt M' 18314 :: 4349 :: 0x7fffffffffffffff8 :: 207 :: 3039 :: hp :: 18346 :: 18506 :: 18338 ::
          25922 :: R, M', 136⟩ out ∧
      StAt M' 25922 (absorb P (readMem M 16522 48)) ∧ (∀ i, absorb P (readMem M 16522 48) i < 2^64) ∧
      Bz M' ∧
      (∀ j, j < 136 → M' (18338 + j) = out.getD j 0) ∧ (∀ j, j < 2048 → M' (18538 + j) = 0) ∧
      (∀ x, (x < 64 ∨ 96 ≤ x) → (x < 18338 ∨ 18474 ≤ x) → (x < 18538 ∨ 20586 ≤ x) →
        (x < 25922 ∨ 26858 ≤ x) → M' x = M x) := by
  -- the state taken at the free pointer and cleared
  generalize hM3 : writeMem (mstore M 64 26722) 25922
    ((List.range 800).map fun i => (E.toEnv.cd (E.cdsize + i)).toNat) = M3
  have b3 : Bz M3 := by
    rw [← hM3]
    exact bz_wm (bz_mstore hM _ _) _ _ (zeros_byte E 800)
  have f3 : ∀ x, (x < 64 ∨ 96 ≤ x) → (x < 25922 ∨ 26722 ≤ x) → M3 x = M x := by
    intro x h1 h3
    rw [← hM3, wm_out_map _ _ _ _ _ (by omega), Rec.mstore_out _ _ _ _ (by omega)]
  have z3 : ∀ j, j < 800 → M3 (25922 + j) = 0 := by
    intro j hj
    rw [← hM3, wm_in_map _ _ _ _ _ (by omega) (by omega), Nat.add_sub_cancel_left, cdz _ (by omega)]
    rfl
  have e3 : wordAt M3 16490 = 48 := by
    rw [← hlen]
    exact Rec.wordAt_congr _ _ _ (fun j hj => f3 _ (by omega) (by omega))
  have e4 : wordAt M3 64 = 26722 := by
    apply Rec.wordAt_bytes _ _ _ (by decide)
    intro j hj
    rw [← hM3, wm_out_map _ _ _ _ _ (by omega), Rec.mstore_in _ _ _ _ hj]
  have hSt3 : StAt M3 25922 (fun _ => 0) := by
    intro i hi
    apply Rec.wordAt_bytes _ _ _ (Nat.two_pow_pos 256)
    intro j hj
    rw [show 25922 + 32 * i + j = 25922 + (32 * i + j) by omega, z3 _ (by omega), bt_zero]
  -- the first piece
  have r0 := tRf0 E hp hh fw mx C 16490 hp 18506 3039 R M rds buf
    (by rw [hlen]; decide) (by rw [hfp]; decide) (by rw [hfp, show wadd 800 25922 = 26722 by decide, hM3, e3]; decide)
  rw [hfp, show wadd 800 25922 = 26722 by decide, hM3, e3, e4] at r0
  simp only [show wadd 26722 48 = 26770 by decide, show wadd 32 16490 = 16522 by decide,
    show wadd 26722 104 = 26826 by decide, show wadd 26722 0 = 26722 by decide, Nat.reduceMod] at r0
  have r0' : Run E ⟨4151, 16490 :: hp :: 18506 :: 3039 :: R, M, rds⟩ buf
      ⟨5087, wordAt (padMem M3 26722 16522 48 ((List.range 136).map fun i => (E.toEnv.cd (E.cdsize + i)).toNat)) 26722 ::
        4935 :: 0 :: 48 :: 25922 :: 26722 :: 4796 :: (if 48 < 136 then 1 else 0) :: 26722 :: 25922 :: 4183 :: hp :: 48 ::
        3039 :: hp :: 18506 :: 16490 :: 25922 :: R,
        padMem M3 26722 16522 48 ((List.range 136).map fun i => (E.toEnv.cd (E.cdsize + i)).toNat), rds⟩ buf := r0
  clear r0
  -- the padded block
  obtain ⟨hpad, hbP, hfP⟩ := pad_memZ M3 b3 26722 16522 48 _ (by simp) (fun i hi => zeros_cd E cdz 136 i hi)
    (by decide) (Or.inl (by omega)) (by omega) (by omega)
  generalize hPM : padMem M3 26722 16522 48 ((List.range 136).map fun i => (E.toEnv.cd (E.cdsize + i)).toNat)
    = PM at r0' hpad hbP hfP
  have ect : readMem M3 16522 48 = readMem M 16522 48 :=
    rm_ext _ _ _ _ _ (fun j hj => f3 _ (by omega) (by omega))
  rw [ect] at hpad
  generalize hct : readMem M 16522 48 = ct at hpad hout
  have hctl : ct.length = 48 := by rw [← hct, rm_length]
  have pb : ∀ t, t < 136 → PM (26722 + t) = (padBlock ct).getD t 0 := by
    intro t ht
    rw [← hpad, rm_getD _ _ _ _ ht]
  have h0 : ∀ t, 64 ≤ t → t < 135 → PM (26722 + t) = 0 := by
    intro t h1 h2
    rw [pb t (by omega)]
    unfold padBlock
    rw [getD_range_map 136 _ t (by omega), hctl, if_neg (by omega), if_neg (by omega), if_neg (by omega)]
    rfl
  have h1 : PM (26722 + 135) = 128 := by
    rw [pb 135 (by decide)]
    unfold padBlock
    rw [getD_range_map 136 _ 135 (by decide), hctl, if_neg (by decide), if_neg (by decide), if_pos rfl]
    rfl
  have hStP : StAt PM 25922 (fun _ => 0) := stAt_frame M3 PM 25922 _ hSt3 (fun x h1 h2 => hfP x (by omega))
  obtain ⟨hstB, hbB, hfB⟩ := short_blockZ PM hbP 25922 26722 (fun _ => 0) hStP (fun _ => Nat.two_pow_pos 64)
    (Or.inr (by omega)) (by omega) (by omega) h0 h1
  rw [hpad] at hstB
  have hX : ∀ i, xorBlock (fun _ => 0) (padBlock ct) i < 2^64 := by
    rw [← hpad]
    exact xorBlock_lt _ (fun _ => Nat.two_pow_pos 64) (readMem PM 26722 136) (rm_getD_ltZ hbP (by omega) 136)
  -- the two words of the block
  have r1 := rev_a C (wordAt PM 26722)
    (0 :: 48 :: 25922 :: 26722 :: 4796 :: (if 48 < 136 then 1 else 0) :: 26722 :: 25922 :: 4183 :: hp :: 48 ::
        3039 :: hp :: 18506 :: 16490 :: 25922 :: R) PM rds buf
  have r2 := xor_step0 C (swar (wordAt PM 26722))
    (4796 :: (if 48 < 136 then 1 else 0) :: 26722 :: 25922 :: 4183 :: hp :: 48 :: 3039 :: hp :: 18506 :: 16490 ::
      25922 :: R) PM rds buf
  generalize hM1 : xor4 PM 25922 (swar (wordAt PM 26722)) = M1 at r2 hstB hbB hfB
  have r3 := rev_a C (wordAt M1 26754)
    (32 :: 48 :: 25922 :: 26722 :: 4796 :: (if 48 < 136 then 1 else 0) :: 26722 :: 25922 :: 4183 :: hp :: 48 ::
        3039 :: hp :: 18506 :: 16490 :: 25922 :: R) M1 rds buf
  generalize hG1 : swar (wordAt M1 26754) = G1 at r3 hstB hbB hfB
  generalize hMB : shortMem M1 25922 G1 = MB at hstB hbB hfB
  generalize hS1 : P (xorBlock (fun _ => 0) (padBlock ct)) = S1
  have hS1l : ∀ i, S1 i < 2^64 := by rw [← hS1]; exact hPl _ hX
  have hread : readMem MB 25922 800 = encState (xorBlock (fun _ => 0) (padBlock ct)) :=
    stAt_readZ hbB (by omega) hstB
  -- the memory after the permutation, and the bytes of c~ in it
  generalize hMC : writeMem MB 25922 (encState S1) = MC
  have hbC : Bz MC := by rw [← hMC]; exact bz_wm hbB _ _ (encState_lt _)
  have hfC : ∀ x, (x < 64 ∨ 96 ≤ x) → (x < 25922 ∨ 26858 ≤ x) → MC x = M x := by
    intro x h1 h3
    rw [← hMC, wm_out _ _ _ _ (by rw [encState_length]; omega), hfB x (by omega), hfP x (by omega)]
    exact f3 x h1 (by omega)
  have ecl : wordAt MC 16490 = 48 := by
    rw [← hlen]
    exact Rec.wordAt_congr _ _ _ (fun j hj => hfC _ (by omega) (by omega))
  have ecc : readMem MC 16522 48 = ct := by
    rw [← hct]
    exact rm_ext _ _ _ _ _ (fun j hj => hfC _ (by omega) (by omega))
  have eMB : shortMemG M1 25922 G1 = MB := by rw [shortMemG_eq _ _ _ (by decide), hMB]
  have r4 := tRf1 E hp hh fw mx C G1 48 25922 26722 (if 48 < 136 then 1 else 0) 26722 25922 hp 48 3039 hp 18506 16490
    25922 R M1 rds buf (encState S1) out
  simp only [show wshl 2 32 = 128 by decide, show wadd 25922 128 = 26050 by decide, show wadd 32 32 = 64 by decide,
    show wadd 16490 32 = 16522 by decide] at r4
  have r4' := r4 (by decide)
    (by
      show E.toEnv.call hp (readMem (shortMemG M1 25922 G1) 25922 800) = _
      rw [eMB, hread, ← hS1]
      exact hperm _ hX)
    (by rw [encState_length]; decide) (by decide)
    (by
      show E.toEnv.call hp (readMem (writeMem (shortMemG M1 25922 G1) 25922 (List.take 800 (encState S1))) 16522
        (wordAt (writeMem (shortMemG M1 25922 G1) 25922 (List.take 800 (encState S1))) 16490)) = _
      rw [List.take_of_length_le (by rw [encState_length]; exact Nat.le_refl _), eMB, hMC, ecl, ecc]
      exact hout)
    (by rw [hol]; decide)
  clear r4
  simp only [show wadd 18506 115792089237316195423570985008687907853269984665640564039457584007913129639768 = 18338
      by decide,
    show wadd 18506 115792089237316195423570985008687907853269984665640564039457584007913129639744 = 18314 by decide,
    show wadd 18506 115792089237316195423570985008687907853269984665640564039457584007913129639776 = 18346 by decide,
    show wadd 18506 32 = 18538 by decide, hol,
    List.take_of_length_le (Nat.le_of_eq (encState_length S1)),
    List.take_of_length_le (Nat.le_of_eq hol)] at r4'
  have r4'' : Run E ⟨4935, G1 :: 32 :: 48 :: 25922 :: 26722 :: 4796 :: (if 48 < 136 then 1 else 0) :: 26722 :: 25922 ::
        4183 :: hp :: 48 :: 3039 :: hp :: 18506 :: 16490 :: 25922 :: R, M1, rds⟩ buf
      ⟨5087, wordAt (writeMem (writeMem (writeMem (shortMemG M1 25922 G1) 25922 (encState S1)) 18338 out) 18538
          ((List.range 2048).map fun i => (E.toEnv.cd (E.cdsize + i)).toNat)) 18314 ::
        4349 :: 0x7fffffffffffffff8 :: 207 :: 3039 :: hp :: 18346 :: 18506 :: 18338 :: 25922 :: R,
        writeMem (writeMem (writeMem (shortMemG M1 25922 G1) 25922 (encState S1)) 18338 out) 18538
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
    have hStC : StAt MC 25922 S1 := by
      rw [← hMC]; exact stAt_write _ 25922 _ (fun i => Nat.lt_of_lt_of_le (hS1l i) (by decide))
    exact stAt_frame MC _ 25922 S1 hStC (fun x h1 h2 => by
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

end L12j
