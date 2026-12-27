/- SPDX-License-Identifier: MIT
   The decode stage of the host of DFQ87G3 (`decode` of tail/DFQ87G3.sol, bytes [56953, 57413) of the
   runtime with the marker test at [56915, 56953)): the eight calls of the forward kernel (port of
   L5k/Decode87.lean, which ports L5f/H44Decode.lean; memory 0x60 lower).

   The host copies the hint section of the signature (its last 115 bytes, from byte 4512) to 3328, puts
   the selector word in front and calls the kernel on these 115 bytes (`kHint87`); then it copies the
   first 4,544 bytes of the signature to 12064 and calls the kernel on each of the seven polynomials of
   the response behind the four selector bytes (`kPoly87`, 644 bytes). A call returns 256 or 2,048 bytes,
   or the 32-byte word 1 when the kernel rejects its input.

   The forward kernel of DFQ87G3 (runtime [35778, 50815), lot L18a) enters as the hypothesis `FwdSpec87G KC`.

   decode_reject87: when the hint section or one polynomial is rejected, the frame returns the failure
   word 0xffffffff, left aligned.
   decode_accept87: otherwise the stage reaches 57413 with the eight mask words at 3328, the seven forward
   blocks at 3584 + 2048 j, the 64 bytes of c̃ at 17952 behind their length word at 17920, and the rest of
   the memory unchanged outside [64, 96) and [3328, 18016). -/
import L18b.Entry
import L5k.Model87
import L16d.Stage
import MLDSA.KS.Wire.Region
import MLDSA.KS.Host.Decode
import L5g.Resp87
import L5g.Draw87

set_option autoImplicit false

namespace L18b
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Q MLDSA.KS.Fwd
open MLDSA.KS.Host (FAILW rm_of_getD getD_range_map map_lt cdc_lt take_lt wordBytes_length wordBytes_getD rm_mstore
  wordAt_wb bt_idx cd_idx sel_bytes cdOfL_out fail_ret marker)
open MLDSA.KS.Dec (bt selector zcoef)
open MLDSA.KS.L5g (ZRange87)
open MLDSA.KS.H87 (idxOf87 cntOf87 SELW kHint87 kPoly87 kHint87_len kPoly87_len kHint87_lt kPoly87_lt kHint87_sel
  kPoly87_sel)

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

/-- **The forward kernel of DFQ87G3, as hypotheses** (lot L18a): for any frame satisfying the code predicate `KC`
    of the forward kernel (a frame of the deployed runtime called by the contract itself), the three statements
    of L5g/L5i at level 87 with `KernelCode87` replaced by `KC`: the hint decoder on 115 bytes (the shape of
    `MLDSA.KS.H87.Hint87Spec`), a polynomial of the response on 644 bytes (`L5g.dfq87x2_response`) and a draw
    record on 160 bytes (`L5g.dfq87x2_draw`). The calldata is zero past its end. -/
structure FwdSpec87G (KC : Env3 → Prop) : Prop where
  hint : ∀ (E : Env3), KC E → selector E.toEnv.cd = 0xface6501 → E.cdsize = 115 → (∀ i, 115 ≤ i → E.toEnv.cd i = 0) →
    ∀ (mem : Nat → Nat) (rds : Nat),
      (∀ h, hintsNoble .l87 (idxOf87 E.toEnv.cd) (cntOf87 E.toEnv.cd) = some h →
        ∃ B, (∃ m', Reach3 E (.run ⟨0, [], mem, rds⟩, 0) (.ret B, m')) ∧ B.length = 256 ∧
          ∀ r, r < 8 → ∀ k, (wordN 32 (fun x => B.getD x 0) (32 * r)).testBit k = (h[r]?.getD (fun _ => false)) k) ∧
      (hintsNoble .l87 (idxOf87 E.toEnv.cd) (cntOf87 E.toEnv.cd) = none →
        ∃ m', Reach3 E (.run ⟨0, [], mem, rds⟩, 0) (.ret (wordBytes 1), m'))
  resp : ∀ (E : Env3), KC E → selector E.toEnv.cd = 0xface6501 → E.cdsize = 644 → (∀ i, 644 ≤ i → E.toEnv.cd i = 0) →
    ∀ (mem : Nat → Nat) (rds : Nat),
      (ZRange87 E.toEnv.cd → ∃ B m', Reach3 E (.run ⟨0, [], mem, rds⟩, 0) (.ret B, m') ∧ BlockOK (zcoef E.toEnv.cd) B) ∧
      (¬ ZRange87 E.toEnv.cd → ∃ m', Reach3 E (.run ⟨0, [], mem, rds⟩, 0) (.ret (wordBytes 1), m'))
  draw : ∀ (E : Env3), KC E → selector E.toEnv.cd = 0xface6501 → E.cdsize = 160 → ∀ (js ss : Nat → Nat),
    (∀ i, i < 60 → L5g.DrawOK87 E.toEnv.cd i (js i) (ss i)) →
    ∀ (mem : Nat → Nat) (rds : Nat), (∀ a, 32 ≤ a → a < 2080 → mem a = 0) →
      ∃ B m', Reach3 E (.run ⟨0, [], mem, rds⟩, 0) (.ret B, m') ∧ BlockOK (L5g.drawC87 js ss) B

/-- The calls of the contract by itself with the selector of the forward kernel. `callee K` is the frame of a
    call with calldata K: its code satisfies `KC`, and a call of `fw` returns the bytes that a run of this frame
    returns (the Evm3 clause of L3c's `CallModelG.self`). -/
structure SelfCall87G (E : Env3) (fw : Nat) (KC : Env3 → Prop) (callee : List Nat → Env3) : Prop where
  cd : ∀ K, (callee K).toEnv.cd = cdOfL K
  size : ∀ K, (callee K).cdsize = K.length
  code : ∀ K, KC (callee K)
  ret : ∀ K B m', Reach3 (callee K) (.run ⟨0, [], fun _ => 0, 0⟩, 0) (.ret B, m') →
    E.toEnv.call fw K = some B ∧ ∀ v ∈ B, v < 256

/-- The call of the kernel on the hint section. -/
theorem call_hint87 (KC : Env3 → Prop) (FS : FwdSpec87G KC) (E : Env3) (fw : Nat) (callee : List Nat → Env3)
    (SC : SelfCall87G E fw KC callee)
    (sg : Nat) :
    (∀ h, hintsNoble .l87 (idxOf87 (cdOfL (kHint87 E.toEnv.cd sg))) (cntOf87 (cdOfL (kHint87 E.toEnv.cd sg))) = some h →
      ∃ B, E.toEnv.call fw (kHint87 E.toEnv.cd sg) = some B ∧ B.length = 256 ∧ (∀ v ∈ B, v < 256) ∧
        ∀ r, r < 8 → ∀ k, (wordN 32 (fun x => B.getD x 0) (32 * r)).testBit k = (h[r]?.getD (fun _ => false)) k) ∧
    (hintsNoble .l87 (idxOf87 (cdOfL (kHint87 E.toEnv.cd sg))) (cntOf87 (cdOfL (kHint87 E.toEnv.cd sg))) = none →
      E.toEnv.call fw (kHint87 E.toEnv.cd sg) = some (wordBytes 1)) := by
  have K := SC.code (kHint87 E.toEnv.cd sg)
  obtain ⟨r1, r2⟩ := FS.hint (callee (kHint87 E.toEnv.cd sg)) K
    (by rw [SC.cd]; exact kHint87_sel _ _) (by rw [SC.size]; exact kHint87_len _ _)
    (fun i hi => by rw [SC.cd]; exact cdOfL_out _ i (by rw [kHint87_len]; exact hi)) (fun _ => 0) 0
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
theorem call_poly87 (KC : Env3 → Prop) (FS : FwdSpec87G KC) (E : Env3) (fw : Nat) (callee : List Nat → Env3)
    (SC : SelfCall87G E fw KC callee) (sg j : Nat) :
    (ZRange87 (cdOfL (kPoly87 E.toEnv.cd sg j)) →
      ∃ B, E.toEnv.call fw (kPoly87 E.toEnv.cd sg j) = some B ∧ BlockOK (zcoef (cdOfL (kPoly87 E.toEnv.cd sg j))) B ∧
        ∀ v ∈ B, v < 256) ∧
    (¬ ZRange87 (cdOfL (kPoly87 E.toEnv.cd sg j)) → E.toEnv.call fw (kPoly87 E.toEnv.cd sg j) = some (wordBytes 1)) := by
  have K := SC.code (kPoly87 E.toEnv.cd sg j)
  obtain ⟨r1, r2⟩ := FS.resp (callee (kPoly87 E.toEnv.cd sg j)) K
    (by rw [SC.cd]; exact kPoly87_sel _ _ _) (by rw [SC.size]; exact kPoly87_len _ _ _)
    (fun i hi => by rw [SC.cd]; exact cdOfL_out _ i (by rw [kPoly87_len]; exact hi)) (fun _ => 0) 0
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
  mstore (writeMem mem 0xd00 (cdc E 115 (wadd sg 0x11a0))) 0xd00 SELW
abbrev d1 (E : Env3) (sg : Nat) (mem : Nat → Nat) (o0 : List Nat) : Nat → Nat :=
  mstore (writeMem (writeMem (d0 E sg mem) 0xd00 (o0.take 256)) 0x2f20 (cdc E 0x11c0 sg)) 0x2f40 0xface6501

abbrev d2 (E : Env3) (sg : Nat) (mem : Nat → Nat) (o0 o1 : List Nat) : Nat → Nat :=
  mstore (writeMem (d1 E sg mem o0) 0xe00 (o1.take 0x800)) 0x31c0 0xface6501
abbrev d3 (E : Env3) (sg : Nat) (mem : Nat → Nat) (o0 o1 o2 : List Nat) : Nat → Nat :=
  mstore (writeMem (d2 E sg mem o0 o1) 0x1600 (o2.take 0x800)) 0x3440 0xface6501
abbrev d4 (E : Env3) (sg : Nat) (mem : Nat → Nat) (o0 o1 o2 o3 : List Nat) : Nat → Nat :=
  mstore (writeMem (d3 E sg mem o0 o1 o2) 0x1e00 (o3.take 0x800)) 0x36c0 0xface6501
abbrev d5 (E : Env3) (sg : Nat) (mem : Nat → Nat) (o0 o1 o2 o3 o4 : List Nat) : Nat → Nat :=
  mstore (writeMem (d4 E sg mem o0 o1 o2 o3) 0x2600 (o4.take 0x800)) 0x3940 0xface6501
abbrev d6 (E : Env3) (sg : Nat) (mem : Nat → Nat) (o0 o1 o2 o3 o4 o5 : List Nat) : Nat → Nat :=
  mstore (writeMem (d5 E sg mem o0 o1 o2 o3 o4) 0x2e00 (o5.take 0x800)) 0x3bc0 0xface6501
abbrev d7 (E : Env3) (sg : Nat) (mem : Nat → Nat) (o0 o1 o2 o3 o4 o5 o6 : List Nat) : Nat → Nat :=
  mstore (writeMem (d6 E sg mem o0 o1 o2 o3 o4 o5) 0x3600 (o6.take 0x800)) 0x3e40 0xface6501
abbrev d8 (E : Env3) (sg : Nat) (mem : Nat → Nat) (o0 o1 o2 o3 o4 o5 o6 o7 : List Nat) : Nat → Nat :=
  mstore (writeMem (mstore (writeMem (d7 E sg mem o0 o1 o2 o3 o4 o5 o6) 0x3e00 (o7.take 0x800)) 64 0x8f40) 0x4620
    (cdc E 64 sg)) 0x4600 64

/-- Closes a read of calldata bytes or selector bytes up to the arithmetic of the index. -/
macro "idx87" : tactic => `(tactic| first | exact bt_idx _ _ _ (by omega) | exact cd_idx _ _ _ (by omega))

/-- The input of the hint call. -/
theorem in0 (E : Env3) (sg : Nat) (hsg : sg < 2^64) (mem : Nat → Nat) :
    readMem (d0 E sg mem) 0xd00 115 = kHint87 E.toEnv.cd sg := by
  apply rm_of_getD _ _ _ _ (kHint87_len _ _)
  intro i hi
  unfold kHint87
  rw [getD_range_map 115 _ i hi]
  simp only [d0, cdc]
  by_cases h : i < 32
  · rw [if_pos h]; memr
  · rw [if_neg h, Rec.wadd_small sg 0x11a0 (by omega)]; memr

theorem in1 (E : Env3) (sg : Nat) (mem : Nat → Nat) (o0 : List Nat) :
    readMem (d1 E sg mem o0) 0x2f5c 644 = kPoly87 E.toEnv.cd sg 0 := by
  apply rm_of_getD _ _ _ _ (kPoly87_len _ _ _)
  intro i hi
  unfold kPoly87
  rw [getD_range_map 644 _ i hi]
  simp only [d1, cdc]
  by_cases h : i < 4
  · rw [if_pos h]; memr; idx87
  · rw [if_neg h]; memr; idx87

theorem in2 (E : Env3) (sg : Nat) (mem : Nat → Nat) (o0 o1 : List Nat) :
    readMem (d2 E sg mem o0 o1) 0x31dc 644 = kPoly87 E.toEnv.cd sg 1 := by
  apply rm_of_getD _ _ _ _ (kPoly87_len _ _ _)
  intro i hi
  unfold kPoly87
  rw [getD_range_map 644 _ i hi]
  simp only [d2, d1, cdc]
  by_cases h : i < 4
  · rw [if_pos h]; memr; idx87
  · rw [if_neg h]; memr; idx87

theorem in3 (E : Env3) (sg : Nat) (mem : Nat → Nat) (o0 o1 o2 : List Nat) :
    readMem (d3 E sg mem o0 o1 o2) 0x345c 644 = kPoly87 E.toEnv.cd sg 2 := by
  apply rm_of_getD _ _ _ _ (kPoly87_len _ _ _)
  intro i hi
  unfold kPoly87
  rw [getD_range_map 644 _ i hi]
  simp only [d3, d2, d1, cdc]
  by_cases h : i < 4
  · rw [if_pos h]; memr; idx87
  · rw [if_neg h]; memr; idx87

theorem in4 (E : Env3) (sg : Nat) (mem : Nat → Nat) (o0 o1 o2 o3 : List Nat) :
    readMem (d4 E sg mem o0 o1 o2 o3) 0x36dc 644 = kPoly87 E.toEnv.cd sg 3 := by
  apply rm_of_getD _ _ _ _ (kPoly87_len _ _ _)
  intro i hi
  unfold kPoly87
  rw [getD_range_map 644 _ i hi]
  simp only [d4, d3, d2, d1, cdc]
  by_cases h : i < 4
  · rw [if_pos h]; memr; idx87
  · rw [if_neg h]; memr; idx87

theorem in5 (E : Env3) (sg : Nat) (mem : Nat → Nat) (o0 o1 o2 o3 o4 : List Nat) :
    readMem (d5 E sg mem o0 o1 o2 o3 o4) 0x395c 644 = kPoly87 E.toEnv.cd sg 4 := by
  apply rm_of_getD _ _ _ _ (kPoly87_len _ _ _)
  intro i hi
  unfold kPoly87
  rw [getD_range_map 644 _ i hi]
  simp only [d5, d4, d3, d2, d1, cdc]
  by_cases h : i < 4
  · rw [if_pos h]; memr; idx87
  · rw [if_neg h]; memr; idx87

theorem in6 (E : Env3) (sg : Nat) (mem : Nat → Nat) (o0 o1 o2 o3 o4 o5 : List Nat) :
    readMem (d6 E sg mem o0 o1 o2 o3 o4 o5) 0x3bdc 644 = kPoly87 E.toEnv.cd sg 5 := by
  apply rm_of_getD _ _ _ _ (kPoly87_len _ _ _)
  intro i hi
  unfold kPoly87
  rw [getD_range_map 644 _ i hi]
  simp only [d6, d5, d4, d3, d2, d1, cdc]
  by_cases h : i < 4
  · rw [if_pos h]; memr; idx87
  · rw [if_neg h]; memr; idx87

theorem in7 (E : Env3) (sg : Nat) (mem : Nat → Nat) (o0 o1 o2 o3 o4 o5 o6 : List Nat) :
    readMem (d7 E sg mem o0 o1 o2 o3 o4 o5 o6) 0x3e5c 644 = kPoly87 E.toEnv.cd sg 6 := by
  apply rm_of_getD _ _ _ _ (kPoly87_len _ _ _)
  intro i hi
  unfold kPoly87
  rw [getD_range_map 644 _ i hi]
  simp only [d7, d6, d5, d4, d3, d2, d1, cdc]
  by_cases h : i < 4
  · rw [if_pos h]; memr; idx87
  · rw [if_neg h]; memr; idx87

/-! The paths, on the inputs and outputs of the calls. -/

/-- The stack at the decode stage. -/
abbrev dstk (sg fw y2 y3 y4 y5 : Nat) (S : List Nat) : List Nat :=
  sg :: fw :: 0xe045 :: y2 :: y3 :: y4 :: 766 :: 0xfdb52ce7 :: y5 :: S

theorem rej0 (E : Env3) (impl helper fw T : Nat) (C : HostCode87G E impl helper fw T) (sg : Nat)
    (hsg : sg < 2^64) (y2 y3 y4 y5 : Nat) (S : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat)
    (cr : E.toEnv.call fw (kHint87 E.toEnv.cd sg) = some (wordBytes 1)) :
    RunEnd E ⟨56953, dstk sg fw y2 y3 y4 y5 S, mem, rds⟩ buf (.ret (wordBytes FAILW)) := by
  have r := pReject0 E impl helper fw T C sg fw y2 y3 y4 y5 S mem rds buf  (wordBytes 1)
    (by show E.toEnv.call fw (readMem (d0 E sg mem) 0xd00 115) = _; rw [in0 E sg hsg mem]; exact cr)
    (by decide) (by decide) (by decide) (marker _)
  rw [fail_ret] at r
  exact r

theorem rej1 (E : Env3) (impl helper fw T : Nat) (C : HostCode87G E impl helper fw T) (sg : Nat)
    (hsg : sg < 2^64) (y2 y3 y4 y5 : Nat) (S : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat) (B0 : List Nat)
    (c0 : E.toEnv.call fw (kHint87 E.toEnv.cd sg) = some B0) (l0 : B0.length = 256)
    (cr : E.toEnv.call fw (kPoly87 E.toEnv.cd sg 0) = some (wordBytes 1)) :
    RunEnd E ⟨56953, dstk sg fw y2 y3 y4 y5 S, mem, rds⟩ buf (.ret (wordBytes FAILW)) := by
  have r := pReject1 E impl helper fw T C sg fw y2 y3 y4 y5 S mem rds buf B0 (wordBytes 1)
    (by show E.toEnv.call fw (readMem (d0 E sg mem) 0xd00 115) = _; rw [in0 E sg hsg mem]; exact c0) (by rw [l0]; decide)
    (by show E.toEnv.call fw (readMem (d1 E sg mem B0) 0x2f5c 644) = _; rw [in1 E sg mem B0]; exact cr)
    (by decide) (by decide) (by decide) (marker _)
  rw [fail_ret] at r
  exact r

theorem rej2 (E : Env3) (impl helper fw T : Nat) (C : HostCode87G E impl helper fw T) (sg : Nat)
    (hsg : sg < 2^64) (y2 y3 y4 y5 : Nat) (S : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat) (B0 B1 : List Nat)
    (c0 : E.toEnv.call fw (kHint87 E.toEnv.cd sg) = some B0) (l0 : B0.length = 256)
    (c1 : E.toEnv.call fw (kPoly87 E.toEnv.cd sg 0) = some B1) (l1 : B1.length = 2048)
    (cr : E.toEnv.call fw (kPoly87 E.toEnv.cd sg 1) = some (wordBytes 1)) :
    RunEnd E ⟨56953, dstk sg fw y2 y3 y4 y5 S, mem, rds⟩ buf (.ret (wordBytes FAILW)) := by
  have r := pReject2 E impl helper fw T C sg fw y2 y3 y4 y5 S mem rds buf B0 B1 (wordBytes 1)
    (by show E.toEnv.call fw (readMem (d0 E sg mem) 0xd00 115) = _; rw [in0 E sg hsg mem]; exact c0) (by rw [l0]; decide)
    (by show E.toEnv.call fw (readMem (d1 E sg mem B0) 0x2f5c 644) = _; rw [in1 E sg mem B0]; exact c1) (by rw [l1]; decide)
    (by show E.toEnv.call fw (readMem (d2 E sg mem B0 B1) 0x31dc 644) = _; rw [in2 E sg mem B0 B1]; exact cr)
    (by decide) (by decide) (by decide) (marker _)
  rw [fail_ret] at r
  exact r

theorem rej3 (E : Env3) (impl helper fw T : Nat) (C : HostCode87G E impl helper fw T) (sg : Nat)
    (hsg : sg < 2^64) (y2 y3 y4 y5 : Nat) (S : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat) (B0 B1 B2 : List Nat)
    (c0 : E.toEnv.call fw (kHint87 E.toEnv.cd sg) = some B0) (l0 : B0.length = 256)
    (c1 : E.toEnv.call fw (kPoly87 E.toEnv.cd sg 0) = some B1) (l1 : B1.length = 2048)
    (c2 : E.toEnv.call fw (kPoly87 E.toEnv.cd sg 1) = some B2) (l2 : B2.length = 2048)
    (cr : E.toEnv.call fw (kPoly87 E.toEnv.cd sg 2) = some (wordBytes 1)) :
    RunEnd E ⟨56953, dstk sg fw y2 y3 y4 y5 S, mem, rds⟩ buf (.ret (wordBytes FAILW)) := by
  have r := pReject3 E impl helper fw T C sg fw y2 y3 y4 y5 S mem rds buf B0 B1 B2 (wordBytes 1)
    (by show E.toEnv.call fw (readMem (d0 E sg mem) 0xd00 115) = _; rw [in0 E sg hsg mem]; exact c0) (by rw [l0]; decide)
    (by show E.toEnv.call fw (readMem (d1 E sg mem B0) 0x2f5c 644) = _; rw [in1 E sg mem B0]; exact c1) (by rw [l1]; decide)
    (by show E.toEnv.call fw (readMem (d2 E sg mem B0 B1) 0x31dc 644) = _; rw [in2 E sg mem B0 B1]; exact c2) (by rw [l2]; decide)
    (by show E.toEnv.call fw (readMem (d3 E sg mem B0 B1 B2) 0x345c 644) = _; rw [in3 E sg mem B0 B1 B2]; exact cr)
    (by decide) (by decide) (by decide) (marker _)
  rw [fail_ret] at r
  exact r

theorem rej4 (E : Env3) (impl helper fw T : Nat) (C : HostCode87G E impl helper fw T) (sg : Nat)
    (hsg : sg < 2^64) (y2 y3 y4 y5 : Nat) (S : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat) (B0 B1 B2 B3 : List Nat)
    (c0 : E.toEnv.call fw (kHint87 E.toEnv.cd sg) = some B0) (l0 : B0.length = 256)
    (c1 : E.toEnv.call fw (kPoly87 E.toEnv.cd sg 0) = some B1) (l1 : B1.length = 2048)
    (c2 : E.toEnv.call fw (kPoly87 E.toEnv.cd sg 1) = some B2) (l2 : B2.length = 2048)
    (c3 : E.toEnv.call fw (kPoly87 E.toEnv.cd sg 2) = some B3) (l3 : B3.length = 2048)
    (cr : E.toEnv.call fw (kPoly87 E.toEnv.cd sg 3) = some (wordBytes 1)) :
    RunEnd E ⟨56953, dstk sg fw y2 y3 y4 y5 S, mem, rds⟩ buf (.ret (wordBytes FAILW)) := by
  have r := pReject4 E impl helper fw T C sg fw y2 y3 y4 y5 S mem rds buf B0 B1 B2 B3 (wordBytes 1)
    (by show E.toEnv.call fw (readMem (d0 E sg mem) 0xd00 115) = _; rw [in0 E sg hsg mem]; exact c0) (by rw [l0]; decide)
    (by show E.toEnv.call fw (readMem (d1 E sg mem B0) 0x2f5c 644) = _; rw [in1 E sg mem B0]; exact c1) (by rw [l1]; decide)
    (by show E.toEnv.call fw (readMem (d2 E sg mem B0 B1) 0x31dc 644) = _; rw [in2 E sg mem B0 B1]; exact c2) (by rw [l2]; decide)
    (by show E.toEnv.call fw (readMem (d3 E sg mem B0 B1 B2) 0x345c 644) = _; rw [in3 E sg mem B0 B1 B2]; exact c3) (by rw [l3]; decide)
    (by show E.toEnv.call fw (readMem (d4 E sg mem B0 B1 B2 B3) 0x36dc 644) = _; rw [in4 E sg mem B0 B1 B2 B3]; exact cr)
    (by decide) (by decide) (by decide) (marker _)
  rw [fail_ret] at r
  exact r

theorem rej5 (E : Env3) (impl helper fw T : Nat) (C : HostCode87G E impl helper fw T) (sg : Nat)
    (hsg : sg < 2^64) (y2 y3 y4 y5 : Nat) (S : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat) (B0 B1 B2 B3 B4 : List Nat)
    (c0 : E.toEnv.call fw (kHint87 E.toEnv.cd sg) = some B0) (l0 : B0.length = 256)
    (c1 : E.toEnv.call fw (kPoly87 E.toEnv.cd sg 0) = some B1) (l1 : B1.length = 2048)
    (c2 : E.toEnv.call fw (kPoly87 E.toEnv.cd sg 1) = some B2) (l2 : B2.length = 2048)
    (c3 : E.toEnv.call fw (kPoly87 E.toEnv.cd sg 2) = some B3) (l3 : B3.length = 2048)
    (c4 : E.toEnv.call fw (kPoly87 E.toEnv.cd sg 3) = some B4) (l4 : B4.length = 2048)
    (cr : E.toEnv.call fw (kPoly87 E.toEnv.cd sg 4) = some (wordBytes 1)) :
    RunEnd E ⟨56953, dstk sg fw y2 y3 y4 y5 S, mem, rds⟩ buf (.ret (wordBytes FAILW)) := by
  have r := pReject5 E impl helper fw T C sg fw y2 y3 y4 y5 S mem rds buf B0 B1 B2 B3 B4 (wordBytes 1)
    (by show E.toEnv.call fw (readMem (d0 E sg mem) 0xd00 115) = _; rw [in0 E sg hsg mem]; exact c0) (by rw [l0]; decide)
    (by show E.toEnv.call fw (readMem (d1 E sg mem B0) 0x2f5c 644) = _; rw [in1 E sg mem B0]; exact c1) (by rw [l1]; decide)
    (by show E.toEnv.call fw (readMem (d2 E sg mem B0 B1) 0x31dc 644) = _; rw [in2 E sg mem B0 B1]; exact c2) (by rw [l2]; decide)
    (by show E.toEnv.call fw (readMem (d3 E sg mem B0 B1 B2) 0x345c 644) = _; rw [in3 E sg mem B0 B1 B2]; exact c3) (by rw [l3]; decide)
    (by show E.toEnv.call fw (readMem (d4 E sg mem B0 B1 B2 B3) 0x36dc 644) = _; rw [in4 E sg mem B0 B1 B2 B3]; exact c4) (by rw [l4]; decide)
    (by show E.toEnv.call fw (readMem (d5 E sg mem B0 B1 B2 B3 B4) 0x395c 644) = _; rw [in5 E sg mem B0 B1 B2 B3 B4]; exact cr)
    (by decide) (by decide) (by decide) (marker _)
  rw [fail_ret] at r
  exact r

theorem rej6 (E : Env3) (impl helper fw T : Nat) (C : HostCode87G E impl helper fw T) (sg : Nat)
    (hsg : sg < 2^64) (y2 y3 y4 y5 : Nat) (S : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat) (B0 B1 B2 B3 B4 B5 : List Nat)
    (c0 : E.toEnv.call fw (kHint87 E.toEnv.cd sg) = some B0) (l0 : B0.length = 256)
    (c1 : E.toEnv.call fw (kPoly87 E.toEnv.cd sg 0) = some B1) (l1 : B1.length = 2048)
    (c2 : E.toEnv.call fw (kPoly87 E.toEnv.cd sg 1) = some B2) (l2 : B2.length = 2048)
    (c3 : E.toEnv.call fw (kPoly87 E.toEnv.cd sg 2) = some B3) (l3 : B3.length = 2048)
    (c4 : E.toEnv.call fw (kPoly87 E.toEnv.cd sg 3) = some B4) (l4 : B4.length = 2048)
    (c5 : E.toEnv.call fw (kPoly87 E.toEnv.cd sg 4) = some B5) (l5 : B5.length = 2048)
    (cr : E.toEnv.call fw (kPoly87 E.toEnv.cd sg 5) = some (wordBytes 1)) :
    RunEnd E ⟨56953, dstk sg fw y2 y3 y4 y5 S, mem, rds⟩ buf (.ret (wordBytes FAILW)) := by
  have r := pReject6 E impl helper fw T C sg fw y2 y3 y4 y5 S mem rds buf B0 B1 B2 B3 B4 B5 (wordBytes 1)
    (by show E.toEnv.call fw (readMem (d0 E sg mem) 0xd00 115) = _; rw [in0 E sg hsg mem]; exact c0) (by rw [l0]; decide)
    (by show E.toEnv.call fw (readMem (d1 E sg mem B0) 0x2f5c 644) = _; rw [in1 E sg mem B0]; exact c1) (by rw [l1]; decide)
    (by show E.toEnv.call fw (readMem (d2 E sg mem B0 B1) 0x31dc 644) = _; rw [in2 E sg mem B0 B1]; exact c2) (by rw [l2]; decide)
    (by show E.toEnv.call fw (readMem (d3 E sg mem B0 B1 B2) 0x345c 644) = _; rw [in3 E sg mem B0 B1 B2]; exact c3) (by rw [l3]; decide)
    (by show E.toEnv.call fw (readMem (d4 E sg mem B0 B1 B2 B3) 0x36dc 644) = _; rw [in4 E sg mem B0 B1 B2 B3]; exact c4) (by rw [l4]; decide)
    (by show E.toEnv.call fw (readMem (d5 E sg mem B0 B1 B2 B3 B4) 0x395c 644) = _; rw [in5 E sg mem B0 B1 B2 B3 B4]; exact c5) (by rw [l5]; decide)
    (by show E.toEnv.call fw (readMem (d6 E sg mem B0 B1 B2 B3 B4 B5) 0x3bdc 644) = _; rw [in6 E sg mem B0 B1 B2 B3 B4 B5]; exact cr)
    (by decide) (by decide) (by decide) (marker _)
  rw [fail_ret] at r
  exact r

theorem rej7 (E : Env3) (impl helper fw T : Nat) (C : HostCode87G E impl helper fw T) (sg : Nat)
    (hsg : sg < 2^64) (y2 y3 y4 y5 : Nat) (S : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat) (B0 B1 B2 B3 B4 B5 B6 : List Nat)
    (c0 : E.toEnv.call fw (kHint87 E.toEnv.cd sg) = some B0) (l0 : B0.length = 256)
    (c1 : E.toEnv.call fw (kPoly87 E.toEnv.cd sg 0) = some B1) (l1 : B1.length = 2048)
    (c2 : E.toEnv.call fw (kPoly87 E.toEnv.cd sg 1) = some B2) (l2 : B2.length = 2048)
    (c3 : E.toEnv.call fw (kPoly87 E.toEnv.cd sg 2) = some B3) (l3 : B3.length = 2048)
    (c4 : E.toEnv.call fw (kPoly87 E.toEnv.cd sg 3) = some B4) (l4 : B4.length = 2048)
    (c5 : E.toEnv.call fw (kPoly87 E.toEnv.cd sg 4) = some B5) (l5 : B5.length = 2048)
    (c6 : E.toEnv.call fw (kPoly87 E.toEnv.cd sg 5) = some B6) (l6 : B6.length = 2048)
    (cr : E.toEnv.call fw (kPoly87 E.toEnv.cd sg 6) = some (wordBytes 1)) :
    RunEnd E ⟨56953, dstk sg fw y2 y3 y4 y5 S, mem, rds⟩ buf (.ret (wordBytes FAILW)) := by
  have r := pReject7 E impl helper fw T C sg fw y2 y3 y4 y5 S mem rds buf B0 B1 B2 B3 B4 B5 B6 (wordBytes 1)
    (by show E.toEnv.call fw (readMem (d0 E sg mem) 0xd00 115) = _; rw [in0 E sg hsg mem]; exact c0) (by rw [l0]; decide)
    (by show E.toEnv.call fw (readMem (d1 E sg mem B0) 0x2f5c 644) = _; rw [in1 E sg mem B0]; exact c1) (by rw [l1]; decide)
    (by show E.toEnv.call fw (readMem (d2 E sg mem B0 B1) 0x31dc 644) = _; rw [in2 E sg mem B0 B1]; exact c2) (by rw [l2]; decide)
    (by show E.toEnv.call fw (readMem (d3 E sg mem B0 B1 B2) 0x345c 644) = _; rw [in3 E sg mem B0 B1 B2]; exact c3) (by rw [l3]; decide)
    (by show E.toEnv.call fw (readMem (d4 E sg mem B0 B1 B2 B3) 0x36dc 644) = _; rw [in4 E sg mem B0 B1 B2 B3]; exact c4) (by rw [l4]; decide)
    (by show E.toEnv.call fw (readMem (d5 E sg mem B0 B1 B2 B3 B4) 0x395c 644) = _; rw [in5 E sg mem B0 B1 B2 B3 B4]; exact c5) (by rw [l5]; decide)
    (by show E.toEnv.call fw (readMem (d6 E sg mem B0 B1 B2 B3 B4 B5) 0x3bdc 644) = _; rw [in6 E sg mem B0 B1 B2 B3 B4 B5]; exact c6) (by rw [l6]; decide)
    (by show E.toEnv.call fw (readMem (d7 E sg mem B0 B1 B2 B3 B4 B5 B6) 0x3e5c 644) = _; rw [in7 E sg mem B0 B1 B2 B3 B4 B5 B6]; exact cr)
    (by decide) (by decide) (by decide) (marker _)
  rw [fail_ret] at r
  exact r

/-- The eight calls accepted: the path to 57413. -/
theorem decode_path87 (E : Env3) (impl helper fw T : Nat) (C : HostCode87G E impl helper fw T) (sg : Nat)
    (hsg : sg < 2^64) (y2 y3 y4 y5 : Nat) (S : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat)
    (B0 B1 B2 B3 B4 B5 B6 B7 : List Nat)
    (c0 : E.toEnv.call fw (kHint87 E.toEnv.cd sg) = some B0) (l0 : B0.length = 256)
    (c1 : E.toEnv.call fw (kPoly87 E.toEnv.cd sg 0) = some B1) (l1 : B1.length = 2048)
    (c2 : E.toEnv.call fw (kPoly87 E.toEnv.cd sg 1) = some B2) (l2 : B2.length = 2048)
    (c3 : E.toEnv.call fw (kPoly87 E.toEnv.cd sg 2) = some B3) (l3 : B3.length = 2048)
    (c4 : E.toEnv.call fw (kPoly87 E.toEnv.cd sg 3) = some B4) (l4 : B4.length = 2048)
    (c5 : E.toEnv.call fw (kPoly87 E.toEnv.cd sg 4) = some B5) (l5 : B5.length = 2048)
    (c6 : E.toEnv.call fw (kPoly87 E.toEnv.cd sg 5) = some B6) (l6 : B6.length = 2048)
    (c7 : E.toEnv.call fw (kPoly87 E.toEnv.cd sg 6) = some B7) (l7 : B7.length = 2048) :
    Run E ⟨56953, dstk sg fw y2 y3 y4 y5 S, mem, rds⟩ buf
      ⟨57413, 0x4600 :: y2 :: y3 :: y4 :: 766 :: 0xfdb52ce7 :: y5 :: S, d8 E sg mem B0 B1 B2 B3 B4 B5 B6 B7, 2048⟩ B7 := by
  have r := pDecode E impl helper fw T C sg fw y2 y3 y4 y5 S mem rds buf B0 B1 B2 B3 B4 B5 B6 B7
    (by show E.toEnv.call fw (readMem (d0 E sg mem) 0xd00 115) = _; rw [in0 E sg hsg mem]; exact c0) (by rw [l0]; decide)
    (by show E.toEnv.call fw (readMem (d1 E sg mem B0) 0x2f5c 644) = _; rw [in1 E sg mem B0]; exact c1) (by rw [l1]; decide)
    (by show E.toEnv.call fw (readMem (d2 E sg mem B0 B1) 0x31dc 644) = _; rw [in2 E sg mem B0 B1]; exact c2) (by rw [l2]; decide)
    (by show E.toEnv.call fw (readMem (d3 E sg mem B0 B1 B2) 0x345c 644) = _; rw [in3 E sg mem B0 B1 B2]; exact c3) (by rw [l3]; decide)
    (by show E.toEnv.call fw (readMem (d4 E sg mem B0 B1 B2 B3) 0x36dc 644) = _; rw [in4 E sg mem B0 B1 B2 B3]; exact c4) (by rw [l4]; decide)
    (by show E.toEnv.call fw (readMem (d5 E sg mem B0 B1 B2 B3 B4) 0x395c 644) = _; rw [in5 E sg mem B0 B1 B2 B3 B4]; exact c5) (by rw [l5]; decide)
    (by show E.toEnv.call fw (readMem (d6 E sg mem B0 B1 B2 B3 B4 B5) 0x3bdc 644) = _; rw [in6 E sg mem B0 B1 B2 B3 B4 B5]; exact c6) (by rw [l6]; decide)
    (by show E.toEnv.call fw (readMem (d7 E sg mem B0 B1 B2 B3 B4 B5 B6) 0x3e5c 644) = _; rw [in7 E sg mem B0 B1 B2 B3 B4 B5 B6]; exact c7) (by rw [l7]; decide)
  rw [l7] at r
  exact r

/-! The memory after the eight calls. -/

attribute [local irreducible] mstore writeMem readMem

theorem d8_lt (E : Env3) (sg : Nat) (mem : Nat → Nat) (hmem : ∀ a, mem a < 256) (B0 B1 B2 B3 B4 B5 B6 B7 : List Nat)
    (b0 : ∀ v ∈ B0, v < 256) (b1 : ∀ v ∈ B1, v < 256) (b2 : ∀ v ∈ B2, v < 256) (b3 : ∀ v ∈ B3, v < 256)
    (b4 : ∀ v ∈ B4, v < 256) (b5 : ∀ v ∈ B5, v < 256) (b6 : ∀ v ∈ B6, v < 256) (b7 : ∀ v ∈ B7, v < 256) : ∀ a, d8 E sg mem B0 B1 B2 B3 B4 B5 B6 B7 a < 256 := by
  simp only [d8, d7, d6, d5, d4, d3, d2, d1, d0, cdc]
  repeat (first
    | exact hmem
    | apply Rec.mstore_lt
    | apply Rec.wm_lt
    | apply cdc_lt
    | (apply take_lt; assumption))

/-- The free pointer after the decode stage: the decode reserves its arena up to 0x8f40. -/
theorem d8_fp (E : Env3) (sg : Nat) (mem : Nat → Nat) (B0 B1 B2 B3 B4 B5 B6 B7 : List Nat) :
    wordAt (d8 E sg mem B0 B1 B2 B3 B4 B5 B6 B7) 64 = 0x8f40 := by
  apply Rec.wordAt_bytes _ _ _ (by decide)
  intro j hj
  simp only [d8]
  memr

/-- The length word of c̃, 64, is at 17920. -/
theorem d8_len (E : Env3) (sg : Nat) (mem : Nat → Nat) (B0 B1 B2 B3 B4 B5 B6 B7 : List Nat) :
    wordAt (d8 E sg mem B0 B1 B2 B3 B4 B5 B6 B7) 17920 = 64 :=
  Rec.wordAt_mstore _ _ _ (by decide)

/-- The mask words, the seven blocks and c̃ in the memory after the eight calls, and the memory that
    the stage leaves unchanged. -/
theorem d8_read (E : Env3) (sg : Nat) (mem : Nat → Nat) (B0 B1 B2 B3 B4 B5 B6 B7 : List Nat) (l0 : B0.length = 256)
    (l1 : B1.length = 2048) (l2 : B2.length = 2048) (l3 : B3.length = 2048) (l4 : B4.length = 2048) (l5 : B5.length = 2048) (l6 : B6.length = 2048) (l7 : B7.length = 2048) :
    (∀ i, i < 256 → d8 E sg mem B0 B1 B2 B3 B4 B5 B6 B7 (3328 + i) = B0.getD i 0) ∧
    readMem (d8 E sg mem B0 B1 B2 B3 B4 B5 B6 B7) 3584 2048 = B1 ∧
    readMem (d8 E sg mem B0 B1 B2 B3 B4 B5 B6 B7) 5632 2048 = B2 ∧
    readMem (d8 E sg mem B0 B1 B2 B3 B4 B5 B6 B7) 7680 2048 = B3 ∧
    readMem (d8 E sg mem B0 B1 B2 B3 B4 B5 B6 B7) 9728 2048 = B4 ∧
    readMem (d8 E sg mem B0 B1 B2 B3 B4 B5 B6 B7) 11776 2048 = B5 ∧
    readMem (d8 E sg mem B0 B1 B2 B3 B4 B5 B6 B7) 13824 2048 = B6 ∧
    readMem (d8 E sg mem B0 B1 B2 B3 B4 B5 B6 B7) 15872 2048 = B7 ∧
    (∀ i, i < 64 → d8 E sg mem B0 B1 B2 B3 B4 B5 B6 B7 (17952 + i) = (E.toEnv.cd (sg + i)).toNat) ∧
    ∀ a, (a < 64 ∨ 96 ≤ a) → (a < 3328 ∨ 18016 ≤ a) → d8 E sg mem B0 B1 B2 B3 B4 B5 B6 B7 a = mem a := by
  refine ⟨?_, rm_of_getD _ _ _ _ l1 ?_, rm_of_getD _ _ _ _ l2 ?_, rm_of_getD _ _ _ _ l3 ?_, rm_of_getD _ _ _ _ l4 ?_, rm_of_getD _ _ _ _ l5 ?_, rm_of_getD _ _ _ _ l6 ?_, rm_of_getD _ _ _ _ l7 ?_, ?_, ?_⟩
  all_goals intro i hi
  all_goals simp only [d8, d7, d6, d5, d4, d3, d2, d1, d0, cdc]
  · memr
  · memr
  · memr
  · memr
  · memr
  · memr
  · memr
  · memr
  · memr
  · intro h2; memr

/-- A rejected hint section or a rejected polynomial: the frame returns the failure word. -/
theorem decode_reject87 (KC : Env3 → Prop) (FS : FwdSpec87G KC) (E : Env3) (impl helper fw T : Nat) (C : HostCode87G E impl helper fw T)
    (callee : List Nat → Env3) (SC : SelfCall87G E fw KC callee) (sg : Nat) (hsg : sg < 2^64) (y2 y3 y4 y5 : Nat)
    (S : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat)
    (h : hintsNoble .l87 (idxOf87 (cdOfL (kHint87 E.toEnv.cd sg))) (cntOf87 (cdOfL (kHint87 E.toEnv.cd sg))) = none ∨
      ∃ j, j < 7 ∧ ¬ ZRange87 (cdOfL (kPoly87 E.toEnv.cd sg j))) :
    RunEnd E ⟨56953, dstk sg fw y2 y3 y4 y5 S, mem, rds⟩ buf (.ret (wordBytes FAILW)) := by
  obtain ⟨hh1, hh2⟩ := call_hint87 KC FS E fw callee SC sg
  have P := fun j => call_poly87 KC FS E fw callee SC sg j
  cases hn : hintsNoble .l87 (idxOf87 (cdOfL (kHint87 E.toEnv.cd sg))) (cntOf87 (cdOfL (kHint87 E.toEnv.cd sg))) with
  | none => exact rej0 E impl helper fw T C sg hsg y2 y3 y4 y5 S mem rds buf (hh2 hn)
  | some hr =>
    obtain ⟨B0, c0, l0, -, -⟩ := hh1 hr hn
    by_cases z0 : ZRange87 (cdOfL (kPoly87 E.toEnv.cd sg 0))
    · obtain ⟨B1, c1, ok1, -⟩ := (P 0).1 z0
      by_cases z1 : ZRange87 (cdOfL (kPoly87 E.toEnv.cd sg 1))
      · obtain ⟨B2, c2, ok2, -⟩ := (P 1).1 z1
        by_cases z2 : ZRange87 (cdOfL (kPoly87 E.toEnv.cd sg 2))
        · obtain ⟨B3, c3, ok3, -⟩ := (P 2).1 z2
          by_cases z3 : ZRange87 (cdOfL (kPoly87 E.toEnv.cd sg 3))
          · obtain ⟨B4, c4, ok4, -⟩ := (P 3).1 z3
            by_cases z4 : ZRange87 (cdOfL (kPoly87 E.toEnv.cd sg 4))
            · obtain ⟨B5, c5, ok5, -⟩ := (P 4).1 z4
              by_cases z5 : ZRange87 (cdOfL (kPoly87 E.toEnv.cd sg 5))
              · obtain ⟨B6, c6, ok6, -⟩ := (P 5).1 z5
                by_cases z6 : ZRange87 (cdOfL (kPoly87 E.toEnv.cd sg 6))
                · obtain ⟨B7, c7, ok7, -⟩ := (P 6).1 z6
                  exfalso
                  rcases h with h | ⟨j, hj, hz⟩
                  · rw [hn] at h; cases h
                  · have : j = 0 ∨ j = 1 ∨ j = 2 ∨ j = 3 ∨ j = 4 ∨ j = 5 ∨ j = 6 := by omega
                    rcases this with rfl | rfl | rfl | rfl | rfl | rfl | rfl
                    · exact hz z0
                    · exact hz z1
                    · exact hz z2
                    · exact hz z3
                    · exact hz z4
                    · exact hz z5
                    · exact hz z6
                · exact rej7 E impl helper fw T C sg hsg y2 y3 y4 y5 S mem rds buf B0 B1 B2 B3 B4 B5 B6 c0 l0 c1 ok1.1 c2 ok2.1 c3 ok3.1 c4 ok4.1 c5 ok5.1 c6 ok6.1
                    ((P 6).2 z6)
              · exact rej6 E impl helper fw T C sg hsg y2 y3 y4 y5 S mem rds buf B0 B1 B2 B3 B4 B5 c0 l0 c1 ok1.1 c2 ok2.1 c3 ok3.1 c4 ok4.1 c5 ok5.1
                  ((P 5).2 z5)
            · exact rej5 E impl helper fw T C sg hsg y2 y3 y4 y5 S mem rds buf B0 B1 B2 B3 B4 c0 l0 c1 ok1.1 c2 ok2.1 c3 ok3.1 c4 ok4.1
                ((P 4).2 z4)
          · exact rej4 E impl helper fw T C sg hsg y2 y3 y4 y5 S mem rds buf B0 B1 B2 B3 c0 l0 c1 ok1.1 c2 ok2.1 c3 ok3.1
              ((P 3).2 z3)
        · exact rej3 E impl helper fw T C sg hsg y2 y3 y4 y5 S mem rds buf B0 B1 B2 c0 l0 c1 ok1.1 c2 ok2.1
            ((P 2).2 z2)
      · exact rej2 E impl helper fw T C sg hsg y2 y3 y4 y5 S mem rds buf B0 B1 c0 l0 c1 ok1.1
          ((P 1).2 z1)
    · exact rej1 E impl helper fw T C sg hsg y2 y3 y4 y5 S mem rds buf B0 c0 l0
        ((P 0).2 z0)

/-- The hint section and the seven polynomials accepted: the stage reaches 57413 with the mask words,
    the forward blocks and c̃ in place. -/
theorem decode_accept87 (KC : Env3 → Prop) (FS : FwdSpec87G KC) (E : Env3) (impl helper fw T : Nat) (C : HostCode87G E impl helper fw T)
    (callee : List Nat → Env3) (SC : SelfCall87G E fw KC callee) (sg : Nat) (hsg : sg < 2^64) (y2 y3 y4 y5 : Nat)
    (S : List Nat) (mem : Nat → Nat) (hmem : ∀ a, mem a < 256) (rds : Nat) (buf : List Nat) (hr : Rows)
    (hn : hintsNoble .l87 (idxOf87 (cdOfL (kHint87 E.toEnv.cd sg))) (cntOf87 (cdOfL (kHint87 E.toEnv.cd sg))) = some hr)
    (hz : ∀ j, j < 7 → ZRange87 (cdOfL (kPoly87 E.toEnv.cd sg j))) :
    ∃ M o, Run E ⟨56953, dstk sg fw y2 y3 y4 y5 S, mem, rds⟩ buf
        ⟨57413, 0x4600 :: y2 :: y3 :: y4 :: 766 :: 0xfdb52ce7 :: y5 :: S, M, 2048⟩ o ∧
      (∀ a, M a < 256) ∧
      (∀ r, r < 8 → ∀ k, (wordAt M (3328 + 32 * r)).testBit k = (hr[r]?.getD (fun _ => false)) k) ∧
      (∀ j, j < 7 → BlockOK (zcoef (cdOfL (kPoly87 E.toEnv.cd sg j))) (readMem M (3584 + 2048 * j) 2048)) ∧
      (∀ i, i < 64 → M (17952 + i) = (E.toEnv.cd (sg + i)).toNat) ∧
      (∀ a, (a < 64 ∨ 96 ≤ a) → (a < 3328 ∨ 18016 ≤ a) → M a = mem a) ∧ wordAt M 64 = 0x8f40 ∧
      wordAt M 17920 = 64 := by
  obtain ⟨B0, c0, l0, b0, hbits⟩ := (call_hint87 KC FS E fw callee SC sg).1 hr hn
  obtain ⟨B1, c1, ok1, b1⟩ := (call_poly87 KC FS E fw callee SC sg 0).1 (hz 0 (by omega))
  obtain ⟨B2, c2, ok2, b2⟩ := (call_poly87 KC FS E fw callee SC sg 1).1 (hz 1 (by omega))
  obtain ⟨B3, c3, ok3, b3⟩ := (call_poly87 KC FS E fw callee SC sg 2).1 (hz 2 (by omega))
  obtain ⟨B4, c4, ok4, b4⟩ := (call_poly87 KC FS E fw callee SC sg 3).1 (hz 3 (by omega))
  obtain ⟨B5, c5, ok5, b5⟩ := (call_poly87 KC FS E fw callee SC sg 4).1 (hz 4 (by omega))
  obtain ⟨B6, c6, ok6, b6⟩ := (call_poly87 KC FS E fw callee SC sg 5).1 (hz 5 (by omega))
  obtain ⟨B7, c7, ok7, b7⟩ := (call_poly87 KC FS E fw callee SC sg 6).1 (hz 6 (by omega))
  obtain ⟨m0, r1, r2, r3, r4, r5, r6, r7, mc, fr⟩ := d8_read E sg mem B0 B1 B2 B3 B4 B5 B6 B7 l0 ok1.1 ok2.1 ok3.1 ok4.1 ok5.1 ok6.1 ok7.1
  refine ⟨d8 E sg mem B0 B1 B2 B3 B4 B5 B6 B7, B7,
    decode_path87 E impl helper fw T C sg hsg y2 y3 y4 y5 S mem rds buf B0 B1 B2 B3 B4 B5 B6 B7 c0 l0 c1 ok1.1 c2 ok2.1 c3 ok3.1 c4 ok4.1 c5 ok5.1 c6 ok6.1 c7 ok7.1,
    d8_lt E sg mem hmem B0 B1 B2 B3 B4 B5 B6 B7 b0 b1 b2 b3 b4 b5 b6 b7, ?_, ?_, mc, fr, d8_fp E sg mem B0 B1 B2 B3 B4 B5 B6 B7,
    d8_len E sg mem B0 B1 B2 B3 B4 B5 B6 B7⟩
  · intro r hr8 k
    have e : wordAt (d8 E sg mem B0 B1 B2 B3 B4 B5 B6 B7) (3328 + 32 * r) = wordN 32 (fun x => B0.getD x 0) (32 * r) := by
      rw [wordAt_eq]
      apply wordN_shift
      intro i hi
      rw [show 3328 + 32 * r + i = 3328 + (32 * r + i) by omega]
      exact m0 _ (by omega)
    rw [e]
    exact hbits r hr8 k
  · intro j hj
    have : j = 0 ∨ j = 1 ∨ j = 2 ∨ j = 3 ∨ j = 4 ∨ j = 5 ∨ j = 6 := by omega
    rcases this with rfl | rfl | rfl | rfl | rfl | rfl | rfl
    · rw [show 3584 + 2048 * 0 = 3584 from rfl, r1]; exact ok1
    · rw [show 3584 + 2048 * 1 = 5632 from rfl, r2]; exact ok2
    · rw [show 3584 + 2048 * 2 = 7680 from rfl, r3]; exact ok3
    · rw [show 3584 + 2048 * 3 = 9728 from rfl, r4]; exact ok4
    · rw [show 3584 + 2048 * 4 = 11776 from rfl, r5]; exact ok5
    · rw [show 3584 + 2048 * 5 = 13824 from rfl, r6]; exact ok6
    · rw [show 3584 + 2048 * 6 = 15872 from rfl, r7]; exact ok7

end L18b
