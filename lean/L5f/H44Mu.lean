/- SPDX-License-Identifier: MIT
   From the end of the decode stage of DFQ44X2 to the challenge stage (port of MLDSA/KS/Host/Mu.lean):
   the root key contract read from slot 0, the test of its code size (EXTCODESIZE, Evm5), the copy of
   its directory (128 bytes from byte 17898 of its code), tr in front of the transcript and the call of
   the helper for µ, whose first 64 bytes land at 2496.

   mu_run: the run, for a transcript whose length is not 800 and a root contract of 18,026 bytes.
   mu_badsize: a root contract of another size: the call reverts. -/
import L5f.H44Decode
import L5f.Evm5
import MLDSA.KS.Host.Mu

set_option autoImplicit false

namespace MLDSA.KS.H44
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Evm5 MLDSA.KS.Q
open MLDSA.KS.Host (wsub_ne take_lt map_lt)
open MLDSA.KS.Dec (bt)

/-- The memory after the copy of the directory. -/
abbrev u0 (E : Env3) (mem : Nat → Nat) : Nat → Nat :=
  writeMem (mstore mem 0x920 (E.sload 0)) 0x940 ((List.range 128).map fun i => E.extcode (E.sload 0) (0x45ea + i))

/-- The memory at the call of the helper: tr in front of the transcript. -/
abbrev u1 (E : Env3) (mem : Nat → Nat) : Nat → Nat := writeMem (u0 E mem) 0x35a0 (readMem (u0 E mem) 0x980 64)

/-- The memory at the challenge stage: µ at 2496. -/
abbrev u2 (E : Env3) (mem : Nat → Nat) (o : List Nat) : Nat → Nat := writeMem (u1 E mem) 0x9c0 (o.take 64)

/-- EXTCODESIZE of the root key contract, at 21842. -/
theorem dir_extsize (E : Env3) (xs : Nat → Nat) (impl helper hash fw : Nat) (C : HostCode E impl helper hash fw)
    (st : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat) (a : Nat) :
    Run5 E xs ⟨21842, a :: st, mem, rds⟩ buf ⟨21843, xs a :: st, mem, rds⟩ buf :=
  run5_extsize E xs 21842 21843 rfl a st mem rds buf (byteAt E 21818 hF C.f 24 0x3b 21842 (bF (24, 0x3b) (by decide)) rfl)

/-- From the end of the decode stage to the challenge stage. `tl` is the length of the transcript,
    `y0` the helper. -/
theorem mu_run (E : Env3) (xs : Nat → Nat) (impl helper hash fw : Nat) (C : HostCode E impl helper hash fw)
    (y0 y1 y2 y3 : Nat) (S : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat)
    (hsz : xs (E.sload 0) = 18026) (tl : Nat) (htl : wordAt mem 0x3580 = tl) (hlt : tl < 2^256)
    (h800 : tl ≠ 800) (out : List Nat) (hc : E.toEnv.call y0 (readMem (u1 E mem) 0x35a0 tl) = some out)
    (hl : out.length = 136) :
    Run5 E xs ⟨21827, 0x2d00 :: y0 :: y1 :: y2 :: 953 :: 0xfdb52ce7 :: y3 :: S, mem, rds⟩ buf
      ⟨22040, 0x2d00 :: y2 :: y0 :: y1 :: 0xfdb52ce7 :: y3 :: S, u2 E mem out, 136⟩ out := by
  have e : wordAt (u1 E mem) 0x3580 = tl := by
    rw [← htl]
    apply Rec.wordAt_congr
    intro j hj
    simp only [u1, u0]
    memr
  have r1 := run5_of_run E xs (pDir E impl helper hash fw C y0 y1 y2 y3 S mem rds buf)
  have r2 := dir_extsize E xs impl helper hash fw C
    (0x466a :: E.sload 0 :: y0 :: y1 :: y2 :: 0x2d00 :: 0xfdb52ce7 :: y3 :: S) mem rds buf (E.sload 0)
  have r3 := pMu E impl helper hash fw C (xs (E.sload 0)) (E.sload 0) y0 y1 y2 y3 S mem rds buf out
    (by rw [hsz]; decide)
    (by show wsub (wordAt (u1 E mem) 0x3580) 800 ≠ 0; rw [e]; exact wsub_ne _ _ hlt (by decide) h800)
    (by show E.toEnv.call y0 (readMem (u1 E mem) 0x35a0 (wordAt (u1 E mem) 0x3580)) = some out; rw [e]; exact hc)
    (by rw [hl]; decide)
  rw [hl] at r3
  exact run5_trans r1 (run5_trans r2 (run5_of_run E xs r3))

/-- A root key contract whose code size is not 18,026 bytes: the call reverts. -/
theorem mu_badsize (E : Env3) (xs : Nat → Nat) (impl helper hash fw : Nat) (C : HostCode E impl helper hash fw)
    (y0 y1 y2 y3 : Nat) (S : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat)
    (hsz : xs (E.sload 0) ≠ 18026) (hx : xs (E.sload 0) < 2^256) :
    ∃ b, RunEnd5 E xs ⟨21827, 0x2d00 :: y0 :: y1 :: y2 :: 953 :: 0xfdb52ce7 :: y3 :: S, mem, rds⟩ buf (.rev b) := by
  have r1 := run5_of_run E xs (pDir E impl helper hash fw C y0 y1 y2 y3 S mem rds buf)
  have r2 := dir_extsize E xs impl helper hash fw C
    (0x466a :: E.sload 0 :: y0 :: y1 :: y2 :: 0x2d00 :: 0xfdb52ce7 :: y3 :: S) mem rds buf (E.sload 0)
  have r3 := pDirBad E impl helper hash fw C (xs (E.sload 0)) (E.sload 0) y0 y1 y2 y3 S mem rds buf
    (wsub_ne _ _ hx (by decide) hsz)
  exact ⟨_, run5_end r1 (run5_end r2 (end5_of_end E xs (by intro h; cases h) r3))⟩

attribute [local irreducible] mstore writeMem readMem

/-- The transcript at the call of the helper: tr from the code of the root key contract, then the
    bytes that the entry wrote. -/
theorem u1_read (E : Env3) (mem : Nat → Nat) :
    (∀ i, i < 64 → u1 E mem (0x35a0 + i) = E.extcode (E.sload 0) (17898 + 64 + i)) ∧
    ∀ a, 13792 ≤ a → u1 E mem a = mem a := by
  constructor
  · intro i hi
    simp only [u1, u0]
    memr
    exact congrArg _ (by omega)
  · intro a ha
    simp only [u1, u0]
    memr

/-- The memory at the challenge stage: bytes, µ, the address of the root key contract, the directory,
    and the memory that the stage leaves unchanged. -/
theorem u2_read (E : Env3) (mem : Nat → Nat) (hmem : ∀ a, mem a < 256) (o : List Nat) (hob : ∀ v ∈ o, v < 256)
    (hl : 64 ≤ o.length) (hx : ∀ i, E.extcode (E.sload 0) i < 256) :
    (∀ a, u2 E mem o a < 256) ∧
    (∀ i, i < 64 → u2 E mem o (2496 + i) = o.getD i 0) ∧
    (∀ i, i < 32 → u2 E mem o (2336 + i) = bt i (E.sload 0)) ∧
    (∀ i, i < 128 → u2 E mem o (2368 + i) = E.extcode (E.sload 0) (17898 + i)) ∧
    ∀ a, (a < 2336 ∨ 2560 ≤ a) → (a < 13728 ∨ 13792 ≤ a) → u2 E mem o a = mem a := by
  refine ⟨?_, ?_, ?_, ?_, ?_⟩
  · simp only [u2, u1, u0]
    apply Rec.wm_lt _ _ _ _ (take_lt _ _ hob)
    apply Rec.wm_lt _ _ _ _ (Rec.rm_lt _ _ _ ?_)
    · apply Rec.wm_lt _ _ _ _ (map_lt _ _ (fun i => hx _))
      exact Rec.mstore_lt _ _ _ hmem
    · apply Rec.wm_lt _ _ _ _ (map_lt _ _ (fun i => hx _))
      exact Rec.mstore_lt _ _ _ hmem
  · intro i hi
    simp only [u2, u1, u0]
    memr
  · intro i hi
    simp only [u2, u1, u0]
    memr
  · intro i hi
    simp only [u2, u1, u0]
    memr
  · intro a h1 h2
    simp only [u2, u1, u0]
    memr

end MLDSA.KS.H44
