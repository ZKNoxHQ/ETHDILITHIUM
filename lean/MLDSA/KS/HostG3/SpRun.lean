/- SPDX-License-Identifier: MIT
   The sponge of the host of DFQ65G3 (port of Host/SpRun.lean) as runs of the frame.

   rev_aG3, rev_bG3, rev_cG3: the byte reversal returns `swar` of its argument, at its three call sites.
   xor_chainG3: the four words of a block, from the first byte reversal to the one of the last lane.
   block_fullG: a full block. From the head of the loop back to it, the state words hold
   `P (xorBlock S B)` for the block B at the pointer, when the helper answers 800 bytes of state with
   the permuted state.
   block_lastG: the last block and the two output words. The run reaches the challenge stage with
   the first 64 bytes of the sponge at 2528. -/
import MLDSA.KS.HostG3.PathsSp
import MLDSA.KS.Host.SpRun

set_option autoImplicit false

namespace MLDSA.KS.Host
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Q
open MLDSA.KS.Dec (bt)

theorem ws0G3 : wshl 2 0 = 0 := by decide
theorem ws32G3 : wshl 2 32 = 128 := by decide
theorem ws64G3 : wshl 2 64 = 256 := by decide
theorem ws96G3 : wshl 2 96 = 384 := by decide

/-! The byte reversal at its three call sites. -/

theorem rev_aG3 (E : Env3) (impl helper : Nat) (C : HostCodeT E impl helper) (w : Nat) (S : List Nat)
    (mem : Nat → Nat) (rds : Nat) (buf : List Nat) :
    Run E ⟨63927, w :: 0xf909 :: S, mem, rds⟩ buf ⟨63753, swar w :: S, mem, rds⟩ buf := by
  by_cases h : w = 0
  · subst h
    rw [swar_zero]
    exact tRevA0 E impl helper C 0 S mem rds buf (by decide)
  · exact tRevA1 E impl helper C w S mem rds buf (by rw [if_neg h])

theorem rev_bG3 (E : Env3) (impl helper : Nat) (C : HostCodeT E impl helper) (w : Nat) (S : List Nat)
    (mem : Nat → Nat) (rds : Nat) (buf : List Nat) :
    Run E ⟨63927, w :: 0xf997 :: S, mem, rds⟩ buf ⟨63895, swar w :: S, mem, rds⟩ buf := by
  by_cases h : w = 0
  · subst h
    rw [swar_zero]
    exact tRevB0 E impl helper C 0 S mem rds buf (by decide)
  · exact tRevB1 E impl helper C w S mem rds buf (by rw [if_neg h])

theorem rev_cG3 (E : Env3) (impl helper : Nat) (C : HostCodeT E impl helper) (w : Nat) (S : List Nat)
    (mem : Nat → Nat) (rds : Nat) (buf : List Nat) :
    Run E ⟨63927, w :: 0xf179 :: S, mem, rds⟩ buf ⟨61817, swar w :: S, mem, rds⟩ buf := by
  by_cases h : w = 0
  · subst h
    rw [swar_zero]
    exact tRevC0 E impl helper C 0 S mem rds buf (by decide)
  · exact tRevC1 E impl helper C w S mem rds buf (by rw [if_neg h])

/-! The four words of a block. The stack below the block pointer is not read. -/

theorem xor_step0G3 (E : Env3) (impl helper : Nat) (C : HostCodeT E impl helper)
    (G rem st ptr : Nat) (R : List Nat) (M : Nat → Nat) (rds : Nat) (buf : List Nat)
    (hst : st < 2^64) (hptr : ptr < 2^64) (hrem : 32 ≤ rem) :
    Run E ⟨63753, G :: 0 :: rem :: st :: ptr :: R, M, rds⟩ buf
      ⟨63927, wordAt (xor4 M st G) (ptr + 32) :: 0xf909 :: 32 :: rem :: st :: ptr :: R, xor4 M st G, rds⟩ buf := by
  have r := tXor0 E impl helper C G rem st ptr R M rds buf
    (by rw [Rec.wadd_small 0 32 (by decide), if_neg (by omega)])
  simp (disch := omega) only [ws0G3, Rec.wadd_small, Nat.add_zero, Nat.reduceAdd] at r
  exact r

theorem xor_step32G3 (E : Env3) (impl helper : Nat) (C : HostCodeT E impl helper)
    (G rem st ptr : Nat) (R : List Nat) (M : Nat → Nat) (rds : Nat) (buf : List Nat)
    (hst : st < 2^64) (hptr : ptr < 2^64) (hrem : 64 ≤ rem) :
    Run E ⟨63753, G :: 32 :: rem :: st :: ptr :: R, M, rds⟩ buf
      ⟨63927, wordAt (xor4 M (st + 128) G) (ptr + 64) :: 0xf909 :: 64 :: rem :: st :: ptr :: R, xor4 M (st + 128) G,
        rds⟩ buf := by
  have r := tXor32 E impl helper C G rem st ptr R M rds buf
    (by rw [Rec.wadd_small 32 32 (by decide), if_neg (by omega)])
  simp (disch := omega) only [ws32G3, Rec.wadd_small, Nat.add_zero, Nat.reduceAdd] at r
  exact r

theorem xor_step64G3 (E : Env3) (impl helper : Nat) (C : HostCodeT E impl helper)
    (G rem st ptr : Nat) (R : List Nat) (M : Nat → Nat) (rds : Nat) (buf : List Nat)
    (hst : st < 2^64) (hptr : ptr < 2^64) (hrem : 96 ≤ rem) :
    Run E ⟨63753, G :: 64 :: rem :: st :: ptr :: R, M, rds⟩ buf
      ⟨63927, wordAt (xor4 M (st + 256) G) (ptr + 96) :: 0xf909 :: 96 :: rem :: st :: ptr :: R, xor4 M (st + 256) G,
        rds⟩ buf := by
  have r := tXor64 E impl helper C G rem st ptr R M rds buf
    (by rw [Rec.wadd_small 64 32 (by decide), if_neg (by omega)])
  simp (disch := omega) only [ws64G3, Rec.wadd_small, Nat.add_zero, Nat.reduceAdd] at r
  exact r

theorem xor_step96G3 (E : Env3) (impl helper : Nat) (C : HostCodeT E impl helper)
    (G rem st ptr : Nat) (R : List Nat) (M : Nat → Nat) (rds : Nat) (buf : List Nat)
    (hst : st < 2^64) (hptr : ptr < 2^64) :
    Run E ⟨63753, G :: 96 :: rem :: st :: ptr :: R, M, rds⟩ buf
      ⟨63927, wordAt (xor4 M (st + 384) G) (ptr + 104) :: 0xf997 :: 0xffffffffffffffff :: 512 :: st :: R,
        xor4 M (st + 384) G, rds⟩ buf := by
  have r := tXor96 E impl helper C G rem st ptr R M rds buf
  simp (disch := omega) only [ws96G3, Rec.wadd_small, Nat.add_zero, Nat.reduceAdd] at r
  exact r

/-- The four words of a block: from the byte reversal of the first word to the return of the byte
    reversal of the word that holds the last lane. -/
theorem xor_chainG3 (E : Env3) (impl helper : Nat) (C : HostCodeT E impl helper)
    (rem st ptr : Nat) (R : List Nat) (M : Nat → Nat) (rds : Nat) (buf : List Nat)
    (hst : st < 2^64) (hptr : ptr < 2^64) (hrem : 96 ≤ rem) :
    Run E ⟨63927, wordAt M ptr :: 0xf909 :: 0 :: rem :: st :: ptr :: R, M, rds⟩ buf
      ⟨63895, swar (wordAt (blockMem4 M st ptr) (ptr + 104)) :: 0xffffffffffffffff :: 512 :: st :: R,
        blockMem4 M st ptr, rds⟩ buf := by
  have a1 := rev_aG3 E impl helper C (wordAt M ptr) (0 :: rem :: st :: ptr :: R) M rds buf
  have a2 := xor_step0G3 E impl helper C (swar (wordAt M ptr)) rem st ptr R M rds buf hst hptr (by omega)
  have a3 := rev_aG3 E impl helper C (wordAt (xor4 M st (swar (wordAt M ptr))) (ptr + 32))
    (32 :: rem :: st :: ptr :: R) (xor4 M st (swar (wordAt M ptr))) rds buf
  have a4 := xor_step32G3 E impl helper C (swar (wordAt (xor4 M st (swar (wordAt M ptr))) (ptr + 32))) rem st ptr
    R (xor4 M st (swar (wordAt M ptr))) rds buf hst hptr (by omega)
  exact run_trans a1 (run_trans a2 (run_trans a3 (run_trans a4
    (run_trans (rev_aG3 E impl helper C _ _ _ rds buf)
      (run_trans (xor_step64G3 E impl helper C _ rem st ptr R _ rds buf hst hptr hrem)
        (run_trans (rev_aG3 E impl helper C _ _ _ rds buf)
          (run_trans (xor_step96G3 E impl helper C _ rem st ptr R _ rds buf hst hptr)
            (rev_bG3 E impl helper C _ _ _ rds buf))))))))

end MLDSA.KS.Host
