/- SPDX-License-Identifier: MIT
   The message hash stage of the host of DFQ65X2, bytes [22039, 22086) and [22951, 22977) of the
   runtime: the directory of the root key contract, tr, and the call of the SHAKE helper for µ.

   The host reads the address of the root key contract in storage slot 0, stores it at 2336, copies
   160 bytes of its code from offset 22074 to 2368 (the addresses of the three other key contracts,
   then tr), copies tr in front of the transcript at 15808 and calls the helper on the transcript.
   The first 64 bytes of the output are µ, written at 2528.

   mu_run: the path from 22039 to the challenge stage at 22241, for a transcript whose length is not
   800 (the host sends a transcript of exactly 800 bytes through another path, which is not proved).
   u2_read: what the memory holds afterwards. -/
import MLDSA.KS.Host.Entry

namespace MLDSA.KS.Host
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Q
open MLDSA.KS.Dec (bt)

/-- The memory after the copy of the directory. -/
abbrev u0 (E : Env3) (mem : Nat → Nat) : Nat → Nat :=
  writeMem (mstore mem 0x920 (E.sload 0)) 0x940 ((List.range 160).map fun i => E.extcode (E.sload 0) (0x563a + i))

/-- The memory at the call of the helper: tr in front of the transcript. -/
abbrev u1 (E : Env3) (mem : Nat → Nat) : Nat → Nat := writeMem (u0 E mem) 0x3dc0 (readMem (u0 E mem) 0x9a0 64)

/-- The memory at the challenge stage: µ at 2528. -/
abbrev u2 (E : Env3) (mem : Nat → Nat) (o : List Nat) : Nat → Nat := writeMem (u1 E mem) 0x9e0 (o.take 64)

theorem wsub_ne (a b : Nat) (ha : a < 2^256) (hb : b < 2^256) (h : a ≠ b) : wsub a b ≠ 0 := by
  show (a + (2^256 - b % 2^256)) % 2^256 ≠ 0
  omega

/-- From the end of the decode stage to the challenge stage. `tl` is the length of the transcript,
    `y1` the helper. -/
theorem mu_run (E : Env3) (impl helper hash fw : Nat) (C : HostCode E impl helper hash fw) (y0 y1 y2 y3 : Nat) (S : List Nat)
    (mem : Nat → Nat) (rds : Nat) (buf : List Nat) (tl : Nat) (htl : wordAt mem 0x3da0 = tl) (hlt : tl < 2^256)
    (h800 : tl ≠ 800) (out : List Nat) (hc : E.toEnv.call y1 (readMem (u1 E mem) 0x3dc0 tl) = some out)
    (hl : out.length = 136) :
    Run E ⟨22039, 0x3520 :: y0 :: y1 :: y2 :: 980 :: 0xfdb52ce7 :: y3 :: S, mem, rds⟩ buf
      ⟨22241, 0x3520 :: y2 :: y0 :: y1 :: 0xfdb52ce7 :: y3 :: S, u2 E mem out, 136⟩ out := by
  have e : wordAt (u1 E mem) 0x3da0 = tl := by
    rw [← htl]
    apply Rec.wordAt_congr
    intro j hj
    simp only [u1, u0]
    memr
  have r := pMu E impl helper hash fw C y0 y1 y2 y3 S mem rds buf out
    (by show wsub (wordAt (u1 E mem) 0x3da0) 800 ≠ 0; rw [e]; exact wsub_ne _ _ hlt (by decide) h800)
    (by show E.toEnv.call y1 (readMem (u1 E mem) 0x3dc0 (wordAt (u1 E mem) 0x3da0)) = some out; rw [e]; exact hc)
    (by rw [hl]; decide)
  rw [hl] at r
  exact r

attribute [local irreducible] mstore writeMem readMem

/-- The transcript at the call of the helper: tr from the code of the root key contract, then the
    bytes that the entry wrote. -/
theorem u1_read (E : Env3) (mem : Nat → Nat) :
    (∀ i, i < 64 → u1 E mem (0x3dc0 + i) = E.extcode (E.sload 0) (22074 + 96 + i)) ∧
    ∀ a, 15872 ≤ a → u1 E mem a = mem a := by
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
    (∀ i, i < 64 → u2 E mem o (2528 + i) = o.getD i 0) ∧
    (∀ i, i < 32 → u2 E mem o (2336 + i) = bt i (E.sload 0)) ∧
    (∀ i, i < 160 → u2 E mem o (2368 + i) = E.extcode (E.sload 0) (22074 + i)) ∧
    ∀ a, (a < 2336 ∨ 2592 ≤ a) → (a < 15808 ∨ 15872 ≤ a) → u2 E mem o a = mem a := by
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

end MLDSA.KS.Host
