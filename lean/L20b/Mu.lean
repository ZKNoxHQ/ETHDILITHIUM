/- SPDX-License-Identifier: MIT
   From the end of the decode stage of DFQ44G3 to the challenge stage (port of L18b/Mu.lean): the root key
   contract read from slot 0, the test of its code size (EXTCODESIZE, Evm5), the copy of its directory (64 bytes
   from byte 51834 of its code: tr), tr in front of the transcript and the marked call of the helper for µ,
   whose first 64 bytes land at 2432.

   mu_run: the run, for a transcript whose length is not 800 and a root contract of 51,898 bytes.
   mu_badsize: a root contract of another size: the call reverts. -/
import L20b.Decode
import L16i.HostM
import MLDSA.KS.Wire.Region
import L5f.Evm5
import MLDSA.KS.Host.Mu

set_option autoImplicit false
set_option relaxedAutoImplicit false

namespace L20b
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Evm5 MLDSA.KS.Q
open MLDSA.KS.Host (wsub_ne take_lt map_lt)
open MLDSA.KS.Dec (bt)

/-- The memory after the copy of the directory (128 bytes: the two other key contracts, then tr). -/
abbrev u0 (E : Env3) (mem : Nat → Nat) : Nat → Nat :=
  writeMem (mstore mem 0x920 (E.sload 0)) 0x940 ((List.range 64).map fun i => E.extcode (E.sload 0) (0xca7a + i))

/-- The memory before the call of the helper: tr in front of the transcript. -/
abbrev u1 (E : Env3) (mem : Nat → Nat) : Nat → Nat := writeMem (u0 E mem) 0x3560 (readMem (u0 E mem) 0x940 64)

/-- The memory at the challenge stage: the marker stored over the length word of the transcript, µ at 2432,
    and the length word stored back. -/
abbrev u2 (E : Env3) (mem : Nat → Nat) (o : List Nat) : Nat → Nat :=
  mstore (writeMem (mstore (u1 E mem) 0x3540 MARK) 0x980 (o.take 64)) 0x3540 (wordAt (u1 E mem) 0x3540)

/-- The input of the call for µ: the marker, then the transcript. -/
theorem muIn_eq (E : Env3) (mem : Nat → Nat) (tl : Nat) :
    readMem (mstore (u1 E mem) 0x3540 MARK) 0x3540 (32 + tl) = wordBytes MARK ++ readMem (u1 E mem) 0x3560 tl := by
  rw [Wire.readMem_add, Host.rm_mstore]
  congr 1
  unfold readMem
  apply List.map_congr_left
  intro i _
  exact Rec.mstore_out _ _ _ _ (Or.inr (by omega))

/-- EXTCODESIZE of the root key contract, at 58650. -/
theorem dir_extsize (E : Env3) (xs : Nat → Nat) (impl helper fw T : Nat) (C : HostCode44G E impl helper fw T)
    (st : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat) (a : Nat) :
    Run5 E xs ⟨58650, a :: st, mem, rds⟩ buf ⟨58651, xs a :: st, mem, rds⟩ buf :=
  run5_extsize E xs 58650 58651 rfl a st mem rds buf (byteAt E 58626 hF C.f 24 0x3b 58650 (bF (24, 0x3b) (by decide)) rfl)

/-- From the end of the decode stage to the challenge stage. `tl` is the length of the transcript,
    `sg` the offset of the signature, `y0` the helper, `y1` the kernel. -/
theorem mu_run (E : Env3) (xs : Nat → Nat) (impl helper fw T : Nat) (C : HostCode44G E impl helper fw T)
    (sg y0 y1 y3 : Nat) (S : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat)
    (hsz : xs (E.sload 0) = 51898) (tl : Nat) (htl : wordAt mem 0x3540 = tl) (hlt : tl + 32 < 2^256)
    (h800 : tl ≠ 800) (out : List Nat) (hc : E.toEnv.call y0 (wordBytes MARK ++ readMem (u1 E mem) 0x3560 tl) = some out)
    (hl : out.length = 136) :
    Run5 E xs ⟨58635, 0x2cc0 :: y0 :: sg :: y1 :: 766 :: 0xfdb52ce7 :: y3 :: S, mem, rds⟩ buf
      ⟨58848, 0x2cc0 :: y1 :: y0 :: sg :: 0xfdb52ce7 :: y3 :: S, u2 E mem out, 136⟩ out := by
  have e : wordAt (u1 E mem) 0x3540 = tl := by
    rw [← htl]
    apply Rec.wordAt_congr
    intro j hj
    simp only [u1, u0]
    memr
  have r1 := run5_of_run E xs (pDir E impl helper fw T C y0 sg y1 y3 S mem rds buf)
  have r2 := dir_extsize E xs impl helper fw T C
    (0xcaba :: E.sload 0 :: y0 :: sg :: y1 :: 0x2cc0 :: 0xfdb52ce7 :: y3 :: S) mem rds buf (E.sload 0)
  have r3 := pMu E impl helper fw T C (xs (E.sload 0)) (E.sload 0) y0 sg y1 y3 S mem rds buf out
    (by rw [hsz]; decide)
    (by show wsub (wordAt (u1 E mem) 0x3540) 800 ≠ 0; rw [e]; exact wsub_ne _ _ (by omega) (by decide) h800)
    (by show E.toEnv.call y0 (readMem (mstore (u1 E mem) 0x3540 MARK) 0x3540 (wadd (wordAt (u1 E mem) 0x3540) 32)) = some out
        rw [e, Rec.wadd_small tl 32 (by omega), Nat.add_comm, muIn_eq]; exact hc)
    (by rw [hl]; decide)
  rw [hl] at r3
  exact run5_trans r1 (run5_trans r2 (run5_of_run E xs r3))

/-- A root key contract whose code size is not 51,898 bytes: the call reverts. -/
theorem mu_badsize (E : Env3) (xs : Nat → Nat) (impl helper fw T : Nat) (C : HostCode44G E impl helper fw T)
    (sg y0 y1 y3 : Nat) (S : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat)
    (hsz : xs (E.sload 0) ≠ 51898) (hx : xs (E.sload 0) < 2^256) :
    ∃ b, RunEnd5 E xs ⟨58635, 0x2cc0 :: y0 :: sg :: y1 :: 766 :: 0xfdb52ce7 :: y3 :: S, mem, rds⟩ buf (.rev b) := by
  have r1 := run5_of_run E xs (pDir E impl helper fw T C y0 sg y1 y3 S mem rds buf)
  have r2 := dir_extsize E xs impl helper fw T C
    (0xcaba :: E.sload 0 :: y0 :: sg :: y1 :: 0x2cc0 :: 0xfdb52ce7 :: y3 :: S) mem rds buf (E.sload 0)
  have r3 := pDirBad E impl helper fw T C (xs (E.sload 0)) (E.sload 0) y0 sg y1 y3 S mem rds buf
    (wsub_ne _ _ hx (by decide) hsz)
  exact ⟨_, run5_end r1 (run5_end r2 (end5_of_end E xs (by intro h; cases h) r3))⟩

attribute [local irreducible] mstore writeMem readMem

/-- The transcript at the call of the helper: tr from the code of the root key contract, then the
    bytes that the entry wrote. -/
theorem u1_read (E : Env3) (mem : Nat → Nat) :
    (∀ i, i < 64 → u1 E mem (0x3560 + i) = E.extcode (E.sload 0) (51834 + i)) ∧
    ∀ a, 13728 ≤ a → u1 E mem a = mem a := by
  constructor
  · intro i hi
    simp only [u1, u0]
    memr
  · intro a ha
    simp only [u1, u0]
    memr

/-- The memory at the challenge stage: bytes, µ, the address of the root key contract, the directory,
    and the memory that the stage leaves unchanged. -/
theorem u1_lt (E : Env3) (mem : Nat → Nat) (hmem : ∀ a, mem a < 256) (hx : ∀ i, E.extcode (E.sload 0) i < 256) :
    ∀ a, u1 E mem a < 256 := by
  simp only [u1, u0]
  apply Rec.wm_lt _ _ _ _ (Rec.rm_lt _ _ _ ?_)
  · apply Rec.wm_lt _ _ _ _ (map_lt _ _ (fun i => hx _))
    exact Rec.mstore_lt _ _ _ hmem
  · apply Rec.wm_lt _ _ _ _ (map_lt _ _ (fun i => hx _))
    exact Rec.mstore_lt _ _ _ hmem

theorem u2_read (E : Env3) (mem : Nat → Nat) (hmem : ∀ a, mem a < 256) (o : List Nat) (hob : ∀ v ∈ o, v < 256)
    (hl : 64 ≤ o.length) (hx : ∀ i, E.extcode (E.sload 0) i < 256) :
    (∀ a, u2 E mem o a < 256) ∧
    (∀ i, i < 64 → u2 E mem o (2432 + i) = o.getD i 0) ∧
    (∀ i, i < 32 → u2 E mem o (2336 + i) = bt i (E.sload 0)) ∧
    (∀ i, i < 64 → u2 E mem o (2368 + i) = E.extcode (E.sload 0) (51834 + i)) ∧
    ∀ a, (a < 2336 ∨ 2496 ≤ a) → (a < 13664 ∨ 13728 ≤ a) → u2 E mem o a = mem a := by
  have h1 := u1_lt E mem hmem hx
  refine ⟨?_, ?_, ?_, ?_, ?_⟩
  · simp only [u2]
    apply Rec.mstore_lt
    apply Rec.wm_lt _ _ _ _ (take_lt _ _ hob)
    exact Rec.mstore_lt _ _ _ h1
  · intro i hi
    simp only [u2, u1, u0]
    memr
  · intro i hi
    simp only [u2, u1, u0]
    memr
  · intro i hi
    simp only [u2, u1, u0]
    memr
  · intro a h1' h2
    by_cases hin : 0x3540 ≤ a ∧ a < 0x3560
    · obtain ⟨j, rfl, hj⟩ : ∃ j, a = 0x3540 + j ∧ j < 32 := ⟨a - 0x3540, by omega, by omega⟩
      simp only [u2]
      rw [Rec.mstore_in _ _ _ _ hj, Rec.bt_wordAt _ _ _ h1 hj]
      simp only [u1, u0]
      memr
    · simp only [u2, u1, u0]
      memr

end L20b
