/- SPDX-License-Identifier: MIT
   The entry of `verify(bytes,bytes32,bytes)` in the host of DFQ65X2: from the first byte of the
   runtime to the decode stage.

   The runtime compares the executing address with the address of deployment, an immutable. At this
   address it tests the selector of the kernel and enters the host for any other selector; at another
   address (a DELEGATECALL from a proxy, the storage being the one of the proxy) it enters the host at
   once. Both ways are proved (`pHeadSelf`, `pHeadOther`). The host then runs the dispatcher and the ABI
   decoder of Solidity. `Abi3` lists what the
   decoder checks on the calldata: the selector, no value, the offsets of the two byte strings, an
   empty first string (the key argument) and the bounds of both strings.

   entry_length: a signature whose length is not 3,309 returns the failure word.
   entry_setup: with 3,309 bytes the run reaches the decode stage at 21652. The memory holds the
   transcript header (length 98 at 15776, two zero bytes and the 32-byte message at 15872) and the
   two return words at 2272 and 2304. -/
import MLDSA.KS.Host.Paths
import MLDSA.KS.Host.Mem
import MLDSA.KS.Host.Decode

namespace MLDSA.KS.Host
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Q
open MLDSA.KS.Dec (bt selector)

/-- The calldata of `verify(bytes pk, bytes32 m, bytes signature)` as the ABI decoder accepts it:
    `po` and `so` are the offsets of the two byte strings after the selector, the first string is
    empty and the second one has `sl` bytes, which start at byte 4 + so + 32 of the calldata. -/
structure Abi3 (E : Env3) (po so sl : Nat) : Prop where
  sel : selector E.toEnv.cd = 0x24ad318
  value : E.callvalue = 0
  size : E.cdsize < 2^64
  head : 100 ≤ E.cdsize
  hpo : cdword E.toEnv.cd 4 = po
  hso : cdword E.toEnv.cd 68 = so
  hpk : cdword E.toEnv.cd (4 + po) = 0
  hsl : cdword E.toEnv.cd (4 + so) = sl
  pob : 4 + po + 32 ≤ E.cdsize
  sob : 4 + so + 32 + sl ≤ E.cdsize

/-- The word returned on success: the selector of `verify`, left aligned. -/
abbrev OKW : Nat := 0x24ad31800000000000000000000000000000000000000000000000000000000

theorem wslt_small (a b : Nat) (ha : a < 2^255) (hb : b < 2^255) : wslt a b = if a < b then 1 else 0 := by
  unfold wslt sint
  rw [if_pos ha, if_pos hb]
  by_cases h : a < b
  · rw [if_pos h, if_pos (Int.ofNat_lt.mpr h)]
  · rw [if_neg h, if_neg (fun h' => h (Int.ofNat_lt.mp h'))]

theorem wsub_self (a : Nat) : wsub a a = 0 := by
  show (a + (2^256 - a % 2^256)) % 2^256 = 0
  omega

theorem xor_zero_eq (a b : Nat) (h : a ^^^ b = 0) : a = b := by
  apply Nat.eq_of_testBit_eq
  intro i
  have := congrArg (fun x => x.testBit i) h
  simp only [Nat.testBit_xor, Nat.zero_testBit] at this
  cases ha : a.testBit i <;> cases hb : b.testBit i <;> simp_all

/-- From the first byte of the runtime to the test of the signature length. -/
theorem entry_run (E : Env3) (impl helper hash fw : Nat) (C : HostCode E impl helper hash fw) (po so sl : Nat)
    (A : Abi3 E po so sl) (S : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat) :
    Run E ⟨0, S, mem, rds⟩ buf
      ⟨792, 999 :: wxor 0xced sl :: 0 :: (4 + so + 32) :: 0x24ad318 :: S, mstore mem 64 128, rds⟩ buf := by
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
  have r0 : Run E ⟨0, S, mem, rds⟩ buf ⟨39, S, mem, rds⟩ buf := by
    by_cases hs : E.self = impl
    · exact pHeadSelf E impl helper hash fw C S mem rds buf (by rw [if_pos hs]; decide) (by rw [hsel]; decide)
    · exact pHeadOther E impl helper hash fw C S mem rds buf (by rw [if_neg hs])
  have r := pEnter E impl helper hash fw C S mem rds buf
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

/-- The word returned for a signature of another length: 0xffffffff at bytes 28 to 31, zeros after. -/
theorem len_ret (M : Nat → Nat) : readMem (mstore (mstore M 0 0xffffffff) 32 0) 28 32 = wordBytes FAILW := by
  have e1 : ∀ i, i < 4 → bt (28 + i) 0xffffffff = bt i FAILW := by decide
  have e2 : ∀ i, i < 32 → 4 ≤ i → bt i FAILW = 0 := by decide
  apply rm_of_getD _ _ _ _ (wordBytes_length _)
  intro i hi
  rw [wordBytes_getD _ i hi]
  by_cases h : i < 4
  · rw [← e1 i h]; memr
  · rw [e2 i hi (by omega)]; memr; exact bt_zero _

/-- A signature whose length is not 3,309: the failure word. -/
theorem entry_length (E : Env3) (impl helper hash fw : Nat) (C : HostCode E impl helper hash fw) (po so sl : Nat)
    (A : Abi3 E po so sl) (hsl : sl ≠ 3309) (S : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat) :
    RunEnd E ⟨0, S, mem, rds⟩ buf (.ret (wordBytes FAILW)) := by
  have r1 := entry_run E impl helper hash fw C po so sl A S mem rds buf
  have r2 := pLength E impl helper hash fw C (wxor 0xced sl) 0 (4 + so + 32) 0x24ad318 S (mstore mem 64 128) rds buf
    (fun h => hsl (xor_zero_eq _ _ h).symm)
  rw [len_ret] at r2
  exact run_end r1 r2

/-- The memory at the decode stage: the transcript header and the two return words. -/
abbrev e6 (E : Env3) (mem : Nat → Nat) : Nat → Nat :=
  mstore (mstore (mstore (mstore (mstore (mstore (mstore mem 64 128) 0x3da0 98) 0x3e00 0) 0x3e02
    (cdword E.toEnv.cd 36)) 64 0x3e22) 0x8e0 OKW) 0x900 FAILW

/-- A signature of 3,309 bytes: the run reaches the decode stage. -/
theorem entry_setup (E : Env3) (impl helper hash fw : Nat) (C : HostCode E impl helper hash fw) (po so : Nat)
    (A : Abi3 E po so 3309) (hcode : E.codehash helper = hash) (S : List Nat) (mem : Nat → Nat) (rds : Nat)
    (buf : List Nat) :
    Run E ⟨0, S, mem, rds⟩ buf
      ⟨21652, (4 + so + 32) :: fw :: 0x5617 :: (4 + so + 32) :: helper :: fw :: 980 :: 0xfdb52ce7 :: 0x24ad318 :: S,
        e6 E mem, rds⟩ buf := by
  have r1 := entry_run E impl helper hash fw C po so 3309 A S mem rds buf
  have r2 := pSetup E impl helper hash fw C (wxor 0xced 3309) 0 (4 + so + 32) 0x24ad318 S (mstore mem 64 128) rds buf
    (by decide) (by rw [hcode]; exact wsub_self _) rfl
  exact run_trans r1 r2

attribute [local irreducible] mstore writeMem readMem

/-- The memory at the decode stage: bytes, the transcript length, the two zero bytes and the message
    at 15872, the return words. -/
theorem e6_read (E : Env3) (mem : Nat → Nat) (hmem : ∀ a, mem a < 256) :
    (∀ a, e6 E mem a < 256) ∧ wordAt (e6 E mem) 0x3da0 = 98 ∧
    (∀ i, i < 34 → e6 E mem (0x3e00 + i) = if i < 2 then 0 else (E.toEnv.cd (34 + i)).toNat) ∧
    readMem (e6 E mem) 2272 32 = wordBytes OKW ∧ readMem (e6 E mem) 2304 32 = wordBytes FAILW := by
  refine ⟨?_, ?_, ?_, rm_of_getD _ _ _ _ (wordBytes_length _) ?_, rm_of_getD _ _ _ _ (wordBytes_length _) ?_⟩
  · simp only [e6]
    repeat (first | exact hmem | apply Rec.mstore_lt)
  · apply Rec.wordAt_bytes _ _ _ (by decide)
    intro j hj
    simp only [e6]
    memr
  · intro i hi
    simp only [e6]
    by_cases h : i < 2
    · rw [if_pos h]; memr; exact bt_zero _
    · rw [if_neg h]; memr
      rw [Dec.cdword_bt _ _ _ (by omega)]
      exact cd_idx _ _ _ (by omega)
  · intro i hi
    rw [wordBytes_getD _ i hi]
    simp only [e6]
    memr
  · intro i hi
    rw [wordBytes_getD _ i hi]
    simp only [e6]
    memr

end MLDSA.KS.Host
