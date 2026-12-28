/- SPDX-License-Identifier: MIT
   L20e: the sponge of the generic ML-DSA-87 verifier (the 800-byte path of `_verifyTranscript`) as runs, the
   port of KS `Host/SpRun.lean` to the pieces of L20e/PathsS.lean: the byte reversal at its three return sites
   (6526, 6667, 4018) and the four words of a block (`xor_chain`). -/
import L20e.PathsS
import L20e.QRAbsorb

set_option autoImplicit false

namespace L20e.S
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Q MLDSA.KS.Host L17b

section
variable {E : Env3} {hp hh fw mx : Nat}

theorem rev_b (C : VCode87 E hp hh fw mx) (w : Nat) (S : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat) :
    Run E ⟨6678, w :: 6667 :: S, mem, rds⟩ buf ⟨6667, swar w :: S, mem, rds⟩ buf := by
  by_cases h : w = 0
  · subst h
    rw [swar_zero]
    exact sRevB0 E hp hh fw mx C 0 S mem rds buf (by decide)
  · exact sRevB1 E hp hh fw mx C w S mem rds buf (by rw [if_neg h])

theorem rev_c (C : VCode87 E hp hh fw mx) (w : Nat) (S : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat) :
    Run E ⟨6678, w :: 4018 :: S, mem, rds⟩ buf ⟨4018, swar w :: S, mem, rds⟩ buf := by
  by_cases h : w = 0
  · subst h
    rw [swar_zero]
    exact sRevC0 E hp hh fw mx C 0 S mem rds buf (by decide)
  · exact sRevC1 E hp hh fw mx C w S mem rds buf (by rw [if_neg h])

theorem xor_step0 (C : VCode87 E hp hh fw mx) (G rem st ptr x : Nat) (R : List Nat) (M : Nat → Nat) (rds : Nat)
    (buf : List Nat) (hst : st < 2^64) (hptr : ptr < 2^64) (hrem : 32 ≤ rem) :
    Run E ⟨6526, G :: 0 :: rem :: st :: ptr :: x :: R, M, rds⟩ buf
      ⟨6678, wordAt (xor4 M st G) (ptr + 32) :: 6526 :: 32 :: rem :: st :: ptr :: x :: R, xor4 M st G, rds⟩ buf := by
  have r := sXor0 E hp hh fw mx C G rem st ptr x R M rds buf
    (by rw [Rec.wadd_small 0 32 (by decide), if_neg (by omega)])
  simp (disch := omega) only [ws0, Rec.wadd_small, Nat.add_zero, Nat.reduceAdd] at r
  exact r

theorem xor_step32 (C : VCode87 E hp hh fw mx) (G rem st ptr x : Nat) (R : List Nat) (M : Nat → Nat) (rds : Nat)
    (buf : List Nat) (hst : st < 2^64) (hptr : ptr < 2^64) (hrem : 64 ≤ rem) :
    Run E ⟨6526, G :: 32 :: rem :: st :: ptr :: x :: R, M, rds⟩ buf
      ⟨6678, wordAt (xor4 M (st + 128) G) (ptr + 64) :: 6526 :: 64 :: rem :: st :: ptr :: x :: R, xor4 M (st + 128) G,
        rds⟩ buf := by
  have r := sXor32 E hp hh fw mx C G rem st ptr x R M rds buf
    (by rw [Rec.wadd_small 32 32 (by decide), if_neg (by omega)])
  simp (disch := omega) only [ws32, Rec.wadd_small, Nat.add_zero] at r
  exact r

theorem xor_step64 (C : VCode87 E hp hh fw mx) (G rem st ptr x : Nat) (R : List Nat) (M : Nat → Nat) (rds : Nat)
    (buf : List Nat) (hst : st < 2^64) (hptr : ptr < 2^64) (hrem : 96 ≤ rem) :
    Run E ⟨6526, G :: 64 :: rem :: st :: ptr :: x :: R, M, rds⟩ buf
      ⟨6678, wordAt (xor4 M (st + 256) G) (ptr + 96) :: 6526 :: 96 :: rem :: st :: ptr :: x :: R, xor4 M (st + 256) G,
        rds⟩ buf := by
  have r := sXor64 E hp hh fw mx C G rem st ptr x R M rds buf
    (by rw [Rec.wadd_small 64 32 (by decide), if_neg (by omega)])
  simp (disch := omega) only [ws64, Rec.wadd_small, Nat.add_zero] at r
  exact r

theorem xor_step96 (C : VCode87 E hp hh fw mx) (G rem st ptr x : Nat) (R : List Nat) (M : Nat → Nat) (rds : Nat)
    (buf : List Nat) (hst : st < 2^64) (hptr : ptr < 2^64) :
    Run E ⟨6526, G :: 96 :: rem :: st :: ptr :: x :: R, M, rds⟩ buf
      ⟨6678, wordAt (xor4 M (st + 384) G) (ptr + 104) :: 6667 :: 0xffffffffffffffff :: 512 :: st :: x :: R,
        xor4 M (st + 384) G, rds⟩ buf := by
  have r := sXor96 E hp hh fw mx C G rem st ptr x R M rds buf
  simp (disch := omega) only [ws96, Rec.wadd_small, Nat.add_zero] at r
  exact r

/-- The four words of a block: from the byte reversal of the first word to the return of the byte reversal of the
    word that holds the last lane. -/
theorem xor_chain (C : VCode87 E hp hh fw mx) (rem st ptr x : Nat) (R : List Nat) (M : Nat → Nat) (rds : Nat)
    (buf : List Nat) (hst : st < 2^64) (hptr : ptr < 2^64) (hrem : 96 ≤ rem) :
    Run E ⟨6678, wordAt M ptr :: 6526 :: 0 :: rem :: st :: ptr :: x :: R, M, rds⟩ buf
      ⟨6667, swar (wordAt (blockMem4 M st ptr) (ptr + 104)) :: 0xffffffffffffffff :: 512 :: st :: x :: R,
        blockMem4 M st ptr, rds⟩ buf := by
  have a1 := L20e.J.rev_a C (wordAt M ptr) (0 :: rem :: st :: ptr :: x :: R) M rds buf
  have a2 := xor_step0 C (swar (wordAt M ptr)) rem st ptr x R M rds buf hst hptr (by omega)
  have a3 := L20e.J.rev_a C (wordAt (xor4 M st (swar (wordAt M ptr))) (ptr + 32))
    (32 :: rem :: st :: ptr :: x :: R) (xor4 M st (swar (wordAt M ptr))) rds buf
  have a4 := xor_step32 C (swar (wordAt (xor4 M st (swar (wordAt M ptr))) (ptr + 32))) rem st ptr x
    R (xor4 M st (swar (wordAt M ptr))) rds buf hst hptr (by omega)
  exact run_trans a1 (run_trans a2 (run_trans a3 (run_trans a4
    (run_trans (L20e.J.rev_a C _ _ _ rds buf)
      (run_trans (xor_step64 C _ rem st ptr x R _ rds buf hst hptr hrem)
        (run_trans (L20e.J.rev_a C _ _ _ rds buf)
          (run_trans (xor_step96 C _ rem st ptr x R _ rds buf hst hptr)
            (rev_b C _ _ _ rds buf))))))))

end

end L20e.S
