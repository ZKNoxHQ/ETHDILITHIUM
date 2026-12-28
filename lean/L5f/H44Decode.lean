/- SPDX-License-Identifier: MIT
   The decode stage of the host of DFQ44X2 (`decode` of tail/DFQ44X2.sol, bytes [21476, 21750) of the
   runtime with the marker test at [21438, 21476)): the five calls of the forward kernel (port of
   MLDSA/KS/Host/Decode.lean).

   The host copies the hint section of the signature (its last 84 bytes, from byte 2336) behind a
   selector word and calls the kernel on these 116 bytes (`kHint44`), then copies the first 2,336 bytes of
   the signature and calls the kernel on each of the four polynomials of the response behind the four
   selector bytes (`kPoly44`, 582 bytes). A call returns 128 or 2,048 bytes, or the 32-byte word 1 when
   the kernel rejects its input.

   decode_reject: when the hint section or one polynomial is rejected, the frame returns the failure
   word 0xffffffff, left aligned.
   decode_accept: otherwise the stage reaches 21827 with the four mask words at 3200, the four forward
   blocks at 3328, the 32 bytes of c̃ at 11552 behind their length word at 11520, and the rest of the
   memory unchanged outside [64, 96) and [3200, 11584).

   The calls are calls of the contract by itself: `SelfCall44` states that the result of such a call is
   the result of a run of the code of the kernel (L5c `Disp44`, `Kern44`) in a fresh frame. -/
import L5f.H44Entry
import MLDSA.KS.Host.Decode
import L5e.Hint44Spec
import L5e.Link44
import L5e.Draw44

set_option autoImplicit false

namespace MLDSA.KS.H44
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Q MLDSA.KS.Fwd
open MLDSA.KS.Host (FAILW rm_of_getD getD_range_map map_lt cdc_lt take_lt wordBytes_length wordBytes_getD rm_mstore
  wordAt_wb bt_idx cd_idx sel_bytes cdOfL_out fail_ret marker)
open MLDSA.KS.Dec (bt selector)
open MLDSA.KS.L5e (ZRange44 zcoef44 idxOf44 cntOf44 hint44Dests)

/-- The code of the forward kernel in a call frame: dispatch, kernel bytes and the jump destinations
    of the response, hint and draw paths, at their places in the runtime of DFQ44X2. -/
structure KernelCode44 (E : Env3) : Prop where
  disp : L5c.Disp44 E
  kern : L5c.Kern44 E.toEnv
  rj : E.toEnv.jd 11399 = true
  dj : E.toEnv.jd 11437 = true
  hd : ∀ p, p ∈ hint44Dests → E.toEnv.jd p = true

/-- The calls of the contract by itself. `callee K` is the frame of a call with calldata K: it runs
    the code of the kernel, and a call of `fw` returns the bytes that a run of this frame returns. -/
structure SelfCall44 (E : Env3) (fw : Nat) (callee : List Nat → Env3) : Prop where
  cd : ∀ K, (callee K).toEnv.cd = cdOfL K
  size : ∀ K, (callee K).cdsize = K.length
  code : ∀ K, KernelCode44 (callee K)
  ret : ∀ K B m', Reach3 (callee K) (.run ⟨0, [], fun _ => 0, 0⟩, 0) (.ret B, m') →
    E.toEnv.call fw K = some B ∧ ∀ v ∈ B, v < 256

/-- The selector word of a kernel call. -/
abbrev SELW : Nat := 0xface650100000000000000000000000000000000000000000000000000000000

/-- The calldata of the hint call: the selector word, then the 84 bytes of the hint section, which
    starts at byte 2336 of the signature. `sg` is the calldata offset of the signature. -/
def kHint44 (cd : Nat → UInt8) (sg : Nat) : List Nat :=
  (List.range 116).map fun i => if i < 32 then bt i SELW else (cd (sg + 2304 + i)).toNat

/-- The calldata of the call for polynomial j of the response: the four selector bytes, two bytes of
    the signature, then its 576 bytes, which start at byte 32 + 576 j of the signature. -/
def kPoly44 (cd : Nat → UInt8) (sg j : Nat) : List Nat :=
  (List.range 582).map fun i => if i < 4 then bt (28 + i) 0xface6501 else (cd (sg + 26 + 576 * j + i)).toNat

theorem kHint44_len (cd : Nat → UInt8) (sg : Nat) : (kHint44 cd sg).length = 116 := by simp [kHint44]

theorem kPoly44_len (cd : Nat → UInt8) (sg j : Nat) : (kPoly44 cd sg j).length = 582 := by simp [kPoly44]

theorem kHint44_lt (cd : Nat → UInt8) (sg : Nat) : ∀ v ∈ kHint44 cd sg, v < 256 := by
  apply map_lt
  intro i
  split
  · exact Rec.bt_lt _ _
  · exact UInt8.toNat_lt _

theorem kPoly44_lt (cd : Nat → UInt8) (sg j : Nat) : ∀ v ∈ kPoly44 cd sg j, v < 256 := by
  apply map_lt
  intro i
  split
  · exact Rec.bt_lt _ _
  · exact UInt8.toNat_lt _

theorem kHint44_sel (cd : Nat → UInt8) (sg : Nat) : selector (cdOfL (kHint44 cd sg)) = 0xface6501 := by
  have e : cdword (cdOfL (kHint44 cd sg)) 0 = SELW := by
    show wordAt (fun a => (cdOfL (kHint44 cd sg) a).toNat) 0 = SELW
    apply Rec.wordAt_bytes _ _ _ (by decide)
    intro j hj
    show (cdOfL (kHint44 cd sg) (0 + j)).toNat = _
    rw [Nat.zero_add, Rec.cdOfL_toNat _ (kHint44_lt cd sg)]
    unfold kHint44
    rw [getD_range_map 116 _ j (by omega), if_pos hj]
  show wshr 224 (cdword (cdOfL (kHint44 cd sg)) 0) = 0xface6501
  rw [e]
  decide

theorem kPoly44_sel (cd : Nat → UInt8) (sg j : Nat) : selector (cdOfL (kPoly44 cd sg j)) = 0xface6501 := by
  show wshr 224 (wordAt (fun a => (cdOfL (kPoly44 cd sg j) a).toNat) 0) = 0xface6501
  rw [sel_bytes _ (fun x => UInt8.toNat_lt _)]
  have e : wordN 4 (fun a => (cdOfL (kPoly44 cd sg j) a).toNat) 0 = wordN 4 (fun i => bt (28 + i) 0xface6501) 0 := by
    apply wordN_congr
    intro i hi
    show (cdOfL (kPoly44 cd sg j) (0 + i)).toNat = bt (28 + (0 + i)) 0xface6501
    rw [Nat.zero_add, Rec.cdOfL_toNat _ (kPoly44_lt cd sg j)]
    unfold kPoly44
    rw [getD_range_map 582 _ i (by omega), if_pos hi]
  rw [e]
  decide

/-- The call of the kernel on the hint section. -/
theorem call_hint (E : Env3) (fw : Nat) (callee : List Nat → Env3) (SC : SelfCall44 E fw callee) (sg : Nat) :
    (∀ h, hintsNoble .l44 (idxOf44 (cdOfL (kHint44 E.toEnv.cd sg))) (cntOf44 (cdOfL (kHint44 E.toEnv.cd sg))) = some h →
      ∃ B, E.toEnv.call fw (kHint44 E.toEnv.cd sg) = some B ∧ B.length = 128 ∧ (∀ v ∈ B, v < 256) ∧
        ∀ r, r < 4 → ∀ k, (wordN 32 (fun x => B.getD x 0) (32 * r)).testBit k = (h[r]?.getD (fun _ => false)) k) ∧
    (hintsNoble .l44 (idxOf44 (cdOfL (kHint44 E.toEnv.cd sg))) (cntOf44 (cdOfL (kHint44 E.toEnv.cd sg))) = none →
      E.toEnv.call fw (kHint44 E.toEnv.cd sg) = some (wordBytes 1)) := by
  have K := SC.code (kHint44 E.toEnv.cd sg)
  obtain ⟨r1, r2⟩ := L5e.dfq44x2_hints_noble (callee (kHint44 E.toEnv.cd sg)) K.disp K.kern K.hd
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
theorem call_poly (E : Env3) (fw : Nat) (callee : List Nat → Env3) (SC : SelfCall44 E fw callee) (sg j : Nat) :
    (ZRange44 (cdOfL (kPoly44 E.toEnv.cd sg j)) →
      ∃ B, E.toEnv.call fw (kPoly44 E.toEnv.cd sg j) = some B ∧ BlockOK (zcoef44 (cdOfL (kPoly44 E.toEnv.cd sg j))) B ∧
        ∀ v ∈ B, v < 256) ∧
    (¬ ZRange44 (cdOfL (kPoly44 E.toEnv.cd sg j)) → E.toEnv.call fw (kPoly44 E.toEnv.cd sg j) = some (wordBytes 1)) := by
  have K := SC.code (kPoly44 E.toEnv.cd sg j)
  obtain ⟨r1, r2⟩ := L5e.dfq44x2_response (callee (kPoly44 E.toEnv.cd sg j)) K.disp K.kern K.rj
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
  mstore (writeMem mem 0xc80 (cdc E 116 (wadd sg 0x900))) 0xc80
    0xface650100000000000000000000000000000000000000000000000000000000
abbrev d1 (E : Env3) (sg : Nat) (mem : Nat → Nat) (o0 : List Nat) : Nat → Nat :=
  mstore (writeMem (writeMem (d0 E sg mem) 0xc80 (o0.take 128)) 0x1e60 (cdc E 0x920 sg)) 0x1e5e 0xface6501
abbrev d2 (E : Env3) (sg : Nat) (mem : Nat → Nat) (o0 o1 : List Nat) : Nat → Nat :=
  mstore (writeMem (d1 E sg mem o0) 0xd00 (o1.take 0x800)) 0x209e 0xface6501
abbrev d3 (E : Env3) (sg : Nat) (mem : Nat → Nat) (o0 o1 o2 : List Nat) : Nat → Nat :=
  mstore (writeMem (d2 E sg mem o0 o1) 0x1500 (o2.take 0x800)) 0x22de 0xface6501
abbrev d4 (E : Env3) (sg : Nat) (mem : Nat → Nat) (o0 o1 o2 o3 : List Nat) : Nat → Nat :=
  mstore (writeMem (d3 E sg mem o0 o1 o2) 0x1d00 (o3.take 0x800)) 0x251e 0xface6501
abbrev d5 (E : Env3) (sg : Nat) (mem : Nat → Nat) (o0 o1 o2 o3 o4 : List Nat) : Nat → Nat :=
  mstore (writeMem (mstore (writeMem (d4 E sg mem o0 o1 o2 o3) 0x2500 (o4.take 0x800)) 64 0x5de0) 0x2d20
    (cdc E 32 sg)) 0x2d00 32

/-- Closes a read of calldata bytes or selector bytes up to the arithmetic of the index. -/
macro "idx44" : tactic => `(tactic| first | exact bt_idx _ _ _ (by omega) | exact cd_idx _ _ _ (by omega))

/-- The input of the hint call. -/
theorem in0 (E : Env3) (sg : Nat) (hsg : sg < 2^64) (mem : Nat → Nat) :
    readMem (d0 E sg mem) 0xc80 116 = kHint44 E.toEnv.cd sg := by
  apply rm_of_getD _ _ _ _ (kHint44_len _ _)
  intro i hi
  unfold kHint44
  rw [getD_range_map 116 _ i hi]
  simp only [d0, cdc]
  by_cases h : i < 32
  · rw [if_pos h]; memr
  · rw [if_neg h, Rec.wadd_small sg 0x900 (by omega)]; memr

theorem in1 (E : Env3) (sg : Nat) (mem : Nat → Nat) (o0 : List Nat) :
    readMem (d1 E sg mem o0) 0x1e7a 582 = kPoly44 E.toEnv.cd sg 0 := by
  apply rm_of_getD _ _ _ _ (kPoly44_len _ _ _)
  intro i hi
  unfold kPoly44
  rw [getD_range_map 582 _ i hi]
  simp only [d1, cdc]
  by_cases h : i < 4
  · rw [if_pos h]; memr; idx44
  · rw [if_neg h]; memr; idx44

theorem in2 (E : Env3) (sg : Nat) (mem : Nat → Nat) (o0 o1 : List Nat) :
    readMem (d2 E sg mem o0 o1) 0x20ba 582 = kPoly44 E.toEnv.cd sg 1 := by
  apply rm_of_getD _ _ _ _ (kPoly44_len _ _ _)
  intro i hi
  unfold kPoly44
  rw [getD_range_map 582 _ i hi]
  simp only [d2, d1, cdc]
  by_cases h : i < 4
  · rw [if_pos h]; memr; idx44
  · rw [if_neg h]; memr; idx44

theorem in3 (E : Env3) (sg : Nat) (mem : Nat → Nat) (o0 o1 o2 : List Nat) :
    readMem (d3 E sg mem o0 o1 o2) 0x22fa 582 = kPoly44 E.toEnv.cd sg 2 := by
  apply rm_of_getD _ _ _ _ (kPoly44_len _ _ _)
  intro i hi
  unfold kPoly44
  rw [getD_range_map 582 _ i hi]
  simp only [d3, d2, d1, cdc]
  by_cases h : i < 4
  · rw [if_pos h]; memr; idx44
  · rw [if_neg h]; memr; idx44

theorem in4 (E : Env3) (sg : Nat) (mem : Nat → Nat) (o0 o1 o2 o3 : List Nat) :
    readMem (d4 E sg mem o0 o1 o2 o3) 0x253a 582 = kPoly44 E.toEnv.cd sg 3 := by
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
  sg :: fw :: 0x5543 :: y2 :: y3 :: y4 :: 953 :: 0xfdb52ce7 :: y5 :: S

theorem rej0 (E : Env3) (impl helper hash fw : Nat) (C : HostCode E impl helper hash fw) (sg : Nat) (hsg : sg < 2^64)
    (y2 y3 y4 y5 : Nat) (S : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat)
    (cr : E.toEnv.call fw (kHint44 E.toEnv.cd sg) = some (wordBytes 1)) :
    RunEnd E ⟨21476, dstk sg fw y2 y3 y4 y5 S, mem, rds⟩ buf (.ret (wordBytes FAILW)) := by
  have r := pReject0 E impl helper hash fw C sg fw y2 y3 y4 y5 S mem rds buf (wordBytes 1)
    (by show E.toEnv.call fw (readMem (d0 E sg mem) 0xc80 116) = _; rw [in0 E sg hsg mem]; exact cr) (by decide)
    (by decide) (by decide) (marker _)
  rw [fail_ret] at r
  exact r

theorem rej1 (E : Env3) (impl helper hash fw : Nat) (C : HostCode E impl helper hash fw) (sg : Nat) (hsg : sg < 2^64)
    (y2 y3 y4 y5 : Nat) (S : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat) (B0 : List Nat)
    (c0 : E.toEnv.call fw (kHint44 E.toEnv.cd sg) = some B0) (l0 : B0.length = 128)
    (cr : E.toEnv.call fw (kPoly44 E.toEnv.cd sg 0) = some (wordBytes 1)) :
    RunEnd E ⟨21476, dstk sg fw y2 y3 y4 y5 S, mem, rds⟩ buf (.ret (wordBytes FAILW)) := by
  have r := pReject1 E impl helper hash fw C sg fw y2 y3 y4 y5 S mem rds buf B0 (wordBytes 1)
    (by show E.toEnv.call fw (readMem (d0 E sg mem) 0xc80 116) = _; rw [in0 E sg hsg mem]; exact c0) (by rw [l0]; decide)
    (by show E.toEnv.call fw (readMem (d1 E sg mem B0) 0x1e7a 582) = _; rw [in1 E sg mem B0]; exact cr) (by decide)
    (by decide) (by decide) (marker _)
  rw [fail_ret] at r
  exact r

theorem rej2 (E : Env3) (impl helper hash fw : Nat) (C : HostCode E impl helper hash fw) (sg : Nat) (hsg : sg < 2^64)
    (y2 y3 y4 y5 : Nat) (S : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat) (B0 B1 : List Nat)
    (c0 : E.toEnv.call fw (kHint44 E.toEnv.cd sg) = some B0) (l0 : B0.length = 128)
    (c1 : E.toEnv.call fw (kPoly44 E.toEnv.cd sg 0) = some B1) (l1 : B1.length = 2048)
    (cr : E.toEnv.call fw (kPoly44 E.toEnv.cd sg 1) = some (wordBytes 1)) :
    RunEnd E ⟨21476, dstk sg fw y2 y3 y4 y5 S, mem, rds⟩ buf (.ret (wordBytes FAILW)) := by
  have r := pReject2 E impl helper hash fw C sg fw y2 y3 y4 y5 S mem rds buf B0 B1 (wordBytes 1)
    (by show E.toEnv.call fw (readMem (d0 E sg mem) 0xc80 116) = _; rw [in0 E sg hsg mem]; exact c0) (by rw [l0]; decide)
    (by show E.toEnv.call fw (readMem (d1 E sg mem B0) 0x1e7a 582) = _; rw [in1 E sg mem B0]; exact c1) (by rw [l1]; decide)
    (by show E.toEnv.call fw (readMem (d2 E sg mem B0 B1) 0x20ba 582) = _; rw [in2 E sg mem B0 B1]; exact cr)
    (by decide) (by decide) (by decide) (marker _)
  rw [fail_ret] at r
  exact r

theorem rej3 (E : Env3) (impl helper hash fw : Nat) (C : HostCode E impl helper hash fw) (sg : Nat) (hsg : sg < 2^64)
    (y2 y3 y4 y5 : Nat) (S : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat) (B0 B1 B2 : List Nat)
    (c0 : E.toEnv.call fw (kHint44 E.toEnv.cd sg) = some B0) (l0 : B0.length = 128)
    (c1 : E.toEnv.call fw (kPoly44 E.toEnv.cd sg 0) = some B1) (l1 : B1.length = 2048)
    (c2 : E.toEnv.call fw (kPoly44 E.toEnv.cd sg 1) = some B2) (l2 : B2.length = 2048)
    (cr : E.toEnv.call fw (kPoly44 E.toEnv.cd sg 2) = some (wordBytes 1)) :
    RunEnd E ⟨21476, dstk sg fw y2 y3 y4 y5 S, mem, rds⟩ buf (.ret (wordBytes FAILW)) := by
  have r := pReject3 E impl helper hash fw C sg fw y2 y3 y4 y5 S mem rds buf B0 B1 B2 (wordBytes 1)
    (by show E.toEnv.call fw (readMem (d0 E sg mem) 0xc80 116) = _; rw [in0 E sg hsg mem]; exact c0) (by rw [l0]; decide)
    (by show E.toEnv.call fw (readMem (d1 E sg mem B0) 0x1e7a 582) = _; rw [in1 E sg mem B0]; exact c1) (by rw [l1]; decide)
    (by show E.toEnv.call fw (readMem (d2 E sg mem B0 B1) 0x20ba 582) = _; rw [in2 E sg mem B0 B1]; exact c2) (by rw [l2]; decide)
    (by show E.toEnv.call fw (readMem (d3 E sg mem B0 B1 B2) 0x22fa 582) = _; rw [in3 E sg mem B0 B1 B2]; exact cr)
    (by decide) (by decide) (by decide) (marker _)
  rw [fail_ret] at r
  exact r

theorem rej4 (E : Env3) (impl helper hash fw : Nat) (C : HostCode E impl helper hash fw) (sg : Nat) (hsg : sg < 2^64)
    (y2 y3 y4 y5 : Nat) (S : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat) (B0 B1 B2 B3 : List Nat)
    (c0 : E.toEnv.call fw (kHint44 E.toEnv.cd sg) = some B0) (l0 : B0.length = 128)
    (c1 : E.toEnv.call fw (kPoly44 E.toEnv.cd sg 0) = some B1) (l1 : B1.length = 2048)
    (c2 : E.toEnv.call fw (kPoly44 E.toEnv.cd sg 1) = some B2) (l2 : B2.length = 2048)
    (c3 : E.toEnv.call fw (kPoly44 E.toEnv.cd sg 2) = some B3) (l3 : B3.length = 2048)
    (cr : E.toEnv.call fw (kPoly44 E.toEnv.cd sg 3) = some (wordBytes 1)) :
    RunEnd E ⟨21476, dstk sg fw y2 y3 y4 y5 S, mem, rds⟩ buf (.ret (wordBytes FAILW)) := by
  have r := pReject4 E impl helper hash fw C sg fw y2 y3 y4 y5 S mem rds buf B0 B1 B2 B3 (wordBytes 1)
    (by show E.toEnv.call fw (readMem (d0 E sg mem) 0xc80 116) = _; rw [in0 E sg hsg mem]; exact c0) (by rw [l0]; decide)
    (by show E.toEnv.call fw (readMem (d1 E sg mem B0) 0x1e7a 582) = _; rw [in1 E sg mem B0]; exact c1) (by rw [l1]; decide)
    (by show E.toEnv.call fw (readMem (d2 E sg mem B0 B1) 0x20ba 582) = _; rw [in2 E sg mem B0 B1]; exact c2) (by rw [l2]; decide)
    (by show E.toEnv.call fw (readMem (d3 E sg mem B0 B1 B2) 0x22fa 582) = _; rw [in3 E sg mem B0 B1 B2]; exact c3) (by rw [l3]; decide)
    (by show E.toEnv.call fw (readMem (d4 E sg mem B0 B1 B2 B3) 0x253a 582) = _; rw [in4 E sg mem B0 B1 B2 B3]; exact cr)
    (by decide) (by decide) (by decide) (marker _)
  rw [fail_ret] at r
  exact r

/-- The five calls accepted: the path to 21827. -/
theorem decode_path (E : Env3) (impl helper hash fw : Nat) (C : HostCode E impl helper hash fw) (sg : Nat) (hsg : sg < 2^64)
    (y2 y3 y4 y5 : Nat) (S : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat) (B0 B1 B2 B3 B4 : List Nat)
    (c0 : E.toEnv.call fw (kHint44 E.toEnv.cd sg) = some B0) (l0 : B0.length = 128)
    (c1 : E.toEnv.call fw (kPoly44 E.toEnv.cd sg 0) = some B1) (l1 : B1.length = 2048)
    (c2 : E.toEnv.call fw (kPoly44 E.toEnv.cd sg 1) = some B2) (l2 : B2.length = 2048)
    (c3 : E.toEnv.call fw (kPoly44 E.toEnv.cd sg 2) = some B3) (l3 : B3.length = 2048)
    (c4 : E.toEnv.call fw (kPoly44 E.toEnv.cd sg 3) = some B4) (l4 : B4.length = 2048) :
    Run E ⟨21476, dstk sg fw y2 y3 y4 y5 S, mem, rds⟩ buf
      ⟨21827, 0x2d00 :: y2 :: y3 :: y4 :: 953 :: 0xfdb52ce7 :: y5 :: S, d5 E sg mem B0 B1 B2 B3 B4, 2048⟩ B4 := by
  have r := pDecode E impl helper hash fw C sg fw y2 y3 y4 y5 S mem rds buf B0 B1 B2 B3 B4
    (by show E.toEnv.call fw (readMem (d0 E sg mem) 0xc80 116) = _; rw [in0 E sg hsg mem]; exact c0) (by rw [l0]; decide)
    (by show E.toEnv.call fw (readMem (d1 E sg mem B0) 0x1e7a 582) = _; rw [in1 E sg mem B0]; exact c1) (by rw [l1]; decide)
    (by show E.toEnv.call fw (readMem (d2 E sg mem B0 B1) 0x20ba 582) = _; rw [in2 E sg mem B0 B1]; exact c2) (by rw [l2]; decide)
    (by show E.toEnv.call fw (readMem (d3 E sg mem B0 B1 B2) 0x22fa 582) = _; rw [in3 E sg mem B0 B1 B2]; exact c3) (by rw [l3]; decide)
    (by show E.toEnv.call fw (readMem (d4 E sg mem B0 B1 B2 B3) 0x253a 582) = _; rw [in4 E sg mem B0 B1 B2 B3]; exact c4) (by rw [l4]; decide)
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

/-- The free pointer after the decode stage: the decode reserves its arena up to 0x5de0. -/
theorem d5_fp (E : Env3) (sg : Nat) (mem : Nat → Nat) (B0 B1 B2 B3 B4 : List Nat) :
    wordAt (d5 E sg mem B0 B1 B2 B3 B4) 64 = 0x5de0 := by
  apply Rec.wordAt_bytes _ _ _ (by decide)
  intro j hj
  simp only [d5]
  memr

/-- The length word of c̃, 32, is at 11520. -/
theorem d5_len (E : Env3) (sg : Nat) (mem : Nat → Nat) (B0 B1 B2 B3 B4 : List Nat) :
    wordAt (d5 E sg mem B0 B1 B2 B3 B4) 11520 = 32 :=
  Rec.wordAt_mstore _ _ _ (by decide)

/-- The mask words, the four blocks and c̃ in the memory after the five calls, and the memory that
    the stage leaves unchanged. -/
theorem d5_read (E : Env3) (sg : Nat) (mem : Nat → Nat) (B0 B1 B2 B3 B4 : List Nat) (l0 : B0.length = 128)
    (l1 : B1.length = 2048) (l2 : B2.length = 2048) (l3 : B3.length = 2048) (l4 : B4.length = 2048) :
    (∀ i, i < 128 → d5 E sg mem B0 B1 B2 B3 B4 (3200 + i) = B0.getD i 0) ∧
    readMem (d5 E sg mem B0 B1 B2 B3 B4) 3328 2048 = B1 ∧
    readMem (d5 E sg mem B0 B1 B2 B3 B4) 5376 2048 = B2 ∧
    readMem (d5 E sg mem B0 B1 B2 B3 B4) 7424 2048 = B3 ∧
    readMem (d5 E sg mem B0 B1 B2 B3 B4) 9472 2048 = B4 ∧
    (∀ i, i < 32 → d5 E sg mem B0 B1 B2 B3 B4 (11552 + i) = (E.toEnv.cd (sg + i)).toNat) ∧
    ∀ a, (a < 64 ∨ 96 ≤ a) → (a < 3200 ∨ 11584 ≤ a) → d5 E sg mem B0 B1 B2 B3 B4 a = mem a := by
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
theorem decode_reject (E : Env3) (impl helper hash fw : Nat) (C : HostCode E impl helper hash fw)
    (callee : List Nat → Env3) (SC : SelfCall44 E fw callee) (sg : Nat) (hsg : sg < 2^64) (y2 y3 y4 y5 : Nat)
    (S : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat)
    (h : hintsNoble .l44 (idxOf44 (cdOfL (kHint44 E.toEnv.cd sg))) (cntOf44 (cdOfL (kHint44 E.toEnv.cd sg))) = none ∨
      ∃ j, j < 4 ∧ ¬ ZRange44 (cdOfL (kPoly44 E.toEnv.cd sg j))) :
    RunEnd E ⟨21476, dstk sg fw y2 y3 y4 y5 S, mem, rds⟩ buf (.ret (wordBytes FAILW)) := by
  obtain ⟨hh1, hh2⟩ := call_hint E fw callee SC sg
  have P := fun j => call_poly E fw callee SC sg j
  cases hn : hintsNoble .l44 (idxOf44 (cdOfL (kHint44 E.toEnv.cd sg))) (cntOf44 (cdOfL (kHint44 E.toEnv.cd sg))) with
  | none => exact rej0 E impl helper hash fw C sg hsg y2 y3 y4 y5 S mem rds buf (hh2 hn)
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
          · exact rej4 E impl helper hash fw C sg hsg y2 y3 y4 y5 S mem rds buf B0 B1 B2 B3 c0 l0 c1 ok1.1 c2 ok2.1
              c3 ok3.1 ((P 3).2 z3)
        · exact rej3 E impl helper hash fw C sg hsg y2 y3 y4 y5 S mem rds buf B0 B1 B2 c0 l0 c1 ok1.1 c2 ok2.1
            ((P 2).2 z2)
      · exact rej2 E impl helper hash fw C sg hsg y2 y3 y4 y5 S mem rds buf B0 B1 c0 l0 c1 ok1.1 ((P 1).2 z1)
    · exact rej1 E impl helper hash fw C sg hsg y2 y3 y4 y5 S mem rds buf B0 c0 l0 ((P 0).2 z0)

/-- The hint section and the four polynomials accepted: the stage reaches 21827 with the mask words,
    the forward blocks and c̃ in place. -/
theorem decode_accept (E : Env3) (impl helper hash fw : Nat) (C : HostCode E impl helper hash fw)
    (callee : List Nat → Env3) (SC : SelfCall44 E fw callee) (sg : Nat) (hsg : sg < 2^64) (y2 y3 y4 y5 : Nat)
    (S : List Nat) (mem : Nat → Nat) (hmem : ∀ a, mem a < 256) (rds : Nat) (buf : List Nat) (hr : Rows)
    (hn : hintsNoble .l44 (idxOf44 (cdOfL (kHint44 E.toEnv.cd sg))) (cntOf44 (cdOfL (kHint44 E.toEnv.cd sg))) = some hr)
    (hz : ∀ j, j < 4 → ZRange44 (cdOfL (kPoly44 E.toEnv.cd sg j))) :
    ∃ M o, Run E ⟨21476, dstk sg fw y2 y3 y4 y5 S, mem, rds⟩ buf
        ⟨21827, 0x2d00 :: y2 :: y3 :: y4 :: 953 :: 0xfdb52ce7 :: y5 :: S, M, 2048⟩ o ∧
      (∀ a, M a < 256) ∧
      (∀ r, r < 4 → ∀ k, (wordAt M (3200 + 32 * r)).testBit k = (hr[r]?.getD (fun _ => false)) k) ∧
      (∀ j, j < 4 → BlockOK (zcoef44 (cdOfL (kPoly44 E.toEnv.cd sg j))) (readMem M (3328 + 2048 * j) 2048)) ∧
      (∀ i, i < 32 → M (11552 + i) = (E.toEnv.cd (sg + i)).toNat) ∧
      (∀ a, (a < 64 ∨ 96 ≤ a) → (a < 3200 ∨ 11584 ≤ a) → M a = mem a) ∧ wordAt M 64 = 0x5de0 ∧
      wordAt M 11520 = 32 := by
  obtain ⟨B0, c0, l0, b0, hbits⟩ := (call_hint E fw callee SC sg).1 hr hn
  obtain ⟨B1, c1, ok1, b1⟩ := (call_poly E fw callee SC sg 0).1 (hz 0 (by omega))
  obtain ⟨B2, c2, ok2, b2⟩ := (call_poly E fw callee SC sg 1).1 (hz 1 (by omega))
  obtain ⟨B3, c3, ok3, b3⟩ := (call_poly E fw callee SC sg 2).1 (hz 2 (by omega))
  obtain ⟨B4, c4, ok4, b4⟩ := (call_poly E fw callee SC sg 3).1 (hz 3 (by omega))
  obtain ⟨m0, r1, r2, r3, r4, mc, fr⟩ := d5_read E sg mem B0 B1 B2 B3 B4 l0 ok1.1 ok2.1 ok3.1 ok4.1
  refine ⟨d5 E sg mem B0 B1 B2 B3 B4, B4,
    decode_path E impl helper hash fw C sg hsg y2 y3 y4 y5 S mem rds buf B0 B1 B2 B3 B4 c0 l0 c1 ok1.1 c2 ok2.1
      c3 ok3.1 c4 ok4.1,
    d5_lt E sg mem hmem B0 B1 B2 B3 B4 b0 b1 b2 b3 b4, ?_, ?_, mc, fr, d5_fp E sg mem B0 B1 B2 B3 B4,
    d5_len E sg mem B0 B1 B2 B3 B4⟩
  · intro r hr4 k
    have e : wordAt (d5 E sg mem B0 B1 B2 B3 B4) (3200 + 32 * r) = wordN 32 (fun x => B0.getD x 0) (32 * r) := by
      rw [wordAt_eq]
      apply wordN_shift
      intro i hi
      rw [show 3200 + 32 * r + i = 3200 + (32 * r + i) by omega]
      exact m0 _ (by omega)
    rw [e]
    exact hbits r hr4 k
  · intro j hj
    have : j = 0 ∨ j = 1 ∨ j = 2 ∨ j = 3 := by omega
    rcases this with rfl | rfl | rfl | rfl
    · rw [show 3328 + 2048 * 0 = 3328 from rfl, r1]; exact ok1
    · rw [show 3328 + 2048 * 1 = 5376 from rfl, r2]; exact ok2
    · rw [show 3328 + 2048 * 2 = 7424 from rfl, r3]; exact ok3
    · rw [show 3328 + 2048 * 3 = 9472 from rfl, r4]; exact ok4

end MLDSA.KS.H44
