/- SPDX-License-Identifier: MIT
   L21b: the sponge of the generic ML-DSA-44 verifier ZKNOX_dilithium on its own transcript (the 800-byte path of
   `_verifyTranscript`, `_shake256Prefix64Compact`) as runs, on the pieces of L20d/PathsT.lean (and L17e's byte
   reversal returning to 4321): the byte reversal at the return sites 4462 and 2319, and the four words of a block
   (`xor_chain`, from the reversal of the block's first word to the return of the reversal of the word holding
   lane 16). Port of L20e/SRun.lean (ML-DSA-87) to the 44 code. -/
import L20d.PathsT
import L17e.RAbsorb

set_option autoImplicit false

namespace L21b
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Q MLDSA.KS.Host L17a

section
variable {E : Env3} {hp hh fw mx : Nat}

theorem rev_f (C : VCode44 E hp hh fw mx) (w : Nat) (S : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat) :
    Run E ⟨4473, w :: 4462 :: S, mem, rds⟩ buf ⟨4462, swar w :: S, mem, rds⟩ buf := by
  by_cases h : w = 0
  · subst h
    rw [swar_zero]
    exact L20d.T.revF0 E hp hh fw mx C 0 S mem rds buf (by decide)
  · exact L20d.T.revF1 E hp hh fw mx C w S mem rds buf (by rw [if_neg h])

theorem rev_g (C : VCode44 E hp hh fw mx) (w : Nat) (S : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat) :
    Run E ⟨4473, w :: 2319 :: S, mem, rds⟩ buf ⟨2319, swar w :: S, mem, rds⟩ buf := by
  by_cases h : w = 0
  · subst h
    rw [swar_zero]
    exact L20d.T.revG0 E hp hh fw mx C 0 S mem rds buf (by decide)
  · exact L20d.T.revG1 E hp hh fw mx C w S mem rds buf (by rw [if_neg h])

variable (y4 y5 y6 y7 y8 y9 y10 y11 y12 y13 y14 y15 y16 : Nat)

theorem xor_step0 (C : VCode44 E hp hh fw mx) (G rem st ptr : Nat) (S : List Nat) (M : Nat → Nat) (rds : Nat)
    (buf : List Nat) (hst : st < 2^64) (hptr : ptr < 2^64) (hrem : 32 ≤ rem) :
    Run E ⟨4321, G :: 0 :: rem :: st :: ptr :: y4 :: y5 :: y6 :: y7 :: y8 :: y9 :: y10 :: y11 :: y12 :: y13 :: y14 ::
        y15 :: y16 :: S, M, rds⟩ buf
      ⟨4473, wordAt (xor4 M st G) (ptr + 32) :: 4321 :: 32 :: rem :: st :: ptr :: y4 :: y5 :: y6 :: y7 :: y8 :: y9 ::
        y10 :: y11 :: y12 :: y13 :: y14 :: y15 :: y16 :: S, xor4 M st G, rds⟩ buf := by
  have r := L20d.T.xK0 E hp hh fw mx C G rem st ptr y4 y5 y6 y7 y8 y9 y10 y11 y12 y13 y14 y15 y16 S M rds buf
    (by rw [Rec.wadd_small 0 32 (by decide), if_neg (by omega)])
  simp (disch := omega) only [ws0, Rec.wadd_small, Nat.add_zero, Nat.reduceAdd] at r
  exact r

theorem xor_step32 (C : VCode44 E hp hh fw mx) (G rem st ptr : Nat) (S : List Nat) (M : Nat → Nat) (rds : Nat)
    (buf : List Nat) (hst : st < 2^64) (hptr : ptr < 2^64) (hrem : 64 ≤ rem) :
    Run E ⟨4321, G :: 32 :: rem :: st :: ptr :: y4 :: y5 :: y6 :: y7 :: y8 :: y9 :: y10 :: y11 :: y12 :: y13 :: y14 ::
        y15 :: y16 :: S, M, rds⟩ buf
      ⟨4473, wordAt (xor4 M (st + 128) G) (ptr + 64) :: 4321 :: 64 :: rem :: st :: ptr :: y4 :: y5 :: y6 :: y7 :: y8 ::
        y9 :: y10 :: y11 :: y12 :: y13 :: y14 :: y15 :: y16 :: S, xor4 M (st + 128) G, rds⟩ buf := by
  have r := L20d.T.xK32 E hp hh fw mx C G rem st ptr y4 y5 y6 y7 y8 y9 y10 y11 y12 y13 y14 y15 y16 S M rds buf
    (by rw [Rec.wadd_small 32 32 (by decide), if_neg (by omega)])
  simp (disch := omega) only [ws32, Rec.wadd_small, Nat.add_zero, Nat.reduceAdd] at r
  exact r

theorem xor_step64 (C : VCode44 E hp hh fw mx) (G rem st ptr : Nat) (S : List Nat) (M : Nat → Nat) (rds : Nat)
    (buf : List Nat) (hst : st < 2^64) (hptr : ptr < 2^64) (hrem : 96 ≤ rem) :
    Run E ⟨4321, G :: 64 :: rem :: st :: ptr :: y4 :: y5 :: y6 :: y7 :: y8 :: y9 :: y10 :: y11 :: y12 :: y13 :: y14 ::
        y15 :: y16 :: S, M, rds⟩ buf
      ⟨4473, wordAt (xor4 M (st + 256) G) (ptr + 96) :: 4321 :: 96 :: rem :: st :: ptr :: y4 :: y5 :: y6 :: y7 :: y8 ::
        y9 :: y10 :: y11 :: y12 :: y13 :: y14 :: y15 :: y16 :: S, xor4 M (st + 256) G, rds⟩ buf := by
  have r := L20d.T.xK64 E hp hh fw mx C G rem st ptr y4 y5 y6 y7 y8 y9 y10 y11 y12 y13 y14 y15 y16 S M rds buf
    (by rw [Rec.wadd_small 64 32 (by decide), if_neg (by omega)])
  simp (disch := omega) only [ws64, Rec.wadd_small, Nat.add_zero, Nat.reduceAdd] at r
  exact r

theorem xor_step96 (C : VCode44 E hp hh fw mx) (G rem st ptr : Nat) (S : List Nat) (M : Nat → Nat) (rds : Nat)
    (buf : List Nat) (hst : st < 2^64) (hptr : ptr < 2^64) :
    Run E ⟨4321, G :: 96 :: rem :: st :: ptr :: y4 :: y5 :: y6 :: y7 :: y8 :: y9 :: y10 :: y11 :: y12 :: y13 :: y14 ::
        y15 :: y16 :: S, M, rds⟩ buf
      ⟨4473, wordAt (xor4 M (st + 384) G) (ptr + 104) :: 4462 :: 0xffffffffffffffff :: 512 :: st :: y4 :: y5 :: y6 ::
        y7 :: y8 :: y9 :: y10 :: y11 :: y12 :: y13 :: y14 :: y15 :: y16 :: S, xor4 M (st + 384) G, rds⟩ buf := by
  have r := L20d.T.xK96 E hp hh fw mx C G rem st ptr y4 y5 y6 y7 y8 y9 y10 y11 y12 y13 y14 y15 y16 S M rds buf
  simp (disch := omega) only [ws96, Rec.wadd_small, Nat.add_zero, Nat.reduceAdd] at r
  exact r

/-- The four words of a block: from the byte reversal of the first word to the return of the byte reversal of the
    word that holds the last lane. -/
theorem xor_chain (C : VCode44 E hp hh fw mx) (rem st ptr : Nat) (S : List Nat) (M : Nat → Nat) (rds : Nat)
    (buf : List Nat) (hst : st < 2^64) (hptr : ptr < 2^64) (hrem : 96 ≤ rem) :
    Run E ⟨4473, wordAt M ptr :: 4321 :: 0 :: rem :: st :: ptr :: y4 :: y5 :: y6 :: y7 :: y8 :: y9 :: y10 :: y11 ::
        y12 :: y13 :: y14 :: y15 :: y16 :: S, M, rds⟩ buf
      ⟨4462, swar (wordAt (blockMem4 M st ptr) (ptr + 104)) :: 0xffffffffffffffff :: 512 :: st :: y4 :: y5 :: y6 ::
        y7 :: y8 :: y9 :: y10 :: y11 :: y12 :: y13 :: y14 :: y15 :: y16 :: S, blockMem4 M st ptr, rds⟩ buf := by
  have a1 := L17e.J.rev_a C (wordAt M ptr) (0 :: rem :: st :: ptr :: y4 :: y5 :: y6 :: y7 :: y8 :: y9 :: y10 :: y11 ::
    y12 :: y13 :: y14 :: y15 :: y16 :: S) M rds buf
  have a2 := xor_step0 y4 y5 y6 y7 y8 y9 y10 y11 y12 y13 y14 y15 y16 C (swar (wordAt M ptr)) rem st ptr S M rds buf
    hst hptr (by omega)
  have a3 := L17e.J.rev_a C (wordAt (xor4 M st (swar (wordAt M ptr))) (ptr + 32))
    (32 :: rem :: st :: ptr :: y4 :: y5 :: y6 :: y7 :: y8 :: y9 :: y10 :: y11 :: y12 :: y13 :: y14 :: y15 :: y16 :: S)
    (xor4 M st (swar (wordAt M ptr))) rds buf
  have a4 := xor_step32 y4 y5 y6 y7 y8 y9 y10 y11 y12 y13 y14 y15 y16 C
    (swar (wordAt (xor4 M st (swar (wordAt M ptr))) (ptr + 32))) rem st ptr S (xor4 M st (swar (wordAt M ptr))) rds
    buf hst hptr (by omega)
  exact run_trans a1 (run_trans a2 (run_trans a3 (run_trans a4
    (run_trans (L17e.J.rev_a C _ _ _ rds buf)
      (run_trans (xor_step64 y4 y5 y6 y7 y8 y9 y10 y11 y12 y13 y14 y15 y16 C _ rem st ptr S _ rds buf hst hptr hrem)
        (run_trans (L17e.J.rev_a C _ _ _ rds buf)
          (run_trans (xor_step96 y4 y5 y6 y7 y8 y9 y10 y11 y12 y13 y14 y15 y16 C _ rem st ptr S _ rds buf hst hptr)
            (rev_f C _ _ _ rds buf))))))))

end

end L21b
