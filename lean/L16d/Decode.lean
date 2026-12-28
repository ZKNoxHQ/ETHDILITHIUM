/- SPDX-License-Identifier: MIT
   L16d: the hint stage of the host of DFS44G3 / DFS44G3C ([48511, 48701) of the runtime, with the marker
   test of `verifyMarker` at 48473). The host makes one call: the hint section of the signature behind a
   selector word (`kHint44`, 116 bytes, at 3136) to `forward44` = the contract itself, whose dispatcher sends
   a 116-byte input with selector 0xface6501 to the hint parser at 18313. The response is not decoded here:
   the host copies the 2,304 bytes of z to 10912 and c̃ (behind its length word) to 3296; the tail decodes.

   The result of the call is a hypothesis, `HintCall`, of the shape of L5f's `call_hint` conclusion. The
   parser is byte-identical to the hint path of the DFQ44X2 kernel that L5e proves (`dfq44x2_hints_noble`,
   DFQ44X2 runtime offset 12531) except for its 25 PUSH2 label operands, moved by +5782; L5e's proof is
   pc-specific and is not ported here (see REPORT.md). -/
import L16d.Entry
import L5f.H44Decode

set_option autoImplicit false

namespace L16d.H
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Q
open MLDSA.KS.Host (FAILW rm_of_getD getD_range_map wordBytes_length fail_ret marker)
open MLDSA.KS.Dec (bt)
open MLDSA.KS.H44 (kHint44 kHint44_len)
open MLDSA.KS.L5e (idxOf44 cntOf44)

/-- The call of the hint parser on the hint section at calldata offset `sg`: on a noble hint section it
    returns the 128 bytes of the four hint words, otherwise the 32-byte word 1. -/
structure HintCall (E : Env3) (fw : Nat) (sg : Nat) : Prop where
  ok : ∀ h, hintsNoble .l44 (idxOf44 (cdOfL (kHint44 E.toEnv.cd sg))) (cntOf44 (cdOfL (kHint44 E.toEnv.cd sg))) = some h →
      ∃ B, E.toEnv.call fw (kHint44 E.toEnv.cd sg) = some B ∧ B.length = 128 ∧ (∀ v ∈ B, v < 256) ∧
        ∀ r, r < 4 → ∀ k, (wordN 32 (fun x => B.getD x 0) (32 * r)).testBit k = (h[r]?.getD (fun _ => false)) k
  bad : hintsNoble .l44 (idxOf44 (cdOfL (kHint44 E.toEnv.cd sg))) (cntOf44 (cdOfL (kHint44 E.toEnv.cd sg))) = none →
      E.toEnv.call fw (kHint44 E.toEnv.cd sg) = some (wordBytes 1)

abbrev cdc (E : Env3) (n off : Nat) : List Nat := (List.range n).map fun i => (E.toEnv.cd (off + i)).toNat

/-- The memory at the call: the hint section behind the selector word, at 3136. -/
abbrev dh (E : Env3) (sg : Nat) (mem : Nat → Nat) : Nat → Nat :=
  mstore (writeMem mem 0xc40 (cdc E 116 (wadd sg 0x900))) 0xc40
    0xface650100000000000000000000000000000000000000000000000000000000

/-- The memory after the hint stage: the hint words at 3136, z at 10912, c̃ at 3296 behind its length. -/
abbrev dd (E : Env3) (sg : Nat) (mem : Nat → Nat) (o : List Nat) : Nat → Nat :=
  mstore (writeMem (mstore (writeMem (writeMem (dh E sg mem) 0xc40 (o.take 128)) 0x2aa0 (cdc E 0x900 (wadd sg 32)))
    64 0x5da0) 0xce0 (cdc E 32 sg)) 0xcc0 32

theorem inH (E : Env3) (sg : Nat) (hsg : sg < 2^64) (mem : Nat → Nat) :
    readMem (dh E sg mem) 0xc40 116 = kHint44 E.toEnv.cd sg := by
  apply rm_of_getD _ _ _ _ (kHint44_len _ _)
  intro i hi
  unfold kHint44
  rw [getD_range_map 116 _ i hi]
  simp only [dh, cdc]
  by_cases h : i < 32
  · rw [if_pos h]; memr
  · rw [if_neg h, Rec.wadd_small sg 0x900 (by omega)]; memr

/-- The stack at the hint stage (after `entry_setup`). -/
abbrev dstk (sg fw helper impl : Nat) (S : List Nat) : List Nat :=
  sg :: fw :: 0xbe3d :: sg :: helper :: 766 :: 0xfdb52ce7 :: 0x24ad318 :: impl :: S

/-- A rejected hint section: the failure word. -/
theorem decode_reject (E : Env3) (impl helper fw ksz kof : Nat) (C : HCode E impl helper fw ksz kof) (sg : Nat)
    (hsg : sg < 2^64) (HC : HintCall E fw sg) (S : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat)
    (hn : hintsNoble .l44 (idxOf44 (cdOfL (kHint44 E.toEnv.cd sg))) (cntOf44 (cdOfL (kHint44 E.toEnv.cd sg))) = none) :
    RunEnd E ⟨48511, dstk sg fw helper impl S, mem, rds⟩ buf (.ret (wordBytes FAILW)) := by
  have r := pReject E impl helper fw ksz kof C sg fw sg helper 0x24ad318 impl S mem rds buf (wordBytes 1)
    (by show E.toEnv.call fw (readMem (dh E sg mem) 0xc40 116) = _; rw [inH E sg hsg mem]; exact HC.bad hn)
    (by decide) (by decide) (by decide) (marker _)
  rw [fail_ret] at r
  exact r

/-- An accepted hint section: the run reaches 48701 with the hint words, z and c̃ in place. -/
theorem decode_accept (E : Env3) (impl helper fw ksz kof : Nat) (C : HCode E impl helper fw ksz kof) (sg : Nat)
    (hsg : sg < 2^64) (HC : HintCall E fw sg) (S : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat)
    (hr : Rows)
    (hn : hintsNoble .l44 (idxOf44 (cdOfL (kHint44 E.toEnv.cd sg))) (cntOf44 (cdOfL (kHint44 E.toEnv.cd sg))) = some hr) :
    ∃ B, B.length = 128 ∧ (∀ v ∈ B, v < 256) ∧
      (∀ r, r < 4 → ∀ k, (wordN 32 (fun x => B.getD x 0) (32 * r)).testBit k = (hr[r]?.getD (fun _ => false)) k) ∧
      Run E ⟨48511, dstk sg fw helper impl S, mem, rds⟩ buf
        ⟨48701, 0x2cc0 :: sg :: helper :: 766 :: 0xfdb52ce7 :: 0x24ad318 :: impl :: S, dd E sg mem B, 128⟩ B := by
  obtain ⟨B, cB, lB, bB, hB⟩ := HC.ok hr hn
  refine ⟨B, lB, bB, hB, ?_⟩
  have r := pDecode E impl helper fw ksz kof C sg fw sg helper 0x24ad318 impl S mem rds buf B
    (by show E.toEnv.call fw (readMem (dh E sg mem) 0xc40 116) = _; rw [inH E sg hsg mem]; exact cB)
    (by rw [lB]; decide)
  rw [lB] at r
  exact r

end L16d.H
