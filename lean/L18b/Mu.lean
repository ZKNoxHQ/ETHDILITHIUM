/- SPDX-License-Identifier: MIT
   From the end of the decode stage of DFQ87G3 to the challenge stage (port of L5f/H44Mu.lean): the root
   key contract read from slot 0, the test of its code size (EXTCODESIZE, Evm5), the copy of its
   directory (128 bytes from byte 47114 of its code: the two other key contracts, then tr), tr in front
   of the transcript and the call of the helper for µ, whose first 64 bytes land at 2496.

   mu_run: the run, for a transcript whose length is not 800 and a root contract of 47,242 bytes.
   mu_badsize: a root contract of another size: the call reverts. -/
import L18b.Decode
import L16i.HostM
import MLDSA.KS.Wire.Region
import L5f.Evm5
import MLDSA.KS.Host.Mu

set_option autoImplicit false

namespace L18b
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Evm5 MLDSA.KS.Q
open MLDSA.KS.Host (wsub_ne take_lt map_lt)
open MLDSA.KS.Dec (bt)

/-- The memory after the copy of the directory (128 bytes: the two other key contracts, then tr). -/
abbrev u0 (E : Env3) (mem : Nat → Nat) : Nat → Nat :=
  writeMem (mstore mem 0x920 (E.sload 0)) 0x940 ((List.range 128).map fun i => E.extcode (E.sload 0) (0xb80a + i))

/-- The memory before the call of the helper: tr in front of the transcript. -/
abbrev u1 (E : Env3) (mem : Nat → Nat) : Nat → Nat := writeMem (u0 E mem) 0x4ea0 (readMem (u0 E mem) 0x980 64)

/-- The memory at the challenge stage: the marker stored over the length word of the transcript, µ at 2496,
    and the length word stored back. -/
abbrev u2 (E : Env3) (mem : Nat → Nat) (o : List Nat) : Nat → Nat :=
  mstore (writeMem (mstore (u1 E mem) 0x4e80 MARK) 0x9c0 (o.take 64)) 0x4e80 (wordAt (u1 E mem) 0x4e80)

/-- The input of the call for µ: the marker, then the transcript. -/
theorem muIn_eq (E : Env3) (mem : Nat → Nat) (tl : Nat) :
    readMem (mstore (u1 E mem) 0x4e80 MARK) 0x4e80 (32 + tl) = wordBytes MARK ++ readMem (u1 E mem) 0x4ea0 tl := by
  rw [Wire.readMem_add, Host.rm_mstore]
  congr 1
  unfold readMem
  apply List.map_congr_left
  intro i _
  exact Rec.mstore_out _ _ _ _ (Or.inr (by omega))

/-- EXTCODESIZE of the root key contract, at 57428. -/
theorem dir_extsize (E : Env3) (xs : Nat → Nat) (impl helper fw T : Nat) (C : HostCode87G E impl helper fw T)
    (st : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat) (a : Nat) :
    Run5 E xs ⟨57428, a :: st, mem, rds⟩ buf ⟨57429, xs a :: st, mem, rds⟩ buf :=
  run5_extsize E xs 57428 57429 rfl a st mem rds buf (byteAt E 57403 hF C.f 25 0x3b 57428 (bF (25, 0x3b) (by decide)) rfl)

/-- From the end of the decode stage to the challenge stage. `tl` is the length of the transcript,
    `sg` the offset of the signature, `y0` the helper, `y1` the kernel. -/
theorem mu_run (E : Env3) (xs : Nat → Nat) (impl helper fw T : Nat) (C : HostCode87G E impl helper fw T)
    (sg y0 y1 y3 : Nat) (S : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat)
    (hsz : xs (E.sload 0) = 47242) (tl : Nat) (htl : wordAt mem 0x4e80 = tl) (hlt : tl + 32 < 2^256)
    (h800 : tl ≠ 800) (out : List Nat) (hc : E.toEnv.call y0 (wordBytes MARK ++ readMem (u1 E mem) 0x4ea0 tl) = some out)
    (hl : out.length = 136) :
    Run5 E xs ⟨57413, 0x4600 :: sg :: y0 :: y1 :: 766 :: 0xfdb52ce7 :: y3 :: S, mem, rds⟩ buf
      ⟨57626, 0x4600 :: y1 :: sg :: y0 :: 0xfdb52ce7 :: y3 :: S, u2 E mem out, 136⟩ out := by
  have e : wordAt (u1 E mem) 0x4e80 = tl := by
    rw [← htl]
    apply Rec.wordAt_congr
    intro j hj
    simp only [u1, u0]
    memr
  have r1 := run5_of_run E xs (pDir E impl helper fw T C sg y0 y1 y3 S mem rds buf)
  have r2 := dir_extsize E xs impl helper fw T C
    (0xb88a :: E.sload 0 :: sg :: y0 :: y1 :: 0x4600 :: 0xfdb52ce7 :: y3 :: S) mem rds buf (E.sload 0)
  have r3 := pMu E impl helper fw T C (xs (E.sload 0)) (E.sload 0) sg y0 y1 y3 S mem rds buf out
    (by rw [hsz]; decide)
    (by show wsub (wordAt (u1 E mem) 0x4e80) 800 ≠ 0; rw [e]; exact wsub_ne _ _ (by omega) (by decide) h800)
    (by show E.toEnv.call y0 (readMem (mstore (u1 E mem) 0x4e80 MARK) 0x4e80 (wadd (wordAt (u1 E mem) 0x4e80) 32)) = some out
        rw [e, Rec.wadd_small tl 32 (by omega), Nat.add_comm, muIn_eq]; exact hc)
    (by rw [hl]; decide)
  rw [hl] at r3
  exact run5_trans r1 (run5_trans r2 (run5_of_run E xs r3))

/-- A root key contract whose code size is not 47,242 bytes: the call reverts. -/
theorem mu_badsize (E : Env3) (xs : Nat → Nat) (impl helper fw T : Nat) (C : HostCode87G E impl helper fw T)
    (sg y0 y1 y3 : Nat) (S : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat)
    (hsz : xs (E.sload 0) ≠ 47242) (hx : xs (E.sload 0) < 2^256) :
    ∃ b, RunEnd5 E xs ⟨57413, 0x4600 :: sg :: y0 :: y1 :: 766 :: 0xfdb52ce7 :: y3 :: S, mem, rds⟩ buf (.rev b) := by
  have r1 := run5_of_run E xs (pDir E impl helper fw T C sg y0 y1 y3 S mem rds buf)
  have r2 := dir_extsize E xs impl helper fw T C
    (0xb88a :: E.sload 0 :: sg :: y0 :: y1 :: 0x4600 :: 0xfdb52ce7 :: y3 :: S) mem rds buf (E.sload 0)
  have r3 := pDirBad E impl helper fw T C (xs (E.sload 0)) (E.sload 0) sg y0 y1 y3 S mem rds buf
    (wsub_ne _ _ hx (by decide) hsz)
  exact ⟨_, run5_end r1 (run5_end r2 (end5_of_end E xs (by intro h; cases h) r3))⟩

attribute [local irreducible] mstore writeMem readMem

/-- The transcript at the call of the helper: tr from the code of the root key contract, then the
    bytes that the entry wrote. -/
theorem u1_read (E : Env3) (mem : Nat → Nat) :
    (∀ i, i < 64 → u1 E mem (0x4ea0 + i) = E.extcode (E.sload 0) (47114 + 64 + i)) ∧
    ∀ a, 20192 ≤ a → u1 E mem a = mem a := by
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
    (∀ i, i < 64 → u2 E mem o (2496 + i) = o.getD i 0) ∧
    (∀ i, i < 32 → u2 E mem o (2336 + i) = bt i (E.sload 0)) ∧
    (∀ i, i < 128 → u2 E mem o (2368 + i) = E.extcode (E.sload 0) (47114 + i)) ∧
    ∀ a, (a < 2336 ∨ 2560 ≤ a) → (a < 20128 ∨ 20192 ≤ a) → u2 E mem o a = mem a := by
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
    by_cases hin : 0x4e80 ≤ a ∧ a < 0x4ea0
    · obtain ⟨j, rfl, hj⟩ : ∃ j, a = 0x4e80 + j ∧ j < 32 := ⟨a - 0x4e80, by omega, by omega⟩
      simp only [u2]
      rw [Rec.mstore_in _ _ _ _ hj, Rec.bt_wordAt _ _ _ h1 hj]
      simp only [u1, u0]
      memr
    · simp only [u2, u1, u0]
      memr

end L18b
