/- SPDX-License-Identifier: MIT
   The decode stage of the host of DFQ44G3 (bytes [58284, 58635) of the runtime with the marker test at
   [58246, 58284)): the five calls of the forward kernel (port of L5f/H44Decode.lean with the G3 memory map,
   0x40 lower, and L18b/Decode.lean's interface to the forward kernel).

   The host copies the hint section of the signature (its last 84 bytes, from byte 2336) behind a selector
   word and calls the kernel on these 116 bytes (`kHint44`), then copies the first 2,336 bytes of the
   signature to 7712 and calls the kernel on each of the four polynomials of the response behind the four
   selector bytes (`kPoly44`, 582 bytes). A call returns 128 or 2,048 bytes, or the 32-byte word 1 when the
   kernel rejects its input.

   The forward kernel of DFQ44G3 (runtime [37345, 50156), lot L19e) enters as the hypothesis
   `FwdSpec44G KC` (L19e/Calls.lean; `L19e.fwdSpec44G3` proves it for `KC44`).

   decode_reject: when the hint section or one polynomial is rejected, the frame returns the failure word.
   decode_accept: otherwise the stage reaches 58635 with the four mask words at 3136, the four forward
   blocks at 3264 + 2048 j, the 32 bytes of c̃ at 11488 behind their length word at 11456, and the rest of
   the memory unchanged outside [64, 96) and [3136, 11520). -/
import L20b.Entry
import L19e.Calls
import L5f.H44Decode

set_option autoImplicit false
set_option relaxedAutoImplicit false

namespace L20b
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Q MLDSA.KS.Fwd
open MLDSA.KS.Host (FAILW rm_of_getD getD_range_map map_lt cdc_lt take_lt wordBytes_length wordBytes_getD rm_mstore
  wordAt_wb bt_idx cd_idx sel_bytes cdOfL_out fail_ret marker)
open MLDSA.KS.Dec (bt selector)
open MLDSA.KS.L5e (ZRange44 zcoef44 idxOf44 cntOf44)
open MLDSA.KS.H44 (SELW kHint44 kPoly44 kHint44_len kPoly44_len kHint44_lt kPoly44_lt kHint44_sel kPoly44_sel)
open L19e (FwdSpec44G)

/-- The marker word of the embedded helper (L16d/L4e): a call of the contract by itself whose calldata starts
    with this word runs the SHAKE256 route of the embedded helper on the rest. -/
abbrev MARK : Nat := L16d.H.MARK

/-- A read that starts at a stored word: the word, then the bytes after it. -/
theorem rm_mark (M : Nat → Nat) (a v n : Nat) :
    readMem (mstore M a v) a (32 + n) = wordBytes v ++ readMem M (a + 32) n := by
  rw [Wire.readMem_add, rm_mstore]
  congr 1
  unfold readMem
  apply List.map_congr_left
  intro i _
  exact Rec.mstore_out _ _ _ _ (Or.inr (by omega))

/-- The calls of the contract by itself with the selector of the forward kernel. `callee K` is the frame of a
    call with calldata K: its code satisfies `KC`, and a call of `fw` returns the bytes that a run of this frame
    returns (the Evm3 clause of L3c's `CallModelG.self`). -/
structure SelfCall44G (E : Env3) (fw : Nat) (KC : Env3 → Prop) (callee : List Nat → Env3) : Prop where
  cd : ∀ K, (callee K).toEnv.cd = cdOfL K
  size : ∀ K, (callee K).cdsize = K.length
  code : ∀ K, KC (callee K)
  ret : ∀ K B m', Reach3 (callee K) (.run ⟨0, [], fun _ => 0, 0⟩, 0) (.ret B, m') →
    E.toEnv.call fw K = some B ∧ ∀ v ∈ B, v < 256

/-- The call of the kernel on the hint section. -/
theorem call_hint44 (KC : Env3 → Prop) (FS : FwdSpec44G KC) (E : Env3) (fw : Nat) (callee : List Nat → Env3)
    (SC : SelfCall44G E fw KC callee) (sg : Nat) :
    (∀ h, hintsNoble .l44 (idxOf44 (cdOfL (kHint44 E.toEnv.cd sg))) (cntOf44 (cdOfL (kHint44 E.toEnv.cd sg))) = some h →
      ∃ B, E.toEnv.call fw (kHint44 E.toEnv.cd sg) = some B ∧ B.length = 128 ∧ (∀ v ∈ B, v < 256) ∧
        ∀ r, r < 4 → ∀ k, (wordN 32 (fun x => B.getD x 0) (32 * r)).testBit k = (h[r]?.getD (fun _ => false)) k) ∧
    (hintsNoble .l44 (idxOf44 (cdOfL (kHint44 E.toEnv.cd sg))) (cntOf44 (cdOfL (kHint44 E.toEnv.cd sg))) = none →
      E.toEnv.call fw (kHint44 E.toEnv.cd sg) = some (wordBytes 1)) := by
  have K := SC.code (kHint44 E.toEnv.cd sg)
  obtain ⟨r1, r2⟩ := FS.hint (callee (kHint44 E.toEnv.cd sg)) K
    (by rw [SC.cd]; exact kHint44_sel _ _) (by rw [SC.size]; exact kHint44_len _ _) (fun _ => 0) 0
  rw [SC.cd] at r1 r2
  constructor
  · intro h hh
    obtain ⟨B, ⟨m', hB⟩, hl, hbits⟩ := r1 h hh
    obtain ⟨c, hb⟩ := SC.ret _ B m' hB
    exact ⟨B, c, hl, hb, hbits⟩
  · intro hn
    obtain ⟨m', hB⟩ := r2 hn
    exact (SC.ret _ _ m' hB).1

/-- The call of the kernel on polynomial j of the response. -/
theorem call_poly44 (KC : Env3 → Prop) (FS : FwdSpec44G KC) (E : Env3) (fw : Nat) (callee : List Nat → Env3)
    (SC : SelfCall44G E fw KC callee) (sg j : Nat) :
    (ZRange44 (cdOfL (kPoly44 E.toEnv.cd sg j)) →
      ∃ B, E.toEnv.call fw (kPoly44 E.toEnv.cd sg j) = some B ∧ BlockOK (zcoef44 (cdOfL (kPoly44 E.toEnv.cd sg j))) B ∧
        ∀ v ∈ B, v < 256) ∧
    (¬ ZRange44 (cdOfL (kPoly44 E.toEnv.cd sg j)) → E.toEnv.call fw (kPoly44 E.toEnv.cd sg j) = some (wordBytes 1)) := by
  have K := SC.code (kPoly44 E.toEnv.cd sg j)
  obtain ⟨r1, r2⟩ := FS.resp (callee (kPoly44 E.toEnv.cd sg j)) K
    (by rw [SC.cd]; exact kPoly44_sel _ _ _) (by rw [SC.size]; exact kPoly44_len _ _ _)
    (fun i hi => by rw [SC.cd]; exact cdOfL_out _ i (by rw [kPoly44_len]; exact hi)) (fun _ => 0) 0
  rw [SC.cd] at r1 r2
  constructor
  · intro hz
    obtain ⟨B, m', hB, hok⟩ := r1 hz
    obtain ⟨c, hb⟩ := SC.ret _ B m' hB
    exact ⟨B, c, hok, hb⟩
  · intro hz
    obtain ⟨m', hB⟩ := r2 hz
    exact (SC.ret _ _ m' hB).1

/-! The memory before each call, as the writes of the path. -/

abbrev cdc (E : Env3) (n off : Nat) : List Nat := (List.range n).map fun i => (E.toEnv.cd (off + i)).toNat

abbrev d0 (E : Env3) (sg : Nat) (mem : Nat → Nat) : Nat → Nat :=
  mstore (writeMem mem 0xc40 (cdc E 116 (wadd sg 0x900))) 0xc40
    0xface650100000000000000000000000000000000000000000000000000000000
abbrev d1 (E : Env3) (sg : Nat) (mem : Nat → Nat) (o0 : List Nat) : Nat → Nat :=
  mstore (writeMem (writeMem (d0 E sg mem) 0xc40 (o0.take 128)) 0x1e20 (cdc E 0x920 sg)) 0x1e1e 0xface6501
abbrev d2 (E : Env3) (sg : Nat) (mem : Nat → Nat) (o0 o1 : List Nat) : Nat → Nat :=
  mstore (writeMem (d1 E sg mem o0) 0xcc0 (o1.take 0x800)) 0x205e 0xface6501
abbrev d3 (E : Env3) (sg : Nat) (mem : Nat → Nat) (o0 o1 o2 : List Nat) : Nat → Nat :=
  mstore (writeMem (d2 E sg mem o0 o1) 0x14c0 (o2.take 0x800)) 0x229e 0xface6501
abbrev d4 (E : Env3) (sg : Nat) (mem : Nat → Nat) (o0 o1 o2 o3 : List Nat) : Nat → Nat :=
  mstore (writeMem (d3 E sg mem o0 o1 o2) 0x1cc0 (o3.take 0x800)) 0x24de 0xface6501
abbrev d5 (E : Env3) (sg : Nat) (mem : Nat → Nat) (o0 o1 o2 o3 o4 : List Nat) : Nat → Nat :=
  mstore (writeMem (mstore (writeMem (d4 E sg mem o0 o1 o2 o3) 0x24c0 (o4.take 0x800)) 64 0x5da0) 0x2ce0
    (cdc E 32 sg)) 0x2cc0 32

/-- Closes a read of calldata bytes or selector bytes up to the arithmetic of the index. -/
macro "idx44" : tactic => `(tactic| first | exact bt_idx _ _ _ (by omega) | exact cd_idx _ _ _ (by omega))

/-- The input of the hint call. -/
theorem in0 (E : Env3) (sg : Nat) (hsg : sg < 2^64) (mem : Nat → Nat) :
    readMem (d0 E sg mem) 0xc40 116 = kHint44 E.toEnv.cd sg := by
  apply rm_of_getD _ _ _ _ (kHint44_len _ _)
  intro i hi
  unfold kHint44
  rw [getD_range_map 116 _ i hi]
  simp only [d0, cdc]
  by_cases h : i < 32
  · rw [if_pos h]; memr
  · rw [if_neg h, Rec.wadd_small sg 0x900 (by omega)]; memr

theorem in1 (E : Env3) (sg : Nat) (mem : Nat → Nat) (o0 : List Nat) :
    readMem (d1 E sg mem o0) 0x1e3a 582 = kPoly44 E.toEnv.cd sg 0 := by
  apply rm_of_getD _ _ _ _ (kPoly44_len _ _ _)
  intro i hi
  unfold kPoly44
  rw [getD_range_map 582 _ i hi]
  simp only [d1, cdc]
  by_cases h : i < 4
  · rw [if_pos h]; memr; idx44
  · rw [if_neg h]; memr; idx44

theorem in2 (E : Env3) (sg : Nat) (mem : Nat → Nat) (o0 o1 : List Nat) :
    readMem (d2 E sg mem o0 o1) 0x207a 582 = kPoly44 E.toEnv.cd sg 1 := by
  apply rm_of_getD _ _ _ _ (kPoly44_len _ _ _)
  intro i hi
  unfold kPoly44
  rw [getD_range_map 582 _ i hi]
  simp only [d2, d1, cdc]
  by_cases h : i < 4
  · rw [if_pos h]; memr; idx44
  · rw [if_neg h]; memr; idx44

theorem in3 (E : Env3) (sg : Nat) (mem : Nat → Nat) (o0 o1 o2 : List Nat) :
    readMem (d3 E sg mem o0 o1 o2) 0x22ba 582 = kPoly44 E.toEnv.cd sg 2 := by
  apply rm_of_getD _ _ _ _ (kPoly44_len _ _ _)
  intro i hi
  unfold kPoly44
  rw [getD_range_map 582 _ i hi]
  simp only [d3, d2, d1, cdc]
  by_cases h : i < 4
  · rw [if_pos h]; memr; idx44
  · rw [if_neg h]; memr; idx44

theorem in4 (E : Env3) (sg : Nat) (mem : Nat → Nat) (o0 o1 o2 o3 : List Nat) :
    readMem (d4 E sg mem o0 o1 o2 o3) 0x24fa 582 = kPoly44 E.toEnv.cd sg 3 := by
  apply rm_of_getD _ _ _ _ (kPoly44_len _ _ _)
  intro i hi
  unfold kPoly44
  rw [getD_range_map 582 _ i hi]
  simp only [d4, d3, d2, d1, cdc]
  by_cases h : i < 4
  · rw [if_pos h]; memr; idx44
  · rw [if_neg h]; memr; idx44

/-! The paths, on the inputs and outputs of the calls. -/

/-- The stack at the decode stage. -/
abbrev dstk (sg fw y2 y3 y4 y5 : Nat) (S : List Nat) : List Nat :=
  sg :: fw :: 0xe50b :: y2 :: y3 :: y4 :: 766 :: 0xfdb52ce7 :: y5 :: S

theorem rej0 (E : Env3) (impl helper fw T : Nat) (C : HostCode44G E impl helper fw T) (sg : Nat) (hsg : sg < 2^64)
    (y2 y3 y4 y5 : Nat) (S : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat)
    (cr : E.toEnv.call fw (kHint44 E.toEnv.cd sg) = some (wordBytes 1)) :
    RunEnd E ⟨58284, dstk sg fw y2 y3 y4 y5 S, mem, rds⟩ buf (.ret (wordBytes FAILW)) := by
  have r := pReject0 E impl helper fw T C sg fw y2 y3 y4 y5 S mem rds buf (wordBytes 1)
    (by show E.toEnv.call fw (readMem (d0 E sg mem) 0xc40 116) = _; rw [in0 E sg hsg mem]; exact cr) (by decide)
    (by decide) (by decide) (marker _)
  rw [fail_ret] at r
  exact r

theorem rej1 (E : Env3) (impl helper fw T : Nat) (C : HostCode44G E impl helper fw T) (sg : Nat) (hsg : sg < 2^64)
    (y2 y3 y4 y5 : Nat) (S : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat) (B0 : List Nat)
    (c0 : E.toEnv.call fw (kHint44 E.toEnv.cd sg) = some B0) (l0 : B0.length = 128)
    (cr : E.toEnv.call fw (kPoly44 E.toEnv.cd sg 0) = some (wordBytes 1)) :
    RunEnd E ⟨58284, dstk sg fw y2 y3 y4 y5 S, mem, rds⟩ buf (.ret (wordBytes FAILW)) := by
  have r := pReject1 E impl helper fw T C sg fw y2 y3 y4 y5 S mem rds buf B0 (wordBytes 1)
    (by show E.toEnv.call fw (readMem (d0 E sg mem) 0xc40 116) = _; rw [in0 E sg hsg mem]; exact c0) (by rw [l0]; decide)
    (by show E.toEnv.call fw (readMem (d1 E sg mem B0) 0x1e3a 582) = _; rw [in1 E sg mem B0]; exact cr) (by decide)
    (by decide) (by decide) (marker _)
  rw [fail_ret] at r
  exact r

theorem rej2 (E : Env3) (impl helper fw T : Nat) (C : HostCode44G E impl helper fw T) (sg : Nat) (hsg : sg < 2^64)
    (y2 y3 y4 y5 : Nat) (S : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat) (B0 B1 : List Nat)
    (c0 : E.toEnv.call fw (kHint44 E.toEnv.cd sg) = some B0) (l0 : B0.length = 128)
    (c1 : E.toEnv.call fw (kPoly44 E.toEnv.cd sg 0) = some B1) (l1 : B1.length = 2048)
    (cr : E.toEnv.call fw (kPoly44 E.toEnv.cd sg 1) = some (wordBytes 1)) :
    RunEnd E ⟨58284, dstk sg fw y2 y3 y4 y5 S, mem, rds⟩ buf (.ret (wordBytes FAILW)) := by
  have r := pReject2 E impl helper fw T C sg fw y2 y3 y4 y5 S mem rds buf B0 B1 (wordBytes 1)
    (by show E.toEnv.call fw (readMem (d0 E sg mem) 0xc40 116) = _; rw [in0 E sg hsg mem]; exact c0) (by rw [l0]; decide)
    (by show E.toEnv.call fw (readMem (d1 E sg mem B0) 0x1e3a 582) = _; rw [in1 E sg mem B0]; exact c1) (by rw [l1]; decide)
    (by show E.toEnv.call fw (readMem (d2 E sg mem B0 B1) 0x207a 582) = _; rw [in2 E sg mem B0 B1]; exact cr)
    (by decide) (by decide) (by decide) (marker _)
  rw [fail_ret] at r
  exact r

theorem rej3 (E : Env3) (impl helper fw T : Nat) (C : HostCode44G E impl helper fw T) (sg : Nat) (hsg : sg < 2^64)
    (y2 y3 y4 y5 : Nat) (S : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat) (B0 B1 B2 : List Nat)
    (c0 : E.toEnv.call fw (kHint44 E.toEnv.cd sg) = some B0) (l0 : B0.length = 128)
    (c1 : E.toEnv.call fw (kPoly44 E.toEnv.cd sg 0) = some B1) (l1 : B1.length = 2048)
    (c2 : E.toEnv.call fw (kPoly44 E.toEnv.cd sg 1) = some B2) (l2 : B2.length = 2048)
    (cr : E.toEnv.call fw (kPoly44 E.toEnv.cd sg 2) = some (wordBytes 1)) :
    RunEnd E ⟨58284, dstk sg fw y2 y3 y4 y5 S, mem, rds⟩ buf (.ret (wordBytes FAILW)) := by
  have r := pReject3 E impl helper fw T C sg fw y2 y3 y4 y5 S mem rds buf B0 B1 B2 (wordBytes 1)
    (by show E.toEnv.call fw (readMem (d0 E sg mem) 0xc40 116) = _; rw [in0 E sg hsg mem]; exact c0) (by rw [l0]; decide)
    (by show E.toEnv.call fw (readMem (d1 E sg mem B0) 0x1e3a 582) = _; rw [in1 E sg mem B0]; exact c1) (by rw [l1]; decide)
    (by show E.toEnv.call fw (readMem (d2 E sg mem B0 B1) 0x207a 582) = _; rw [in2 E sg mem B0 B1]; exact c2) (by rw [l2]; decide)
    (by show E.toEnv.call fw (readMem (d3 E sg mem B0 B1 B2) 0x22ba 582) = _; rw [in3 E sg mem B0 B1 B2]; exact cr)
    (by decide) (by decide) (by decide) (marker _)
  rw [fail_ret] at r
  exact r

theorem rej4 (E : Env3) (impl helper fw T : Nat) (C : HostCode44G E impl helper fw T) (sg : Nat) (hsg : sg < 2^64)
    (y2 y3 y4 y5 : Nat) (S : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat) (B0 B1 B2 B3 : List Nat)
    (c0 : E.toEnv.call fw (kHint44 E.toEnv.cd sg) = some B0) (l0 : B0.length = 128)
    (c1 : E.toEnv.call fw (kPoly44 E.toEnv.cd sg 0) = some B1) (l1 : B1.length = 2048)
    (c2 : E.toEnv.call fw (kPoly44 E.toEnv.cd sg 1) = some B2) (l2 : B2.length = 2048)
    (c3 : E.toEnv.call fw (kPoly44 E.toEnv.cd sg 2) = some B3) (l3 : B3.length = 2048)
    (cr : E.toEnv.call fw (kPoly44 E.toEnv.cd sg 3) = some (wordBytes 1)) :
    RunEnd E ⟨58284, dstk sg fw y2 y3 y4 y5 S, mem, rds⟩ buf (.ret (wordBytes FAILW)) := by
  have r := pReject4 E impl helper fw T C sg fw y2 y3 y4 y5 S mem rds buf B0 B1 B2 B3 (wordBytes 1)
    (by show E.toEnv.call fw (readMem (d0 E sg mem) 0xc40 116) = _; rw [in0 E sg hsg mem]; exact c0) (by rw [l0]; decide)
    (by show E.toEnv.call fw (readMem (d1 E sg mem B0) 0x1e3a 582) = _; rw [in1 E sg mem B0]; exact c1) (by rw [l1]; decide)
    (by show E.toEnv.call fw (readMem (d2 E sg mem B0 B1) 0x207a 582) = _; rw [in2 E sg mem B0 B1]; exact c2) (by rw [l2]; decide)
    (by show E.toEnv.call fw (readMem (d3 E sg mem B0 B1 B2) 0x22ba 582) = _; rw [in3 E sg mem B0 B1 B2]; exact c3) (by rw [l3]; decide)
    (by show E.toEnv.call fw (readMem (d4 E sg mem B0 B1 B2 B3) 0x24fa 582) = _; rw [in4 E sg mem B0 B1 B2 B3]; exact cr)
    (by decide) (by decide) (by decide) (marker _)
  rw [fail_ret] at r
  exact r

/-- The five calls accepted: the path to 58635. -/
theorem decode_path (E : Env3) (impl helper fw T : Nat) (C : HostCode44G E impl helper fw T) (sg : Nat) (hsg : sg < 2^64)
    (y2 y3 y4 y5 : Nat) (S : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat) (B0 B1 B2 B3 B4 : List Nat)
    (c0 : E.toEnv.call fw (kHint44 E.toEnv.cd sg) = some B0) (l0 : B0.length = 128)
    (c1 : E.toEnv.call fw (kPoly44 E.toEnv.cd sg 0) = some B1) (l1 : B1.length = 2048)
    (c2 : E.toEnv.call fw (kPoly44 E.toEnv.cd sg 1) = some B2) (l2 : B2.length = 2048)
    (c3 : E.toEnv.call fw (kPoly44 E.toEnv.cd sg 2) = some B3) (l3 : B3.length = 2048)
    (c4 : E.toEnv.call fw (kPoly44 E.toEnv.cd sg 3) = some B4) (l4 : B4.length = 2048) :
    Run E ⟨58284, dstk sg fw y2 y3 y4 y5 S, mem, rds⟩ buf
      ⟨58635, 0x2cc0 :: y2 :: y3 :: y4 :: 766 :: 0xfdb52ce7 :: y5 :: S, d5 E sg mem B0 B1 B2 B3 B4, 2048⟩ B4 := by
  have r := pDecode E impl helper fw T C sg fw y2 y3 y4 y5 S mem rds buf B0 B1 B2 B3 B4
    (by show E.toEnv.call fw (readMem (d0 E sg mem) 0xc40 116) = _; rw [in0 E sg hsg mem]; exact c0) (by rw [l0]; decide)
    (by show E.toEnv.call fw (readMem (d1 E sg mem B0) 0x1e3a 582) = _; rw [in1 E sg mem B0]; exact c1) (by rw [l1]; decide)
    (by show E.toEnv.call fw (readMem (d2 E sg mem B0 B1) 0x207a 582) = _; rw [in2 E sg mem B0 B1]; exact c2) (by rw [l2]; decide)
    (by show E.toEnv.call fw (readMem (d3 E sg mem B0 B1 B2) 0x22ba 582) = _; rw [in3 E sg mem B0 B1 B2]; exact c3) (by rw [l3]; decide)
    (by show E.toEnv.call fw (readMem (d4 E sg mem B0 B1 B2 B3) 0x24fa 582) = _; rw [in4 E sg mem B0 B1 B2 B3]; exact c4) (by rw [l4]; decide)
  rw [l4] at r
  exact r

/-! The memory after the five calls. -/

attribute [local irreducible] mstore writeMem readMem

theorem d5_lt (E : Env3) (sg : Nat) (mem : Nat → Nat) (hmem : ∀ a, mem a < 256) (B0 B1 B2 B3 B4 : List Nat)
    (b0 : ∀ v ∈ B0, v < 256) (b1 : ∀ v ∈ B1, v < 256) (b2 : ∀ v ∈ B2, v < 256) (b3 : ∀ v ∈ B3, v < 256)
    (b4 : ∀ v ∈ B4, v < 256) : ∀ a, d5 E sg mem B0 B1 B2 B3 B4 a < 256 := by
  simp only [d5, d4, d3, d2, d1, d0, cdc]
  repeat (first
    | exact hmem
    | apply Rec.mstore_lt
    | apply Rec.wm_lt
    | apply cdc_lt
    | (apply take_lt; assumption))

/-- The free pointer after the decode stage: the decode reserves its arena up to 0x5da0. -/
theorem d5_fp (E : Env3) (sg : Nat) (mem : Nat → Nat) (B0 B1 B2 B3 B4 : List Nat) :
    wordAt (d5 E sg mem B0 B1 B2 B3 B4) 64 = 0x5da0 := by
  apply Rec.wordAt_bytes _ _ _ (by decide)
  intro j hj
  simp only [d5]
  memr

/-- The length word of c̃, 32, is at 11456. -/
theorem d5_len (E : Env3) (sg : Nat) (mem : Nat → Nat) (B0 B1 B2 B3 B4 : List Nat) :
    wordAt (d5 E sg mem B0 B1 B2 B3 B4) 11456 = 32 :=
  Rec.wordAt_mstore _ _ _ (by decide)

/-- The mask words, the four blocks and c̃ in the memory after the five calls, and the memory that
    the stage leaves unchanged. -/
theorem d5_read (E : Env3) (sg : Nat) (mem : Nat → Nat) (B0 B1 B2 B3 B4 : List Nat) (l0 : B0.length = 128)
    (l1 : B1.length = 2048) (l2 : B2.length = 2048) (l3 : B3.length = 2048) (l4 : B4.length = 2048) :
    (∀ i, i < 128 → d5 E sg mem B0 B1 B2 B3 B4 (3136 + i) = B0.getD i 0) ∧
    readMem (d5 E sg mem B0 B1 B2 B3 B4) 3264 2048 = B1 ∧
    readMem (d5 E sg mem B0 B1 B2 B3 B4) 5312 2048 = B2 ∧
    readMem (d5 E sg mem B0 B1 B2 B3 B4) 7360 2048 = B3 ∧
    readMem (d5 E sg mem B0 B1 B2 B3 B4) 9408 2048 = B4 ∧
    (∀ i, i < 32 → d5 E sg mem B0 B1 B2 B3 B4 (11488 + i) = (E.toEnv.cd (sg + i)).toNat) ∧
    ∀ a, (a < 64 ∨ 96 ≤ a) → (a < 3136 ∨ 11520 ≤ a) → d5 E sg mem B0 B1 B2 B3 B4 a = mem a := by
  refine ⟨?_, rm_of_getD _ _ _ _ l1 ?_, rm_of_getD _ _ _ _ l2 ?_, rm_of_getD _ _ _ _ l3 ?_, rm_of_getD _ _ _ _ l4 ?_,
    ?_, ?_⟩
  all_goals intro i hi
  all_goals simp only [d5, d4, d3, d2, d1, d0, cdc]
  · memr
  · memr
  · memr
  · memr
  · memr
  · memr
  · intro h2; memr

/-- A rejected hint section or a rejected polynomial: the frame returns the failure word. -/
theorem decode_reject (E : Env3) (impl helper fw T : Nat) (C : HostCode44G E impl helper fw T)
    (KC : Env3 → Prop) (FS : FwdSpec44G KC) (callee : List Nat → Env3) (SC : SelfCall44G E fw KC callee) (sg : Nat) (hsg : sg < 2^64) (y2 y3 y4 y5 : Nat)
    (S : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat)
    (h : hintsNoble .l44 (idxOf44 (cdOfL (kHint44 E.toEnv.cd sg))) (cntOf44 (cdOfL (kHint44 E.toEnv.cd sg))) = none ∨
      ∃ j, j < 4 ∧ ¬ ZRange44 (cdOfL (kPoly44 E.toEnv.cd sg j))) :
    RunEnd E ⟨58284, dstk sg fw y2 y3 y4 y5 S, mem, rds⟩ buf (.ret (wordBytes FAILW)) := by
  obtain ⟨hh1, hh2⟩ := call_hint44 KC FS E fw callee SC sg
  have P := fun j => call_poly44 KC FS E fw callee SC sg j
  cases hn : hintsNoble .l44 (idxOf44 (cdOfL (kHint44 E.toEnv.cd sg))) (cntOf44 (cdOfL (kHint44 E.toEnv.cd sg))) with
  | none => exact rej0 E impl helper fw T C sg hsg y2 y3 y4 y5 S mem rds buf (hh2 hn)
  | some hr =>
    obtain ⟨B0, c0, l0, -, -⟩ := hh1 hr hn
    by_cases z0 : ZRange44 (cdOfL (kPoly44 E.toEnv.cd sg 0))
    · obtain ⟨B1, c1, ok1, -⟩ := (P 0).1 z0
      by_cases z1 : ZRange44 (cdOfL (kPoly44 E.toEnv.cd sg 1))
      · obtain ⟨B2, c2, ok2, -⟩ := (P 1).1 z1
        by_cases z2 : ZRange44 (cdOfL (kPoly44 E.toEnv.cd sg 2))
        · obtain ⟨B3, c3, ok3, -⟩ := (P 2).1 z2
          by_cases z3 : ZRange44 (cdOfL (kPoly44 E.toEnv.cd sg 3))
          · exfalso
            rcases h with h | ⟨j, hj, hz⟩
            · rw [hn] at h; cases h
            · have : j = 0 ∨ j = 1 ∨ j = 2 ∨ j = 3 := by omega
              rcases this with rfl | rfl | rfl | rfl
              · exact hz z0
              · exact hz z1
              · exact hz z2
              · exact hz z3
          · exact rej4 E impl helper fw T C sg hsg y2 y3 y4 y5 S mem rds buf B0 B1 B2 B3 c0 l0 c1 ok1.1 c2 ok2.1
              c3 ok3.1 ((P 3).2 z3)
        · exact rej3 E impl helper fw T C sg hsg y2 y3 y4 y5 S mem rds buf B0 B1 B2 c0 l0 c1 ok1.1 c2 ok2.1
            ((P 2).2 z2)
      · exact rej2 E impl helper fw T C sg hsg y2 y3 y4 y5 S mem rds buf B0 B1 c0 l0 c1 ok1.1 ((P 1).2 z1)
    · exact rej1 E impl helper fw T C sg hsg y2 y3 y4 y5 S mem rds buf B0 c0 l0 ((P 0).2 z0)

/-- The hint section and the four polynomials accepted: the stage reaches 58635 with the mask words,
    the forward blocks and c̃ in place. -/
theorem decode_accept (E : Env3) (impl helper fw T : Nat) (C : HostCode44G E impl helper fw T)
    (KC : Env3 → Prop) (FS : FwdSpec44G KC) (callee : List Nat → Env3) (SC : SelfCall44G E fw KC callee) (sg : Nat) (hsg : sg < 2^64) (y2 y3 y4 y5 : Nat)
    (S : List Nat) (mem : Nat → Nat) (hmem : ∀ a, mem a < 256) (rds : Nat) (buf : List Nat) (hr : Rows)
    (hn : hintsNoble .l44 (idxOf44 (cdOfL (kHint44 E.toEnv.cd sg))) (cntOf44 (cdOfL (kHint44 E.toEnv.cd sg))) = some hr)
    (hz : ∀ j, j < 4 → ZRange44 (cdOfL (kPoly44 E.toEnv.cd sg j))) :
    ∃ M o, Run E ⟨58284, dstk sg fw y2 y3 y4 y5 S, mem, rds⟩ buf
        ⟨58635, 0x2cc0 :: y2 :: y3 :: y4 :: 766 :: 0xfdb52ce7 :: y5 :: S, M, 2048⟩ o ∧
      (∀ a, M a < 256) ∧
      (∀ r, r < 4 → ∀ k, (wordAt M (3136 + 32 * r)).testBit k = (hr[r]?.getD (fun _ => false)) k) ∧
      (∀ j, j < 4 → BlockOK (zcoef44 (cdOfL (kPoly44 E.toEnv.cd sg j))) (readMem M (3264 + 2048 * j) 2048)) ∧
      (∀ i, i < 32 → M (11488 + i) = (E.toEnv.cd (sg + i)).toNat) ∧
      (∀ a, (a < 64 ∨ 96 ≤ a) → (a < 3136 ∨ 11520 ≤ a) → M a = mem a) ∧ wordAt M 64 = 0x5da0 ∧
      wordAt M 11456 = 32 := by
  obtain ⟨B0, c0, l0, b0, hbits⟩ := (call_hint44 KC FS E fw callee SC sg).1 hr hn
  obtain ⟨B1, c1, ok1, b1⟩ := (call_poly44 KC FS E fw callee SC sg 0).1 (hz 0 (by omega))
  obtain ⟨B2, c2, ok2, b2⟩ := (call_poly44 KC FS E fw callee SC sg 1).1 (hz 1 (by omega))
  obtain ⟨B3, c3, ok3, b3⟩ := (call_poly44 KC FS E fw callee SC sg 2).1 (hz 2 (by omega))
  obtain ⟨B4, c4, ok4, b4⟩ := (call_poly44 KC FS E fw callee SC sg 3).1 (hz 3 (by omega))
  obtain ⟨m0, r1, r2, r3, r4, mc, fr⟩ := d5_read E sg mem B0 B1 B2 B3 B4 l0 ok1.1 ok2.1 ok3.1 ok4.1
  refine ⟨d5 E sg mem B0 B1 B2 B3 B4, B4,
    decode_path E impl helper fw T C sg hsg y2 y3 y4 y5 S mem rds buf B0 B1 B2 B3 B4 c0 l0 c1 ok1.1 c2 ok2.1
      c3 ok3.1 c4 ok4.1,
    d5_lt E sg mem hmem B0 B1 B2 B3 B4 b0 b1 b2 b3 b4, ?_, ?_, mc, fr, d5_fp E sg mem B0 B1 B2 B3 B4,
    d5_len E sg mem B0 B1 B2 B3 B4⟩
  · intro r hr4 k
    have e : wordAt (d5 E sg mem B0 B1 B2 B3 B4) (3136 + 32 * r) = wordN 32 (fun x => B0.getD x 0) (32 * r) := by
      rw [wordAt_eq]
      apply wordN_shift
      intro i hi
      rw [show 3136 + 32 * r + i = 3136 + (32 * r + i) by omega]
      exact m0 _ (by omega)
    rw [e]
    exact hbits r hr4 k
  · intro j hj
    have : j = 0 ∨ j = 1 ∨ j = 2 ∨ j = 3 := by omega
    rcases this with rfl | rfl | rfl | rfl
    · rw [show 3264 + 2048 * 0 = 3264 from rfl, r1]; exact ok1
    · rw [show 3264 + 2048 * 1 = 5312 from rfl, r2]; exact ok2
    · rw [show 3264 + 2048 * 2 = 7360 from rfl, r3]; exact ok3
    · rw [show 3264 + 2048 * 3 = 9408 from rfl, r4]; exact ok4

end L20b
