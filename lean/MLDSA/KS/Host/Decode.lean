/- SPDX-License-Identifier: MIT
   The decode stage of the host of DFQ65X2 (`decode` of tail/DFQ65X2.sol, bytes [21652, 21962) of the
   runtime with the marker test at [21614, 21652)): the six calls of the forward kernel.

   The host copies the hint section of the signature behind a selector word and calls the kernel on
   these 93 bytes (`kHint`), then copies the first 3,248 bytes of the signature and calls the kernel on
   each of the five polynomials of the response behind the four selector bytes (`kPoly`). A call
   returns 192 or 2,048 bytes, or the 32-byte word 1 when the kernel rejects its input.

   decode_reject: when the hint section or one polynomial is rejected, the frame returns the failure
   word 0xffffffff, left aligned.
   decode_accept: otherwise the stage reaches 22039 with the six mask words at 3168, the five forward
   blocks at 3360, the 48 bytes of c̃ at 13632, and the rest of the memory unchanged outside
   [64, 96) and [3168, 13680).

   The calls are calls of the contract by itself: `SelfCall` states that the result of such a call is
   the result of a run of the code of the kernel in a fresh frame. -/
import MLDSA.KS.Host.Paths
import MLDSA.KS.Host.Mem
import MLDSA.KS.Hint.Spec
import MLDSA.KS.Dec.Link

namespace MLDSA.KS.Host
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Q MLDSA.KS.Fwd
open MLDSA.KS.Dec (bt ZRange zcoef selector)
open MLDSA.KS.Hint (idxOf cntOf)

/-- The code of the forward kernel in a call frame: dispatch, response decoder, record replay and
    hint decoder, at their places in the runtime of DFQ65X2. -/
structure KernelCode (E : Env3) : Prop where
  disp : Dec.DispX E
  resp : Dec.RespCode E 1037
  draw : Dec.DrawCode E 1037
  entry : Hint.HintEntry E 1037
  hint : CodeAt E.toEnv.code (1037 + 11305) Hint.hintBX
  dests : ∀ p, p ∈ Hint.hintDests → E.toEnv.jd (1037 + p) = true

/-- The calls of the contract by itself. `callee K` is the frame of a call with calldata K: it runs
    the code of the kernel, and a call of `fw` returns the bytes that a run of this frame returns. -/
structure SelfCall (E : Env3) (fw : Nat) (callee : List Nat → Env3) : Prop where
  cd : ∀ K, (callee K).toEnv.cd = cdOfL K
  size : ∀ K, (callee K).cdsize = K.length
  code : ∀ K, KernelCode (callee K)
  ret : ∀ K B m', Reach3 (callee K) (.run ⟨0, [], fun _ => 0, 0⟩, 0) (.ret B, m') →
    E.toEnv.call fw K = some B ∧ ∀ v ∈ B, v < 256

/-- The selector word of a kernel call. -/
abbrev SELW : Nat := 0xface650100000000000000000000000000000000000000000000000000000000

/-- The calldata of the hint call: the selector word, then the 61 bytes of the hint section, which
    starts at byte 3248 of the signature. `sg` is the calldata offset of the signature. -/
def kHint (cd : Nat → UInt8) (sg : Nat) : List Nat :=
  (List.range 93).map fun i => if i < 32 then bt i SELW else (cd (sg + 3216 + i)).toNat

/-- The calldata of the call for polynomial j of the response: the four selector bytes, then its 640
    bytes, which start at byte 48 + 640 j of the signature. -/
def kPoly (cd : Nat → UInt8) (sg j : Nat) : List Nat :=
  (List.range 644).map fun i => if i < 4 then bt (28 + i) 0xface6501 else (cd (sg + 44 + 640 * j + i)).toNat

theorem kHint_len (cd : Nat → UInt8) (sg : Nat) : (kHint cd sg).length = 93 := by simp [kHint]

theorem kPoly_len (cd : Nat → UInt8) (sg j : Nat) : (kPoly cd sg j).length = 644 := by simp [kPoly]

theorem kHint_lt (cd : Nat → UInt8) (sg : Nat) : ∀ v ∈ kHint cd sg, v < 256 := by
  apply map_lt
  intro i
  split
  · exact Rec.bt_lt _ _
  · exact UInt8.toNat_lt _

theorem kPoly_lt (cd : Nat → UInt8) (sg j : Nat) : ∀ v ∈ kPoly cd sg j, v < 256 := by
  apply map_lt
  intro i
  split
  · exact Rec.bt_lt _ _
  · exact UInt8.toNat_lt _

theorem kHint_sel (cd : Nat → UInt8) (sg : Nat) : selector (cdOfL (kHint cd sg)) = 0xface6501 := by
  have e : cdword (cdOfL (kHint cd sg)) 0 = SELW := by
    show wordAt (fun a => (cdOfL (kHint cd sg) a).toNat) 0 = SELW
    apply Rec.wordAt_bytes _ _ _ (by decide)
    intro j hj
    show (cdOfL (kHint cd sg) (0 + j)).toNat = _
    rw [Nat.zero_add, Rec.cdOfL_toNat _ (kHint_lt cd sg)]
    unfold kHint
    rw [getD_range_map 93 _ j (by omega), if_pos hj]
  show wshr 224 (cdword (cdOfL (kHint cd sg)) 0) = 0xface6501
  rw [e]
  decide

theorem kPoly_sel (cd : Nat → UInt8) (sg j : Nat) : selector (cdOfL (kPoly cd sg j)) = 0xface6501 := by
  show wshr 224 (wordAt (fun a => (cdOfL (kPoly cd sg j) a).toNat) 0) = 0xface6501
  rw [sel_bytes _ (fun x => UInt8.toNat_lt _)]
  have e : wordN 4 (fun a => (cdOfL (kPoly cd sg j) a).toNat) 0 = wordN 4 (fun i => bt (28 + i) 0xface6501) 0 := by
    apply wordN_congr
    intro i hi
    show (cdOfL (kPoly cd sg j) (0 + i)).toNat = bt (28 + (0 + i)) 0xface6501
    rw [Nat.zero_add, Rec.cdOfL_toNat _ (kPoly_lt cd sg j)]
    unfold kPoly
    rw [getD_range_map 644 _ i (by omega), if_pos hi]
  rw [e]
  decide

/-- Past its last byte the calldata of a call reads as zero. -/
theorem cdOfL_out (K : List Nat) (i : Nat) (h : K.length ≤ i) : cdOfL K i = 0 := by
  show UInt8.ofNat (K.getD i 0) = 0
  rw [List.getD_eq_getElem?_getD, List.getElem?_eq_none h]
  rfl

/-- The call of the kernel on the hint section. -/
theorem call_hint (E : Env3) (fw : Nat) (callee : List Nat → Env3) (SC : SelfCall E fw callee) (sg : Nat) :
    (∀ h, hintsNoble .l65 (idxOf (cdOfL (kHint E.toEnv.cd sg))) (cntOf (cdOfL (kHint E.toEnv.cd sg))) = some h →
      ∃ B, E.toEnv.call fw (kHint E.toEnv.cd sg) = some B ∧ B.length = 192 ∧ (∀ v ∈ B, v < 256) ∧
        ∀ r, r < 6 → ∀ k, (wordN 32 (fun x => B.getD x 0) (32 * r)).testBit k = (h[r]?.getD (fun _ => false)) k) ∧
    (hintsNoble .l65 (idxOf (cdOfL (kHint E.toEnv.cd sg))) (cntOf (cdOfL (kHint E.toEnv.cd sg))) = none →
      E.toEnv.call fw (kHint E.toEnv.cd sg) = some (wordBytes 1)) := by
  have K := SC.code (kHint E.toEnv.cd sg)
  obtain ⟨r1, r2⟩ := Hint.dfq65x2_hints_noble (callee (kHint E.toEnv.cd sg)) K.disp K.entry K.hint K.dests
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
theorem call_poly (E : Env3) (fw : Nat) (callee : List Nat → Env3) (SC : SelfCall E fw callee) (sg j : Nat) :
    (ZRange (cdOfL (kPoly E.toEnv.cd sg j)) →
      ∃ B, E.toEnv.call fw (kPoly E.toEnv.cd sg j) = some B ∧ BlockOK (zcoef (cdOfL (kPoly E.toEnv.cd sg j))) B ∧
        ∀ v ∈ B, v < 256) ∧
    (¬ ZRange (cdOfL (kPoly E.toEnv.cd sg j)) → E.toEnv.call fw (kPoly E.toEnv.cd sg j) = some (wordBytes 1)) := by
  have K := SC.code (kPoly E.toEnv.cd sg j)
  obtain ⟨r1, r2⟩ := Dec.dfq65x2_response (callee (kPoly E.toEnv.cd sg j)) K.disp K.resp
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

abbrev cdc (E : Env3) (n off : Nat) : List Nat := (List.range n).map fun i => (E.toEnv.cd (off + i)).toNat

abbrev d0 (E : Env3) (sg : Nat) (mem : Nat → Nat) : Nat → Nat :=
  mstore (writeMem mem 0xc60 (cdc E 93 (wadd sg 0xc90))) 0xc60
    0xface650100000000000000000000000000000000000000000000000000000000
abbrev d1 (E : Env3) (sg : Nat) (mem : Nat → Nat) (o0 : List Nat) : Nat → Nat :=
  mstore (writeMem (writeMem (d0 E sg mem) 0xc60 (o0.take 192)) 0x2340 (cdc E 0xcb0 sg)) 0x2350 0xface6501
abbrev d2 (E : Env3) (sg : Nat) (mem : Nat → Nat) (o0 o1 : List Nat) : Nat → Nat :=
  mstore (writeMem (d1 E sg mem o0) 0xd20 (o1.take 0x800)) 0x25d0 0xface6501
abbrev d3 (E : Env3) (sg : Nat) (mem : Nat → Nat) (o0 o1 o2 : List Nat) : Nat → Nat :=
  mstore (writeMem (d2 E sg mem o0 o1) 0x1520 (o2.take 0x800)) 0x2850 0xface6501
abbrev d4 (E : Env3) (sg : Nat) (mem : Nat → Nat) (o0 o1 o2 o3 : List Nat) : Nat → Nat :=
  mstore (writeMem (d3 E sg mem o0 o1 o2) 0x1d20 (o3.take 0x800)) 0x2ad0 0xface6501
abbrev d5 (E : Env3) (sg : Nat) (mem : Nat → Nat) (o0 o1 o2 o3 o4 : List Nat) : Nat → Nat :=
  mstore (writeMem (d4 E sg mem o0 o1 o2 o3) 0x2520 (o4.take 0x800)) 0x2d50 0xface6501
abbrev d6 (E : Env3) (sg : Nat) (mem : Nat → Nat) (o0 o1 o2 o3 o4 o5 : List Nat) : Nat → Nat :=
  mstore (writeMem (mstore (writeMem (d5 E sg mem o0 o1 o2 o3 o4) 0x2d20 (o5.take 0x800)) 64 0x5650) 0x3540
    (cdc E 48 sg)) 0x3520 48

/-- The input of the hint call. -/
theorem in0 (E : Env3) (sg : Nat) (hsg : sg < 2^64) (mem : Nat → Nat) :
    readMem (d0 E sg mem) 0xc60 93 = kHint E.toEnv.cd sg := by
  apply rm_of_getD _ _ _ _ (kHint_len _ _)
  intro i hi
  unfold kHint
  rw [getD_range_map 93 _ i hi]
  simp only [d0, cdc]
  by_cases h : i < 32
  · rw [if_pos h]; memr
  · rw [if_neg h, Rec.wadd_small sg 0xc90 (by omega)]; memr

theorem bt_idx (a b v : Nat) (h : a = b) : bt a v = bt b v := by rw [h]

theorem cd_idx (cd : Nat → UInt8) (a b : Nat) (h : a = b) : (cd a).toNat = (cd b).toNat := by rw [h]

/-- Closes a read of calldata bytes or selector bytes up to the arithmetic of the index. -/
macro "idx" : tactic => `(tactic| first | exact bt_idx _ _ _ (by omega) | exact cd_idx _ _ _ (by omega))

theorem in1 (E : Env3) (sg : Nat) (mem : Nat → Nat) (o0 : List Nat) :
    readMem (d1 E sg mem o0) 0x236c 644 = kPoly E.toEnv.cd sg 0 := by
  apply rm_of_getD _ _ _ _ (kPoly_len _ _ _)
  intro i hi
  unfold kPoly
  rw [getD_range_map 644 _ i hi]
  simp only [d1, cdc]
  by_cases h : i < 4
  · rw [if_pos h]; memr; idx
  · rw [if_neg h]; memr; idx

theorem in2 (E : Env3) (sg : Nat) (mem : Nat → Nat) (o0 o1 : List Nat) :
    readMem (d2 E sg mem o0 o1) 0x25ec 644 = kPoly E.toEnv.cd sg 1 := by
  apply rm_of_getD _ _ _ _ (kPoly_len _ _ _)
  intro i hi
  unfold kPoly
  rw [getD_range_map 644 _ i hi]
  simp only [d2, d1, cdc]
  by_cases h : i < 4
  · rw [if_pos h]; memr; idx
  · rw [if_neg h]; memr; idx

theorem in3 (E : Env3) (sg : Nat) (mem : Nat → Nat) (o0 o1 o2 : List Nat) :
    readMem (d3 E sg mem o0 o1 o2) 0x286c 644 = kPoly E.toEnv.cd sg 2 := by
  apply rm_of_getD _ _ _ _ (kPoly_len _ _ _)
  intro i hi
  unfold kPoly
  rw [getD_range_map 644 _ i hi]
  simp only [d3, d2, d1, cdc]
  by_cases h : i < 4
  · rw [if_pos h]; memr; idx
  · rw [if_neg h]; memr; idx

theorem in4 (E : Env3) (sg : Nat) (mem : Nat → Nat) (o0 o1 o2 o3 : List Nat) :
    readMem (d4 E sg mem o0 o1 o2 o3) 0x2aec 644 = kPoly E.toEnv.cd sg 3 := by
  apply rm_of_getD _ _ _ _ (kPoly_len _ _ _)
  intro i hi
  unfold kPoly
  rw [getD_range_map 644 _ i hi]
  simp only [d4, d3, d2, d1, cdc]
  by_cases h : i < 4
  · rw [if_pos h]; memr; idx
  · rw [if_neg h]; memr; idx

theorem in5 (E : Env3) (sg : Nat) (mem : Nat → Nat) (o0 o1 o2 o3 o4 : List Nat) :
    readMem (d5 E sg mem o0 o1 o2 o3 o4) 0x2d6c 644 = kPoly E.toEnv.cd sg 4 := by
  apply rm_of_getD _ _ _ _ (kPoly_len _ _ _)
  intro i hi
  unfold kPoly
  rw [getD_range_map 644 _ i hi]
  simp only [d5, d4, d3, d2, d1, cdc]
  by_cases h : i < 4
  · rw [if_pos h]; memr; idx
  · rw [if_neg h]; memr; idx


/-! The paths, on the inputs and outputs of the calls. -/

/-- The failure word 0xffffffff, left aligned. -/
abbrev FAILW : Nat := 0xffffffff00000000000000000000000000000000000000000000000000000000

/-- The word returned on a rejection. -/
theorem fail_ret (M : Nat → Nat) :
    readMem (mstore M 0 (wshl 224 (wxor 0xffffffff (wmul (if (if 0 = 0 then 1 else 0) = 0 then 1 else 0) 0xfdb52ce7))))
      0 32 = wordBytes FAILW := by
  rw [rm_mstore]
  rfl

/-- The marker test on the rejection word of the kernel. -/
theorem marker (M : Nat → Nat) : wsub (wordAt (writeMem M 0 (List.take 32 (List.drop 0 (wordBytes 1)))) 0) 1 = 0 := by
  rw [show List.take 32 (List.drop 0 (wordBytes 1)) = wordBytes 1 from by decide, wordAt_wb M 0 1 (by decide)]
  decide

/-- The kernel rejects the hint section. -/
theorem rej0 (E : Env3) (impl helper hash fw : Nat) (C : HostCode E impl helper hash fw) (sg : Nat) (hsg : sg < 2^64)
    (y2 y3 y4 y5 : Nat) (S : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat)
    (cr : E.toEnv.call fw (kHint E.toEnv.cd sg) = some (wordBytes 1)) :
    RunEnd E ⟨21652, sg :: fw :: 0x5617 :: y2 :: y3 :: y4 :: 980 :: 0xfdb52ce7 :: y5 :: S, mem, rds⟩ buf (.ret (wordBytes FAILW)) := by
  have r := pReject0 E impl helper hash fw C sg fw y2 y3 y4 y5 S mem rds buf (wordBytes 1)
    (by show E.toEnv.call fw (readMem (d0 E sg mem) 0xc60 93) = _; rw [in0 E sg hsg mem]; exact cr) (by decide) (by decide) (by decide) (marker _)
  rw [fail_ret] at r
  exact r

/-- The kernel rejects polynomial 0 of the response. -/
theorem rej1 (E : Env3) (impl helper hash fw : Nat) (C : HostCode E impl helper hash fw) (sg : Nat) (hsg : sg < 2^64)
    (y2 y3 y4 y5 : Nat) (S : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat) (B0 : List Nat)
    (c0 : E.toEnv.call fw (kHint E.toEnv.cd sg) = some B0) (l0 : B0.length = 192)
    (cr : E.toEnv.call fw (kPoly E.toEnv.cd sg 0) = some (wordBytes 1)) :
    RunEnd E ⟨21652, sg :: fw :: 0x5617 :: y2 :: y3 :: y4 :: 980 :: 0xfdb52ce7 :: y5 :: S, mem, rds⟩ buf (.ret (wordBytes FAILW)) := by
  have r := pReject1 E impl helper hash fw C sg fw y2 y3 y4 y5 S mem rds buf B0 (wordBytes 1)
    (by show E.toEnv.call fw (readMem (d0 E sg mem) 0xc60 93) = _; rw [in0 E sg hsg mem]; exact c0) (by rw [l0]; decide)
    (by show E.toEnv.call fw (readMem (d1 E sg mem B0) 0x236c 644) = _; rw [in1 E sg mem B0]; exact cr) (by decide) (by decide) (by decide) (marker _)
  rw [fail_ret] at r
  exact r

/-- The kernel rejects polynomial 1 of the response. -/
theorem rej2 (E : Env3) (impl helper hash fw : Nat) (C : HostCode E impl helper hash fw) (sg : Nat) (hsg : sg < 2^64)
    (y2 y3 y4 y5 : Nat) (S : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat) (B0 B1 : List Nat)
    (c0 : E.toEnv.call fw (kHint E.toEnv.cd sg) = some B0) (l0 : B0.length = 192)
    (c1 : E.toEnv.call fw (kPoly E.toEnv.cd sg 0) = some B1) (l1 : B1.length = 2048)
    (cr : E.toEnv.call fw (kPoly E.toEnv.cd sg 1) = some (wordBytes 1)) :
    RunEnd E ⟨21652, sg :: fw :: 0x5617 :: y2 :: y3 :: y4 :: 980 :: 0xfdb52ce7 :: y5 :: S, mem, rds⟩ buf (.ret (wordBytes FAILW)) := by
  have r := pReject2 E impl helper hash fw C sg fw y2 y3 y4 y5 S mem rds buf B0 B1 (wordBytes 1)
    (by show E.toEnv.call fw (readMem (d0 E sg mem) 0xc60 93) = _; rw [in0 E sg hsg mem]; exact c0) (by rw [l0]; decide)
    (by show E.toEnv.call fw (readMem (d1 E sg mem B0) 0x236c 644) = _; rw [in1 E sg mem B0]; exact c1) (by rw [l1]; decide)
    (by show E.toEnv.call fw (readMem (d2 E sg mem B0 B1) 0x25ec 644) = _; rw [in2 E sg mem B0 B1]; exact cr) (by decide) (by decide) (by decide) (marker _)
  rw [fail_ret] at r
  exact r

/-- The kernel rejects polynomial 2 of the response. -/
theorem rej3 (E : Env3) (impl helper hash fw : Nat) (C : HostCode E impl helper hash fw) (sg : Nat) (hsg : sg < 2^64)
    (y2 y3 y4 y5 : Nat) (S : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat) (B0 B1 B2 : List Nat)
    (c0 : E.toEnv.call fw (kHint E.toEnv.cd sg) = some B0) (l0 : B0.length = 192)
    (c1 : E.toEnv.call fw (kPoly E.toEnv.cd sg 0) = some B1) (l1 : B1.length = 2048)
    (c2 : E.toEnv.call fw (kPoly E.toEnv.cd sg 1) = some B2) (l2 : B2.length = 2048)
    (cr : E.toEnv.call fw (kPoly E.toEnv.cd sg 2) = some (wordBytes 1)) :
    RunEnd E ⟨21652, sg :: fw :: 0x5617 :: y2 :: y3 :: y4 :: 980 :: 0xfdb52ce7 :: y5 :: S, mem, rds⟩ buf (.ret (wordBytes FAILW)) := by
  have r := pReject3 E impl helper hash fw C sg fw y2 y3 y4 y5 S mem rds buf B0 B1 B2 (wordBytes 1)
    (by show E.toEnv.call fw (readMem (d0 E sg mem) 0xc60 93) = _; rw [in0 E sg hsg mem]; exact c0) (by rw [l0]; decide)
    (by show E.toEnv.call fw (readMem (d1 E sg mem B0) 0x236c 644) = _; rw [in1 E sg mem B0]; exact c1) (by rw [l1]; decide)
    (by show E.toEnv.call fw (readMem (d2 E sg mem B0 B1) 0x25ec 644) = _; rw [in2 E sg mem B0 B1]; exact c2) (by rw [l2]; decide)
    (by show E.toEnv.call fw (readMem (d3 E sg mem B0 B1 B2) 0x286c 644) = _; rw [in3 E sg mem B0 B1 B2]; exact cr) (by decide) (by decide) (by decide) (marker _)
  rw [fail_ret] at r
  exact r

/-- The kernel rejects polynomial 3 of the response. -/
theorem rej4 (E : Env3) (impl helper hash fw : Nat) (C : HostCode E impl helper hash fw) (sg : Nat) (hsg : sg < 2^64)
    (y2 y3 y4 y5 : Nat) (S : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat) (B0 B1 B2 B3 : List Nat)
    (c0 : E.toEnv.call fw (kHint E.toEnv.cd sg) = some B0) (l0 : B0.length = 192)
    (c1 : E.toEnv.call fw (kPoly E.toEnv.cd sg 0) = some B1) (l1 : B1.length = 2048)
    (c2 : E.toEnv.call fw (kPoly E.toEnv.cd sg 1) = some B2) (l2 : B2.length = 2048)
    (c3 : E.toEnv.call fw (kPoly E.toEnv.cd sg 2) = some B3) (l3 : B3.length = 2048)
    (cr : E.toEnv.call fw (kPoly E.toEnv.cd sg 3) = some (wordBytes 1)) :
    RunEnd E ⟨21652, sg :: fw :: 0x5617 :: y2 :: y3 :: y4 :: 980 :: 0xfdb52ce7 :: y5 :: S, mem, rds⟩ buf (.ret (wordBytes FAILW)) := by
  have r := pReject4 E impl helper hash fw C sg fw y2 y3 y4 y5 S mem rds buf B0 B1 B2 B3 (wordBytes 1)
    (by show E.toEnv.call fw (readMem (d0 E sg mem) 0xc60 93) = _; rw [in0 E sg hsg mem]; exact c0) (by rw [l0]; decide)
    (by show E.toEnv.call fw (readMem (d1 E sg mem B0) 0x236c 644) = _; rw [in1 E sg mem B0]; exact c1) (by rw [l1]; decide)
    (by show E.toEnv.call fw (readMem (d2 E sg mem B0 B1) 0x25ec 644) = _; rw [in2 E sg mem B0 B1]; exact c2) (by rw [l2]; decide)
    (by show E.toEnv.call fw (readMem (d3 E sg mem B0 B1 B2) 0x286c 644) = _; rw [in3 E sg mem B0 B1 B2]; exact c3) (by rw [l3]; decide)
    (by show E.toEnv.call fw (readMem (d4 E sg mem B0 B1 B2 B3) 0x2aec 644) = _; rw [in4 E sg mem B0 B1 B2 B3]; exact cr) (by decide) (by decide) (by decide) (marker _)
  rw [fail_ret] at r
  exact r

/-- The kernel rejects polynomial 4 of the response. -/
theorem rej5 (E : Env3) (impl helper hash fw : Nat) (C : HostCode E impl helper hash fw) (sg : Nat) (hsg : sg < 2^64)
    (y2 y3 y4 y5 : Nat) (S : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat) (B0 B1 B2 B3 B4 : List Nat)
    (c0 : E.toEnv.call fw (kHint E.toEnv.cd sg) = some B0) (l0 : B0.length = 192)
    (c1 : E.toEnv.call fw (kPoly E.toEnv.cd sg 0) = some B1) (l1 : B1.length = 2048)
    (c2 : E.toEnv.call fw (kPoly E.toEnv.cd sg 1) = some B2) (l2 : B2.length = 2048)
    (c3 : E.toEnv.call fw (kPoly E.toEnv.cd sg 2) = some B3) (l3 : B3.length = 2048)
    (c4 : E.toEnv.call fw (kPoly E.toEnv.cd sg 3) = some B4) (l4 : B4.length = 2048)
    (cr : E.toEnv.call fw (kPoly E.toEnv.cd sg 4) = some (wordBytes 1)) :
    RunEnd E ⟨21652, sg :: fw :: 0x5617 :: y2 :: y3 :: y4 :: 980 :: 0xfdb52ce7 :: y5 :: S, mem, rds⟩ buf (.ret (wordBytes FAILW)) := by
  have r := pReject5 E impl helper hash fw C sg fw y2 y3 y4 y5 S mem rds buf B0 B1 B2 B3 B4 (wordBytes 1)
    (by show E.toEnv.call fw (readMem (d0 E sg mem) 0xc60 93) = _; rw [in0 E sg hsg mem]; exact c0) (by rw [l0]; decide)
    (by show E.toEnv.call fw (readMem (d1 E sg mem B0) 0x236c 644) = _; rw [in1 E sg mem B0]; exact c1) (by rw [l1]; decide)
    (by show E.toEnv.call fw (readMem (d2 E sg mem B0 B1) 0x25ec 644) = _; rw [in2 E sg mem B0 B1]; exact c2) (by rw [l2]; decide)
    (by show E.toEnv.call fw (readMem (d3 E sg mem B0 B1 B2) 0x286c 644) = _; rw [in3 E sg mem B0 B1 B2]; exact c3) (by rw [l3]; decide)
    (by show E.toEnv.call fw (readMem (d4 E sg mem B0 B1 B2 B3) 0x2aec 644) = _; rw [in4 E sg mem B0 B1 B2 B3]; exact c4) (by rw [l4]; decide)
    (by show E.toEnv.call fw (readMem (d5 E sg mem B0 B1 B2 B3 B4) 0x2d6c 644) = _; rw [in5 E sg mem B0 B1 B2 B3 B4]; exact cr) (by decide) (by decide) (by decide) (marker _)
  rw [fail_ret] at r
  exact r

/-- The six calls accepted: the path to 22039. -/
theorem decode_path (E : Env3) (impl helper hash fw : Nat) (C : HostCode E impl helper hash fw) (sg : Nat) (hsg : sg < 2^64)
    (y2 y3 y4 y5 : Nat) (S : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat) (B0 B1 B2 B3 B4 B5 : List Nat)
    (c0 : E.toEnv.call fw (kHint E.toEnv.cd sg) = some B0) (l0 : B0.length = 192)
    (c1 : E.toEnv.call fw (kPoly E.toEnv.cd sg 0) = some B1) (l1 : B1.length = 2048)
    (c2 : E.toEnv.call fw (kPoly E.toEnv.cd sg 1) = some B2) (l2 : B2.length = 2048)
    (c3 : E.toEnv.call fw (kPoly E.toEnv.cd sg 2) = some B3) (l3 : B3.length = 2048)
    (c4 : E.toEnv.call fw (kPoly E.toEnv.cd sg 3) = some B4) (l4 : B4.length = 2048)
    (c5 : E.toEnv.call fw (kPoly E.toEnv.cd sg 4) = some B5) (l5 : B5.length = 2048) :
    Run E ⟨21652, sg :: fw :: 0x5617 :: y2 :: y3 :: y4 :: 980 :: 0xfdb52ce7 :: y5 :: S, mem, rds⟩ buf
      ⟨22039, 0x3520 :: y2 :: y3 :: y4 :: 980 :: 0xfdb52ce7 :: y5 :: S, d6 E sg mem B0 B1 B2 B3 B4 B5, 2048⟩ B5 := by
  have r := pDecode E impl helper hash fw C sg fw y2 y3 y4 y5 S mem rds buf B0 B1 B2 B3 B4 B5
    (by show E.toEnv.call fw (readMem (d0 E sg mem) 0xc60 93) = _; rw [in0 E sg hsg mem]; exact c0) (by rw [l0]; decide)
    (by show E.toEnv.call fw (readMem (d1 E sg mem B0) 0x236c 644) = _; rw [in1 E sg mem B0]; exact c1) (by rw [l1]; decide)
    (by show E.toEnv.call fw (readMem (d2 E sg mem B0 B1) 0x25ec 644) = _; rw [in2 E sg mem B0 B1]; exact c2) (by rw [l2]; decide)
    (by show E.toEnv.call fw (readMem (d3 E sg mem B0 B1 B2) 0x286c 644) = _; rw [in3 E sg mem B0 B1 B2]; exact c3) (by rw [l3]; decide)
    (by show E.toEnv.call fw (readMem (d4 E sg mem B0 B1 B2 B3) 0x2aec 644) = _; rw [in4 E sg mem B0 B1 B2 B3]; exact c4) (by rw [l4]; decide)
    (by show E.toEnv.call fw (readMem (d5 E sg mem B0 B1 B2 B3 B4) 0x2d6c 644) = _; rw [in5 E sg mem B0 B1 B2 B3 B4]; exact c5) (by rw [l5]; decide)
  rw [l5] at r
  exact r

/-! The memory after the six calls. -/

/- A lemma on MSTORE is not tried on a write of another kind by unfolding both. -/
attribute [local irreducible] mstore writeMem readMem

theorem d6_lt (E : Env3) (sg : Nat) (mem : Nat → Nat) (hmem : ∀ a, mem a < 256) (B0 B1 B2 B3 B4 B5 : List Nat)
    (b0 : ∀ v ∈ B0, v < 256) (b1 : ∀ v ∈ B1, v < 256) (b2 : ∀ v ∈ B2, v < 256) (b3 : ∀ v ∈ B3, v < 256)
    (b4 : ∀ v ∈ B4, v < 256) (b5 : ∀ v ∈ B5, v < 256) : ∀ a, d6 E sg mem B0 B1 B2 B3 B4 B5 a < 256 := by
  simp only [d6, d5, d4, d3, d2, d1, d0, cdc]
  repeat (first
    | exact hmem
    | apply Rec.mstore_lt
    | apply Rec.wm_lt
    | apply cdc_lt
    | (apply take_lt; assumption))


/-- The free pointer after the decode stage: the decode reserves its arena up to 0x5650. -/
theorem d6_fp (E : Env3) (sg : Nat) (mem : Nat → Nat) (B0 B1 B2 B3 B4 B5 : List Nat) :
    wordAt (d6 E sg mem B0 B1 B2 B3 B4 B5) 64 = 0x5650 := by
  apply Rec.wordAt_bytes _ _ _ (by decide)
  intro j hj
  simp only [d6]
  memr
/-- The length word of c̃, 48, is at 13600. -/
theorem d6_len (E : Env3) (sg : Nat) (mem : Nat → Nat) (B0 B1 B2 B3 B4 B5 : List Nat) :
    wordAt (d6 E sg mem B0 B1 B2 B3 B4 B5) 13600 = 48 :=
  Rec.wordAt_mstore _ _ _ (by decide)

/-- The mask words, the five blocks and c̃ in the memory after the six calls, and the memory that
    the stage leaves unchanged. -/
theorem d6_read (E : Env3) (sg : Nat) (mem : Nat → Nat) (B0 B1 B2 B3 B4 B5 : List Nat) (l0 : B0.length = 192)
    (l1 : B1.length = 2048) (l2 : B2.length = 2048) (l3 : B3.length = 2048) (l4 : B4.length = 2048)
    (l5 : B5.length = 2048) :
    (∀ i, i < 192 → d6 E sg mem B0 B1 B2 B3 B4 B5 (3168 + i) = B0.getD i 0) ∧
    readMem (d6 E sg mem B0 B1 B2 B3 B4 B5) 3360 2048 = B1 ∧
    readMem (d6 E sg mem B0 B1 B2 B3 B4 B5) 5408 2048 = B2 ∧
    readMem (d6 E sg mem B0 B1 B2 B3 B4 B5) 7456 2048 = B3 ∧
    readMem (d6 E sg mem B0 B1 B2 B3 B4 B5) 9504 2048 = B4 ∧
    readMem (d6 E sg mem B0 B1 B2 B3 B4 B5) 11552 2048 = B5 ∧
    (∀ i, i < 48 → d6 E sg mem B0 B1 B2 B3 B4 B5 (13632 + i) = (E.toEnv.cd (sg + i)).toNat) ∧
    ∀ a, (a < 64 ∨ 96 ≤ a) → (a < 3168 ∨ 13680 ≤ a) → d6 E sg mem B0 B1 B2 B3 B4 B5 a = mem a := by
  refine ⟨?_, rm_of_getD _ _ _ _ l1 ?_, rm_of_getD _ _ _ _ l2 ?_, rm_of_getD _ _ _ _ l3 ?_, rm_of_getD _ _ _ _ l4 ?_,
    rm_of_getD _ _ _ _ l5 ?_, ?_, ?_⟩
  all_goals intro i hi
  all_goals simp only [d6, d5, d4, d3, d2, d1, d0, cdc]
  · memr
  · memr
  · memr
  · memr
  · memr
  · memr
  · memr
  · intro h2; memr

/-- A rejected hint section or a rejected polynomial: the frame returns the failure word. -/
theorem decode_reject (E : Env3) (impl helper hash fw : Nat) (C : HostCode E impl helper hash fw) (callee : List Nat → Env3)
    (SC : SelfCall E fw callee) (sg : Nat) (hsg : sg < 2^64) (y2 y3 y4 y5 : Nat) (S : List Nat) (mem : Nat → Nat)
    (rds : Nat) (buf : List Nat)
    (h : hintsNoble .l65 (idxOf (cdOfL (kHint E.toEnv.cd sg))) (cntOf (cdOfL (kHint E.toEnv.cd sg))) = none ∨
      ∃ j, j < 5 ∧ ¬ ZRange (cdOfL (kPoly E.toEnv.cd sg j))) :
    RunEnd E ⟨21652, sg :: fw :: 0x5617 :: y2 :: y3 :: y4 :: 980 :: 0xfdb52ce7 :: y5 :: S, mem, rds⟩ buf
      (.ret (wordBytes FAILW)) := by
  obtain ⟨hh1, hh2⟩ := call_hint E fw callee SC sg
  have P := fun j => call_poly E fw callee SC sg j
  cases hn : hintsNoble .l65 (idxOf (cdOfL (kHint E.toEnv.cd sg))) (cntOf (cdOfL (kHint E.toEnv.cd sg))) with
  | none => exact rej0 E impl helper hash fw C sg hsg y2 y3 y4 y5 S mem rds buf (hh2 hn)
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
            · exact rej5 E impl helper hash fw C sg hsg y2 y3 y4 y5 S mem rds buf B0 B1 B2 B3 B4 c0 l0 c1 ok1.1 c2 ok2.1
                c3 ok3.1 c4 ok4.1 ((P 4).2 z4)
          · exact rej4 E impl helper hash fw C sg hsg y2 y3 y4 y5 S mem rds buf B0 B1 B2 B3 c0 l0 c1 ok1.1 c2 ok2.1
              c3 ok3.1 ((P 3).2 z3)
        · exact rej3 E impl helper hash fw C sg hsg y2 y3 y4 y5 S mem rds buf B0 B1 B2 c0 l0 c1 ok1.1 c2 ok2.1
            ((P 2).2 z2)
      · exact rej2 E impl helper hash fw C sg hsg y2 y3 y4 y5 S mem rds buf B0 B1 c0 l0 c1 ok1.1 ((P 1).2 z1)
    · exact rej1 E impl helper hash fw C sg hsg y2 y3 y4 y5 S mem rds buf B0 c0 l0 ((P 0).2 z0)

/-- The hint section and the five polynomials accepted: the stage reaches 22039 with the mask words,
    the forward blocks and c̃ in place. -/
theorem decode_accept (E : Env3) (impl helper hash fw : Nat) (C : HostCode E impl helper hash fw) (callee : List Nat → Env3)
    (SC : SelfCall E fw callee) (sg : Nat) (hsg : sg < 2^64) (y2 y3 y4 y5 : Nat) (S : List Nat) (mem : Nat → Nat)
    (hmem : ∀ a, mem a < 256) (rds : Nat) (buf : List Nat) (hr : Rows)
    (hn : hintsNoble .l65 (idxOf (cdOfL (kHint E.toEnv.cd sg))) (cntOf (cdOfL (kHint E.toEnv.cd sg))) = some hr)
    (hz : ∀ j, j < 5 → ZRange (cdOfL (kPoly E.toEnv.cd sg j))) :
    ∃ M o, Run E ⟨21652, sg :: fw :: 0x5617 :: y2 :: y3 :: y4 :: 980 :: 0xfdb52ce7 :: y5 :: S, mem, rds⟩ buf
        ⟨22039, 0x3520 :: y2 :: y3 :: y4 :: 980 :: 0xfdb52ce7 :: y5 :: S, M, 2048⟩ o ∧
      (∀ a, M a < 256) ∧
      (∀ r, r < 6 → ∀ k, (wordAt M (3168 + 32 * r)).testBit k = (hr[r]?.getD (fun _ => false)) k) ∧
      (∀ j, j < 5 → BlockOK (zcoef (cdOfL (kPoly E.toEnv.cd sg j))) (readMem M (3360 + 2048 * j) 2048)) ∧
      (∀ i, i < 48 → M (13632 + i) = (E.toEnv.cd (sg + i)).toNat) ∧
      (∀ a, (a < 64 ∨ 96 ≤ a) → (a < 3168 ∨ 13680 ≤ a) → M a = mem a) ∧ wordAt M 64 = 0x5650 ∧
      wordAt M 13600 = 48 := by
  obtain ⟨B0, c0, l0, b0, hbits⟩ := (call_hint E fw callee SC sg).1 hr hn
  obtain ⟨B1, c1, ok1, b1⟩ := (call_poly E fw callee SC sg 0).1 (hz 0 (by omega))
  obtain ⟨B2, c2, ok2, b2⟩ := (call_poly E fw callee SC sg 1).1 (hz 1 (by omega))
  obtain ⟨B3, c3, ok3, b3⟩ := (call_poly E fw callee SC sg 2).1 (hz 2 (by omega))
  obtain ⟨B4, c4, ok4, b4⟩ := (call_poly E fw callee SC sg 3).1 (hz 3 (by omega))
  obtain ⟨B5, c5, ok5, b5⟩ := (call_poly E fw callee SC sg 4).1 (hz 4 (by omega))
  obtain ⟨m0, r1, r2, r3, r4, r5, mc, fr⟩ := d6_read E sg mem B0 B1 B2 B3 B4 B5 l0 ok1.1 ok2.1 ok3.1 ok4.1 ok5.1
  refine ⟨d6 E sg mem B0 B1 B2 B3 B4 B5, B5,
    decode_path E impl helper hash fw C sg hsg y2 y3 y4 y5 S mem rds buf B0 B1 B2 B3 B4 B5 c0 l0 c1 ok1.1 c2 ok2.1 c3 ok3.1
      c4 ok4.1 c5 ok5.1,
    d6_lt E sg mem hmem B0 B1 B2 B3 B4 B5 b0 b1 b2 b3 b4 b5, ?_, ?_, mc, fr, d6_fp E sg mem B0 B1 B2 B3 B4 B5,
    d6_len E sg mem B0 B1 B2 B3 B4 B5⟩
  · intro r hr6 k
    have e : wordAt (d6 E sg mem B0 B1 B2 B3 B4 B5) (3168 + 32 * r) = wordN 32 (fun x => B0.getD x 0) (32 * r) := by
      rw [wordAt_eq]
      apply wordN_shift
      intro i hi
      rw [show 3168 + 32 * r + i = 3168 + (32 * r + i) by omega]
      exact m0 _ (by omega)
    rw [e]
    exact hbits r hr6 k
  · intro j hj
    have : j = 0 ∨ j = 1 ∨ j = 2 ∨ j = 3 ∨ j = 4 := by omega
    rcases this with rfl | rfl | rfl | rfl | rfl
    · rw [show 3360 + 2048 * 0 = 3360 from rfl, r1]; exact ok1
    · rw [show 3360 + 2048 * 1 = 5408 from rfl, r2]; exact ok2
    · rw [show 3360 + 2048 * 2 = 7456 from rfl, r3]; exact ok3
    · rw [show 3360 + 2048 * 3 = 9504 from rfl, r4]; exact ok4
    · rw [show 3360 + 2048 * 4 = 11552 from rfl, r5]; exact ok5

end MLDSA.KS.Host
