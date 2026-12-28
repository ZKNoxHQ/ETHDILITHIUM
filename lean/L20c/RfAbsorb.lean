/- SPDX-License-Identifier: MIT
   L20c: the refill routine of the generic ML-DSA-65 verifier from its entry (4151) to the byte reversal of the
   sign bytes, with the free pointer bs of `_verifyTranscript` symbolic (L12j/Absorb.lean is bs = 258): the state
   taken at the free pointer bs + 25664 and cleared, c~ (48 bytes at bs + 16264) absorbed as one padded block, the
   permutation, the helper on c~ (the first 136 bytes of the tape, at bs + 18080) and the polynomial cleared (2048
   bytes at bs + 18280); the memory holds bytes outside [96, bs + 16232) only. -/
import L20c.Mem
import L20c.Base
import L12j.Absorb

set_option autoImplicit false

namespace L20c
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Q MLDSA.KS.Host L12
open MLDSA.KS.Dec (bt)
open L12j (tRf0 tRf1 tXor0 tRevA0 tRevA1 tRevD0 tRevD1 tRevE0 tRevE1)

section
variable {E : Env3} {hp hh fw mx : Nat} {bs : Nat}

/-! The byte reversal at its three return sites. -/

theorem rev_aP (C : VCode65 E hp hh fw mx) (w : Nat) (S : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat) :
    Run E ⟨5087, w :: 4935 :: S, mem, rds⟩ buf ⟨4935, swar w :: S, mem, rds⟩ buf := by
  by_cases h : w = 0
  · subst h
    rw [swar_zero]
    exact tRevA0 E hp hh fw mx C 0 S mem rds buf (by dw)
  · exact tRevA1 E hp hh fw mx C w S mem rds buf (by rw [if_neg h])

theorem rev_dP (C : VCode65 E hp hh fw mx) (w : Nat) (S : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat) :
    Run E ⟨5087, w :: 4349 :: S, mem, rds⟩ buf ⟨4349, swar w :: S, mem, rds⟩ buf := by
  by_cases h : w = 0
  · subst h
    rw [swar_zero]
    exact tRevD0 E hp hh fw mx C 0 S mem rds buf (by dw)
  · exact tRevD1 E hp hh fw mx C w S mem rds buf (by rw [if_neg h])

theorem rev_eP (C : VCode65 E hp hh fw mx) (w : Nat) (S : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat) :
    Run E ⟨5087, w :: 4495 :: S, mem, rds⟩ buf ⟨4495, swar w :: S, mem, rds⟩ buf := by
  by_cases h : w = 0
  · subst h
    rw [swar_zero]
    exact tRevE0 E hp hh fw mx C 0 S mem rds buf (by dw)
  · exact tRevE1 E hp hh fw mx C w S mem rds buf (by rw [if_neg h])

/-- The first word of the padded block (at 26722) is XORed into the four lanes of the state at 25922. -/
theorem xor_step0P (C : VCode65 E hp hh fw mx) (hbs : bs < 3 * 2^30) (G : Nat) (R : List Nat) (M : Nat → Nat) (rds : Nat)
    (buf : List Nat) :
    Run E ⟨4935, G :: 0 :: 48 :: (bs + 25664) :: (bs + 26464) :: R, M, rds⟩ buf
      ⟨5087, wordAt (xor4 M (bs + 25664) G) (bs + 26496) :: 4935 :: 32 :: 48 :: (bs + 25664) :: (bs + 26464) :: R, xor4 M (bs + 25664) G, rds⟩ buf := by
  have r := tXor0 E hp hh fw mx C G 48 (bs + 25664) (bs + 26464) R M rds buf (by dw)
  simp only [show wshl 2 0 = 0 by dw, show wadd (bs + 25664) 0 = (bs + 25664) by dw, show wadd (bs + 25664) 32 = (bs + 25696) by dw,
    show wadd (bs + 25664) 64 = (bs + 25728) by dw, show wadd (bs + 25664) 96 = (bs + 25760) by dw, show wadd 32 0 = 32 by dw,
    show wadd (bs + 26464) 32 = (bs + 26496) by dw] at r
  exact r

/-- The memory after the second word of the short block and the bit of lane 16, as the code computes it. -/
def shortMemGP (M : Nat → Nat) (st G : Nat) : Nat → Nat :=
  mstore (xor4 M (st + 128) G) (st + 512) (wxor 0x8000000000000000 (wordAt (xor4 M (st + 128) G) (st + 512)))

theorem shortMemG_eqP (M : Nat → Nat) (st G : Nat) (h : st + 512 < 2^256) : shortMemGP M st G = shortMem M st G := by
  unfold shortMemGP shortMem
  congr 1
  show 0x8000000000000000 ^^^ _ = _ ^^^ 0x8000000000000000
  exact Nat.xor_comm _ _

theorem zeros_byteP (E : Env3) (n : Nat) : ∀ v ∈ (List.range n).map fun i => (E.toEnv.cd (E.cdsize + i)).toNat, v < 256 :=
  zeros_lt E n

/-- **From the entry of the refill routine to the byte reversal of the sign bytes.** The state at 25922 holds the
    sponge after c~ is absorbed, the first 136 bytes of the tape are at 18338, the 2048 bytes of the polynomial at
    18538 are zero; only [64, 96), the block [18338, 18474), the polynomial and [25922, 26858) are written. -/
theorem rf_absorbP (C : VCode65 E hp hh fw mx) (hbs : bs < 3 * 2^30) (P : (Nat → Nat) → Nat → Nat)
    (hperm : ∀ S, (∀ i, S i < 2^64) → E.toEnv.call hp (encState S) = some (encState (P S)))
    (hPl : ∀ S, (∀ i, S i < 2^64) → ∀ i, P S i < 2^64)
    (cdz : ∀ i, E.cdsize ≤ i → E.toEnv.cd i = 0)
    (R : List Nat) (M : Nat → Nat) (rds : Nat) (buf : List Nat)
    (hM : Bz 96 (bs + 16232) M) (hfp : wordAt M 64 = (bs + 25664)) (hlen : wordAt M (bs + 16232) = 48) (out : List Nat)
    (hout : E.toEnv.call hp (readMem M (bs + 16264) 48) = some out) (hol : out.length = 136)
    (hob : ∀ v ∈ out, v < 256) :
    ∃ M', Run E ⟨4151, (bs + 16232) :: hp :: (bs + 18248) :: 3039 :: R, M, rds⟩ buf
        ⟨5087, wordAt M' (bs + 18056) :: 4349 :: 0x7fffffffffffffff8 :: 207 :: 3039 :: hp :: (bs + 18088) :: (bs + 18248) :: (bs + 18080) ::
          (bs + 25664) :: R, M', 136⟩ out ∧
      StAt M' (bs + 25664) (absorb P (readMem M (bs + 16264) 48)) ∧ (∀ i, absorb P (readMem M (bs + 16264) 48) i < 2^64) ∧
      Bz 96 (bs + 16232) M' ∧
      (∀ j, j < 136 → M' ((bs + 18080) + j) = out.getD j 0) ∧ (∀ j, j < 2048 → M' ((bs + 18280) + j) = 0) ∧
      (∀ x, (x < 64 ∨ 96 ≤ x) → (x < (bs + 18080) ∨ (bs + 18216) ≤ x) → (x < (bs + 18280) ∨ (bs + 20328) ≤ x) →
        (x < (bs + 25664) ∨ (bs + 26600) ≤ x) → M' x = M x) ∧
      (∀ x, 64 ≤ x → x < 96 → M' x = mstore M 64 (bs + 26464) x) := by
  -- the state taken at the free pointer and cleared
  generalize hM3 : writeMem (mstore M 64 (bs + 26464)) (bs + 25664)
    ((List.range 800).map fun i => (E.toEnv.cd (E.cdsize + i)).toNat) = M3
  have b3 : Bz 96 (bs + 16232) M3 := by
    rw [← hM3]
    exact bz_wm (bz_mstore hM _ _) _ _ (zeros_byteP E 800)
  have f3 : ∀ x, (x < 64 ∨ 96 ≤ x) → (x < (bs + 25664) ∨ (bs + 26464) ≤ x) → M3 x = M x := by
    intro x h1 h3
    rw [← hM3, wm_out_map _ _ _ _ _ (by omega), Rec.mstore_out _ _ _ _ (by omega)]
  have z3 : ∀ j, j < 800 → M3 ((bs + 25664) + j) = 0 := by
    intro j hj
    rw [← hM3, wm_in_map _ _ _ _ _ (by omega) (by omega), Nat.add_sub_cancel_left, cdz _ (by omega)]
    rfl
  have e3 : wordAt M3 (bs + 16232) = 48 := by
    rw [← hlen]
    exact Rec.wordAt_congr _ _ _ (fun j hj => f3 _ (by omega) (by omega))
  have e4 : wordAt M3 64 = (bs + 26464) := by
    apply Rec.wordAt_bytes _ _ _ (by dw)
    intro j hj
    rw [← hM3, wm_out_map _ _ _ _ _ (by omega), Rec.mstore_in _ _ _ _ hj]
  have hSt3 : StAt M3 (bs + 25664) (fun _ => 0) := by
    intro i hi
    apply Rec.wordAt_bytes _ _ _ (Nat.two_pow_pos 256)
    intro j hj
    rw [show (bs + 25664) + 32 * i + j = (bs + 25664) + (32 * i + j) by omega, z3 _ (by omega), bt_zero]
  -- the first piece
  have r0 := tRf0 E hp hh fw mx C (bs + 16232) hp (bs + 18248) 3039 R M rds buf
    (by rw [hlen]; decide) (by rw [hfp]; exact alloc_ok _ (by omega)) (by rw [hfp, show wadd 800 (bs + 25664) = (bs + 26464) by dw, hM3, e3]; decide)
  rw [hfp, show wadd 800 (bs + 25664) = (bs + 26464) by dw, hM3, e3, e4] at r0
  simp only [show wadd (bs + 26464) 48 = (bs + 26512) by dw, show wadd 32 (bs + 16232) = (bs + 16264) by dw,
    show wadd (bs + 26464) 104 = (bs + 26568) by dw, show wadd (bs + 26464) 0 = (bs + 26464) by dw, Nat.reduceMod] at r0
  have r0' : Run E ⟨4151, (bs + 16232) :: hp :: (bs + 18248) :: 3039 :: R, M, rds⟩ buf
      ⟨5087, wordAt (padMem M3 (bs + 26464) (bs + 16264) 48 ((List.range 136).map fun i => (E.toEnv.cd (E.cdsize + i)).toNat)) (bs + 26464) ::
        4935 :: 0 :: 48 :: (bs + 25664) :: (bs + 26464) :: 4796 :: (if 48 < 136 then 1 else 0) :: (bs + 26464) :: (bs + 25664) :: 4183 :: hp :: 48 ::
        3039 :: hp :: (bs + 18248) :: (bs + 16232) :: (bs + 25664) :: R,
        padMem M3 (bs + 26464) (bs + 16264) 48 ((List.range 136).map fun i => (E.toEnv.cd (E.cdsize + i)).toNat), rds⟩ buf := r0
  clear r0
  -- the padded block
  obtain ⟨hpad, hbP, hfP⟩ := pad_memZ M3 b3 (bs + 26464) (bs + 16264) 48 _ (by simp) (fun i hi => zeros_cd E cdz 136 i hi)
    (by dw) (Or.inl (by omega)) (by omega) (by omega)
  generalize hPM : padMem M3 (bs + 26464) (bs + 16264) 48 ((List.range 136).map fun i => (E.toEnv.cd (E.cdsize + i)).toNat)
    = PM at r0' hpad hbP hfP
  have ect : readMem M3 (bs + 16264) 48 = readMem M (bs + 16264) 48 :=
    rm_ext _ _ _ _ _ (fun j hj => f3 _ (by omega) (by omega))
  rw [ect] at hpad
  generalize hct : readMem M (bs + 16264) 48 = ct at hpad hout
  have hctl : ct.length = 48 := by rw [← hct, rm_length]
  have pb : ∀ t, t < 136 → PM ((bs + 26464) + t) = (padBlock ct).getD t 0 := by
    intro t ht
    rw [← hpad, rm_getD _ _ _ _ ht]
  have h0 : ∀ t, 64 ≤ t → t < 135 → PM ((bs + 26464) + t) = 0 := by
    intro t h1 h2
    rw [pb t (by omega)]
    unfold padBlock
    rw [getD_range_map 136 _ t (by omega), hctl, if_neg (by omega), if_neg (by omega), if_neg (by omega)]
    rfl
  have h1 : PM ((bs + 26464) + 135) = 128 := by
    rw [pb 135 (by dw)]
    unfold padBlock
    rw [getD_range_map 136 _ 135 (by dw), hctl, if_neg (by dw), if_neg (by dw), if_pos rfl]
    rfl
  have hStP : StAt PM (bs + 25664) (fun _ => 0) := stAt_frame M3 PM (bs + 25664) _ hSt3 (fun x h1 h2 => hfP x (by omega))
  obtain ⟨hstB, hbB, hfB⟩ := short_blockZ PM hbP (bs + 25664) (bs + 26464) (fun _ => 0) hStP (fun _ => Nat.two_pow_pos 64)
    (Or.inr (by omega)) (by omega) (by omega) h0 h1
  rw [hpad] at hstB
  have hX : ∀ i, xorBlock (fun _ => 0) (padBlock ct) i < 2^64 := by
    rw [← hpad]
    exact xorBlock_lt _ (fun _ => Nat.two_pow_pos 64) (readMem PM (bs + 26464) 136) (rm_getD_ltZ hbP (by omega) 136)
  -- the two words of the block
  have r1 := rev_aP C (wordAt PM (bs + 26464))
    (0 :: 48 :: (bs + 25664) :: (bs + 26464) :: 4796 :: (if 48 < 136 then 1 else 0) :: (bs + 26464) :: (bs + 25664) :: 4183 :: hp :: 48 ::
        3039 :: hp :: (bs + 18248) :: (bs + 16232) :: (bs + 25664) :: R) PM rds buf
  have r2 := xor_step0P C hbs (swar (wordAt PM (bs + 26464)))
    (4796 :: (if 48 < 136 then 1 else 0) :: (bs + 26464) :: (bs + 25664) :: 4183 :: hp :: 48 :: 3039 :: hp :: (bs + 18248) :: (bs + 16232) ::
      (bs + 25664) :: R) PM rds buf
  generalize hM1 : xor4 PM (bs + 25664) (swar (wordAt PM (bs + 26464))) = M1 at r2 hstB hbB hfB
  have r3 := rev_aP C (wordAt M1 (bs + 26496))
    (32 :: 48 :: (bs + 25664) :: (bs + 26464) :: 4796 :: (if 48 < 136 then 1 else 0) :: (bs + 26464) :: (bs + 25664) :: 4183 :: hp :: 48 ::
        3039 :: hp :: (bs + 18248) :: (bs + 16232) :: (bs + 25664) :: R) M1 rds buf
  generalize hG1 : swar (wordAt M1 (bs + 26496)) = G1 at r3 hstB hbB hfB
  generalize hMB : shortMem M1 (bs + 25664) G1 = MB at hstB hbB hfB
  generalize hS1 : P (xorBlock (fun _ => 0) (padBlock ct)) = S1
  have hS1l : ∀ i, S1 i < 2^64 := by rw [← hS1]; exact hPl _ hX
  have hread : readMem MB (bs + 25664) 800 = encState (xorBlock (fun _ => 0) (padBlock ct)) :=
    stAt_readZ hbB (by omega) hstB
  -- the memory after the permutation, and the bytes of c~ in it
  generalize hMC : writeMem MB (bs + 25664) (encState S1) = MC
  have hbC : Bz 96 (bs + 16232) MC := by rw [← hMC]; exact bz_wm hbB _ _ (encState_lt _)
  have hfC : ∀ x, (x < 64 ∨ 96 ≤ x) → (x < (bs + 25664) ∨ (bs + 26600) ≤ x) → MC x = M x := by
    intro x h1 h3
    rw [← hMC, wm_out _ _ _ _ (by rw [encState_length]; omega), hfB x (by omega), hfP x (by omega)]
    exact f3 x h1 (by omega)
  have ecl : wordAt MC (bs + 16232) = 48 := by
    rw [← hlen]
    exact Rec.wordAt_congr _ _ _ (fun j hj => hfC _ (by omega) (by omega))
  have ecc : readMem MC (bs + 16264) 48 = ct := by
    rw [← hct]
    exact rm_ext _ _ _ _ _ (fun j hj => hfC _ (by omega) (by omega))
  have eMB : shortMemGP M1 (bs + 25664) G1 = MB := by rw [shortMemG_eqP _ _ _ (by dw), hMB]
  have r4 := tRf1 E hp hh fw mx C G1 48 (bs + 25664) (bs + 26464) (if 48 < 136 then 1 else 0) (bs + 26464) (bs + 25664) hp 48 3039 hp (bs + 18248) (bs + 16232)
    (bs + 25664) R M1 rds buf (encState S1) out
  simp only [show wshl 2 32 = 128 by dw, show wadd (bs + 25664) 128 = (bs + 25792) by dw, show wadd 32 32 = 64 by dw,
    show wadd (bs + 16232) 32 = (bs + 16264) by dw, show wadd (bs + 25792) 32 = (bs + 25824) by dw,
    show wadd (bs + 25792) 64 = (bs + 25856) by dw, show wadd (bs + 25792) 96 = (bs + 25888) by dw,
    show wadd 512 (bs + 25664) = (bs + 26176) by dw] at r4
  have r4' := r4 (by dw)
    (by
      show E.toEnv.call hp (readMem (shortMemGP M1 (bs + 25664) G1) (bs + 25664) 800) = _
      rw [eMB, hread, ← hS1]
      exact hperm _ hX)
    (by rw [encState_length]; decide) (by dw)
    (by
      show E.toEnv.call hp (readMem (writeMem (shortMemGP M1 (bs + 25664) G1) (bs + 25664) (List.take 800 (encState S1))) (bs + 16264)
        (wordAt (writeMem (shortMemGP M1 (bs + 25664) G1) (bs + 25664) (List.take 800 (encState S1))) (bs + 16232))) = _
      rw [List.take_of_length_le (by rw [encState_length]; exact Nat.le_refl _), eMB, hMC, ecl, ecc]
      exact hout)
    (by rw [hol]; decide)
  clear r4
  simp only [show wadd (bs + 18248) 115792089237316195423570985008687907853269984665640564039457584007913129639768 = (bs + 18080)
      by dw,
    show wadd (bs + 18248) 115792089237316195423570985008687907853269984665640564039457584007913129639744 = (bs + 18056) by dw,
    show wadd (bs + 18248) 115792089237316195423570985008687907853269984665640564039457584007913129639776 = (bs + 18088) by dw,
    show wadd (bs + 18248) 32 = (bs + 18280) by dw, hol,
    List.take_of_length_le (Nat.le_of_eq (encState_length S1)),
    List.take_of_length_le (Nat.le_of_eq hol)] at r4'
  have r4'' : Run E ⟨4935, G1 :: 32 :: 48 :: (bs + 25664) :: (bs + 26464) :: 4796 :: (if 48 < 136 then 1 else 0) :: (bs + 26464) :: (bs + 25664) ::
        4183 :: hp :: 48 :: 3039 :: hp :: (bs + 18248) :: (bs + 16232) :: (bs + 25664) :: R, M1, rds⟩ buf
      ⟨5087, wordAt (writeMem (writeMem (writeMem (shortMemGP M1 (bs + 25664) G1) (bs + 25664) (encState S1)) (bs + 18080) out) (bs + 18280)
          ((List.range 2048).map fun i => (E.toEnv.cd (E.cdsize + i)).toNat)) (bs + 18056) ::
        4349 :: 0x7fffffffffffffff8 :: 207 :: 3039 :: hp :: (bs + 18088) :: (bs + 18248) :: (bs + 18080) :: (bs + 25664) :: R,
        writeMem (writeMem (writeMem (shortMemGP M1 (bs + 25664) G1) (bs + 25664) (encState S1)) (bs + 18080) out) (bs + 18280)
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
    have hStC : StAt MC (bs + 25664) S1 := by
      rw [← hMC]; exact stAt_write _ (bs + 25664) _ (fun i => Nat.lt_of_lt_of_le (hS1l i) (by dw))
    exact stAt_frame MC _ (bs + 25664) S1 hStC (fun x h1 h2 => by
      rw [wm_out_map _ _ _ _ _ (by omega), wm_out _ _ _ _ (by omega)])
  · intro i; rw [hS]; exact hS1l i
  · exact bz_wm (bz_wm hbC _ _ hob) _ _ (zeros_byteP E 2048)
  · intro j hj
    rw [wm_out_map _ _ _ _ _ (by omega), wm_in _ _ _ _ (by omega) (by omega), Nat.add_sub_cancel_left]
  · intro j hj
    rw [wm_in_map _ _ _ _ _ (by omega) (by omega), Nat.add_sub_cancel_left, cdz _ (by omega)]
    rfl
  · intro x h1 h2 h3 h4
    rw [wm_out_map _ _ _ _ _ (by omega), wm_out _ _ _ _ (by omega)]
    exact hfC x h1 h4
  · intro x h1 h2
    rw [wm_out_map _ _ _ _ _ (by omega), wm_out _ _ _ _ (by omega), ← hMC,
      wm_out _ _ _ _ (by rw [encState_length]; omega), hfB x (by omega), hfP x (by omega), ← hM3,
      wm_out_map _ _ _ _ _ (by omega)]

end

end L20c
