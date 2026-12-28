/- SPDX-License-Identifier: MIT
   The entry of `verify(bytes,bytes32,bytes)` in the host of DFQ65G3 and the message hash stage
   (Host/Entry.lean and Host/Mu.lean for DFQ65X2).

   The runtime compares the executing address with the address of deployment (the immutable at 0). At
   this address it tests the selectors of the kernel (0xface6501), of the SHAKE trampoline (0xface6504)
   and the selectors below 256 (terminal and permutation), and enters the host for any other selector;
   at another address (a DELEGATECALL from a proxy) it enters the host at once. Both ways are proved.

   entry_lengthG3: a signature whose length is not 3,309 returns the failure word.
   entry_setupG3: with 3,309 bytes the run reaches the decode stage at 61295, with the transcript header
   (length 98 at 15712, two zero bytes and the message at 15808) and the two return words.
   mu_runG3: from 61648 to the challenge stage at 61846 for a transcript whose length is not 800: the
   host reads the root key contract in slot 0, copies 96 bytes of its code from 44026 (the address of
   the second key contract, then tr) to 2368, copies tr in front of the transcript and calls itself on
   the marker word followed by the transcript. The first 64 bytes of the output, µ, go to 2464. -/
import MLDSA.KS.HostG3.Decode
import MLDSA.KS.Host.Model

namespace MLDSA.KS.Host
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Q
open MLDSA.KS.Dec (bt selector)

/-- From the first byte of the runtime to the test of the signature length. -/
theorem entry_runG3 (E : Env3) (impl helper : Nat) (C : HostCodeT E impl helper) (po so sl : Nat)
    (A : Abi3 E po so sl) (S : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat) :
    Run E ⟨0, S, mem, rds⟩ buf
      ⟨650, 785 :: wxor 0xced sl :: 0 :: (4 + so + 32) :: 0x24ad318 :: impl :: S, mstore mem 64 128, rds⟩ buf := by
  have hsel : wshr 224 (cdword E.toEnv.cd 0) = 0x24ad318 := A.sel
  have h1 := A.size
  have h2 := A.head
  have h3 := A.pob
  have h4 := A.sob
  have w1 : wadd 4 po = 4 + po := Rec.wadd_small 4 po (by omega)
  have w2 : wadd 4 so = 4 + so := Rec.wadd_small 4 so (by omega)
  have w3 : wadd (4 + po) 31 = 4 + po + 31 := Rec.wadd_small _ _ (by omega)
  have w4 : wadd (4 + so) 31 = 4 + so + 31 := Rec.wadd_small _ _ (by omega)
  have w5 : wadd (4 + po) 0 = 4 + po := Rec.wadd_small _ _ (by omega)
  have w6 : wadd (4 + po) 32 = 4 + po + 32 := Rec.wadd_small _ _ (by omega)
  have w7 : wadd (4 + so) sl = 4 + so + sl := Rec.wadd_small _ _ (by omega)
  have w8 : wadd (4 + so + sl) 32 = 4 + so + sl + 32 := Rec.wadd_small _ _ (by omega)
  have w9 : wadd (4 + so) 32 = 4 + so + 32 := Rec.wadd_small _ _ (by omega)
  have w0 : wadd E.cdsize (2^256 - 1 - 3) = E.cdsize - 4 := by
    show (E.cdsize + (2^256 - 1 - 3)) % 2^256 = E.cdsize - 4
    omega
  have r0 : Run E ⟨0, S, mem, rds⟩ buf ⟨40, impl :: S, mem, rds⟩ buf := by
    by_cases hs : E.self = impl
    · exact tHeadSelf E impl helper C S mem rds buf (by rw [if_pos hs]; decide) (by rw [hsel]; decide)
        (by rw [hsel]; decide) (by rw [hsel]; decide)
    · exact tHeadOther E impl helper C S mem rds buf (by rw [if_neg hs])
  have r := tEnter E impl helper C impl S mem rds buf
    (by rw [if_neg (show ¬ E.cdsize < 4 by omega)]; decide)
    (by rw [hsel]; decide)
    A.value
    (by rw [w0, wslt_small _ _ (by omega) (by decide), if_neg (by omega)])
    (by rw [A.hpo, if_neg (by omega)])
    (by rw [A.hpo, w1, w3, wslt_small _ _ (by omega) (by omega), if_pos (show 4 + po + 31 < E.cdsize by omega)]; decide)
    (by rw [A.hpo, w1, A.hpk]; decide)
    (by rw [A.hpo, w1, A.hpk, w5, w6, if_neg (by omega)])
    (by rw [A.hso, if_neg (by omega)])
    (by rw [A.hso, w2, w4, wslt_small _ _ (by omega) (by omega), if_pos (show 4 + so + 31 < E.cdsize by omega)]; decide)
    (by rw [A.hso, w2, A.hsl, if_neg (by omega)])
    (by rw [A.hso, w2, A.hsl, w7, w8, if_neg (by omega)])
  rw [A.hso, w2, A.hsl, A.hpo, w1, A.hpk, w9, hsel] at r
  exact run_trans r0 r

/-- A signature whose length is not 3,309: the failure word. -/
theorem entry_lengthG3 (E : Env3) (impl helper : Nat) (C : HostCodeT E impl helper) (po so sl : Nat)
    (A : Abi3 E po so sl) (hsl : sl ≠ 3309) (S : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat) :
    RunEnd E ⟨0, S, mem, rds⟩ buf (.ret (wordBytes FAILW)) := by
  have r1 := entry_runG3 E impl helper C po so sl A S mem rds buf
  have r2 := tLength E impl helper C (wxor 0xced sl) 0 (4 + so + 32) 0x24ad318 impl S (mstore mem 64 128) rds buf
    (fun h => hsl (xor_zero_eq _ _ h).symm)
  rw [len_ret] at r2
  exact run_end r1 r2

/-- The memory at the decode stage: the transcript header and the two return words. -/
abbrev e6G3 (E : Env3) (mem : Nat → Nat) : Nat → Nat :=
  mstore (mstore (mstore (mstore (mstore (mstore (mstore mem 64 128) 0x3d60 98) 0x3dc0 0) 0x3dc2
    (cdword E.toEnv.cd 36)) 64 0x3de2) 0x8e0 OKW) 0x900 FAILW

/-- A signature of 3,309 bytes: the run reaches the decode stage. -/
theorem entry_setupG3 (E : Env3) (impl helper : Nat) (C : HostCodeT E impl helper) (po so : Nat)
    (A : Abi3 E po so 3309) (S : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat) :
    Run E ⟨0, S, mem, rds⟩ buf
      ⟨61295, (4 + so + 32) :: helper :: 0xf0d0 :: helper :: (4 + so + 32) :: 766 :: 0xfdb52ce7 :: 0x24ad318 ::
        impl :: S, e6G3 E mem, rds⟩ buf := by
  have r1 := entry_runG3 E impl helper C po so 3309 A S mem rds buf
  have r2 := tSetup E impl helper C (wxor 0xced 3309) 0 (4 + so + 32) 0x24ad318 impl S (mstore mem 64 128) rds buf
    (by decide) rfl
  exact run_trans r1 r2

/-- The memory after the copy of the directory (96 bytes: the second key contract, then tr). -/
abbrev u0G3 (E : Env3) (mem : Nat → Nat) : Nat → Nat :=
  writeMem (mstore mem 0x920 (E.sload 0)) 0x940 ((List.range 96).map fun i => E.extcode (E.sload 0) (0xabfa + i))

/-- tr in front of the transcript. -/
abbrev u1G3 (E : Env3) (mem : Nat → Nat) : Nat → Nat := writeMem (u0G3 E mem) 0x3d80 (readMem (u0G3 E mem) 0x960 64)

/-- The memory at the challenge stage: µ at 2464, the length word of the transcript restored. -/
abbrev u2G3 (E : Env3) (mem : Nat → Nat) (o : List Nat) : Nat → Nat :=
  mstore (writeMem (mstore (u1G3 E mem) 0x3d60 markG) 0x9a0 (o.take 64)) 0x3d60 (wordAt (u1G3 E mem) 0x3d60)

/-- The marker word written over a length word: the bytes of a marked call. -/
theorem rm_mark3 (U : Nat → Nat) (a n : Nat) :
    readMem (mstore U a markG) a (32 + n) = wordBytes markG ++ readMem U (a + 32) n := by
  apply rm_of_getD _ _ _ _ (by rw [List.length_append, wordBytes_length, rm_length])
  intro i hi
  by_cases h32 : i < 32
  · rw [getD_append_l _ _ _ _ (by rw [wordBytes_length]; exact h32), wordBytes_getD _ i h32,
      Rec.mstore_in _ _ _ _ h32]
  · rw [getD_append_r _ _ _ _ (by rw [wordBytes_length]; omega), wordBytes_length, rm_getD _ _ _ _ (by omega),
      mstore_out _ _ _ _ (Or.inr (by omega)), show a + 32 + (i - 32) = a + i by omega]

/-- From the end of the decode stage to the challenge stage. `tl` is the length of the transcript,
    `y0` the contract itself. -/
theorem mu_runG3 (E : Env3) (impl helper : Nat) (C : HostCodeT E impl helper) (y0 y1 y2 y3 : Nat) (S : List Nat)
    (mem : Nat → Nat) (rds : Nat) (buf : List Nat) (tl : Nat) (htl : wordAt mem 0x3d60 = tl) (hlt : tl + 32 < 2^256)
    (h800 : tl ≠ 800) (out : List Nat)
    (hc : E.toEnv.call y0 (wordBytes markG ++ readMem (u1G3 E mem) 0x3d80 tl) = some out) (hl : out.length = 136) :
    Run E ⟨61648, 0x34e0 :: y0 :: y1 :: 766 :: 0xfdb52ce7 :: y2 :: y3 :: S, mem, rds⟩ buf
      ⟨61846, 0x34e0 :: y1 :: y0 :: 0xfdb52ce7 :: y2 :: y3 :: S, u2G3 E mem out, 136⟩ out := by
  have e : wordAt (u1G3 E mem) 0x3d60 = tl := by
    rw [← htl]
    apply Rec.wordAt_congr
    intro j hj
    simp only [u1G3, u0G3]
    memr
  have r := tMu E impl helper C y0 y1 y2 y3 S mem rds buf out
    (by show wsub (wordAt (u1G3 E mem) 0x3d60) 800 ≠ 0; rw [e]; exact wsub_ne _ _ (by omega) (by decide) h800)
    (by
      show E.toEnv.call y0 (readMem (mstore (u1G3 E mem) 0x3d60 markG) 0x3d60 (wadd (wordAt (u1G3 E mem) 0x3d60) 32)) = some out
      rw [e, Rec.wadd_small _ _ hlt, Nat.add_comm, rm_mark3]
      exact hc)
    (by rw [hl]; decide)
  rw [hl] at r
  exact r

attribute [local irreducible] mstore writeMem readMem

/-- The memory at the decode stage: bytes, the transcript length, the two zero bytes and the message
    at 15808, the return words. -/
theorem e6G3_read (E : Env3) (mem : Nat → Nat) (hmem : ∀ a, mem a < 256) :
    (∀ a, e6G3 E mem a < 256) ∧ wordAt (e6G3 E mem) 0x3d60 = 98 ∧
    (∀ i, i < 34 → e6G3 E mem (0x3dc0 + i) = if i < 2 then 0 else (E.toEnv.cd (34 + i)).toNat) ∧
    readMem (e6G3 E mem) 2272 32 = wordBytes OKW ∧ readMem (e6G3 E mem) 2304 32 = wordBytes FAILW := by
  refine ⟨?_, ?_, ?_, rm_of_getD _ _ _ _ (wordBytes_length _) ?_, rm_of_getD _ _ _ _ (wordBytes_length _) ?_⟩
  · simp only [e6G3]
    repeat (first | exact hmem | apply Rec.mstore_lt)
  · apply Rec.wordAt_bytes _ _ _ (by decide)
    intro j hj
    simp only [e6G3]
    memr
  · intro i hi
    simp only [e6G3]
    by_cases h : i < 2
    · rw [if_pos h]; memr; exact bt_zero _
    · rw [if_neg h]; memr
      rw [Dec.cdword_bt _ _ _ (by omega)]
      exact cd_idx _ _ _ (by omega)
  · intro i hi
    rw [wordBytes_getD _ i hi]
    simp only [e6G3]
    memr
  · intro i hi
    rw [wordBytes_getD _ i hi]
    simp only [e6G3]
    memr

/-- The transcript at the call: tr from the code of the root key contract, then the bytes that the
    entry wrote. -/
theorem u1G3_read (E : Env3) (mem : Nat → Nat) :
    (∀ i, i < 64 → u1G3 E mem (0x3d80 + i) = E.extcode (E.sload 0) (44026 + 32 + i)) ∧
    ∀ a, 15808 ≤ a → u1G3 E mem a = mem a := by
  constructor
  · intro i hi
    simp only [u1G3, u0G3]
    memr
    exact congrArg _ (by omega)
  · intro a ha
    simp only [u1G3, u0G3]
    memr

/-- The memory at the challenge stage: bytes, µ, the address of the root key contract, the directory,
    and the memory that the stage leaves unchanged. -/
theorem u2G3_read (E : Env3) (mem : Nat → Nat) (hmem : ∀ a, mem a < 256) (o : List Nat) (hob : ∀ v ∈ o, v < 256)
    (hl : 64 ≤ o.length) (hx : ∀ i, E.extcode (E.sload 0) i < 256) :
    (∀ a, u2G3 E mem o a < 256) ∧
    (∀ i, i < 64 → u2G3 E mem o (2464 + i) = o.getD i 0) ∧
    (∀ i, i < 32 → u2G3 E mem o (2336 + i) = bt i (E.sload 0)) ∧
    (∀ i, i < 96 → u2G3 E mem o (2368 + i) = E.extcode (E.sload 0) (44026 + i)) ∧
    ∀ a, (a < 2336 ∨ 2528 ≤ a) → (a < 15712 ∨ 15808 ≤ a) → u2G3 E mem o a = mem a := by
  refine ⟨?_, ?_, ?_, ?_, ?_⟩
  · simp only [u2G3, u1G3, u0G3]
    apply Rec.mstore_lt
    apply Rec.wm_lt _ _ _ _ (take_lt _ _ hob)
    apply Rec.mstore_lt
    apply Rec.wm_lt _ _ _ _ (Rec.rm_lt _ _ _ ?_)
    · apply Rec.wm_lt _ _ _ _ (map_lt _ _ (fun i => hx _))
      exact Rec.mstore_lt _ _ _ hmem
    · apply Rec.wm_lt _ _ _ _ (map_lt _ _ (fun i => hx _))
      exact Rec.mstore_lt _ _ _ hmem
  · intro i hi
    simp only [u2G3, u1G3, u0G3]
    memr
  · intro i hi
    simp only [u2G3, u1G3, u0G3]
    memr
  · intro i hi
    simp only [u2G3, u1G3, u0G3]
    memr
  · intro a h1 h2
    simp only [u2G3, u1G3, u0G3]
    memr

end MLDSA.KS.Host
