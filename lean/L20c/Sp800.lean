/- SPDX-License-Identifier: MIT
   L20c: the sponge of `_shake256Prefix64Compact` (the transcript of exactly 800 bytes, which the helper would
   read as a raw state) as runs of the generic ML-DSA-65 verifier, on a memory that holds bytes outside a window
   [lo, hi) only (the rows of w1 and the forward answers are not bytes): the clamp of L20c/Mem.lean.

   rev_lP, rev_sP: the byte reversal at its two other return sites (lane 16, the squeeze).
   xw0P, xw32P, xw64P, xw96P: the four words of a block. xchainP: the block, from the first byte reversal to the
   reversal of the word of lane 16. blockMem_agO, xorblock_memZ, pad_memZ': the host's block lemmas on a clamped
   memory. block_fullP: a full block, from the head of the absorb loop (4775) back to it. -/
import L20c.TailMu
import L20c.RfAbsorb
import MLDSA.KS.Host.Ctx800

set_option autoImplicit false

namespace L20c
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Q L12
open MLDSA.KS.Host (StAt encState encState_length encState_lt xorBlock xorBlock_lt xor4 xor4_out blockMem4 blockMem
  xorblock_mem swar swar_zero padMem padBlock pad_mem sq_mem squeeze pack stAt_read stAt_write stAt_frame absorbM
  absorbM_congr absorbN_mem wadd_sub136 rm_getD_lt)

section
variable {E : Env3} {hp hh fw mx : Nat}

theorem rev_lP (C : VCode65 E hp hh fw mx) (w : Nat) (S : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat) :
    Run E ⟨5087, w :: 0x13d4 :: S, mem, rds⟩ buf ⟨5076, swar w :: S, mem, rds⟩ buf := by
  by_cases h : w = 0
  · subst h
    rw [swar_zero]
    exact tRevL0 E hp hh fw mx C 0 S mem rds buf (by dw)
  · exact tRevL1 E hp hh fw mx C w S mem rds buf (by rw [if_neg h])

theorem rev_sP (C : VCode65 E hp hh fw mx) (w : Nat) (S : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat) :
    Run E ⟨5087, w :: 0xb22 :: S, mem, rds⟩ buf ⟨2850, swar w :: S, mem, rds⟩ buf := by
  by_cases h : w = 0
  · subst h
    rw [swar_zero]
    exact tRevS0 E hp hh fw mx C 0 S mem rds buf (by dw)
  · exact tRevS1 E hp hh fw mx C w S mem rds buf (by rw [if_neg h])

variable (z0 z1 z2 z3 z4 z5 z6 z7 z8 z9 z10 z11 : Nat) (S : List Nat)

theorem xw0P (C : VCode65 E hp hh fw mx) (G rem st ptr : Nat) (M : Nat → Nat) (rds : Nat) (buf : List Nat)
    (hst : st < 2^64) (hptr : ptr < 2^64) (hrem : 32 ≤ rem) :
    Run E ⟨4935, G :: 0 :: rem :: st :: ptr :: z0 :: z1 :: z2 :: z3 :: z4 :: z5 :: z6 :: z7 :: z8 :: z9 :: z10 :: z11 :: S,
        M, rds⟩ buf
      ⟨5087, wordAt (xor4 M st G) (ptr + 32) :: 0x1347 :: 32 :: rem :: st :: ptr :: z0 :: z1 :: z2 :: z3 :: z4 :: z5 ::
        z6 :: z7 :: z8 :: z9 :: z10 :: z11 :: S, xor4 M st G, rds⟩ buf := by
  have r := tXw E hp hh fw mx C G 0 rem st ptr z0 z1 z2 z3 z4 z5 z6 z7 z8 z9 z10 z11 S M rds buf (by dw)
    (by rw [show wadd 0 32 = 32 by dw, if_neg (by omega)])
  simp only [show wshl 2 0 = 0 by dw, show wadd st 0 = st by dw, show wadd st 32 = st + 32 by dw,
    show wadd st 64 = st + 64 by dw, show wadd st 96 = st + 96 by dw, show wadd 32 0 = 32 by dw,
    show wadd ptr 32 = ptr + 32 by dw] at r
  exact r

theorem xw32P (C : VCode65 E hp hh fw mx) (G rem st ptr : Nat) (M : Nat → Nat) (rds : Nat) (buf : List Nat)
    (hst : st < 2^64) (hptr : ptr < 2^64) (hrem : 64 ≤ rem) :
    Run E ⟨4935, G :: 32 :: rem :: st :: ptr :: z0 :: z1 :: z2 :: z3 :: z4 :: z5 :: z6 :: z7 :: z8 :: z9 :: z10 :: z11 :: S,
        M, rds⟩ buf
      ⟨5087, wordAt (xor4 M (st + 128) G) (ptr + 64) :: 0x1347 :: 64 :: rem :: st :: ptr :: z0 :: z1 :: z2 :: z3 :: z4 ::
        z5 :: z6 :: z7 :: z8 :: z9 :: z10 :: z11 :: S, xor4 M (st + 128) G, rds⟩ buf := by
  have r := tXw E hp hh fw mx C G 32 rem st ptr z0 z1 z2 z3 z4 z5 z6 z7 z8 z9 z10 z11 S M rds buf (by dw)
    (by rw [show wadd 32 32 = 64 by dw, if_neg (by omega)])
  simp only [show wshl 2 32 = 128 by dw, show wadd st 128 = st + 128 by dw, show wadd (st + 128) 32 = st + 128 + 32 by dw,
    show wadd (st + 128) 64 = st + 128 + 64 by dw, show wadd (st + 128) 96 = st + 128 + 96 by dw,
    show wadd 32 32 = 64 by dw, show wadd ptr 64 = ptr + 64 by dw] at r
  exact r

theorem xw64P (C : VCode65 E hp hh fw mx) (G rem st ptr : Nat) (M : Nat → Nat) (rds : Nat) (buf : List Nat)
    (hst : st < 2^64) (hptr : ptr < 2^64) (hrem : 96 ≤ rem) :
    Run E ⟨4935, G :: 64 :: rem :: st :: ptr :: z0 :: z1 :: z2 :: z3 :: z4 :: z5 :: z6 :: z7 :: z8 :: z9 :: z10 :: z11 :: S,
        M, rds⟩ buf
      ⟨5087, wordAt (xor4 M (st + 256) G) (ptr + 96) :: 0x1347 :: 96 :: rem :: st :: ptr :: z0 :: z1 :: z2 :: z3 :: z4 ::
        z5 :: z6 :: z7 :: z8 :: z9 :: z10 :: z11 :: S, xor4 M (st + 256) G, rds⟩ buf := by
  have r := tXw E hp hh fw mx C G 64 rem st ptr z0 z1 z2 z3 z4 z5 z6 z7 z8 z9 z10 z11 S M rds buf (by dw)
    (by rw [show wadd 64 32 = 96 by dw, if_neg (by omega)])
  simp only [show wshl 2 64 = 256 by dw, show wadd st 256 = st + 256 by dw, show wadd (st + 256) 32 = st + 256 + 32 by dw,
    show wadd (st + 256) 64 = st + 256 + 64 by dw, show wadd (st + 256) 96 = st + 256 + 96 by dw,
    show wadd 32 64 = 96 by dw, show wadd ptr 96 = ptr + 96 by dw] at r
  exact r

theorem xw96P (C : VCode65 E hp hh fw mx) (G rem st ptr : Nat) (M : Nat → Nat) (rds : Nat) (buf : List Nat)
    (hst : st < 2^64) (hptr : ptr < 2^64) :
    Run E ⟨4935, G :: 96 :: rem :: st :: ptr :: z0 :: z1 :: z2 :: z3 :: z4 :: z5 :: z6 :: z7 :: z8 :: z9 :: z10 :: z11 :: S,
        M, rds⟩ buf
      ⟨5087, wordAt (xor4 M (st + 384) G) (ptr + 104) :: 0x13d4 :: 0xffffffffffffffff :: 512 :: st :: z0 :: z1 :: z2 ::
        z3 :: z4 :: z5 :: z6 :: z7 :: z8 :: z9 :: z10 :: z11 :: S, xor4 M (st + 384) G, rds⟩ buf := by
  have r := tX96 E hp hh fw mx C G rem st ptr z0 z1 z2 z3 z4 z5 z6 z7 z8 z9 z10 z11 S M rds buf
  simp only [show wshl 2 96 = 384 by dw, show wadd st 384 = st + 384 by dw, show wadd (st + 384) 32 = st + 384 + 32 by dw,
    show wadd (st + 384) 64 = st + 384 + 64 by dw, show wadd (st + 384) 96 = st + 384 + 96 by dw,
    show wadd ptr 104 = ptr + 104 by dw] at r
  exact r

/-- The four words of a block: from the byte reversal of the first word to the reversal of the word of lane 16. -/
theorem xchainP (C : VCode65 E hp hh fw mx) (rem st ptr : Nat) (M : Nat → Nat) (rds : Nat) (buf : List Nat)
    (hst : st < 2^64) (hptr : ptr < 2^64) (hrem : 96 ≤ rem) :
    Run E ⟨5087, wordAt M ptr :: 0x1347 :: 0 :: rem :: st :: ptr :: z0 :: z1 :: z2 :: z3 :: z4 :: z5 :: z6 :: z7 :: z8 ::
        z9 :: z10 :: z11 :: S, M, rds⟩ buf
      ⟨5076, swar (wordAt (blockMem4 M st ptr) (ptr + 104)) :: 0xffffffffffffffff :: 512 :: st :: z0 :: z1 :: z2 :: z3 ::
        z4 :: z5 :: z6 :: z7 :: z8 :: z9 :: z10 :: z11 :: S, blockMem4 M st ptr, rds⟩ buf := by
  exact run_trans (rev_aP C _ _ _ _ _) (run_trans (xw0P z0 z1 z2 z3 z4 z5 z6 z7 z8 z9 z10 z11 S C _ rem st ptr _ _ _ hst hptr (by omega))
    (run_trans (rev_aP C _ _ _ _ _) (run_trans (xw32P z0 z1 z2 z3 z4 z5 z6 z7 z8 z9 z10 z11 S C _ rem st ptr _ _ _ hst hptr (by omega))
    (run_trans (rev_aP C _ _ _ _ _) (run_trans (xw64P z0 z1 z2 z3 z4 z5 z6 z7 z8 z9 z10 z11 S C _ rem st ptr _ _ _ hst hptr hrem)
    (run_trans (rev_aP C _ _ _ _ _) (run_trans (xw96P z0 z1 z2 z3 z4 z5 z6 z7 z8 z9 z10 z11 S C _ rem st ptr _ _ _ hst hptr)
    (rev_lP C _ _ _ _ _))))))))

end

/-! ### The host's block lemmas on a memory with bytes outside [lo, hi) -/

section
variable {lo hi : Nat}

theorem outR_sub {a n b m : Nat} (h : OutR lo hi a n) (h1 : a ≤ b) (h2 : b + m ≤ a + n) : OutR lo hi b m := by
  unfold OutR at *; omega

theorem blockMem4_agO {M N : Nat → Nat} (h : AgO lo hi M N) (st ptr : Nat) (hst : hi ≤ st) (hp : OutR lo hi ptr 136) :
    AgO lo hi (blockMem4 M st ptr) (blockMem4 N st ptr) := by
  unfold blockMem4
  rw [agO_word h (outR_sub hp (Nat.le_refl _) (by omega))]
  have h1 := xor4_agO h st (swar (wordAt N ptr)) hst
  rw [agO_word h1 (outR_sub hp (by omega) (by omega))]
  have h2 := xor4_agO h1 (st + 128) (swar (wordAt (xor4 N st (swar (wordAt N ptr))) (ptr + 32))) (by omega)
  rw [agO_word h2 (outR_sub hp (by omega) (by omega))]
  have h3 := xor4_agO h2 (st + 256) (swar (wordAt (xor4 (xor4 N st (swar (wordAt N ptr))) (st + 128)
    (swar (wordAt (xor4 N st (swar (wordAt N ptr))) (ptr + 32)))) (ptr + 64))) (by omega)
  rw [agO_word h3 (outR_sub hp (by omega) (by omega))]
  exact xor4_agO h3 (st + 384) _ (by omega)

theorem blockMem_agO {M N : Nat → Nat} (h : AgO lo hi M N) (st ptr : Nat) (hst : hi ≤ st) (hp : OutR lo hi ptr 136) :
    AgO lo hi (blockMem M st ptr) (blockMem N st ptr) := by
  unfold blockMem
  have h4 := blockMem4_agO h st ptr hst hp
  rw [agO_word h4 (Or.inl (by omega)), agO_word h4 (outR_sub hp (by omega) (by omega))]
  exact agO_mstore h4 _ _

theorem rm_getD_ltZ' {M : Nat → Nat} (hM : Bz lo hi M) {a n : Nat} (ha : OutR lo hi a n) (x : Nat) :
    (readMem M a n).getD x 0 < 256 :=
  L12h.getD_lt256 _ (rm_ltZ hM ha) x

theorem xorblock_memZ (M : Nat → Nat) (hM : Bz lo hi M) (st ptr : Nat) (S : Nat → Nat) (h : StAt M st S)
    (hS : ∀ i, S i < 2^64) (hd : ptr + 136 ≤ st ∨ st + 800 ≤ ptr) (hst : hi ≤ st) (hp : OutR lo hi ptr 136) :
    StAt (blockMem M st ptr) st (xorBlock S (readMem M ptr 136)) ∧ Bz lo hi (blockMem M st ptr) ∧
      (∀ x, x < st ∨ st + 544 ≤ x → blockMem M st ptr x = M x) := by
  have e := agO_clampZ lo hi M
  obtain ⟨k1, k2, -⟩ := xorblock_mem (clampZ lo hi M) (clampZ_lt hM) st ptr S (stAt_agO e hst h) hS hd
  have es := blockMem_agO e st ptr hst hp
  rw [← agO_rm e hp] at k1
  refine ⟨stAt_agO (agO_symm es) hst k1, bz_of_agO es k2, ?_⟩
  intro x hx
  unfold blockMem blockMem4
  rw [Rec.mstore_out _ _ _ _ (by omega), xor4_out _ _ _ _ (by omega), xor4_out _ _ _ _ (by omega),
    xor4_out _ _ _ _ (by omega), xor4_out _ _ _ _ (by omega)]

theorem pad_memZ' (M : Nat → Nat) (hM : Bz lo hi M) (d ptr len : Nat) (Z : List Nat) (hZl : Z.length = 136)
    (hZ : ∀ i, i < 136 → Z.getD i 0 = 0) (hlen : len < 136) (hd : ptr + len ≤ d ∨ d + 136 ≤ ptr)
    (hd1 : hi ≤ d) (hp1 : OutR lo hi ptr len) :
    readMem (padMem M d ptr len Z) d 136 = padBlock (readMem M ptr len) ∧
    Bz lo hi (padMem M d ptr len Z) ∧ (∀ x, x < d ∨ d + 136 ≤ x → padMem M d ptr len Z x = M x) := by
  have e := padMem_agO (agO_clampZ lo hi M) d ptr len Z hd1 hp1
  obtain ⟨k1, k2, -⟩ := pad_mem (clampZ lo hi M) (clampZ_lt hM) d ptr len Z hZl hZ hlen hd
  refine ⟨?_, bz_of_agO e k2, ?_⟩
  · rw [agO_rm e (Or.inl hd1), k1, agO_rm (agO_clampZ lo hi M) hp1]
  · intro x hx
    unfold padMem
    rw [Rec.mstore_out _ _ _ _ (by omega), wm_out _ _ _ _ (by simp; omega), wm_out _ _ _ _ (by rw [rm_length]; omega),
      wm_out _ _ _ _ (by omega)]

/-! ### A full block -/

variable {E : Env3} {hp hh fw mx : Nat}

theorem block_fullP (C : VCode65 E hp hh fw mx) (P : (Nat → Nat) → Nat → Nat)
    (hperm : ∀ S, (∀ i, S i < 2^64) → E.toEnv.call hp (encState S) = some (encState (P S)))
    (hPl : ∀ S, (∀ i, S i < 2^64) → ∀ i, P S i < 2^64)
    (ptr st len u1 u2 u3 u4 u5 : Nat) (R : List Nat) (M : Nat → Nat) (rds : Nat) (buf : List Nat) (S : Nat → Nat)
    (hM : Bz lo hi M) (hSt : StAt M st S) (hS : ∀ i, S i < 2^64) (hst : st + 800 < 2^64) (hptr : ptr + 136 < 2^64)
    (hl : len < 2^64) (hd : ptr + 136 ≤ st ∨ st + 800 ≤ ptr) (hlen : 136 ≤ len) (hhi : hi ≤ st)
    (hpo : OutR lo hi ptr 136) :
    ∃ M', Run E ⟨4775, ptr :: st :: 0xaf3 :: hp :: len :: u1 :: u2 :: u3 :: u4 :: u5 :: R, M, rds⟩ buf
        ⟨4775, (ptr + 136) :: st :: 0xaf3 :: hp :: (len - 136) :: u1 :: u2 :: u3 :: u4 :: u5 :: R, M', 800⟩
        (encState (P (xorBlock S (readMem M ptr 136)))) ∧
      StAt M' st (P (xorBlock S (readMem M ptr 136))) ∧ Bz lo hi M' ∧
      (∀ x, x < st ∨ st + 800 ≤ x → M' x = M x) := by
  obtain ⟨hstB, hbB, hfB⟩ := xorblock_memZ M hM st ptr S hSt hS hd hhi hpo
  have hX := xorBlock_lt S hS (readMem M ptr 136) (rm_getD_ltZ' hM hpo)
  have hread : readMem (blockMem M st ptr) st 800 = encState (xorBlock S (readMem M ptr 136)) :=
    stAt_readZ hbB hhi hstB
  have r1 := tAbF E hp hh fw mx C ptr st 0xaf3 hp len u1 u2 u3 u4 u5 R M rds buf (by rw [if_neg (by omega)])
  rw [show wadd ptr 0 = ptr by dw] at r1
  have r2 := xchainP 0x12bc (if len < 136 then 1 else 0) ptr st 0xaf3 hp len u1 u2 u3 u4 u5 R C len st ptr M rds buf
    (by omega) (by omega) (by omega)
  have r3 := tL16 E hp hh fw mx C (swar (wordAt (blockMem4 M st ptr) (ptr + 104))) 0xffffffffffffffff 512 st
    (if len < 136 then 1 else 0) ptr st 0xaf3 hp len u1 u2 u3 u4 u5 R (blockMem4 M st ptr) rds buf
  rw [show wadd st 512 = st + 512 by dw] at r3
  have r4 := tPermF E hp hh fw mx C (if len < 136 then 1 else 0) ptr st 0xaf3 hp len u1 u2 u3 u4 u5 R
    (blockMem M st ptr) rds buf (encState (P (xorBlock S (readMem M ptr 136))))
    (by rw [hread]; exact hperm _ hX) (by rw [encState_length]; decide) (by rw [if_neg (by omega)])
  rw [show wadd ptr 136 = ptr + 136 by dw,
    show wadd len 0xffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffff78 = len - 136 by unfold wadd W; omega,
    List.take_of_length_le (by rw [encState_length]; exact Nat.le_refl _), encState_length] at r4
  refine ⟨writeMem (blockMem M st ptr) st (encState (P (xorBlock S (readMem M ptr 136)))),
    run_trans r1 (run_trans r2 (run_trans r3 r4)), ?_, ?_, ?_⟩
  · exact stAt_write _ st _ (fun i => Nat.lt_of_lt_of_le (hPl _ hX i) (by decide))
  · exact bz_wm hbB _ _ (encState_lt _)
  · intro x hx
    rw [wm_out _ _ _ _ (by rw [encState_length]; omega)]
    exact hfB x (by omega)

/-- n full blocks, from the head of the absorb loop back to it. -/
theorem blocks_runP (C : VCode65 E hp hh fw mx) (P : (Nat → Nat) → Nat → Nat)
    (hperm : ∀ S, (∀ i, S i < 2^64) → E.toEnv.call hp (encState S) = some (encState (P S)))
    (hPl : ∀ S, (∀ i, S i < 2^64) → ∀ i, P S i < 2^64) (st u1 u2 u3 u4 u5 : Nat) (R : List Nat)
    (hst : st + 800 < 2^64) (hhi : hi ≤ st) (hlohi : lo ≤ hi) :
    ∀ (n : Nat) (ptr len : Nat) (M : Nat → Nat) (rds : Nat) (buf : List Nat) (S : Nat → Nat),
      Bz lo hi M → StAt M st S → (∀ i, S i < 2^64) → ptr + 136 * n ≤ lo → len < 2^64 → 136 * n ≤ len →
      ∃ M' rds' buf', Run E ⟨4775, ptr :: st :: 0xaf3 :: hp :: len :: u1 :: u2 :: u3 :: u4 :: u5 :: R, M, rds⟩ buf
          ⟨4775, (ptr + 136 * n) :: st :: 0xaf3 :: hp :: (len - 136 * n) :: u1 :: u2 :: u3 :: u4 :: u5 :: R, M', rds'⟩ buf' ∧
        StAt M' st (absorbM P n S M ptr) ∧ (∀ i, absorbM P n S M ptr i < 2^64) ∧ Bz lo hi M' ∧
        (∀ x, x < st ∨ st + 800 ≤ x → M' x = M x) := by
  intro n
  induction n with
  | zero =>
    intro ptr len M rds buf S hM hSt hS _ _ _
    exact ⟨M, rds, buf, fun m => ⟨m, reach4_refl _ _⟩, hSt, hS, hM, fun _ _ => rfl⟩
  | succ n ih =>
    intro ptr len M rds buf S hM hSt hS hp1 hl hlen
    obtain ⟨M1, r1, hSt1, hM1, hf1⟩ := block_fullP C P hperm hPl ptr st len u1 u2 u3 u4 u5 R M rds buf S hM hSt hS hst
      (by omega) hl (by omega) (by omega) hhi (Or.inr (by omega))
    have hX := xorBlock_lt S hS (readMem M ptr 136) (rm_getD_ltZ' hM (Or.inr (by omega)))
    obtain ⟨M2, rds2, buf2, r2, hSt2, hS2, hM2, hf2⟩ := ih (ptr + 136) (len - 136) M1 800 _
      (P (xorBlock S (readMem M ptr 136))) hM1 hSt1 (hPl _ hX) (by omega) (by omega) (by omega)
    have ec := absorbM_congr P n (P (xorBlock S (readMem M ptr 136))) M M1 (ptr + 136)
      (fun x h1 h2 => hf1 x (by omega))
    refine ⟨M2, rds2, buf2, ?_, ?_, ?_, hM2, fun x hx => by rw [hf2 x hx, hf1 x hx]⟩
    · have r := run_trans r1 r2
      rw [show ptr + 136 + 136 * n = ptr + 136 * (n + 1) by omega,
        show len - 136 - 136 * n = len - 136 * (n + 1) by omega] at r
      exact r
    · rw [ec] at hSt2; exact hSt2
    · rw [ec] at hS2; exact hS2

end

/-! ### The last block and the two output words -/

section
variable {lo hi : Nat} {E : Env3} {hp hh fw mx : Nat}

/-- **The padded last block and the squeeze**, from the head of the absorb loop to the comparison (2950): the block
    built at the free pointer d, the permutation, the two words of output at u2, u2 + 32 (the preimage μ ‖ w1), the
    helper call on its 832 bytes (`hcall`, for every memory that agrees outside the state and the block). -/
theorem block_lastP (C : VCode65 E hp hh fw mx) (P : (Nat → Nat) → Nat → Nat)
    (hperm : ∀ S, (∀ i, S i < 2^64) → E.toEnv.call hp (encState S) = some (encState (P S)))
    (hPl : ∀ S, (∀ i, S i < 2^64) → ∀ i, P S i < 2^64) (cdz : ∀ i, E.cdsize ≤ i → E.toEnv.cd i = 0)
    (ptr st len d u1 u2 u3 u4 : Nat) (R : List Nat) (M : Nat → Nat) (rds : Nat) (buf : List Nat) (S : Nat → Nat)
    (hM : Bz lo hi M) (hSt : StAt M st S) (hS : ∀ i, S i < 2^64) (hst : st + 800 < 2^64)
    (hfp : wordAt M 64 = d) (hdl : d + 136 < 2^64) (hlen1 : 96 ≤ len) (hlen2 : len < 136)
    (hd1 : ptr + len ≤ d ∨ d + 136 ≤ ptr) (hd2 : d + 136 ≤ st ∨ st + 800 ≤ d) (hhi : hi ≤ st) (hhd : hi ≤ d)
    (hlohi : lo ≤ hi) (hpo : OutR lo hi ptr len) (hu2 : u2 + 64 ≤ lo)
    (S' : Nat → Nat) (hS' : S' = P (xorBlock S (padBlock (readMem M ptr len)))) (out1 : List Nat)
    (hcall : ∀ Mf : Nat → Nat, (∀ x, (x < st ∨ st + 800 ≤ x) → (x < d ∨ d + 136 ≤ x) → Mf x = M x) →
      E.toEnv.call u1 (readMem (mstore (mstore Mf (u2 + 32) (swar (pack (S' 4) (S' 5) (S' 6) (S' 7)))) u2
        (swar (pack (S' 0) (S' 1) (S' 2) (S' 3)))) u2 832) = some out1) :
    ∃ Mf : Nat → Nat,
      Run E ⟨4775, ptr :: st :: 0xaf3 :: hp :: len :: u1 :: u2 :: u3 :: u4 :: st :: R, M, rds⟩ buf
        ⟨2950, 1 :: u3 :: u4 :: R, writeMem (mstore (mstore Mf (u2 + 32) (swar (pack (S' 4) (S' 5) (S' 6) (S' 7)))) u2
          (swar (pack (S' 0) (S' 1) (S' 2) (S' 3)))) 0 (out1.take 48), out1.length⟩ out1 ∧
      (∀ x, (x < st ∨ st + 800 ≤ x) → (x < d ∨ d + 136 ≤ x) → Mf x = M x) := by
  -- the padded block at the free pointer
  have hZl : ((List.range 136).map fun i => (E.toEnv.cd (E.cdsize + i)).toNat).length = 136 := by simp
  have r1 := tAbL E hp hh fw mx C ptr st 0xaf3 hp len u1 u2 u3 u4 st R M rds buf (by rw [if_pos hlen2]; decide)
  rw [hfp] at r1
  simp only [show wadd d len = d + len by dw, show wadd d 104 = d + 104 by dw, show wadd d 0 = d by dw,
    Nat.reduceMod] at r1
  have r1' : Run E ⟨4775, ptr :: st :: 0xaf3 :: hp :: len :: u1 :: u2 :: u3 :: u4 :: st :: R, M, rds⟩ buf
      ⟨5087, wordAt (padMem M d ptr len ((List.range 136).map fun i => (E.toEnv.cd (E.cdsize + i)).toNat)) d ::
        0x1347 :: 0 :: len :: st :: d :: 0x12bc :: (if len < 136 then 1 else 0) :: d :: st :: 0xaf3 :: hp :: len ::
        u1 :: u2 :: u3 :: u4 :: st :: R,
        padMem M d ptr len ((List.range 136).map fun i => (E.toEnv.cd (E.cdsize + i)).toNat), rds⟩ buf := r1
  clear r1
  obtain ⟨hpad, hbP, hfP⟩ := pad_memZ' M hM d ptr len _ hZl (fun i hi => MLDSA.KS.Host.zeros_cd E cdz 136 i hi)
    hlen2 hd1 hhd hpo
  generalize hPM : padMem M d ptr len ((List.range 136).map fun i => (E.toEnv.cd (E.cdsize + i)).toNat) = PM
    at r1' hpad hbP hfP
  -- the block on the state
  have hStP : StAt PM st S := stAt_frame M PM st S hSt (fun x h1 h2 => hfP x (by omega))
  obtain ⟨hstB, hbB, hfB⟩ := xorblock_memZ PM hbP st d S hStP hS hd2 hhi (Or.inl hhd)
  rw [hpad] at hstB
  have hX : ∀ i, xorBlock S (padBlock (readMem M ptr len)) i < 2^64 := by
    rw [← hpad]
    exact xorBlock_lt S hS (readMem PM d 136) (rm_getD_ltZ' hbP (Or.inl hhd))
  have hread : readMem (blockMem PM st d) st 800 = encState (xorBlock S (padBlock (readMem M ptr len))) :=
    stAt_readZ hbB hhi hstB
  have r2 := xchainP 0x12bc (if len < 136 then 1 else 0) d st 0xaf3 hp len u1 u2 u3 u4 st R C len st d PM rds buf
    (by omega) (by omega) hlen1
  have r3 := tL16 E hp hh fw mx C (swar (wordAt (blockMem4 PM st d) (d + 104))) 0xffffffffffffffff 512 st
    (if len < 136 then 1 else 0) d st 0xaf3 hp len u1 u2 u3 u4 st R (blockMem4 PM st d) rds buf
  rw [show wadd st 512 = st + 512 by dw] at r3
  have hS'l : ∀ i, S' i < 2^64 := by rw [hS']; exact hPl _ hX
  have r4 := tPermL E hp hh fw mx C (if len < 136 then 1 else 0) d st 0xaf3 hp len u1 u2 u3 u4 st R
    (blockMem PM st d) rds buf (encState S') (by rw [hread, hS']; exact hperm _ hX) (by rw [encState_length]; decide)
    (by rw [if_pos hlen2]; decide)
  rw [List.take_of_length_le (by rw [encState_length]; exact Nat.le_refl _), encState_length] at r4
  generalize hMf : writeMem (blockMem PM st d) st (encState S') = Mf at r4
  have hStF : StAt Mf st S' := by
    rw [← hMf]; exact stAt_write _ st _ (fun i => Nat.lt_of_lt_of_le (hS'l i) (by decide))
  have hfF : ∀ x, (x < st ∨ st + 800 ≤ x) → (x < d ∨ d + 136 ≤ x) → Mf x = M x := by
    intro x h1 h2
    rw [← hMf, wm_out _ _ _ _ (by rw [encState_length]; omega), hfB x (by omega)]
    exact hfP x h2
  have r5 := tAbEnd E hp hh fw mx C d st hp len u1 u2 u3 u4 st R Mf 800 (encState S')
  -- the second output word
  have e4 : wordAt Mf (st + 128) = S' 4 := hStF 4 (by decide)
  have e5 : wordAt Mf (st + 128 + 32) = S' 5 := by
    have := hStF 5 (by decide); rwa [show st + 32 * 5 = st + 128 + 32 by omega] at this
  have e6 : wordAt Mf (st + 128 + 64) = S' 6 := by
    have := hStF 6 (by decide); rwa [show st + 32 * 6 = st + 128 + 64 by omega] at this
  have e7 : wordAt Mf (st + 128 + 96) = S' 7 := by
    have := hStF 7 (by decide); rwa [show st + 32 * 7 = st + 128 + 96 by omega] at this
  have r6 := tSq E hp hh fw mx C 32 u1 u2 u3 u4 st R Mf 800 (encState S')
  simp only [show wshl 2 32 = 128 by dw, show wadd st 128 = st + 128 by dw, show wadd (st + 128) 32 = st + 128 + 32 by dw,
    show wadd (st + 128) 64 = st + 128 + 64 by dw, show wadd (st + 128) 96 = st + 128 + 96 by dw] at r6
  rw [e4, e5, e6, e7] at r6
  have r7 := rev_sP C (pack (S' 4) (S' 5) (S' 6) (S' 7)) (32 :: u1 :: u2 :: u3 :: u4 :: st :: R) Mf 800 (encState S')
  have r8 := tSqN E hp hh fw mx C (swar (pack (S' 4) (S' 5) (S' 6) (S' 7))) 32 u1 u2 u3 u4 st R Mf 800 (encState S')
    (by decide)
  rw [show wand 0xffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffe0
      (wadd 0xffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffff 32) = 0 by decide,
    show wadd u2 32 = u2 + 32 by dw] at r8
  generalize hMg : mstore Mf (u2 + 32) (swar (pack (S' 4) (S' 5) (S' 6) (S' 7))) = Mg at r8
  have hStG : StAt Mg st S' :=
    stAt_frame Mf Mg st S' hStF (fun x h1 h2 => by rw [← hMg]; exact Rec.mstore_out _ _ _ _ (by omega))
  have g0 : wordAt Mg st = S' 0 := hStG 0 (by decide)
  have g1 : wordAt Mg (st + 32) = S' 1 := hStG 1 (by decide)
  have g2 : wordAt Mg (st + 64) = S' 2 := hStG 2 (by decide)
  have g3 : wordAt Mg (st + 96) = S' 3 := hStG 3 (by decide)
  -- the first output word and the helper on μ ‖ w1
  have r9 := tSq E hp hh fw mx C 0 u1 u2 u3 u4 st R Mg 800 (encState S')
  simp only [show wshl 2 0 = 0 by dw, show wadd st 0 = st by dw, show wadd st 32 = st + 32 by dw,
    show wadd st 64 = st + 64 by dw, show wadd st 96 = st + 96 by dw] at r9
  rw [g0, g1, g2, g3] at r9
  have r10 := rev_sP C (pack (S' 0) (S' 1) (S' 2) (S' 3)) (0 :: u1 :: u2 :: u3 :: u4 :: st :: R) Mg 800 (encState S')
  have r11 := tSqZ E hp hh fw mx C (swar (pack (S' 0) (S' 1) (S' 2) (S' 3))) 0 u1 u2 u3 u4 st R Mg 800 (encState S') out1
    (by decide) (by rw [show wadd u2 0 = u2 by dw, ← hMg]; exact hcall Mf hfF)
  rw [show wadd u2 0 = u2 by dw] at r11
  subst hMg
  exact ⟨Mf, run_trans r1' (run_trans r2 (run_trans r3 (run_trans r4 (run_trans r5 (run_trans r6 (run_trans r7
    (run_trans r8 (run_trans r9 (run_trans r10 r11))))))))), hfF⟩

end

end L20c
