/- SPDX-License-Identifier: MIT
   The calls that the host of DFQ65X2 refuses, and its two other external functions.

   The dispatcher reverts without data when the calldata has less than four bytes or a selector that
   the contract does not have (`host_nosel`, `host_unknown`). `f1600Helper()` returns the address of
   the SHAKE helper (`host_getter`), `setKey(bytes)` always reverts (`host_setkey`).

   For both `verify` functions the ABI decoder of Solidity runs first. `Dec3` and `Dec4` state what it
   accepts in plain inequalities on the calldata: no value, a head of three or four words, and byte
   strings that lie inside the calldata. `verify3_dec` and `verify4_dec`: any other calldata reverts
   without data. The proof takes the tests in the order of the code, one generated piece per test that
   fails (`PathsRev.lean`).

   After the decoder:
   - `verify(bytes,bytes32,bytes)` returns the failure word for a signature whose length is not 3,309
     (`verify3_length`), then reverts with BadHelper() when the code hash of the helper is not the
     immutable (`verify3_helper`), then with BadPubKeyBlob() when the key argument is not empty
     (`verify3_key`);
   - `verify(bytes,bytes,bytes,bytes)` reverts with InvalidSignatureLength() (`verify4_length`), then
     BadHelper() (`verify4_helper`), BadPubKeyBlob() (`verify4_key`) and ContextTooLong() for a
     context of more than 255 bytes (`verify4_ctx`). -/
import MLDSA.KS.Host.PathsRev
import MLDSA.KS.Host.Ctx

namespace MLDSA.KS.Host
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Q
open MLDSA.KS.Dec (bt selector)

/-- The four bytes of an error selector, as the revert data carries them. -/
def errData (s : Nat) : List Nat := [s / 2^24 % 256, s / 2^16 % 256, s / 2^8 % 256, s % 256]

theorem rm_zero (M : Nat → Nat) (a : Nat) : readMem M a 0 = [] := rfl

/-- Four bytes of the word stored at 0. -/
theorem err_bytes (M : Nat → Nat) (w a : Nat) (ha : a + 4 ≤ 32) :
    readMem (mstore M 0 w) a 4 = [bt a w, bt (a + 1) w, bt (a + 2) w, bt (a + 3) w] := by
  refine rm_of_getD (mstore M 0 w) a 4 [bt a w, bt (a + 1) w, bt (a + 2) w, bt (a + 3) w] rfl (fun i hi => ?_)
  rw [mstore_at _ _ _ _ (Nat.zero_le _) (by omega), Nat.sub_zero]
  have : i = 0 ∨ i = 1 ∨ i = 2 ∨ i = 3 := by omega
  rcases this with rfl | rfl | rfl | rfl <;> rfl

theorem err_helper (M : Nat → Nat) :
    readMem (mstore M 0 0x49b2b89a00000000000000000000000000000000000000000000000000000000) 0 4 =
      errData 0x49b2b89a := by
  rw [err_bytes _ _ _ (by decide)]; decide

theorem err_blob (M : Nat → Nat) :
    readMem (mstore M 0 0x222dc00300000000000000000000000000000000000000000000000000000000) 0 4 =
      errData 0x222dc003 := by
  rw [err_bytes _ _ _ (by decide)]; decide

theorem err_keylen (M : Nat → Nat) :
    readMem (mstore M 0 0x75c73d00000000000000000000000000000000000000000000000000000000) 0 4 =
      errData 0x75c73d := by
  rw [err_bytes _ _ _ (by decide)]; decide

theorem err_siglen (M : Nat → Nat) : readMem (mstore M 0 0x4be6321b) 28 4 = errData 0x4be6321b := by
  rw [err_bytes _ _ _ (by decide)]; decide

theorem err_ctx (M : Nat → Nat) : readMem (mstore M 0 0xccd79ec5) 28 4 = errData 0xccd79ec5 := by
  rw [err_bytes _ _ _ (by decide)]; decide

/-! The dispatcher. -/

/-- From the first byte of the runtime to the dispatcher: any selector but the one of the kernel. -/
theorem head_run (E : Env3) (impl helper hash fw : Nat) (C : HostCode E impl helper hash fw)
    (hk : selector E.toEnv.cd ≠ 0xface6501) (S : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat) :
    Run E ⟨0, S, mem, rds⟩ buf ⟨39, S, mem, rds⟩ buf := by
  by_cases hs : E.self = impl
  · exact pHeadSelf E impl helper hash fw C S mem rds buf (by rw [if_pos hs]; decide)
      (if_neg (fun h => hk h.symm))
  · exact pHeadOther E impl helper hash fw C S mem rds buf (by rw [if_neg hs])

theorem ge4 (E : Env3) (h4 : 4 ≤ E.cdsize) : (if (if E.cdsize < 4 then 1 else 0) = 0 then 1 else 0) ≠ 0 := by
  rw [if_neg (show ¬ E.cdsize < 4 by omega)]; decide

/-- Less than four bytes of calldata: revert without data. -/
theorem host_nosel (E : Env3) (impl helper hash fw : Nat) (C : HostCode E impl helper hash fw)
    (hk : selector E.toEnv.cd ≠ 0xface6501) (h4 : E.cdsize < 4) (S : List Nat) (mem : Nat → Nat) (rds : Nat)
    (buf : List Nat) : RunEnd E ⟨0, S, mem, rds⟩ buf (.rev []) := by
  have r := pNoSel E impl helper hash fw C S mem rds buf (by rw [if_pos h4]; decide)
  rw [rm_zero] at r
  exact run_end (head_run E impl helper hash fw C hk S mem rds buf) r

/-- A selector that the contract does not have: revert without data. -/
theorem host_unknown (E : Env3) (impl helper hash fw : Nat) (C : HostCode E impl helper hash fw)
    (hk : selector E.toEnv.cd ≠ 0xface6501) (h4 : 4 ≤ E.cdsize) (h1 : selector E.toEnv.cd ≠ 0x24ad318)
    (h2 : selector E.toEnv.cd ≠ 0x67874cf) (h3 : selector E.toEnv.cd ≠ 0x218ebfa3)
    (h5 : selector E.toEnv.cd ≠ 0xac7e2e2d) (S : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat) :
    RunEnd E ⟨0, S, mem, rds⟩ buf (.rev []) := by
  have r := pUnknown E impl helper hash fw C S mem rds buf (ge4 E h4) (if_neg (fun h => h1 h.symm))
    (if_neg (fun h => h2 h.symm)) (if_neg (fun h => h3 h.symm)) (if_neg (fun h => h5 h.symm))
  rw [rm_zero] at r
  exact run_end (head_run E impl helper hash fw C hk S mem rds buf) r

theorem sub4 (E : Env3) (h4 : 4 ≤ E.cdsize) (hsz : E.cdsize < 2^64) :
    wadd E.cdsize (2^256 - 1 - 3) = E.cdsize - 4 := by
  show (E.cdsize + (2^256 - 1 - 3)) % 2^256 = E.cdsize - 4
  omega

/-- The test of the head: the calldata after the selector has at least `n` bytes. -/
theorem head_ok (E : Env3) (h4 : 4 ≤ E.cdsize) (hsz : E.cdsize < 2^64) (n : Nat) (hn : n < 2^64)
    (h : 4 + n ≤ E.cdsize) : wslt (wadd E.cdsize (2^256 - 1 - 3)) n = 0 := by
  rw [sub4 E h4 hsz, wslt_small _ _ (by omega) (by omega), if_neg (by omega)]

theorem head_bad (E : Env3) (h4 : 4 ≤ E.cdsize) (hsz : E.cdsize < 2^64) (n : Nat) (hn : n < 2^64)
    (h : ¬ 4 + n ≤ E.cdsize) : wslt (wadd E.cdsize (2^256 - 1 - 3)) n ≠ 0 := by
  rw [sub4 E h4 hsz, wslt_small _ _ (by omega) (by omega), if_pos (by omega)]; decide

/-- `f1600Helper()`: the address of the SHAKE helper, or a revert without data when a value is sent. -/
theorem host_getter (E : Env3) (impl helper hash fw : Nat) (C : HostCode E impl helper hash fw)
    (hsel : selector E.toEnv.cd = 0xac7e2e2d) (h4 : 4 ≤ E.cdsize) (hsz : E.cdsize < 2^64) (S : List Nat)
    (mem : Nat → Nat) (rds : Nat) (buf : List Nat) :
    RunEnd E ⟨0, S, mem, rds⟩ buf
      (if E.callvalue = 0 then .ret (wordBytes (wand helper 0xffffffffffffffffffffffffffffffffffffffff))
       else .rev []) := by
  have hs : wshr 224 (cdword E.toEnv.cd 0) = 0xac7e2e2d := hsel
  have r0 := head_run E impl helper hash fw C (by rw [hsel]; decide) S mem rds buf
  by_cases hv : E.callvalue = 0
  · rw [if_pos hv]
    have r := pGetter E impl helper hash fw C S mem rds buf (ge4 E h4) (by rw [hs]; decide) (by rw [hs]; decide)
      (by rw [hs]; decide) (by rw [hs]; decide) hv (head_ok E h4 hsz 0 (by decide) (by omega))
    rw [Rec.wordAt_mstore _ _ _ (by decide), rm_mstore] at r
    exact run_end r0 r
  · rw [if_neg hv]
    have r := pGetterV E impl helper hash fw C S mem rds buf (ge4 E h4) (by rw [hs]; decide) (by rw [hs]; decide)
      (by rw [hs]; decide) (by rw [hs]; decide) hv
    rw [rm_zero] at r
    exact run_end r0 r

/-! The tests of the ABI decoder on one byte string. -/

/-- Either the string lies inside the calldata, or one of the four tests fails after the earlier
    ones passed. -/
theorem abi_arg_or (E : Env3) (hd : Nat) (hsz : E.cdsize < 2^64) :
    (∃ o l, cdword E.toEnv.cd hd = o ∧ cdword E.toEnv.cd (4 + o) = l ∧ 4 + o + 32 + l ≤ E.cdsize) ∨
    (if 0xffffffffffffffff < cdword E.toEnv.cd hd then 1 else 0) ≠ 0 ∨
    ((if 0xffffffffffffffff < cdword E.toEnv.cd hd then 1 else 0) = 0 ∧
      (if (wslt (wadd (wadd 4 (cdword E.toEnv.cd hd)) 31) E.cdsize) = 0 then 1 else 0) ≠ 0) ∨
    ((if 0xffffffffffffffff < cdword E.toEnv.cd hd then 1 else 0) = 0 ∧
      (if (wslt (wadd (wadd 4 (cdword E.toEnv.cd hd)) 31) E.cdsize) = 0 then 1 else 0) = 0 ∧
      (if 0xffffffffffffffff < (cdword E.toEnv.cd (wadd 4 (cdword E.toEnv.cd hd))) then 1 else 0) ≠ 0) ∨
    ((if 0xffffffffffffffff < cdword E.toEnv.cd hd then 1 else 0) = 0 ∧
      (if (wslt (wadd (wadd 4 (cdword E.toEnv.cd hd)) 31) E.cdsize) = 0 then 1 else 0) = 0 ∧
      (if 0xffffffffffffffff < (cdword E.toEnv.cd (wadd 4 (cdword E.toEnv.cd hd))) then 1 else 0) = 0 ∧
      (if E.cdsize < (wadd (wadd (wadd 4 (cdword E.toEnv.cd hd)) (cdword E.toEnv.cd (wadd 4 (cdword E.toEnv.cd hd)))) 32)
        then 1 else 0) ≠ 0) := by
  generalize cdword E.toEnv.cd hd = o
  by_cases h1 : o ≤ 0xffffffffffffffff
  · have e1 : (if 0xffffffffffffffff < o then 1 else 0) = 0 := if_neg (by omega)
    have w1 : wadd 4 o = 4 + o := Rec.wadd_small 4 o (by omega)
    have w2 : wadd (4 + o) 31 = 4 + o + 31 := Rec.wadd_small _ _ (by omega)
    rw [w1, w2]
    by_cases h2 : 4 + o + 31 < E.cdsize
    · have e2 : (if wslt (4 + o + 31) E.cdsize = 0 then 1 else 0) = 0 := by
        rw [wslt_small _ _ (by omega) (by omega), if_pos h2]; decide
      generalize hl : cdword E.toEnv.cd (4 + o) = l
      by_cases h3 : l ≤ 0xffffffffffffffff
      · have e3 : (if 0xffffffffffffffff < l then 1 else 0) = 0 := if_neg (by omega)
        have w3 : wadd (4 + o) l = 4 + o + l := Rec.wadd_small _ _ (by omega)
        have w4 : wadd (4 + o + l) 32 = 4 + o + l + 32 := Rec.wadd_small _ _ (by omega)
        rw [w3, w4]
        by_cases h4 : 4 + o + l + 32 ≤ E.cdsize
        · exact Or.inl ⟨o, l, rfl, hl, by omega⟩
        · exact Or.inr (Or.inr (Or.inr (Or.inr ⟨e1, e2, e3, by rw [if_pos (by omega)]; decide⟩)))
      · exact Or.inr (Or.inr (Or.inr (Or.inl ⟨e1, e2, by rw [if_pos (by omega)]; decide⟩)))
    · refine Or.inr (Or.inr (Or.inl ⟨e1, ?_⟩))
      rw [wslt_small _ _ (by omega) (by omega), if_neg h2]; decide
  · exact Or.inr (Or.inl (by rw [if_pos (by omega)]; decide))

/-- `setKey(bytes)` never succeeds: it reverts without data when the ABI decoder refuses the
    calldata, and with BadKeyLength() otherwise. -/
theorem host_setkey (E : Env3) (impl helper hash fw : Nat) (C : HostCode E impl helper hash fw)
    (hsel : selector E.toEnv.cd = 0x218ebfa3) (h4 : 4 ≤ E.cdsize) (hsz : E.cdsize < 2^64) (S : List Nat)
    (mem : Nat → Nat) (rds : Nat) (buf : List Nat) :
    RunEnd E ⟨0, S, mem, rds⟩ buf (.rev []) ∨ RunEnd E ⟨0, S, mem, rds⟩ buf (.rev (errData 0x75c73d)) := by
  have hs : wshr 224 (cdword E.toEnv.cd 0) = 0x218ebfa3 := hsel
  have r0 := head_run E impl helper hash fw C (by rw [hsel]; decide) S mem rds buf
  have g1 := ge4 E h4
  have g2 : (if 0x24ad318 = (wshr 224 (cdword E.toEnv.cd 0)) then 1 else 0) = 0 := by rw [hs]; decide
  have g3 : (if 0x67874cf = (wshr 224 (cdword E.toEnv.cd 0)) then 1 else 0) = 0 := by rw [hs]; decide
  have g4 : (if 0x218ebfa3 = (wshr 224 (cdword E.toEnv.cd 0)) then 1 else 0) ≠ 0 := by rw [hs]; decide
  have fin : ∀ r : RunEnd E ⟨39, S, mem, rds⟩ buf (.rev (readMem (mstore mem 64 128) 0 0)),
      RunEnd E ⟨0, S, mem, rds⟩ buf (.rev []) := fun r => run_end r0 (by rw [rm_zero] at r; exact r)
  by_cases hv : E.callvalue = 0
  · by_cases hh : 4 + 32 ≤ E.cdsize
    · have g5 := head_ok E h4 hsz 32 (by decide) hh
      rcases abi_arg_or E 4 hsz with ⟨o, l, ho, hl, hb⟩ | f1 | ⟨p1, f2⟩ | ⟨p1, p2, f3⟩ | ⟨p1, p2, p3, f4⟩
      · obtain ⟨p1, p2, p3, p4⟩ := abi_arg E 4 o l ho hl hsz hb
        have r := pSetKey E impl helper hash fw C S mem rds buf g1 g2 g3 g4 hv g5 p1 p2 p3 p4
        rw [err_keylen] at r
        exact Or.inr (run_end r0 r)
      · exact Or.inl (fin (pSetKeyAbi2 E impl helper hash fw C S mem rds buf g1 g2 g3 g4 hv g5 f1))
      · exact Or.inl (fin (pSetKeyAbi3 E impl helper hash fw C S mem rds buf g1 g2 g3 g4 hv g5 p1 f2))
      · exact Or.inl (fin (pSetKeyAbi4 E impl helper hash fw C S mem rds buf g1 g2 g3 g4 hv g5 p1 p2 f3))
      · exact Or.inl (fin (pSetKeyAbi5 E impl helper hash fw C S mem rds buf g1 g2 g3 g4 hv g5 p1 p2 p3 f4))
    · exact Or.inl (fin (pSetKeyAbi1 E impl helper hash fw C S mem rds buf g1 g2 g3 g4 hv
        (head_bad E h4 hsz 32 (by decide) hh)))
  · exact Or.inl (fin (pSetKeyAbi0 E impl helper hash fw C S mem rds buf g1 g2 g3 g4 hv))

/-! `verify(bytes,bytes32,bytes)`. -/

/-- What the ABI decoder of `verify(bytes pk, bytes32 m, bytes signature)` accepts: no value, a head
    of three words, and two byte strings inside the calldata. `po` and `so` are their offsets after
    the selector, `pl` and `sl` their lengths. -/
structure Dec3 (E : Env3) (po so pl sl : Nat) : Prop where
  value : E.callvalue = 0
  head : 100 ≤ E.cdsize
  hpo : cdword E.toEnv.cd 4 = po
  hso : cdword E.toEnv.cd 68 = so
  hpl : cdword E.toEnv.cd (4 + po) = pl
  hsl : cdword E.toEnv.cd (4 + so) = sl
  pob : 4 + po + 32 + pl ≤ E.cdsize
  sob : 4 + so + 32 + sl ≤ E.cdsize

/-- `Abi3` is `Dec3` with an empty key argument. -/
theorem abi3_of_dec (E : Env3) (po so sl : Nat) (D : Dec3 E po so 0 sl) (hsel : selector E.toEnv.cd = 0x24ad318)
    (hsz : E.cdsize < 2^64) : Abi3 E po so sl :=
  ⟨hsel, D.value, hsz, D.head, D.hpo, D.hso, D.hpl, D.hsl, by have := D.pob; omega, D.sob⟩

theorem dec_of_abi3 (E : Env3) (po so sl : Nat) (A : Abi3 E po so sl) : Dec3 E po so 0 sl :=
  ⟨A.value, A.head, A.hpo, A.hso, A.hpk, A.hsl, by have := A.pob; omega, A.sob⟩

/-- The decoder of `verify(bytes,bytes32,bytes)`: it accepts the calldata or the call reverts
    without data. -/
theorem verify3_dec (E : Env3) (impl helper hash fw : Nat) (C : HostCode E impl helper hash fw)
    (hsel : selector E.toEnv.cd = 0x24ad318) (h4 : 4 ≤ E.cdsize) (hsz : E.cdsize < 2^64) (S : List Nat)
    (mem : Nat → Nat) (rds : Nat) (buf : List Nat) :
    (∃ po so pl sl, Dec3 E po so pl sl) ∨ RunEnd E ⟨0, S, mem, rds⟩ buf (.rev []) := by
  have hs : wshr 224 (cdword E.toEnv.cd 0) = 0x24ad318 := hsel
  have r0 := head_run E impl helper hash fw C (by rw [hsel]; decide) S mem rds buf
  have g1 := ge4 E h4
  have g2 : (if 0x24ad318 = (wshr 224 (cdword E.toEnv.cd 0)) then 1 else 0) ≠ 0 := by rw [hs]; decide
  have fin : ∀ r : RunEnd E ⟨39, S, mem, rds⟩ buf (.rev (readMem (mstore mem 64 128) 0 0)),
      RunEnd E ⟨0, S, mem, rds⟩ buf (.rev []) := fun r => run_end r0 (by rw [rm_zero] at r; exact r)
  by_cases hv : E.callvalue = 0
  · by_cases hh : 4 + 96 ≤ E.cdsize
    · have g3 := head_ok E h4 hsz 96 (by decide) hh
      rcases abi_arg_or E 4 hsz with ⟨po, pl, hpo, hpl, pb⟩ | f1 | ⟨p1, f2⟩ | ⟨p1, p2, f3⟩ | ⟨p1, p2, p3, f4⟩
      · obtain ⟨p1, p2, p3, p4⟩ := abi_arg E 4 po pl hpo hpl hsz pb
        rcases abi_arg_or E 68 hsz with ⟨so, sl, hso, hsl, sb⟩ | f1 | ⟨s1, f2⟩ | ⟨s1, s2, f3⟩ | ⟨s1, s2, s3, f4⟩
        · exact Or.inl ⟨po, so, pl, sl, hv, by omega, hpo, hso, hpl, hsl, pb, sb⟩
        · exact Or.inr (fin (pAbi3_6 E impl helper hash fw C S mem rds buf g1 g2 hv g3 p1 p2 p3 p4 f1))
        · exact Or.inr (fin (pAbi3_7 E impl helper hash fw C S mem rds buf g1 g2 hv g3 p1 p2 p3 p4 s1 f2))
        · exact Or.inr (fin (pAbi3_8 E impl helper hash fw C S mem rds buf g1 g2 hv g3 p1 p2 p3 p4 s1 s2 f3))
        · exact Or.inr (fin (pAbi3_9 E impl helper hash fw C S mem rds buf g1 g2 hv g3 p1 p2 p3 p4 s1 s2 s3 f4))
      · exact Or.inr (fin (pAbi3_2 E impl helper hash fw C S mem rds buf g1 g2 hv g3 f1))
      · exact Or.inr (fin (pAbi3_3 E impl helper hash fw C S mem rds buf g1 g2 hv g3 p1 f2))
      · exact Or.inr (fin (pAbi3_4 E impl helper hash fw C S mem rds buf g1 g2 hv g3 p1 p2 f3))
      · exact Or.inr (fin (pAbi3_5 E impl helper hash fw C S mem rds buf g1 g2 hv g3 p1 p2 p3 f4))
    · exact Or.inr (fin (pAbi3_1 E impl helper hash fw C S mem rds buf g1 g2 hv (head_bad E h4 hsz 96 (by decide) hh)))
  · exact Or.inr (fin (pAbi3_0 E impl helper hash fw C S mem rds buf g1 g2 hv))

/-- From the first byte of the runtime to the test of the signature length, for any key argument. -/
theorem entry_run3 (E : Env3) (impl helper hash fw : Nat) (C : HostCode E impl helper hash fw) (po so pl sl : Nat)
    (D : Dec3 E po so pl sl) (hsel : selector E.toEnv.cd = 0x24ad318) (hsz : E.cdsize < 2^64) (S : List Nat)
    (mem : Nat → Nat) (rds : Nat) (buf : List Nat) :
    Run E ⟨0, S, mem, rds⟩ buf
      ⟨792, 999 :: wxor 0xced sl :: pl :: (4 + so + 32) :: 0x24ad318 :: S, mstore mem 64 128, rds⟩ buf := by
  have hs : wshr 224 (cdword E.toEnv.cd 0) = 0x24ad318 := hsel
  have h2 := D.head
  have h3 := D.pob
  have h4 := D.sob
  have r0 := head_run E impl helper hash fw C (by rw [hsel]; decide) S mem rds buf
  obtain ⟨p1, p2, p3, p4⟩ := abi_arg E 4 po pl D.hpo D.hpl hsz h3
  obtain ⟨s1, s2, s3, s4⟩ := abi_arg E 68 so sl D.hso D.hsl hsz h4
  have r := pEnter E impl helper hash fw C S mem rds buf (ge4 E (by omega)) (by rw [hs]; decide) D.value
    (head_ok E (by omega) hsz 96 (by decide) (by omega)) p1 p2 p3 p4 s1 s2 s3 s4
  rw [D.hso, Rec.wadd_small 4 so (by omega), D.hsl, D.hpo, Rec.wadd_small 4 po (by omega), D.hpl,
    Rec.wadd_small (4 + so) 32 (by omega), hs] at r
  exact run_trans r0 r

/-- A signature whose length is not 3,309: the failure word, whatever the key argument and the
    helper are. -/
theorem verify3_length (E : Env3) (impl helper hash fw : Nat) (C : HostCode E impl helper hash fw) (po so pl sl : Nat)
    (D : Dec3 E po so pl sl) (hsel : selector E.toEnv.cd = 0x24ad318) (hsz : E.cdsize < 2^64) (hsl : sl ≠ 3309)
    (S : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat) :
    RunEnd E ⟨0, S, mem, rds⟩ buf (.ret (wordBytes FAILW)) := by
  have r1 := entry_run3 E impl helper hash fw C po so pl sl D hsel hsz S mem rds buf
  have r2 := pLength E impl helper hash fw C (wxor 0xced sl) pl (4 + so + 32) 0x24ad318 S (mstore mem 64 128) rds buf
    (fun h => hsl (xor_zero_eq _ _ h).symm)
  rw [len_ret] at r2
  exact run_end r1 r2

/-- Length 3,309 and a helper whose code hash is not the immutable: revert with BadHelper(). -/
theorem verify3_helper (E : Env3) (impl helper hash fw : Nat) (C : HostCode E impl helper hash fw) (po so pl : Nat)
    (D : Dec3 E po so pl 3309) (hsel : selector E.toEnv.cd = 0x24ad318) (hsz : E.cdsize < 2^64)
    (hlt : E.codehash helper < 2^256) (hne : E.codehash helper ≠ hash) (S : List Nat) (mem : Nat → Nat) (rds : Nat)
    (buf : List Nat) : RunEnd E ⟨0, S, mem, rds⟩ buf (.rev (errData 0x49b2b89a)) := by
  have r1 := entry_run3 E impl helper hash fw C po so pl 3309 D hsel hsz S mem rds buf
  have r2 := pBadHelper3 E impl helper hash fw C (wxor 0xced 3309) pl (4 + so + 32) 0x24ad318 S (mstore mem 64 128)
    rds buf (by decide) (wsub_ne _ _ C.hashLt hlt (fun h => hne h.symm))
  rw [err_helper] at r2
  exact run_end r1 r2

/-- Length 3,309, the helper of the constructor and a key argument that is not empty: revert with
    BadPubKeyBlob(). -/
theorem verify3_key (E : Env3) (impl helper hash fw : Nat) (C : HostCode E impl helper hash fw) (po so pl : Nat)
    (D : Dec3 E po so pl 3309) (hsel : selector E.toEnv.cd = 0x24ad318) (hsz : E.cdsize < 2^64)
    (hcode : E.codehash helper = hash) (hpl : pl ≠ 0) (S : List Nat) (mem : Nat → Nat) (rds : Nat)
    (buf : List Nat) : RunEnd E ⟨0, S, mem, rds⟩ buf (.rev (errData 0x222dc003)) := by
  have r1 := entry_run3 E impl helper hash fw C po so pl 3309 D hsel hsz S mem rds buf
  have r2 := pBadKey3 E impl helper hash fw C (wxor 0xced 3309) pl (4 + so + 32) 0x24ad318 S (mstore mem 64 128)
    rds buf (by decide) (by rw [hcode]; exact wsub_self _) hpl
  rw [err_blob] at r2
  exact run_end r1 r2

/-! `verify(bytes,bytes,bytes,bytes)`. -/

/-- What the ABI decoder of `verify(bytes pk, bytes m, bytes signature, bytes ctx)` accepts: no value,
    a head of four words, and four byte strings inside the calldata, with their offsets after the
    selector and their lengths. -/
structure Dec4 (E : Env3) (po mo so co pl ml sl cl : Nat) : Prop where
  value : E.callvalue = 0
  head : 132 ≤ E.cdsize
  hpo : cdword E.toEnv.cd 4 = po
  hmo : cdword E.toEnv.cd 36 = mo
  hso : cdword E.toEnv.cd 68 = so
  hco : cdword E.toEnv.cd 100 = co
  hpl : cdword E.toEnv.cd (4 + po) = pl
  hml : cdword E.toEnv.cd (4 + mo) = ml
  hsl : cdword E.toEnv.cd (4 + so) = sl
  hcl : cdword E.toEnv.cd (4 + co) = cl
  pob : 4 + po + 32 + pl ≤ E.cdsize
  mob : 4 + mo + 32 + ml ≤ E.cdsize
  sob : 4 + so + 32 + sl ≤ E.cdsize
  cob : 4 + co + 32 + cl ≤ E.cdsize

/-- `Abi4` is `Dec4` with an empty key argument. -/
theorem abi4_of_dec (E : Env3) (po mo so co ml sl cl : Nat) (D : Dec4 E po mo so co 0 ml sl cl)
    (hsel : selector E.toEnv.cd = 0x67874cf) (hsz : E.cdsize < 2^64) : Abi4 E po mo so co ml sl cl :=
  ⟨hsel, D.value, hsz, D.head, D.hpo, D.hmo, D.hso, D.hco, D.hpl, D.hml, D.hsl, D.hcl, by have := D.pob; omega,
    D.mob, D.sob, D.cob⟩

theorem dec_of_abi4 (E : Env3) (po mo so co ml sl cl : Nat) (A : Abi4 E po mo so co ml sl cl) :
    Dec4 E po mo so co 0 ml sl cl :=
  ⟨A.value, A.head, A.hpo, A.hmo, A.hso, A.hco, A.hpk, A.hml, A.hsl, A.hcl, by have := A.pob; omega, A.mob, A.sob,
    A.cob⟩

/-- The decoder of `verify(bytes,bytes,bytes,bytes)`: it accepts the calldata or the call reverts
    without data. -/
theorem verify4_dec (E : Env3) (impl helper hash fw : Nat) (C : HostCode E impl helper hash fw)
    (hsel : selector E.toEnv.cd = 0x67874cf) (h4 : 4 ≤ E.cdsize) (hsz : E.cdsize < 2^64) (S : List Nat)
    (mem : Nat → Nat) (rds : Nat) (buf : List Nat) :
    (∃ po mo so co pl ml sl cl, Dec4 E po mo so co pl ml sl cl) ∨ RunEnd E ⟨0, S, mem, rds⟩ buf (.rev []) := by
  have hs : wshr 224 (cdword E.toEnv.cd 0) = 0x67874cf := hsel
  have r0 := head_run E impl helper hash fw C (by rw [hsel]; decide) S mem rds buf
  have g1 := ge4 E h4
  have g2 : (if 0x24ad318 = (wshr 224 (cdword E.toEnv.cd 0)) then 1 else 0) = 0 := by rw [hs]; decide
  have g2' : (if 0x67874cf = (wshr 224 (cdword E.toEnv.cd 0)) then 1 else 0) ≠ 0 := by rw [hs]; decide
  have fin : ∀ r : RunEnd E ⟨39, S, mem, rds⟩ buf (.rev (readMem (mstore mem 64 128) 0 0)),
      RunEnd E ⟨0, S, mem, rds⟩ buf (.rev []) := fun r => run_end r0 (by rw [rm_zero] at r; exact r)
  by_cases hv : E.callvalue = 0
  · by_cases hh : 4 + 128 ≤ E.cdsize
    · have g3 := head_ok E h4 hsz 128 (by decide) hh
      rcases abi_arg_or E 4 hsz with ⟨po, pl, hpo, hpl, pb⟩ | f1 | ⟨p1, f2⟩ | ⟨p1, p2, f3⟩ | ⟨p1, p2, p3, f4⟩
      · obtain ⟨p1, p2, p3, p4⟩ := abi_arg E 4 po pl hpo hpl hsz pb
        rcases abi_arg_or E 36 hsz with ⟨mo, ml, hmo, hml, mb⟩ | f1 | ⟨m1, f2⟩ | ⟨m1, m2, f3⟩ | ⟨m1, m2, m3, f4⟩
        · obtain ⟨m1, m2, m3, m4⟩ := abi_arg E 36 mo ml hmo hml hsz mb
          rcases abi_arg_or E 68 hsz with ⟨so, sl, hso, hsl, sb⟩ | f1 | ⟨s1, f2⟩ | ⟨s1, s2, f3⟩ | ⟨s1, s2, s3, f4⟩
          · obtain ⟨s1, s2, s3, s4⟩ := abi_arg E 68 so sl hso hsl hsz sb
            rcases abi_arg_or E 100 hsz with ⟨co, cl, hco, hcl, cb⟩ | f1 | ⟨c1, f2⟩ | ⟨c1, c2, f3⟩ | ⟨c1, c2, c3, f4⟩
            · obtain ⟨c1, c2, c3, c4⟩ := abi_arg E 100 co cl hco hcl hsz cb
              exact Or.inl ⟨po, mo, so, co, pl, ml, sl, cl, hv, by omega, hpo, hmo, hso, hco, hpl, hml, hsl, hcl, pb, mb, sb, cb⟩
            · exact Or.inr (fin (pAbi4_14 E impl helper hash fw C S mem rds buf g1 g2 g2' hv g3 p1 p2 p3 p4 m1 m2 m3 m4 s1 s2 s3 s4 f1))
            · exact Or.inr (fin (pAbi4_15 E impl helper hash fw C S mem rds buf g1 g2 g2' hv g3 p1 p2 p3 p4 m1 m2 m3 m4 s1 s2 s3 s4 c1 f2))
            · exact Or.inr (fin (pAbi4_16 E impl helper hash fw C S mem rds buf g1 g2 g2' hv g3 p1 p2 p3 p4 m1 m2 m3 m4 s1 s2 s3 s4 c1 c2 f3))
            · exact Or.inr (fin (pAbi4_17 E impl helper hash fw C S mem rds buf g1 g2 g2' hv g3 p1 p2 p3 p4 m1 m2 m3 m4 s1 s2 s3 s4 c1 c2 c3 f4))
          · exact Or.inr (fin (pAbi4_10 E impl helper hash fw C S mem rds buf g1 g2 g2' hv g3 p1 p2 p3 p4 m1 m2 m3 m4 f1))
          · exact Or.inr (fin (pAbi4_11 E impl helper hash fw C S mem rds buf g1 g2 g2' hv g3 p1 p2 p3 p4 m1 m2 m3 m4 s1 f2))
          · exact Or.inr (fin (pAbi4_12 E impl helper hash fw C S mem rds buf g1 g2 g2' hv g3 p1 p2 p3 p4 m1 m2 m3 m4 s1 s2 f3))
          · exact Or.inr (fin (pAbi4_13 E impl helper hash fw C S mem rds buf g1 g2 g2' hv g3 p1 p2 p3 p4 m1 m2 m3 m4 s1 s2 s3 f4))
        · exact Or.inr (fin (pAbi4_6 E impl helper hash fw C S mem rds buf g1 g2 g2' hv g3 p1 p2 p3 p4 f1))
        · exact Or.inr (fin (pAbi4_7 E impl helper hash fw C S mem rds buf g1 g2 g2' hv g3 p1 p2 p3 p4 m1 f2))
        · exact Or.inr (fin (pAbi4_8 E impl helper hash fw C S mem rds buf g1 g2 g2' hv g3 p1 p2 p3 p4 m1 m2 f3))
        · exact Or.inr (fin (pAbi4_9 E impl helper hash fw C S mem rds buf g1 g2 g2' hv g3 p1 p2 p3 p4 m1 m2 m3 f4))
      · exact Or.inr (fin (pAbi4_2 E impl helper hash fw C S mem rds buf g1 g2 g2' hv g3 f1))
      · exact Or.inr (fin (pAbi4_3 E impl helper hash fw C S mem rds buf g1 g2 g2' hv g3 p1 f2))
      · exact Or.inr (fin (pAbi4_4 E impl helper hash fw C S mem rds buf g1 g2 g2' hv g3 p1 p2 f3))
      · exact Or.inr (fin (pAbi4_5 E impl helper hash fw C S mem rds buf g1 g2 g2' hv g3 p1 p2 p3 f4))
    · exact Or.inr (fin (pAbi4_1 E impl helper hash fw C S mem rds buf g1 g2 g2' hv (head_bad E h4 hsz 128 (by decide) hh)))
  · exact Or.inr (fin (pAbi4_0 E impl helper hash fw C S mem rds buf g1 g2 g2' hv))

/-- From the first byte of the runtime to the test of the signature length, for any key argument. -/
theorem entry_run4 (E : Env3) (impl helper hash fw : Nat) (C : HostCode E impl helper hash fw)
    (po mo so co pl ml sl cl : Nat) (D : Dec4 E po mo so co pl ml sl cl) (hsel : selector E.toEnv.cd = 0x67874cf)
    (hsz : E.cdsize < 2^64) (S : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat) :
    Run E ⟨0, S, mem, rds⟩ buf
      ⟨447, 686 :: wxor sl 0xced :: pl :: cl :: ml :: (4 + mo + 32) :: (4 + so + 32) :: (4 + co + 32) :: 0x67874cf :: S,
        mstore mem 64 128, rds⟩ buf := by
  have hs : wshr 224 (cdword E.toEnv.cd 0) = 0x67874cf := hsel
  have h2 := D.head
  have h3 := D.pob
  have h4 := D.mob
  have h5 := D.sob
  have h6 := D.cob
  have r0 := head_run E impl helper hash fw C (by rw [hsel]; decide) S mem rds buf
  obtain ⟨p1, p2, p3, p4⟩ := abi_arg E 4 po pl D.hpo D.hpl hsz h3
  obtain ⟨m1, m2, m3, m4⟩ := abi_arg E 36 mo ml D.hmo D.hml hsz h4
  obtain ⟨s1, s2, s3, s4⟩ := abi_arg E 68 so sl D.hso D.hsl hsz h5
  obtain ⟨c1, c2, c3, c4⟩ := abi_arg E 100 co cl D.hco D.hcl hsz h6
  have r := pEnterC E impl helper hash fw C S mem rds buf (ge4 E (by omega)) (by rw [hs]; decide) (by rw [hs]; decide)
    D.value (head_ok E (by omega) hsz 128 (by decide) (by omega)) p1 p2 p3 p4 m1 m2 m3 m4 s1 s2 s3 s4 c1 c2 c3 c4
  rw [D.hso, D.hpo, D.hco, D.hmo, Rec.wadd_small 4 so (by omega), Rec.wadd_small 4 po (by omega),
    Rec.wadd_small 4 co (by omega), Rec.wadd_small 4 mo (by omega), D.hsl, D.hpl, D.hcl, D.hml,
    Rec.wadd_small (4 + mo) 32 (by omega), Rec.wadd_small (4 + so) 32 (by omega),
    Rec.wadd_small (4 + co) 32 (by omega), hs] at r
  exact run_trans r0 r

/-- A signature whose length is not 3,309: revert with InvalidSignatureLength(). -/
theorem verify4_length (E : Env3) (impl helper hash fw : Nat) (C : HostCode E impl helper hash fw)
    (po mo so co pl ml sl cl : Nat) (D : Dec4 E po mo so co pl ml sl cl) (hsel : selector E.toEnv.cd = 0x67874cf)
    (hsz : E.cdsize < 2^64) (hsl : sl ≠ 3309) (S : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat) :
    RunEnd E ⟨0, S, mem, rds⟩ buf (.rev (errData 0x4be6321b)) := by
  have r1 := entry_run4 E impl helper hash fw C po mo so co pl ml sl cl D hsel hsz S mem rds buf
  have r2 := pLen4 E impl helper hash fw C (wxor sl 0xced) pl cl ml (4 + mo + 32) (4 + so + 32) (4 + co + 32) 0x67874cf
    S (mstore mem 64 128) rds buf (fun h => hsl (xor_zero_eq _ _ h))
  rw [err_siglen] at r2
  exact run_end r1 r2

/-- Length 3,309 and a helper whose code hash is not the immutable: revert with BadHelper(). -/
theorem verify4_helper (E : Env3) (impl helper hash fw : Nat) (C : HostCode E impl helper hash fw)
    (po mo so co pl ml cl : Nat) (D : Dec4 E po mo so co pl ml 3309 cl) (hsel : selector E.toEnv.cd = 0x67874cf)
    (hsz : E.cdsize < 2^64) (hlt : E.codehash helper < 2^256) (hne : E.codehash helper ≠ hash) (S : List Nat)
    (mem : Nat → Nat) (rds : Nat) (buf : List Nat) :
    RunEnd E ⟨0, S, mem, rds⟩ buf (.rev (errData 0x49b2b89a)) := by
  have r1 := entry_run4 E impl helper hash fw C po mo so co pl ml 3309 cl D hsel hsz S mem rds buf
  have r2 := pBadHelper4 E impl helper hash fw C (wxor 3309 0xced) pl cl ml (4 + mo + 32) (4 + so + 32) (4 + co + 32)
    0x67874cf S (mstore mem 64 128) rds buf (by decide) (wsub_ne _ _ C.hashLt hlt (fun h => hne h.symm))
  rw [err_helper] at r2
  exact run_end r1 r2

/-- Length 3,309, the helper of the constructor and a key argument that is not empty: revert with
    BadPubKeyBlob(). -/
theorem verify4_key (E : Env3) (impl helper hash fw : Nat) (C : HostCode E impl helper hash fw)
    (po mo so co pl ml cl : Nat) (D : Dec4 E po mo so co pl ml 3309 cl) (hsel : selector E.toEnv.cd = 0x67874cf)
    (hsz : E.cdsize < 2^64) (hcode : E.codehash helper = hash) (hpl : pl ≠ 0) (S : List Nat) (mem : Nat → Nat)
    (rds : Nat) (buf : List Nat) : RunEnd E ⟨0, S, mem, rds⟩ buf (.rev (errData 0x222dc003)) := by
  have r1 := entry_run4 E impl helper hash fw C po mo so co pl ml 3309 cl D hsel hsz S mem rds buf
  have r2 := pBadKey4 E impl helper hash fw C (wxor 3309 0xced) pl cl ml (4 + mo + 32) (4 + so + 32) (4 + co + 32)
    0x67874cf S (mstore mem 64 128) rds buf (by decide) (by rw [hcode]; exact wsub_self _) hpl
  rw [err_blob] at r2
  exact run_end r1 r2

/-- Length 3,309, the helper of the constructor, an empty key argument and a context of more than
    255 bytes: revert with ContextTooLong(). -/
theorem verify4_ctx (E : Env3) (impl helper hash fw : Nat) (C : HostCode E impl helper hash fw)
    (po mo so co ml cl : Nat) (D : Dec4 E po mo so co 0 ml 3309 cl) (hsel : selector E.toEnv.cd = 0x67874cf)
    (hsz : E.cdsize < 2^64) (hcode : E.codehash helper = hash) (hcl : 255 < cl) (S : List Nat) (mem : Nat → Nat)
    (rds : Nat) (buf : List Nat) : RunEnd E ⟨0, S, mem, rds⟩ buf (.rev (errData 0xccd79ec5)) := by
  have r1 := entry_run4 E impl helper hash fw C po mo so co 0 ml 3309 cl D hsel hsz S mem rds buf
  have r2 := pCtx4 E impl helper hash fw C (wxor 3309 0xced) 0 cl ml (4 + mo + 32) (4 + so + 32) (4 + co + 32)
    0x67874cf S (mstore mem 64 128) rds buf (by decide) (by rw [hcode]; exact wsub_self _) rfl
    (by rw [if_pos hcl]; decide)
  rw [err_ctx] at r2
  exact run_end r1 r2

end MLDSA.KS.Host
