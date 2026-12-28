/- SPDX-License-Identifier: MIT
   L16m: the entry of `verify(bytes,bytes,bytes,bytes)` (selector 0x067874cf, the context entry) in the host of
   DFS44G3 / DFS44G3C, from the first byte of the runtime to the hint decoder at 48511 (pieces of
   L16m/HPaths4.lean).

   * `entry_run4`: to the checks at 409 under `Host.Abi4` (solc's ABI decoder on four byte strings).
   * `entry_len4` / `entry_ctx4`: a signature whose length is not 2,420 reverts (InvalidSignatureLength); a
     context longer than 255 bytes reverts (ContextTooLong). The key argument is empty under `Abi4`.
   * `entry_setup4`: otherwise the run reaches 48511 with the transcript header written (`e4`): its length
     66 + |ctx| + |msg| at 0x3540, then 0, |ctx|, ctx, msg at 0x35a0, the reply words 1 and 0.
   * `e4_read`: what the later stages read in `e4`. -/
import L16m.HPaths4
import L16d.Entry
import L5h.CtxEntry44

set_option autoImplicit false

namespace L16m
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Q
open MLDSA.KS.Host (Abi4 abi_arg wslt_small rm_of_getD wordBytes_getD wordBytes_length cd_idx shl240 cdc_lt)
open MLDSA.KS.Dec (bt selector)
open L16d.H (HCode)

/-- From the first byte of the runtime to the checks of the context entry at 409. -/
theorem entry_run4 (E : Env3) (impl helper fw ksz kof : Nat) (C : HCode E impl helper fw ksz kof)
    (po mo so co ml sl cl : Nat) (A : Abi4 E po mo so co ml sl cl) (S : List Nat) (mem : Nat → Nat) (rds : Nat)
    (buf : List Nat) :
    Run E ⟨0, S, mem, rds⟩ buf
      ⟨409, cl :: (4 + co + 32) :: 0 :: 0x974 :: ml :: (4 + mo + 32) :: (4 + so + 32) :: sl :: 0x67874cf :: impl :: S,
        mstore mem 64 128, rds⟩ buf := by
  have hsel : wshr 224 (cdword E.toEnv.cd 0) = 0x67874cf := A.sel
  have h1 := A.size
  have h2 := A.head
  have h3 := A.pob
  have h4 := A.mob
  have h5 := A.sob
  have h6 := A.cob
  have w0 : wadd E.cdsize (2^256 - 1 - 3) = E.cdsize - 4 := by
    show (E.cdsize + (2^256 - 1 - 3)) % 2^256 = E.cdsize - 4
    omega
  have r0 : Run E ⟨0, S, mem, rds⟩ buf ⟨40, impl :: S, mem, rds⟩ buf := by
    by_cases hs : E.self = impl
    · exact L16d.H.pHeadSelf E impl helper fw ksz kof C S mem rds buf (by rw [if_pos hs]; decide)
        (by rw [hsel]; decide) (by rw [hsel]; decide) (by rw [hsel]; decide)
    · exact L16d.H.pHeadOther E impl helper fw ksz kof C S mem rds buf (by rw [if_neg hs])
  obtain ⟨p1, p2, p3, p4⟩ := abi_arg E 4 po 0 A.hpo A.hpk h1 (by omega)
  obtain ⟨m1, m2, m3, m4⟩ := abi_arg E 36 mo ml A.hmo A.hml h1 h4
  obtain ⟨s1, s2, s3, s4⟩ := abi_arg E 68 so sl A.hso A.hsl h1 h5
  obtain ⟨c1, c2, c3, c4⟩ := abi_arg E 100 co cl A.hco A.hcl h1 h6
  have r := L16d.H.q4Enter E impl helper fw ksz kof C impl S mem rds buf
    (by rw [if_neg (show ¬ E.cdsize < 4 by omega)]; decide)
    (by rw [hsel]; decide)
    (by rw [hsel]; decide)
    A.value
    (by rw [w0, wslt_small _ _ (by omega) (by decide), if_neg (by omega)])
    p1 p2 p3 p4 m1 m2 m3 m4 s1 s2 s3 s4 c1 c2 c3 c4
  rw [A.hso, A.hpo, A.hco, A.hmo, Rec.wadd_small 4 so (by omega), Rec.wadd_small 4 po (by omega),
    Rec.wadd_small 4 co (by omega), Rec.wadd_small 4 mo (by omega), A.hsl, A.hpk, A.hcl, A.hml,
    Rec.wadd_small (4 + mo) 32 (by omega), Rec.wadd_small (4 + so) 32 (by omega),
    Rec.wadd_small (4 + co) 32 (by omega), hsel] at r
  exact run_trans r0 r

/-- A signature whose length is not 2,420: the run reverts (`InvalidSignatureLength`). -/
theorem entry_len4 (E : Env3) (impl helper fw ksz kof : Nat) (C : HCode E impl helper fw ksz kof)
    (po mo so co ml sl cl : Nat) (A : Abi4 E po mo so co ml sl cl) (hsl : sl ≠ 2420) (S : List Nat)
    (mem : Nat → Nat) (rds : Nat) (buf : List Nat) :
    ∃ b, RunEnd E ⟨0, S, mem, rds⟩ buf (.rev b) := by
  have r1 := entry_run4 E impl helper fw ksz kof C po mo so co ml sl cl A S mem rds buf
  exact ⟨_, run_end r1 (L16d.H.q4Len E impl helper fw ksz kof C cl (4 + co + 32) 0 ml (4 + mo + 32) (4 + so + 32) sl
    0x67874cf impl S (mstore mem 64 128) rds buf (fun h => hsl (MLDSA.KS.Host.xor_zero_eq _ _ h)))⟩

/-- A context of more than 255 bytes: the run reverts (`ContextTooLong`). -/
theorem entry_ctx4 (E : Env3) (impl helper fw ksz kof : Nat) (C : HCode E impl helper fw ksz kof)
    (po mo so co ml cl : Nat) (A : Abi4 E po mo so co ml 2420 cl) (hcl : 255 < cl) (S : List Nat)
    (mem : Nat → Nat) (rds : Nat) (buf : List Nat) :
    ∃ b, RunEnd E ⟨0, S, mem, rds⟩ buf (.rev b) := by
  have r1 := entry_run4 E impl helper fw ksz kof C po mo so co ml 2420 cl A S mem rds buf
  exact ⟨_, run_end r1 (L16d.H.q4Ctx E impl helper fw ksz kof C cl (4 + co + 32) 0 ml (4 + mo + 32) (4 + so + 32) 2420
    0x67874cf impl S (mstore mem 64 128) rds buf (by decide) rfl (by rw [if_pos hcl]; decide))⟩

/-- The memory at the hint decoder: the transcript header (length, 0, |ctx|, ctx, msg) and the reply words 1, 0.
    `cx` and `mx` are the calldata offsets of the context and of the message. -/
abbrev e4 (E : Env3) (mem : Nat → Nat) (cl ml cx mx : Nat) : Nat → Nat :=
  mstore (mstore (mstore (mstore (writeMem (writeMem (mstore (mstore mem 64 128) 0x35a0 (wshl 240 cl)) 0x35a2
    ((List.range cl).map fun i => (E.toEnv.cd (cx + i)).toNat)) (wadd 0x35a2 cl)
    ((List.range ml).map fun i => (E.toEnv.cd (mx + i)).toNat)) 0x3540 (wadd 66 (wadd cl ml))) 64
    (wadd (wadd cl ml) 0x35a2)) 0x8e0 1) 0x900 0

/-- A signature of 2,420 bytes and a context of at most 255 bytes: the run reaches the hint decoder. -/
theorem entry_setup4 (E : Env3) (impl helper fw ksz kof : Nat) (C : HCode E impl helper fw ksz kof)
    (po mo so co ml cl : Nat) (A : Abi4 E po mo so co ml 2420 cl) (hcl : cl ≤ 255) (S : List Nat)
    (mem : Nat → Nat) (rds : Nat) (buf : List Nat) :
    Run E ⟨0, S, mem, rds⟩ buf
      ⟨48511, (4 + so + 32) :: fw :: 0xbe3d :: (4 + so + 32) :: helper :: 482 :: 0x67874cf :: impl :: S,
        e4 E mem cl ml (4 + co + 32) (4 + mo + 32), rds⟩ buf := by
  have r1 := entry_run4 E impl helper fw ksz kof C po mo so co ml 2420 cl A S mem rds buf
  have r2 := L16d.H.q4Setup E impl helper fw ksz kof C cl (4 + co + 32) 0 ml (4 + mo + 32) (4 + so + 32) 2420
    0x67874cf impl S (mstore mem 64 128) rds buf (by decide) rfl (by rw [if_neg (by omega)])
  exact run_trans r1 r2

section
attribute [local irreducible] mstore writeMem readMem

/-- The memory at the hint decoder: bytes, the transcript length, the transcript after tr, the reply words, and
    the memory below the transcript header untouched from 96 on. -/
theorem e4_read (E : Env3) (mem : Nat → Nat) (hmem : ∀ a, mem a < 256) (cl ml cx mx : Nat) (hcl : cl ≤ 255)
    (hml : ml < 2^64) :
    (∀ a, e4 E mem cl ml cx mx a < 256) ∧ wordAt (e4 E mem cl ml cx mx) 0x3540 = 66 + cl + ml ∧
    (∀ i, i < 2 + cl + ml → e4 E mem cl ml cx mx (0x35a0 + i) =
      if i = 0 then 0 else if i = 1 then cl else if i < 2 + cl then (E.toEnv.cd (cx + (i - 2))).toNat
        else (E.toEnv.cd (mx + (i - 2 - cl))).toNat) ∧
    readMem (e4 E mem cl ml cx mx) 2272 32 = wordBytes 1 ∧
    readMem (e4 E mem cl ml cx mx) 2304 32 = wordBytes 0 ∧
    (∀ a, 96 ≤ a → a < 0x3540 → (a < 2272 ∨ 2336 ≤ a) → e4 E mem cl ml cx mx a = mem a) := by
  have e1 : wadd cl ml = cl + ml := Rec.wadd_small _ _ (by omega)
  have e2 : wadd 66 (cl + ml) = 66 + cl + ml := by rw [Rec.wadd_small _ _ (by omega)]; omega
  have e3 : wadd 0x35a2 cl = 0x35a2 + cl := Rec.wadd_small _ _ (by omega)
  refine ⟨?_, ?_, ?_, rm_of_getD _ _ _ _ (wordBytes_length _) ?_, rm_of_getD _ _ _ _ (wordBytes_length _) ?_, ?_⟩
  · simp only [e4]
    repeat (first | exact hmem | apply Rec.mstore_lt | apply Rec.wm_lt | apply cdc_lt)
  · apply Rec.wordAt_bytes _ _ _ (by omega)
    intro j hj
    simp only [e4, e1, e2, e3]
    memr
  · intro i hi
    simp only [e4, e1, e2, e3]
    by_cases h0 : i = 0
    · subst h0
      rw [if_pos rfl]
      memr
      exact (shl240 cl (by omega)).1
    · rw [if_neg h0]
      by_cases h1 : i = 1
      · subst h1
        rw [if_pos rfl]
        memr
        exact (shl240 cl (by omega)).2
      · rw [if_neg h1]
        by_cases h2 : i < 2 + cl
        · rw [if_pos h2]
          memr
          exact cd_idx _ _ _ (by omega)
        · rw [if_neg h2]
          memr
          exact cd_idx _ _ _ (by omega)
  · intro i hi
    rw [wordBytes_getD _ i hi]
    simp only [e4, e1, e2, e3]
    memr
  · intro i hi
    rw [wordBytes_getD _ i hi]
    simp only [e4, e1, e2, e3]
    memr
  · intro a h1 h2 h3
    simp only [e4, e1, e2, e3]
    memr

end

end L16m
