/- SPDX-License-Identifier: MIT
   The decode stage of the host of DFQ65G3 (`decode` of tail/DFQ65G3.sol, bytes [61295, 61648) of the
   runtime with the marker test at [61257, 61295)): the six calls of the forward kernel, which is the
   contract itself (selector 0xface6501, kernel at 40162).

   The inputs of the calls are those of DFQ65X2 (`kHint`, `kPoly`); the memory layout is shifted by
   -64: the mask words at 3104, the forward blocks at 3296, the length word of c̃ at 13536 and c̃
   at 13568.

   decode_rejectG3: when the hint section or one polynomial is rejected, the frame returns the failure
   word 0xffffffff, left aligned.
   decode_acceptG3: otherwise the stage reaches 61648 with the six mask words, the five forward blocks
   and c̃ in place, and the rest of the memory unchanged outside [64, 96) and [3104, 13616). -/
import MLDSA.KS.HostG3.Paths
import MLDSA.KS.Host.Decode
import MLDSA.KS.Deep.Kernel

namespace MLDSA.KS.Host
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Q MLDSA.KS.Fwd
open MLDSA.KS.Dec (bt ZRange zcoef selector)
open MLDSA.KS.Hint (idxOf cntOf)

/-- The code of the forward kernel of DFQ65G3 in a call frame: the self-dispatch, response decoder,
    record replay and hint decoder, at their places in the runtime of DFQ65G3. -/
structure KernelCodeG3 (E : Env3) : Prop where
  disp : Dec.DispG E
  code : Deep.G3Code E 40162
  hint : CodeAt E.toEnv.code (40701 + 11305) Deep.hintBG3
  dests : ∀ p, p ∈ Hint.hintDests → E.toEnv.jd (40701 + p) = true

/-- The calls of the contract by itself (selector 0xface6501): `callee K` runs the code of the
    kernel, and a call of `helper` (the contract's own address) returns what this frame returns. -/
structure SelfCallG3 (E : Env3) (helper : Nat) (callee : List Nat → Env3) : Prop where
  cd : ∀ K, (callee K).toEnv.cd = cdOfL K
  size : ∀ K, (callee K).cdsize = K.length
  code : ∀ K, KernelCodeG3 (callee K)
  ret : ∀ K B m', Reach3 (callee K) (.run ⟨0, [], fun _ => 0, 0⟩, 0) (.ret B, m') →
    E.toEnv.call helper K = some B ∧ ∀ v ∈ B, v < 256

/-- The call of the kernel on the hint section. -/
theorem call_hintG3 (E : Env3) (helper : Nat) (callee : List Nat → Env3) (SC : SelfCallG3 E helper callee) (sg : Nat) :
    (∀ h, hintsNoble .l65 (idxOf (cdOfL (kHint E.toEnv.cd sg))) (cntOf (cdOfL (kHint E.toEnv.cd sg))) = some h →
      ∃ B, E.toEnv.call helper (kHint E.toEnv.cd sg) = some B ∧ B.length = 192 ∧ (∀ v ∈ B, v < 256) ∧
        ∀ r, r < 6 → ∀ k, (wordN 32 (fun x => B.getD x 0) (32 * r)).testBit k = (h[r]?.getD (fun _ => false)) k) ∧
    (hintsNoble .l65 (idxOf (cdOfL (kHint E.toEnv.cd sg))) (cntOf (cdOfL (kHint E.toEnv.cd sg))) = none →
      E.toEnv.call helper (kHint E.toEnv.cd sg) = some (wordBytes 1)) := by
  have K := SC.code (kHint E.toEnv.cd sg)
  obtain ⟨r1, r2⟩ := Deep.dfq65g3_hints_noble (callee (kHint E.toEnv.cd sg)) K.disp K.code K.hint K.dests
    (by rw [SC.cd]; exact kHint_sel _ _) (by rw [SC.size]; exact kHint_len _ _) (fun _ => 0) 0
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
theorem call_polyG3 (E : Env3) (helper : Nat) (callee : List Nat → Env3) (SC : SelfCallG3 E helper callee) (sg j : Nat) :
    (ZRange (cdOfL (kPoly E.toEnv.cd sg j)) →
      ∃ B, E.toEnv.call helper (kPoly E.toEnv.cd sg j) = some B ∧ BlockOK (zcoef (cdOfL (kPoly E.toEnv.cd sg j))) B ∧
        ∀ v ∈ B, v < 256) ∧
    (¬ ZRange (cdOfL (kPoly E.toEnv.cd sg j)) → E.toEnv.call helper (kPoly E.toEnv.cd sg j) = some (wordBytes 1)) := by
  have K := SC.code (kPoly E.toEnv.cd sg j)
  obtain ⟨r1, r2⟩ := Deep.dfq65g3_response (callee (kPoly E.toEnv.cd sg j)) K.disp K.code
    (by rw [SC.cd]; exact kPoly_sel _ _ _) (by rw [SC.size]; exact kPoly_len _ _ _)
    (fun i hi => by rw [SC.cd]; exact cdOfL_out _ i (by rw [kPoly_len]; exact hi)) (fun _ => 0) 0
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


abbrev d0G3 (E : Env3) (sg : Nat) (mem : Nat → Nat) : Nat → Nat :=
  mstore (writeMem mem 0xc20 (cdc E 93 (wadd sg 0xc90))) 0xc20
    0xface650100000000000000000000000000000000000000000000000000000000
abbrev d1G3 (E : Env3) (sg : Nat) (mem : Nat → Nat) (o0 : List Nat) : Nat → Nat :=
  mstore (writeMem (writeMem (d0G3 E sg mem) 0xc20 (o0.take 192)) 0x2300 (cdc E 0xcb0 sg)) 0x2310 0xface6501
abbrev d2G3 (E : Env3) (sg : Nat) (mem : Nat → Nat) (o0 o1 : List Nat) : Nat → Nat :=
  mstore (writeMem (d1G3 E sg mem o0) 0xce0 (o1.take 0x800)) 0x2590 0xface6501
abbrev d3G3 (E : Env3) (sg : Nat) (mem : Nat → Nat) (o0 o1 o2 : List Nat) : Nat → Nat :=
  mstore (writeMem (d2G3 E sg mem o0 o1) 0x14e0 (o2.take 0x800)) 0x2810 0xface6501
abbrev d4G3 (E : Env3) (sg : Nat) (mem : Nat → Nat) (o0 o1 o2 o3 : List Nat) : Nat → Nat :=
  mstore (writeMem (d3G3 E sg mem o0 o1 o2) 0x1ce0 (o3.take 0x800)) 0x2a90 0xface6501
abbrev d5G3 (E : Env3) (sg : Nat) (mem : Nat → Nat) (o0 o1 o2 o3 o4 : List Nat) : Nat → Nat :=
  mstore (writeMem (d4G3 E sg mem o0 o1 o2 o3) 0x24e0 (o4.take 0x800)) 0x2d10 0xface6501
abbrev d6G3 (E : Env3) (sg : Nat) (mem : Nat → Nat) (o0 o1 o2 o3 o4 o5 : List Nat) : Nat → Nat :=
  mstore (writeMem (mstore (writeMem (d5G3 E sg mem o0 o1 o2 o3 o4) 0x2ce0 (o5.take 0x800)) 64 0x5610) 0x3500
    (cdc E 48 sg)) 0x34e0 48

/-- The input of the hint call. -/
theorem in0G3 (E : Env3) (sg : Nat) (hsg : sg < 2^64) (mem : Nat → Nat) :
    readMem (d0G3 E sg mem) 0xc20 93 = kHint E.toEnv.cd sg := by
  apply rm_of_getD _ _ _ _ (kHint_len _ _)
  intro i hi
  unfold kHint
  rw [getD_range_map 93 _ i hi]
  simp only [d0G3, cdc]
  by_cases h : i < 32
  · rw [if_pos h]; memr
  · rw [if_neg h, Rec.wadd_small sg 0xc90 (by omega)]; memr

theorem in1G3 (E : Env3) (sg : Nat) (mem : Nat → Nat) (o0 : List Nat) :
    readMem (d1G3 E sg mem o0) 0x232c 644 = kPoly E.toEnv.cd sg 0 := by
  apply rm_of_getD _ _ _ _ (kPoly_len _ _ _)
  intro i hi
  unfold kPoly
  rw [getD_range_map 644 _ i hi]
  simp only [d1G3, cdc]
  by_cases h : i < 4
  · rw [if_pos h]; memr; idx
  · rw [if_neg h]; memr; idx

theorem in2G3 (E : Env3) (sg : Nat) (mem : Nat → Nat) (o0 o1 : List Nat) :
    readMem (d2G3 E sg mem o0 o1) 0x25ac 644 = kPoly E.toEnv.cd sg 1 := by
  apply rm_of_getD _ _ _ _ (kPoly_len _ _ _)
  intro i hi
  unfold kPoly
  rw [getD_range_map 644 _ i hi]
  simp only [d2G3, d1G3, cdc]
  by_cases h : i < 4
  · rw [if_pos h]; memr; idx
  · rw [if_neg h]; memr; idx

theorem in3G3 (E : Env3) (sg : Nat) (mem : Nat → Nat) (o0 o1 o2 : List Nat) :
    readMem (d3G3 E sg mem o0 o1 o2) 0x282c 644 = kPoly E.toEnv.cd sg 2 := by
  apply rm_of_getD _ _ _ _ (kPoly_len _ _ _)
  intro i hi
  unfold kPoly
  rw [getD_range_map 644 _ i hi]
  simp only [d3G3, d2G3, d1G3, cdc]
  by_cases h : i < 4
  · rw [if_pos h]; memr; idx
  · rw [if_neg h]; memr; idx

theorem in4G3 (E : Env3) (sg : Nat) (mem : Nat → Nat) (o0 o1 o2 o3 : List Nat) :
    readMem (d4G3 E sg mem o0 o1 o2 o3) 0x2aac 644 = kPoly E.toEnv.cd sg 3 := by
  apply rm_of_getD _ _ _ _ (kPoly_len _ _ _)
  intro i hi
  unfold kPoly
  rw [getD_range_map 644 _ i hi]
  simp only [d4G3, d3G3, d2G3, d1G3, cdc]
  by_cases h : i < 4
  · rw [if_pos h]; memr; idx
  · rw [if_neg h]; memr; idx

theorem in5G3 (E : Env3) (sg : Nat) (mem : Nat → Nat) (o0 o1 o2 o3 o4 : List Nat) :
    readMem (d5G3 E sg mem o0 o1 o2 o3 o4) 0x2d2c 644 = kPoly E.toEnv.cd sg 4 := by
  apply rm_of_getD _ _ _ _ (kPoly_len _ _ _)
  intro i hi
  unfold kPoly
  rw [getD_range_map 644 _ i hi]
  simp only [d5G3, d4G3, d3G3, d2G3, d1G3, cdc]
  by_cases h : i < 4
  · rw [if_pos h]; memr; idx
  · rw [if_neg h]; memr; idx


/-- The kernel rejects the hint section. -/
theorem rej0G3 (E : Env3) (impl helper : Nat) (C : HostCodeT E impl helper) (sg : Nat) (hsg : sg < 2^64)
    (y2 y3 y4 y5 : Nat) (S : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat)
    (cr : E.toEnv.call helper (kHint E.toEnv.cd sg) = some (wordBytes 1)) :
    RunEnd E ⟨61295, sg :: helper :: 0xf0d0 :: y2 :: y3 :: 766 :: 0xfdb52ce7 :: y4 :: y5 :: S, mem, rds⟩ buf (.ret (wordBytes FAILW)) := by
  have r := tReject0 E impl helper C sg helper y2 y3 y4 y5 S mem rds buf (wordBytes 1)
    (by show E.toEnv.call helper (readMem (d0G3 E sg mem) 0xc20 93) = _; rw [in0G3 E sg hsg mem]; exact cr) (by decide) (by decide) (by decide) (marker _)
  rw [fail_ret] at r
  exact r

/-- The kernel rejects polynomial 0 of the response. -/
theorem rej1G3 (E : Env3) (impl helper : Nat) (C : HostCodeT E impl helper) (sg : Nat) (hsg : sg < 2^64)
    (y2 y3 y4 y5 : Nat) (S : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat) (B0 : List Nat)
    (c0 : E.toEnv.call helper (kHint E.toEnv.cd sg) = some B0) (l0 : B0.length = 192)
    (cr : E.toEnv.call helper (kPoly E.toEnv.cd sg 0) = some (wordBytes 1)) :
    RunEnd E ⟨61295, sg :: helper :: 0xf0d0 :: y2 :: y3 :: 766 :: 0xfdb52ce7 :: y4 :: y5 :: S, mem, rds⟩ buf (.ret (wordBytes FAILW)) := by
  have r := tReject1 E impl helper C sg helper y2 y3 y4 y5 S mem rds buf B0 (wordBytes 1)
    (by show E.toEnv.call helper (readMem (d0G3 E sg mem) 0xc20 93) = _; rw [in0G3 E sg hsg mem]; exact c0) (by rw [l0]; decide)
    (by show E.toEnv.call helper (readMem (d1G3 E sg mem B0) 0x232c 644) = _; rw [in1G3 E sg mem B0]; exact cr) (by decide) (by decide) (by decide) (marker _)
  rw [fail_ret] at r
  exact r

/-- The kernel rejects polynomial 1 of the response. -/
theorem rej2G3 (E : Env3) (impl helper : Nat) (C : HostCodeT E impl helper) (sg : Nat) (hsg : sg < 2^64)
    (y2 y3 y4 y5 : Nat) (S : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat) (B0 B1 : List Nat)
    (c0 : E.toEnv.call helper (kHint E.toEnv.cd sg) = some B0) (l0 : B0.length = 192)
    (c1 : E.toEnv.call helper (kPoly E.toEnv.cd sg 0) = some B1) (l1 : B1.length = 2048)
    (cr : E.toEnv.call helper (kPoly E.toEnv.cd sg 1) = some (wordBytes 1)) :
    RunEnd E ⟨61295, sg :: helper :: 0xf0d0 :: y2 :: y3 :: 766 :: 0xfdb52ce7 :: y4 :: y5 :: S, mem, rds⟩ buf (.ret (wordBytes FAILW)) := by
  have r := tReject2 E impl helper C sg helper y2 y3 y4 y5 S mem rds buf B0 B1 (wordBytes 1)
    (by show E.toEnv.call helper (readMem (d0G3 E sg mem) 0xc20 93) = _; rw [in0G3 E sg hsg mem]; exact c0) (by rw [l0]; decide)
    (by show E.toEnv.call helper (readMem (d1G3 E sg mem B0) 0x232c 644) = _; rw [in1G3 E sg mem B0]; exact c1) (by rw [l1]; decide)
    (by show E.toEnv.call helper (readMem (d2G3 E sg mem B0 B1) 0x25ac 644) = _; rw [in2G3 E sg mem B0 B1]; exact cr) (by decide) (by decide) (by decide) (marker _)
  rw [fail_ret] at r
  exact r

/-- The kernel rejects polynomial 2 of the response. -/
theorem rej3G3 (E : Env3) (impl helper : Nat) (C : HostCodeT E impl helper) (sg : Nat) (hsg : sg < 2^64)
    (y2 y3 y4 y5 : Nat) (S : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat) (B0 B1 B2 : List Nat)
    (c0 : E.toEnv.call helper (kHint E.toEnv.cd sg) = some B0) (l0 : B0.length = 192)
    (c1 : E.toEnv.call helper (kPoly E.toEnv.cd sg 0) = some B1) (l1 : B1.length = 2048)
    (c2 : E.toEnv.call helper (kPoly E.toEnv.cd sg 1) = some B2) (l2 : B2.length = 2048)
    (cr : E.toEnv.call helper (kPoly E.toEnv.cd sg 2) = some (wordBytes 1)) :
    RunEnd E ⟨61295, sg :: helper :: 0xf0d0 :: y2 :: y3 :: 766 :: 0xfdb52ce7 :: y4 :: y5 :: S, mem, rds⟩ buf (.ret (wordBytes FAILW)) := by
  have r := tReject3 E impl helper C sg helper y2 y3 y4 y5 S mem rds buf B0 B1 B2 (wordBytes 1)
    (by show E.toEnv.call helper (readMem (d0G3 E sg mem) 0xc20 93) = _; rw [in0G3 E sg hsg mem]; exact c0) (by rw [l0]; decide)
    (by show E.toEnv.call helper (readMem (d1G3 E sg mem B0) 0x232c 644) = _; rw [in1G3 E sg mem B0]; exact c1) (by rw [l1]; decide)
    (by show E.toEnv.call helper (readMem (d2G3 E sg mem B0 B1) 0x25ac 644) = _; rw [in2G3 E sg mem B0 B1]; exact c2) (by rw [l2]; decide)
    (by show E.toEnv.call helper (readMem (d3G3 E sg mem B0 B1 B2) 0x282c 644) = _; rw [in3G3 E sg mem B0 B1 B2]; exact cr) (by decide) (by decide) (by decide) (marker _)
  rw [fail_ret] at r
  exact r

/-- The kernel rejects polynomial 3 of the response. -/
theorem rej4G3 (E : Env3) (impl helper : Nat) (C : HostCodeT E impl helper) (sg : Nat) (hsg : sg < 2^64)
    (y2 y3 y4 y5 : Nat) (S : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat) (B0 B1 B2 B3 : List Nat)
    (c0 : E.toEnv.call helper (kHint E.toEnv.cd sg) = some B0) (l0 : B0.length = 192)
    (c1 : E.toEnv.call helper (kPoly E.toEnv.cd sg 0) = some B1) (l1 : B1.length = 2048)
    (c2 : E.toEnv.call helper (kPoly E.toEnv.cd sg 1) = some B2) (l2 : B2.length = 2048)
    (c3 : E.toEnv.call helper (kPoly E.toEnv.cd sg 2) = some B3) (l3 : B3.length = 2048)
    (cr : E.toEnv.call helper (kPoly E.toEnv.cd sg 3) = some (wordBytes 1)) :
    RunEnd E ⟨61295, sg :: helper :: 0xf0d0 :: y2 :: y3 :: 766 :: 0xfdb52ce7 :: y4 :: y5 :: S, mem, rds⟩ buf (.ret (wordBytes FAILW)) := by
  have r := tReject4 E impl helper C sg helper y2 y3 y4 y5 S mem rds buf B0 B1 B2 B3 (wordBytes 1)
    (by show E.toEnv.call helper (readMem (d0G3 E sg mem) 0xc20 93) = _; rw [in0G3 E sg hsg mem]; exact c0) (by rw [l0]; decide)
    (by show E.toEnv.call helper (readMem (d1G3 E sg mem B0) 0x232c 644) = _; rw [in1G3 E sg mem B0]; exact c1) (by rw [l1]; decide)
    (by show E.toEnv.call helper (readMem (d2G3 E sg mem B0 B1) 0x25ac 644) = _; rw [in2G3 E sg mem B0 B1]; exact c2) (by rw [l2]; decide)
    (by show E.toEnv.call helper (readMem (d3G3 E sg mem B0 B1 B2) 0x282c 644) = _; rw [in3G3 E sg mem B0 B1 B2]; exact c3) (by rw [l3]; decide)
    (by show E.toEnv.call helper (readMem (d4G3 E sg mem B0 B1 B2 B3) 0x2aac 644) = _; rw [in4G3 E sg mem B0 B1 B2 B3]; exact cr) (by decide) (by decide) (by decide) (marker _)
  rw [fail_ret] at r
  exact r

/-- The kernel rejects polynomial 4 of the response. -/
theorem rej5G3 (E : Env3) (impl helper : Nat) (C : HostCodeT E impl helper) (sg : Nat) (hsg : sg < 2^64)
    (y2 y3 y4 y5 : Nat) (S : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat) (B0 B1 B2 B3 B4 : List Nat)
    (c0 : E.toEnv.call helper (kHint E.toEnv.cd sg) = some B0) (l0 : B0.length = 192)
    (c1 : E.toEnv.call helper (kPoly E.toEnv.cd sg 0) = some B1) (l1 : B1.length = 2048)
    (c2 : E.toEnv.call helper (kPoly E.toEnv.cd sg 1) = some B2) (l2 : B2.length = 2048)
    (c3 : E.toEnv.call helper (kPoly E.toEnv.cd sg 2) = some B3) (l3 : B3.length = 2048)
    (c4 : E.toEnv.call helper (kPoly E.toEnv.cd sg 3) = some B4) (l4 : B4.length = 2048)
    (cr : E.toEnv.call helper (kPoly E.toEnv.cd sg 4) = some (wordBytes 1)) :
    RunEnd E ⟨61295, sg :: helper :: 0xf0d0 :: y2 :: y3 :: 766 :: 0xfdb52ce7 :: y4 :: y5 :: S, mem, rds⟩ buf (.ret (wordBytes FAILW)) := by
  have r := tReject5 E impl helper C sg helper y2 y3 y4 y5 S mem rds buf B0 B1 B2 B3 B4 (wordBytes 1)
    (by show E.toEnv.call helper (readMem (d0G3 E sg mem) 0xc20 93) = _; rw [in0G3 E sg hsg mem]; exact c0) (by rw [l0]; decide)
    (by show E.toEnv.call helper (readMem (d1G3 E sg mem B0) 0x232c 644) = _; rw [in1G3 E sg mem B0]; exact c1) (by rw [l1]; decide)
    (by show E.toEnv.call helper (readMem (d2G3 E sg mem B0 B1) 0x25ac 644) = _; rw [in2G3 E sg mem B0 B1]; exact c2) (by rw [l2]; decide)
    (by show E.toEnv.call helper (readMem (d3G3 E sg mem B0 B1 B2) 0x282c 644) = _; rw [in3G3 E sg mem B0 B1 B2]; exact c3) (by rw [l3]; decide)
    (by show E.toEnv.call helper (readMem (d4G3 E sg mem B0 B1 B2 B3) 0x2aac 644) = _; rw [in4G3 E sg mem B0 B1 B2 B3]; exact c4) (by rw [l4]; decide)
    (by show E.toEnv.call helper (readMem (d5G3 E sg mem B0 B1 B2 B3 B4) 0x2d2c 644) = _; rw [in5G3 E sg mem B0 B1 B2 B3 B4]; exact cr) (by decide) (by decide) (by decide) (marker _)
  rw [fail_ret] at r
  exact r

/-- The six calls accepted: the path to 61648. -/
theorem decode_pathG3 (E : Env3) (impl helper : Nat) (C : HostCodeT E impl helper) (sg : Nat) (hsg : sg < 2^64)
    (y2 y3 y4 y5 : Nat) (S : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat) (B0 B1 B2 B3 B4 B5 : List Nat)
    (c0 : E.toEnv.call helper (kHint E.toEnv.cd sg) = some B0) (l0 : B0.length = 192)
    (c1 : E.toEnv.call helper (kPoly E.toEnv.cd sg 0) = some B1) (l1 : B1.length = 2048)
    (c2 : E.toEnv.call helper (kPoly E.toEnv.cd sg 1) = some B2) (l2 : B2.length = 2048)
    (c3 : E.toEnv.call helper (kPoly E.toEnv.cd sg 2) = some B3) (l3 : B3.length = 2048)
    (c4 : E.toEnv.call helper (kPoly E.toEnv.cd sg 3) = some B4) (l4 : B4.length = 2048)
    (c5 : E.toEnv.call helper (kPoly E.toEnv.cd sg 4) = some B5) (l5 : B5.length = 2048) :
    Run E ⟨61295, sg :: helper :: 0xf0d0 :: y2 :: y3 :: 766 :: 0xfdb52ce7 :: y4 :: y5 :: S, mem, rds⟩ buf
      ⟨61648, 0x34e0 :: y2 :: y3 :: 766 :: 0xfdb52ce7 :: y4 :: y5 :: S, d6G3 E sg mem B0 B1 B2 B3 B4 B5, 2048⟩ B5 := by
  have r := tDecode E impl helper C sg helper y2 y3 y4 y5 S mem rds buf B0 B1 B2 B3 B4 B5
    (by show E.toEnv.call helper (readMem (d0G3 E sg mem) 0xc20 93) = _; rw [in0G3 E sg hsg mem]; exact c0) (by rw [l0]; decide)
    (by show E.toEnv.call helper (readMem (d1G3 E sg mem B0) 0x232c 644) = _; rw [in1G3 E sg mem B0]; exact c1) (by rw [l1]; decide)
    (by show E.toEnv.call helper (readMem (d2G3 E sg mem B0 B1) 0x25ac 644) = _; rw [in2G3 E sg mem B0 B1]; exact c2) (by rw [l2]; decide)
    (by show E.toEnv.call helper (readMem (d3G3 E sg mem B0 B1 B2) 0x282c 644) = _; rw [in3G3 E sg mem B0 B1 B2]; exact c3) (by rw [l3]; decide)
    (by show E.toEnv.call helper (readMem (d4G3 E sg mem B0 B1 B2 B3) 0x2aac 644) = _; rw [in4G3 E sg mem B0 B1 B2 B3]; exact c4) (by rw [l4]; decide)
    (by show E.toEnv.call helper (readMem (d5G3 E sg mem B0 B1 B2 B3 B4) 0x2d2c 644) = _; rw [in5G3 E sg mem B0 B1 B2 B3 B4]; exact c5) (by rw [l5]; decide)
  rw [l5] at r
  exact r

/-! The memory after the six calls. -/

/- A lemma on MSTORE is not tried on a write of another kind by unfolding both. -/
attribute [local irreducible] mstore writeMem readMem

theorem d6G3_lt (E : Env3) (sg : Nat) (mem : Nat → Nat) (hmem : ∀ a, mem a < 256) (B0 B1 B2 B3 B4 B5 : List Nat)
    (b0 : ∀ v ∈ B0, v < 256) (b1 : ∀ v ∈ B1, v < 256) (b2 : ∀ v ∈ B2, v < 256) (b3 : ∀ v ∈ B3, v < 256)
    (b4 : ∀ v ∈ B4, v < 256) (b5 : ∀ v ∈ B5, v < 256) : ∀ a, d6G3 E sg mem B0 B1 B2 B3 B4 B5 a < 256 := by
  simp only [d6G3, d5G3, d4G3, d3G3, d2G3, d1G3, d0G3, cdc]
  repeat (first
    | exact hmem
    | apply Rec.mstore_lt
    | apply Rec.wm_lt
    | apply cdc_lt
    | (apply take_lt; assumption))


/-- The free pointer after the decode stage: the decode reserves its arena up to 0x5610. -/
theorem d6G3_fp (E : Env3) (sg : Nat) (mem : Nat → Nat) (B0 B1 B2 B3 B4 B5 : List Nat) :
    wordAt (d6G3 E sg mem B0 B1 B2 B3 B4 B5) 64 = 0x5610 := by
  apply Rec.wordAt_bytes _ _ _ (by decide)
  intro j hj
  simp only [d6G3]
  memr
/-- The length word of c̃, 48, is at 13536. -/
theorem d6G3_len (E : Env3) (sg : Nat) (mem : Nat → Nat) (B0 B1 B2 B3 B4 B5 : List Nat) :
    wordAt (d6G3 E sg mem B0 B1 B2 B3 B4 B5) 13536 = 48 :=
  Rec.wordAt_mstore _ _ _ (by decide)

/-- The mask words, the five blocks and c̃ in the memory after the six calls, and the memory that
    the stage leaves unchanged. -/
theorem d6G3_read (E : Env3) (sg : Nat) (mem : Nat → Nat) (B0 B1 B2 B3 B4 B5 : List Nat) (l0 : B0.length = 192)
    (l1 : B1.length = 2048) (l2 : B2.length = 2048) (l3 : B3.length = 2048) (l4 : B4.length = 2048)
    (l5 : B5.length = 2048) :
    (∀ i, i < 192 → d6G3 E sg mem B0 B1 B2 B3 B4 B5 (3104 + i) = B0.getD i 0) ∧
    readMem (d6G3 E sg mem B0 B1 B2 B3 B4 B5) 3296 2048 = B1 ∧
    readMem (d6G3 E sg mem B0 B1 B2 B3 B4 B5) 5344 2048 = B2 ∧
    readMem (d6G3 E sg mem B0 B1 B2 B3 B4 B5) 7392 2048 = B3 ∧
    readMem (d6G3 E sg mem B0 B1 B2 B3 B4 B5) 9440 2048 = B4 ∧
    readMem (d6G3 E sg mem B0 B1 B2 B3 B4 B5) 11488 2048 = B5 ∧
    (∀ i, i < 48 → d6G3 E sg mem B0 B1 B2 B3 B4 B5 (13568 + i) = (E.toEnv.cd (sg + i)).toNat) ∧
    ∀ a, (a < 64 ∨ 96 ≤ a) → (a < 3104 ∨ 13616 ≤ a) → d6G3 E sg mem B0 B1 B2 B3 B4 B5 a = mem a := by
  refine ⟨?_, rm_of_getD _ _ _ _ l1 ?_, rm_of_getD _ _ _ _ l2 ?_, rm_of_getD _ _ _ _ l3 ?_, rm_of_getD _ _ _ _ l4 ?_,
    rm_of_getD _ _ _ _ l5 ?_, ?_, ?_⟩
  all_goals intro i hi
  all_goals simp only [d6G3, d5G3, d4G3, d3G3, d2G3, d1G3, d0G3, cdc]
  · memr
  · memr
  · memr
  · memr
  · memr
  · memr
  · memr
  · intro h2; memr

/-- A rejected hint section or a rejected polynomial: the frame returns the failure word. -/
theorem decode_rejectG3 (E : Env3) (impl helper : Nat) (C : HostCodeT E impl helper) (callee : List Nat → Env3)
    (SC : SelfCallG3 E helper callee) (sg : Nat) (hsg : sg < 2^64) (y2 y3 y4 y5 : Nat) (S : List Nat) (mem : Nat → Nat)
    (rds : Nat) (buf : List Nat)
    (h : hintsNoble .l65 (idxOf (cdOfL (kHint E.toEnv.cd sg))) (cntOf (cdOfL (kHint E.toEnv.cd sg))) = none ∨
      ∃ j, j < 5 ∧ ¬ ZRange (cdOfL (kPoly E.toEnv.cd sg j))) :
    RunEnd E ⟨61295, sg :: helper :: 0xf0d0 :: y2 :: y3 :: 766 :: 0xfdb52ce7 :: y4 :: y5 :: S, mem, rds⟩ buf
      (.ret (wordBytes FAILW)) := by
  obtain ⟨hh1, hh2⟩ := call_hintG3 E helper callee SC sg
  have P := fun j => call_polyG3 E helper callee SC sg j
  cases hn : hintsNoble .l65 (idxOf (cdOfL (kHint E.toEnv.cd sg))) (cntOf (cdOfL (kHint E.toEnv.cd sg))) with
  | none => exact rej0G3 E impl helper C sg hsg y2 y3 y4 y5 S mem rds buf (hh2 hn)
  | some hr =>
    obtain ⟨B0, c0, l0, -, -⟩ := hh1 hr hn
    by_cases z0 : ZRange (cdOfL (kPoly E.toEnv.cd sg 0))
    · obtain ⟨B1, c1, ok1, -⟩ := (P 0).1 z0
      by_cases z1 : ZRange (cdOfL (kPoly E.toEnv.cd sg 1))
      · obtain ⟨B2, c2, ok2, -⟩ := (P 1).1 z1
        by_cases z2 : ZRange (cdOfL (kPoly E.toEnv.cd sg 2))
        · obtain ⟨B3, c3, ok3, -⟩ := (P 2).1 z2
          by_cases z3 : ZRange (cdOfL (kPoly E.toEnv.cd sg 3))
          · obtain ⟨B4, c4, ok4, -⟩ := (P 3).1 z3
            by_cases z4 : ZRange (cdOfL (kPoly E.toEnv.cd sg 4))
            · exfalso
              rcases h with h | ⟨j, hj, hz⟩
              · rw [hn] at h; cases h
              · have : j = 0 ∨ j = 1 ∨ j = 2 ∨ j = 3 ∨ j = 4 := by omega
                rcases this with rfl | rfl | rfl | rfl | rfl
                · exact hz z0
                · exact hz z1
                · exact hz z2
                · exact hz z3
                · exact hz z4
            · exact rej5G3 E impl helper C sg hsg y2 y3 y4 y5 S mem rds buf B0 B1 B2 B3 B4 c0 l0 c1 ok1.1 c2 ok2.1
                c3 ok3.1 c4 ok4.1 ((P 4).2 z4)
          · exact rej4G3 E impl helper C sg hsg y2 y3 y4 y5 S mem rds buf B0 B1 B2 B3 c0 l0 c1 ok1.1 c2 ok2.1
              c3 ok3.1 ((P 3).2 z3)
        · exact rej3G3 E impl helper C sg hsg y2 y3 y4 y5 S mem rds buf B0 B1 B2 c0 l0 c1 ok1.1 c2 ok2.1
            ((P 2).2 z2)
      · exact rej2G3 E impl helper C sg hsg y2 y3 y4 y5 S mem rds buf B0 B1 c0 l0 c1 ok1.1 ((P 1).2 z1)
    · exact rej1G3 E impl helper C sg hsg y2 y3 y4 y5 S mem rds buf B0 c0 l0 ((P 0).2 z0)

/-- The hint section and the five polynomials accepted: the stage reaches 61648 with the mask words,
    the forward blocks and c̃ in place. -/
theorem decode_acceptG3 (E : Env3) (impl helper : Nat) (C : HostCodeT E impl helper) (callee : List Nat → Env3)
    (SC : SelfCallG3 E helper callee) (sg : Nat) (hsg : sg < 2^64) (y2 y3 y4 y5 : Nat) (S : List Nat) (mem : Nat → Nat)
    (hmem : ∀ a, mem a < 256) (rds : Nat) (buf : List Nat) (hr : Rows)
    (hn : hintsNoble .l65 (idxOf (cdOfL (kHint E.toEnv.cd sg))) (cntOf (cdOfL (kHint E.toEnv.cd sg))) = some hr)
    (hz : ∀ j, j < 5 → ZRange (cdOfL (kPoly E.toEnv.cd sg j))) :
    ∃ M o, Run E ⟨61295, sg :: helper :: 0xf0d0 :: y2 :: y3 :: 766 :: 0xfdb52ce7 :: y4 :: y5 :: S, mem, rds⟩ buf
        ⟨61648, 0x34e0 :: y2 :: y3 :: 766 :: 0xfdb52ce7 :: y4 :: y5 :: S, M, 2048⟩ o ∧
      (∀ a, M a < 256) ∧
      (∀ r, r < 6 → ∀ k, (wordAt M (3104 + 32 * r)).testBit k = (hr[r]?.getD (fun _ => false)) k) ∧
      (∀ j, j < 5 → BlockOK (zcoef (cdOfL (kPoly E.toEnv.cd sg j))) (readMem M (3296 + 2048 * j) 2048)) ∧
      (∀ i, i < 48 → M (13568 + i) = (E.toEnv.cd (sg + i)).toNat) ∧
      (∀ a, (a < 64 ∨ 96 ≤ a) → (a < 3104 ∨ 13616 ≤ a) → M a = mem a) ∧ wordAt M 64 = 0x5610 ∧
      wordAt M 13536 = 48 := by
  obtain ⟨B0, c0, l0, b0, hbits⟩ := (call_hintG3 E helper callee SC sg).1 hr hn
  obtain ⟨B1, c1, ok1, b1⟩ := (call_polyG3 E helper callee SC sg 0).1 (hz 0 (by omega))
  obtain ⟨B2, c2, ok2, b2⟩ := (call_polyG3 E helper callee SC sg 1).1 (hz 1 (by omega))
  obtain ⟨B3, c3, ok3, b3⟩ := (call_polyG3 E helper callee SC sg 2).1 (hz 2 (by omega))
  obtain ⟨B4, c4, ok4, b4⟩ := (call_polyG3 E helper callee SC sg 3).1 (hz 3 (by omega))
  obtain ⟨B5, c5, ok5, b5⟩ := (call_polyG3 E helper callee SC sg 4).1 (hz 4 (by omega))
  obtain ⟨m0, r1, r2, r3, r4, r5, mc, fr⟩ := d6G3_read E sg mem B0 B1 B2 B3 B4 B5 l0 ok1.1 ok2.1 ok3.1 ok4.1 ok5.1
  refine ⟨d6G3 E sg mem B0 B1 B2 B3 B4 B5, B5,
    decode_pathG3 E impl helper C sg hsg y2 y3 y4 y5 S mem rds buf B0 B1 B2 B3 B4 B5 c0 l0 c1 ok1.1 c2 ok2.1 c3 ok3.1
      c4 ok4.1 c5 ok5.1,
    d6G3_lt E sg mem hmem B0 B1 B2 B3 B4 B5 b0 b1 b2 b3 b4 b5, ?_, ?_, mc, fr, d6G3_fp E sg mem B0 B1 B2 B3 B4 B5,
    d6G3_len E sg mem B0 B1 B2 B3 B4 B5⟩
  · intro r hr6 k
    have e : wordAt (d6G3 E sg mem B0 B1 B2 B3 B4 B5) (3104 + 32 * r) = wordN 32 (fun x => B0.getD x 0) (32 * r) := by
      rw [wordAt_eq]
      apply wordN_shift
      intro i hi
      rw [show 3104 + 32 * r + i = 3104 + (32 * r + i) by omega]
      exact m0 _ (by omega)
    rw [e]
    exact hbits r hr6 k
  · intro j hj
    have : j = 0 ∨ j = 1 ∨ j = 2 ∨ j = 3 ∨ j = 4 := by omega
    rcases this with rfl | rfl | rfl | rfl | rfl
    · rw [show 3296 + 2048 * 0 = 3296 from rfl, r1]; exact ok1
    · rw [show 3296 + 2048 * 1 = 5344 from rfl, r2]; exact ok2
    · rw [show 3296 + 2048 * 2 = 7392 from rfl, r3]; exact ok3
    · rw [show 3296 + 2048 * 3 = 9440 from rfl, r4]; exact ok4
    · rw [show 3296 + 2048 * 4 = 11488 from rfl, r5]; exact ok5


end MLDSA.KS.Host
