/- SPDX-License-Identifier: MIT
   The entry of `verify(bytes,bytes32,bytes)` in the host of DFQ87X2: from the first byte of the
   runtime to the decode stage (port of L5f/H44Entry.lean).

   The dispatcher and the ABI decoder are those of DFQ65X2 up to jump targets, so the calldata
   predicate is the same `Host.Abi3`.

   entry_length: a signature whose length is not 4,627 returns the failure word.
   entry_setup: with 4,627 bytes the run reaches the decode stage at 21637. The memory holds the
   transcript header (length 98 at 20192, two zero bytes and the 32-byte message at 20288) and the
   two return words at 2272 and 2304. -/
import L5k.H87Paths
import MLDSA.KS.Host.Entry

set_option autoImplicit false

namespace MLDSA.KS.H87
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Q
open MLDSA.KS.Host (Abi3 OKW FAILW wslt_small rm_of_getD wordBytes_getD wordBytes_length bt_zero cd_idx)
open MLDSA.KS.Dec (bt selector)

theorem entry_run (E : Env3) (impl helper hash fw T : Nat) (C : HostCode87 E impl helper hash fw T) (po so sl : Nat)
    (A : Abi3 E po so sl) (S : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat) :
    Run E ⟨0, S, mem, rds⟩ buf
      ⟨765, 972 :: wxor 0x1213 sl :: 0 :: (4 + so + 32) :: 0x24ad318 :: S, mstore mem 64 128, rds⟩ buf := by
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
    · exact pHeadSelf E impl helper hash fw T C S mem rds buf (by rw [if_pos hs]; decide) (by rw [hsel]; decide)
    · exact pHeadOther E impl helper hash fw T C S mem rds buf (by rw [if_neg hs])
  have r := pEnter E impl helper hash fw T C S mem rds buf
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

/-- A signature whose length is not 4,627: the failure word. -/
theorem entry_length (E : Env3) (impl helper hash fw T : Nat) (C : HostCode87 E impl helper hash fw T) (po so sl : Nat)
    (A : Abi3 E po so sl) (hsl : sl ≠ 4627) (S : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat) :
    RunEnd E ⟨0, S, mem, rds⟩ buf (.ret (wordBytes FAILW)) := by
  have r1 := entry_run E impl helper hash fw T C po so sl A S mem rds buf
  have r2 := pLength E impl helper hash fw T C (wxor 0x1213 sl) 0 (4 + so + 32) 0x24ad318 S (mstore mem 64 128) rds buf
    (fun h => hsl (Host.xor_zero_eq _ _ h).symm)
  rw [Host.len_ret] at r2
  exact run_end r1 r2

/-- The memory at the decode stage: the transcript header and the two return words. -/
abbrev e6 (E : Env3) (mem : Nat → Nat) : Nat → Nat :=
  mstore (mstore (mstore (mstore (mstore (mstore (mstore mem 64 128) 0x4ee0 98) 0x4f40 0) 0x4f42
    (cdword E.toEnv.cd 36)) 64 0x4f62) 0x8e0 OKW) 0x900 FAILW

/-- A signature of 4,627 bytes: the run reaches the decode stage. -/
theorem entry_setup (E : Env3) (impl helper hash fw T : Nat) (C : HostCode87 E impl helper hash fw T) (po so : Nat)
    (A : Abi3 E po so 4627) (hcode : E.codehash helper = hash) (S : List Nat) (mem : Nat → Nat) (rds : Nat)
    (buf : List Nat) :
    Run E ⟨0, S, mem, rds⟩ buf
      ⟨21637, (4 + so + 32) :: fw :: 0x5651 :: (4 + so + 32) :: helper :: fw :: 953 :: 0xfdb52ce7 :: 0x24ad318 :: S,
        e6 E mem, rds⟩ buf := by
  have r1 := entry_run E impl helper hash fw T C po so 4627 A S mem rds buf
  have r2 := pSetup E impl helper hash fw T C (wxor 0x1213 4627) 0 (4 + so + 32) 0x24ad318 S (mstore mem 64 128) rds buf
    (by decide) (by rw [hcode]; exact Nat.xor_self _) rfl
  exact run_trans r1 r2

attribute [local irreducible] mstore writeMem readMem

/-- The memory at the decode stage: bytes, the transcript length, the two zero bytes and the message
    at 20288, the return words. -/
theorem e6_read (E : Env3) (mem : Nat → Nat) (hmem : ∀ a, mem a < 256) :
    (∀ a, e6 E mem a < 256) ∧ wordAt (e6 E mem) 0x4ee0 = 98 ∧
    (∀ i, i < 34 → e6 E mem (0x4f40 + i) = if i < 2 then 0 else (E.toEnv.cd (34 + i)).toNat) ∧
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

end MLDSA.KS.H87
