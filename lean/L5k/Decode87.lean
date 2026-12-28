/- SPDX-License-Identifier: MIT
   The decode stage of the host of DFQ87X2 (`decode` of tail/DFQ87X2.sol, bytes [21637, 22097) of the
   runtime with the marker test at [21599, 21637)): the eight calls of the forward kernel (port of
   L5f/H44Decode.lean).

   The host copies the hint section of the signature (its last 115 bytes, from byte 4512) to 3424, puts
   the selector word in front and calls the kernel on these 115 bytes (`kHint87`); then it copies the
   first 4,544 bytes of the signature to 12160 and calls the kernel on each of the seven polynomials of
   the response behind the four selector bytes (`kPoly87`, 644 bytes). A call returns 256 or 2,048 bytes,
   or the 32-byte word 1 when the kernel rejects its input.

   The hint decoder of the kernel (runtime [12514, 15507)) is proved by lot L5i in parallel; its
   correctness enters here as the hypothesis `Hint87Spec`, in the shape of `L5e.dfq44x2_hints_noble`.

   decode_reject87: when the hint section or one polynomial is rejected, the frame returns the failure
   word 0xffffffff, left aligned.
   decode_accept87: otherwise the stage reaches 22097 with the eight mask words at 3424, the seven forward
   blocks at 3680 + 2048 j, the 64 bytes of c̃ at 18048 behind their length word at 18016, and the rest of
   the memory unchanged outside [64, 96) and [3424, 18112). -/
import L5k.Entry87
import MLDSA.KS.Host.Decode
import L5g.Resp87
import L5g.Draw87

set_option autoImplicit false

namespace MLDSA.KS.H87
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Q MLDSA.KS.Fwd
open MLDSA.KS.Host (FAILW rm_of_getD getD_range_map map_lt cdc_lt take_lt wordBytes_length wordBytes_getD rm_mstore
  wordAt_wb bt_idx cd_idx sel_bytes cdOfL_out fail_ret marker)
open MLDSA.KS.Dec (bt selector zcoef)
open MLDSA.KS.L5g (ZRange87 Disp87 Kern87)

/-- The 75 index bytes of the hint section in the calldata of the hint call. -/
def idxOf87 (cd : Nat → UInt8) : List UInt8 := Hint.slice cd 32 75

/-- The eight running counts. -/
def cntOf87 (cd : Nat → UInt8) : List UInt8 := Hint.slice cd 107 8

/-- The correctness of the hint decoder of the forward kernel of DFQ87X2, called with the selector and
    115 bytes of calldata (32 bytes of selector word, then the 83 bytes of the hint section): if Noble's
    hint decoder accepts the section, the call returns 256 bytes whose word r carries the hint bits of
    row r; otherwise it returns the word 1. This is the statement of `L5e.dfq44x2_hints_noble` at level
    .l87 (eight rows, ω = 75); the hint decoder is lot L5i's, so it is a hypothesis here. The calldata
    is zero past its end (an extra antecedent, which a call of the contract by itself satisfies). -/
def Hint87Spec : Prop :=
  ∀ (E : Env3), Disp87 E → Kern87 E.toEnv → (∀ p, p ∈ hint87JD → E.toEnv.jd p = true) →
    selector E.toEnv.cd = 0xface6501 → E.cdsize = 115 → (∀ i, 115 ≤ i → E.toEnv.cd i = 0) →
    ∀ (mem : Nat → Nat) (rds : Nat),
      (∀ h, hintsNoble .l87 (idxOf87 E.toEnv.cd) (cntOf87 E.toEnv.cd) = some h →
        ∃ B, (∃ m', Reach3 E (.run ⟨0, [], mem, rds⟩, 0) (.ret B, m')) ∧ B.length = 256 ∧
          ∀ r, r < 8 → ∀ k, (wordN 32 (fun x => B.getD x 0) (32 * r)).testBit k = (h[r]?.getD (fun _ => false)) k) ∧
      (hintsNoble .l87 (idxOf87 E.toEnv.cd) (cntOf87 E.toEnv.cd) = none →
        ∃ m', Reach3 E (.run ⟨0, [], mem, rds⟩, 0) (.ret (wordBytes 1), m'))

/-- The code of the forward kernel in a call frame: dispatch, kernel bytes and the jump destinations
    of the response, draw and hint paths, at their places in the runtime of DFQ87X2. -/
structure KernelCode87 (E : Env3) : Prop where
  disp : Disp87 E
  kern : Kern87 E.toEnv
  rj : E.toEnv.jd 11003 = true
  dj : E.toEnv.jd 11041 = true
  hd : ∀ p, p ∈ hint87JD → E.toEnv.jd p = true

/-- The calls of the contract by itself. `callee K` is the frame of a call with calldata K: it runs
    the code of the kernel, and a call of `fw` returns the bytes that a run of this frame returns. -/
structure SelfCall87 (E : Env3) (fw : Nat) (callee : List Nat → Env3) : Prop where
  cd : ∀ K, (callee K).toEnv.cd = cdOfL K
  size : ∀ K, (callee K).cdsize = K.length
  code : ∀ K, KernelCode87 (callee K)
  ret : ∀ K B m', Reach3 (callee K) (.run ⟨0, [], fun _ => 0, 0⟩, 0) (.ret B, m') →
    E.toEnv.call fw K = some B ∧ ∀ v ∈ B, v < 256

/-- The selector word of a kernel call. -/
abbrev SELW : Nat := 0xface650100000000000000000000000000000000000000000000000000000000

/-- The calldata of the hint call: the selector word, then the 83 bytes of the hint section, which
    starts at byte 4544 of the signature. `sg` is the calldata offset of the signature. -/
def kHint87 (cd : Nat → UInt8) (sg : Nat) : List Nat :=
  (List.range 115).map fun i => if i < 32 then bt i SELW else (cd (sg + 4512 + i)).toNat

/-- The calldata of the call for polynomial j of the response: the four selector bytes, then its 640
    bytes, which start at byte 64 + 640 j of the signature. -/
def kPoly87 (cd : Nat → UInt8) (sg j : Nat) : List Nat :=
  (List.range 644).map fun i => if i < 4 then bt (28 + i) 0xface6501 else (cd (sg + 60 + 640 * j + i)).toNat

theorem kHint87_len (cd : Nat → UInt8) (sg : Nat) : (kHint87 cd sg).length = 115 := by simp [kHint87]

theorem kPoly87_len (cd : Nat → UInt8) (sg j : Nat) : (kPoly87 cd sg j).length = 644 := by simp [kPoly87]

theorem kHint87_lt (cd : Nat → UInt8) (sg : Nat) : ∀ v ∈ kHint87 cd sg, v < 256 := by
  apply map_lt
  intro i
  split
  · exact Rec.bt_lt _ _
  · exact UInt8.toNat_lt _

theorem kPoly87_lt (cd : Nat → UInt8) (sg j : Nat) : ∀ v ∈ kPoly87 cd sg j, v < 256 := by
  apply map_lt
  intro i
  split
  · exact Rec.bt_lt _ _
  · exact UInt8.toNat_lt _

theorem kHint87_sel (cd : Nat → UInt8) (sg : Nat) : selector (cdOfL (kHint87 cd sg)) = 0xface6501 := by
  have e : cdword (cdOfL (kHint87 cd sg)) 0 = SELW := by
    show wordAt (fun a => (cdOfL (kHint87 cd sg) a).toNat) 0 = SELW
    apply Rec.wordAt_bytes _ _ _ (by decide)
    intro j hj
    show (cdOfL (kHint87 cd sg) (0 + j)).toNat = _
    rw [Nat.zero_add, Rec.cdOfL_toNat _ (kHint87_lt cd sg)]
    unfold kHint87
    rw [getD_range_map 115 _ j (by omega), if_pos hj]
  show wshr 224 (cdword (cdOfL (kHint87 cd sg)) 0) = 0xface6501
  rw [e]
  decide

theorem kPoly87_sel (cd : Nat → UInt8) (sg j : Nat) : selector (cdOfL (kPoly87 cd sg j)) = 0xface6501 := by
  show wshr 224 (wordAt (fun a => (cdOfL (kPoly87 cd sg j) a).toNat) 0) = 0xface6501
  rw [sel_bytes _ (fun x => UInt8.toNat_lt _)]
  have e : wordN 4 (fun a => (cdOfL (kPoly87 cd sg j) a).toNat) 0 = wordN 4 (fun i => bt (28 + i) 0xface6501) 0 := by
    apply wordN_congr
    intro i hi
    show (cdOfL (kPoly87 cd sg j) (0 + i)).toNat = bt (28 + (0 + i)) 0xface6501
    rw [Nat.zero_add, Rec.cdOfL_toNat _ (kPoly87_lt cd sg j)]
    unfold kPoly87
    rw [getD_range_map 644 _ i (by omega), if_pos hi]
  rw [e]
  decide

/-- The call of the kernel on the hint section. -/
theorem call_hint87 (HS : Hint87Spec) (E : Env3) (fw : Nat) (callee : List Nat → Env3) (SC : SelfCall87 E fw callee)
    (sg : Nat) :
    (∀ h, hintsNoble .l87 (idxOf87 (cdOfL (kHint87 E.toEnv.cd sg))) (cntOf87 (cdOfL (kHint87 E.toEnv.cd sg))) = some h →
      ∃ B, E.toEnv.call fw (kHint87 E.toEnv.cd sg) = some B ∧ B.length = 256 ∧ (∀ v ∈ B, v < 256) ∧
        ∀ r, r < 8 → ∀ k, (wordN 32 (fun x => B.getD x 0) (32 * r)).testBit k = (h[r]?.getD (fun _ => false)) k) ∧
    (hintsNoble .l87 (idxOf87 (cdOfL (kHint87 E.toEnv.cd sg))) (cntOf87 (cdOfL (kHint87 E.toEnv.cd sg))) = none →
      E.toEnv.call fw (kHint87 E.toEnv.cd sg) = some (wordBytes 1)) := by
  have K := SC.code (kHint87 E.toEnv.cd sg)
  obtain ⟨r1, r2⟩ := HS (callee (kHint87 E.toEnv.cd sg)) K.disp K.kern K.hd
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
theorem call_poly87 (E : Env3) (fw : Nat) (callee : List Nat → Env3) (SC : SelfCall87 E fw callee) (sg j : Nat) :
    (ZRange87 (cdOfL (kPoly87 E.toEnv.cd sg j)) →
      ∃ B, E.toEnv.call fw (kPoly87 E.toEnv.cd sg j) = some B ∧ BlockOK (zcoef (cdOfL (kPoly87 E.toEnv.cd sg j))) B ∧
        ∀ v ∈ B, v < 256) ∧
    (¬ ZRange87 (cdOfL (kPoly87 E.toEnv.cd sg j)) → E.toEnv.call fw (kPoly87 E.toEnv.cd sg j) = some (wordBytes 1)) := by
  have K := SC.code (kPoly87 E.toEnv.cd sg j)
  obtain ⟨r1, r2⟩ := L5g.dfq87x2_response (callee (kPoly87 E.toEnv.cd sg j)) K.disp K.kern K.rj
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
  mstore (writeMem mem 0xd60 (cdc E 115 (wadd sg 0x11a0))) 0xd60 SELW
abbrev d1 (E : Env3) (sg : Nat) (mem : Nat → Nat) (o0 : List Nat) : Nat → Nat :=
  mstore (writeMem (writeMem (d0 E sg mem) 0xd60 (o0.take 256)) 0x2f80 (cdc E 0x11c0 sg)) 0x2fa0 0xface6501

abbrev d2 (E : Env3) (sg : Nat) (mem : Nat → Nat) (o0 o1 : List Nat) : Nat → Nat :=
  mstore (writeMem (d1 E sg mem o0) 0xe60 (o1.take 0x800)) 0x3220 0xface6501
abbrev d3 (E : Env3) (sg : Nat) (mem : Nat → Nat) (o0 o1 o2 : List Nat) : Nat → Nat :=
  mstore (writeMem (d2 E sg mem o0 o1) 0x1660 (o2.take 0x800)) 0x34a0 0xface6501
abbrev d4 (E : Env3) (sg : Nat) (mem : Nat → Nat) (o0 o1 o2 o3 : List Nat) : Nat → Nat :=
  mstore (writeMem (d3 E sg mem o0 o1 o2) 0x1e60 (o3.take 0x800)) 0x3720 0xface6501
abbrev d5 (E : Env3) (sg : Nat) (mem : Nat → Nat) (o0 o1 o2 o3 o4 : List Nat) : Nat → Nat :=
  mstore (writeMem (d4 E sg mem o0 o1 o2 o3) 0x2660 (o4.take 0x800)) 0x39a0 0xface6501
abbrev d6 (E : Env3) (sg : Nat) (mem : Nat → Nat) (o0 o1 o2 o3 o4 o5 : List Nat) : Nat → Nat :=
  mstore (writeMem (d5 E sg mem o0 o1 o2 o3 o4) 0x2e60 (o5.take 0x800)) 0x3c20 0xface6501
abbrev d7 (E : Env3) (sg : Nat) (mem : Nat → Nat) (o0 o1 o2 o3 o4 o5 o6 : List Nat) : Nat → Nat :=
  mstore (writeMem (d6 E sg mem o0 o1 o2 o3 o4 o5) 0x3660 (o6.take 0x800)) 0x3ea0 0xface6501
abbrev d8 (E : Env3) (sg : Nat) (mem : Nat → Nat) (o0 o1 o2 o3 o4 o5 o6 o7 : List Nat) : Nat → Nat :=
  mstore (writeMem (mstore (writeMem (d7 E sg mem o0 o1 o2 o3 o4 o5 o6) 0x3e60 (o7.take 0x800)) 64 0x8fa0) 0x4680
    (cdc E 64 sg)) 0x4660 64

/-- Closes a read of calldata bytes or selector bytes up to the arithmetic of the index. -/
macro "idx87" : tactic => `(tactic| first | exact bt_idx _ _ _ (by omega) | exact cd_idx _ _ _ (by omega))

/-- The input of the hint call. -/
theorem in0 (E : Env3) (sg : Nat) (hsg : sg < 2^64) (mem : Nat → Nat) :
    readMem (d0 E sg mem) 0xd60 115 = kHint87 E.toEnv.cd sg := by
  apply rm_of_getD _ _ _ _ (kHint87_len _ _)
  intro i hi
  unfold kHint87
  rw [getD_range_map 115 _ i hi]
  simp only [d0, cdc]
  by_cases h : i < 32
  · rw [if_pos h]; memr
  · rw [if_neg h, Rec.wadd_small sg 0x11a0 (by omega)]; memr

theorem in1 (E : Env3) (sg : Nat) (mem : Nat → Nat) (o0 : List Nat) :
    readMem (d1 E sg mem o0) 0x2fbc 644 = kPoly87 E.toEnv.cd sg 0 := by
  apply rm_of_getD _ _ _ _ (kPoly87_len _ _ _)
  intro i hi
  unfold kPoly87
  rw [getD_range_map 644 _ i hi]
  simp only [d1, cdc]
  by_cases h : i < 4
  · rw [if_pos h]; memr; idx87
  · rw [if_neg h]; memr; idx87

theorem in2 (E : Env3) (sg : Nat) (mem : Nat → Nat) (o0 o1 : List Nat) :
    readMem (d2 E sg mem o0 o1) 0x323c 644 = kPoly87 E.toEnv.cd sg 1 := by
  apply rm_of_getD _ _ _ _ (kPoly87_len _ _ _)
  intro i hi
  unfold kPoly87
  rw [getD_range_map 644 _ i hi]
  simp only [d2, d1, cdc]
  by_cases h : i < 4
  · rw [if_pos h]; memr; idx87
  · rw [if_neg h]; memr; idx87

theorem in3 (E : Env3) (sg : Nat) (mem : Nat → Nat) (o0 o1 o2 : List Nat) :
    readMem (d3 E sg mem o0 o1 o2) 0x34bc 644 = kPoly87 E.toEnv.cd sg 2 := by
  apply rm_of_getD _ _ _ _ (kPoly87_len _ _ _)
  intro i hi
  unfold kPoly87
  rw [getD_range_map 644 _ i hi]
  simp only [d3, d2, d1, cdc]
  by_cases h : i < 4
  · rw [if_pos h]; memr; idx87
  · rw [if_neg h]; memr; idx87

theorem in4 (E : Env3) (sg : Nat) (mem : Nat → Nat) (o0 o1 o2 o3 : List Nat) :
    readMem (d4 E sg mem o0 o1 o2 o3) 0x373c 644 = kPoly87 E.toEnv.cd sg 3 := by
  apply rm_of_getD _ _ _ _ (kPoly87_len _ _ _)
  intro i hi
  unfold kPoly87
  rw [getD_range_map 644 _ i hi]
  simp only [d4, d3, d2, d1, cdc]
  by_cases h : i < 4
  · rw [if_pos h]; memr; idx87
  · rw [if_neg h]; memr; idx87

theorem in5 (E : Env3) (sg : Nat) (mem : Nat → Nat) (o0 o1 o2 o3 o4 : List Nat) :
    readMem (d5 E sg mem o0 o1 o2 o3 o4) 0x39bc 644 = kPoly87 E.toEnv.cd sg 4 := by
  apply rm_of_getD _ _ _ _ (kPoly87_len _ _ _)
  intro i hi
  unfold kPoly87
  rw [getD_range_map 644 _ i hi]
  simp only [d5, d4, d3, d2, d1, cdc]
  by_cases h : i < 4
  · rw [if_pos h]; memr; idx87
  · rw [if_neg h]; memr; idx87

theorem in6 (E : Env3) (sg : Nat) (mem : Nat → Nat) (o0 o1 o2 o3 o4 o5 : List Nat) :
    readMem (d6 E sg mem o0 o1 o2 o3 o4 o5) 0x3c3c 644 = kPoly87 E.toEnv.cd sg 5 := by
  apply rm_of_getD _ _ _ _ (kPoly87_len _ _ _)
  intro i hi
  unfold kPoly87
  rw [getD_range_map 644 _ i hi]
  simp only [d6, d5, d4, d3, d2, d1, cdc]
  by_cases h : i < 4
  · rw [if_pos h]; memr; idx87
  · rw [if_neg h]; memr; idx87

theorem in7 (E : Env3) (sg : Nat) (mem : Nat → Nat) (o0 o1 o2 o3 o4 o5 o6 : List Nat) :
    readMem (d7 E sg mem o0 o1 o2 o3 o4 o5 o6) 0x3ebc 644 = kPoly87 E.toEnv.cd sg 6 := by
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
  sg :: fw :: 0x5651 :: y2 :: y3 :: y4 :: 953 :: 0xfdb52ce7 :: y5 :: S

theorem rej0 (E : Env3) (impl helper hash fw T : Nat) (C : HostCode87 E impl helper hash fw T) (sg : Nat)
    (hsg : sg < 2^64) (y2 y3 y4 y5 : Nat) (S : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat)
    (cr : E.toEnv.call fw (kHint87 E.toEnv.cd sg) = some (wordBytes 1)) :
    RunEnd E ⟨21637, dstk sg fw y2 y3 y4 y5 S, mem, rds⟩ buf (.ret (wordBytes FAILW)) := by
  have r := pReject0 E impl helper hash fw T C sg fw y2 y3 y4 y5 S mem rds buf  (wordBytes 1)
    (by show E.toEnv.call fw (readMem (d0 E sg mem) 0xd60 115) = _; rw [in0 E sg hsg mem]; exact cr)
    (by decide) (by decide) (by decide) (marker _)
  rw [fail_ret] at r
  exact r

theorem rej1 (E : Env3) (impl helper hash fw T : Nat) (C : HostCode87 E impl helper hash fw T) (sg : Nat)
    (hsg : sg < 2^64) (y2 y3 y4 y5 : Nat) (S : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat) (B0 : List Nat)
    (c0 : E.toEnv.call fw (kHint87 E.toEnv.cd sg) = some B0) (l0 : B0.length = 256)
    (cr : E.toEnv.call fw (kPoly87 E.toEnv.cd sg 0) = some (wordBytes 1)) :
    RunEnd E ⟨21637, dstk sg fw y2 y3 y4 y5 S, mem, rds⟩ buf (.ret (wordBytes FAILW)) := by
  have r := pReject1 E impl helper hash fw T C sg fw y2 y3 y4 y5 S mem rds buf B0 (wordBytes 1)
    (by show E.toEnv.call fw (readMem (d0 E sg mem) 0xd60 115) = _; rw [in0 E sg hsg mem]; exact c0) (by rw [l0]; decide)
    (by show E.toEnv.call fw (readMem (d1 E sg mem B0) 0x2fbc 644) = _; rw [in1 E sg mem B0]; exact cr)
    (by decide) (by decide) (by decide) (marker _)
  rw [fail_ret] at r
  exact r

theorem rej2 (E : Env3) (impl helper hash fw T : Nat) (C : HostCode87 E impl helper hash fw T) (sg : Nat)
    (hsg : sg < 2^64) (y2 y3 y4 y5 : Nat) (S : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat) (B0 B1 : List Nat)
    (c0 : E.toEnv.call fw (kHint87 E.toEnv.cd sg) = some B0) (l0 : B0.length = 256)
    (c1 : E.toEnv.call fw (kPoly87 E.toEnv.cd sg 0) = some B1) (l1 : B1.length = 2048)
    (cr : E.toEnv.call fw (kPoly87 E.toEnv.cd sg 1) = some (wordBytes 1)) :
    RunEnd E ⟨21637, dstk sg fw y2 y3 y4 y5 S, mem, rds⟩ buf (.ret (wordBytes FAILW)) := by
  have r := pReject2 E impl helper hash fw T C sg fw y2 y3 y4 y5 S mem rds buf B0 B1 (wordBytes 1)
    (by show E.toEnv.call fw (readMem (d0 E sg mem) 0xd60 115) = _; rw [in0 E sg hsg mem]; exact c0) (by rw [l0]; decide)
    (by show E.toEnv.call fw (readMem (d1 E sg mem B0) 0x2fbc 644) = _; rw [in1 E sg mem B0]; exact c1) (by rw [l1]; decide)
    (by show E.toEnv.call fw (readMem (d2 E sg mem B0 B1) 0x323c 644) = _; rw [in2 E sg mem B0 B1]; exact cr)
    (by decide) (by decide) (by decide) (marker _)
  rw [fail_ret] at r
  exact r

theorem rej3 (E : Env3) (impl helper hash fw T : Nat) (C : HostCode87 E impl helper hash fw T) (sg : Nat)
    (hsg : sg < 2^64) (y2 y3 y4 y5 : Nat) (S : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat) (B0 B1 B2 : List Nat)
    (c0 : E.toEnv.call fw (kHint87 E.toEnv.cd sg) = some B0) (l0 : B0.length = 256)
    (c1 : E.toEnv.call fw (kPoly87 E.toEnv.cd sg 0) = some B1) (l1 : B1.length = 2048)
    (c2 : E.toEnv.call fw (kPoly87 E.toEnv.cd sg 1) = some B2) (l2 : B2.length = 2048)
    (cr : E.toEnv.call fw (kPoly87 E.toEnv.cd sg 2) = some (wordBytes 1)) :
    RunEnd E ⟨21637, dstk sg fw y2 y3 y4 y5 S, mem, rds⟩ buf (.ret (wordBytes FAILW)) := by
  have r := pReject3 E impl helper hash fw T C sg fw y2 y3 y4 y5 S mem rds buf B0 B1 B2 (wordBytes 1)
    (by show E.toEnv.call fw (readMem (d0 E sg mem) 0xd60 115) = _; rw [in0 E sg hsg mem]; exact c0) (by rw [l0]; decide)
    (by show E.toEnv.call fw (readMem (d1 E sg mem B0) 0x2fbc 644) = _; rw [in1 E sg mem B0]; exact c1) (by rw [l1]; decide)
    (by show E.toEnv.call fw (readMem (d2 E sg mem B0 B1) 0x323c 644) = _; rw [in2 E sg mem B0 B1]; exact c2) (by rw [l2]; decide)
    (by show E.toEnv.call fw (readMem (d3 E sg mem B0 B1 B2) 0x34bc 644) = _; rw [in3 E sg mem B0 B1 B2]; exact cr)
    (by decide) (by decide) (by decide) (marker _)
  rw [fail_ret] at r
  exact r

theorem rej4 (E : Env3) (impl helper hash fw T : Nat) (C : HostCode87 E impl helper hash fw T) (sg : Nat)
    (hsg : sg < 2^64) (y2 y3 y4 y5 : Nat) (S : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat) (B0 B1 B2 B3 : List Nat)
    (c0 : E.toEnv.call fw (kHint87 E.toEnv.cd sg) = some B0) (l0 : B0.length = 256)
    (c1 : E.toEnv.call fw (kPoly87 E.toEnv.cd sg 0) = some B1) (l1 : B1.length = 2048)
    (c2 : E.toEnv.call fw (kPoly87 E.toEnv.cd sg 1) = some B2) (l2 : B2.length = 2048)
    (c3 : E.toEnv.call fw (kPoly87 E.toEnv.cd sg 2) = some B3) (l3 : B3.length = 2048)
    (cr : E.toEnv.call fw (kPoly87 E.toEnv.cd sg 3) = some (wordBytes 1)) :
    RunEnd E ⟨21637, dstk sg fw y2 y3 y4 y5 S, mem, rds⟩ buf (.ret (wordBytes FAILW)) := by
  have r := pReject4 E impl helper hash fw T C sg fw y2 y3 y4 y5 S mem rds buf B0 B1 B2 B3 (wordBytes 1)
    (by show E.toEnv.call fw (readMem (d0 E sg mem) 0xd60 115) = _; rw [in0 E sg hsg mem]; exact c0) (by rw [l0]; decide)
    (by show E.toEnv.call fw (readMem (d1 E sg mem B0) 0x2fbc 644) = _; rw [in1 E sg mem B0]; exact c1) (by rw [l1]; decide)
    (by show E.toEnv.call fw (readMem (d2 E sg mem B0 B1) 0x323c 644) = _; rw [in2 E sg mem B0 B1]; exact c2) (by rw [l2]; decide)
    (by show E.toEnv.call fw (readMem (d3 E sg mem B0 B1 B2) 0x34bc 644) = _; rw [in3 E sg mem B0 B1 B2]; exact c3) (by rw [l3]; decide)
    (by show E.toEnv.call fw (readMem (d4 E sg mem B0 B1 B2 B3) 0x373c 644) = _; rw [in4 E sg mem B0 B1 B2 B3]; exact cr)
    (by decide) (by decide) (by decide) (marker _)
  rw [fail_ret] at r
  exact r

theorem rej5 (E : Env3) (impl helper hash fw T : Nat) (C : HostCode87 E impl helper hash fw T) (sg : Nat)
    (hsg : sg < 2^64) (y2 y3 y4 y5 : Nat) (S : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat) (B0 B1 B2 B3 B4 : List Nat)
    (c0 : E.toEnv.call fw (kHint87 E.toEnv.cd sg) = some B0) (l0 : B0.length = 256)
    (c1 : E.toEnv.call fw (kPoly87 E.toEnv.cd sg 0) = some B1) (l1 : B1.length = 2048)
    (c2 : E.toEnv.call fw (kPoly87 E.toEnv.cd sg 1) = some B2) (l2 : B2.length = 2048)
    (c3 : E.toEnv.call fw (kPoly87 E.toEnv.cd sg 2) = some B3) (l3 : B3.length = 2048)
    (c4 : E.toEnv.call fw (kPoly87 E.toEnv.cd sg 3) = some B4) (l4 : B4.length = 2048)
    (cr : E.toEnv.call fw (kPoly87 E.toEnv.cd sg 4) = some (wordBytes 1)) :
    RunEnd E ⟨21637, dstk sg fw y2 y3 y4 y5 S, mem, rds⟩ buf (.ret (wordBytes FAILW)) := by
  have r := pReject5 E impl helper hash fw T C sg fw y2 y3 y4 y5 S mem rds buf B0 B1 B2 B3 B4 (wordBytes 1)
    (by show E.toEnv.call fw (readMem (d0 E sg mem) 0xd60 115) = _; rw [in0 E sg hsg mem]; exact c0) (by rw [l0]; decide)
    (by show E.toEnv.call fw (readMem (d1 E sg mem B0) 0x2fbc 644) = _; rw [in1 E sg mem B0]; exact c1) (by rw [l1]; decide)
    (by show E.toEnv.call fw (readMem (d2 E sg mem B0 B1) 0x323c 644) = _; rw [in2 E sg mem B0 B1]; exact c2) (by rw [l2]; decide)
    (by show E.toEnv.call fw (readMem (d3 E sg mem B0 B1 B2) 0x34bc 644) = _; rw [in3 E sg mem B0 B1 B2]; exact c3) (by rw [l3]; decide)
    (by show E.toEnv.call fw (readMem (d4 E sg mem B0 B1 B2 B3) 0x373c 644) = _; rw [in4 E sg mem B0 B1 B2 B3]; exact c4) (by rw [l4]; decide)
    (by show E.toEnv.call fw (readMem (d5 E sg mem B0 B1 B2 B3 B4) 0x39bc 644) = _; rw [in5 E sg mem B0 B1 B2 B3 B4]; exact cr)
    (by decide) (by decide) (by decide) (marker _)
  rw [fail_ret] at r
  exact r

theorem rej6 (E : Env3) (impl helper hash fw T : Nat) (C : HostCode87 E impl helper hash fw T) (sg : Nat)
    (hsg : sg < 2^64) (y2 y3 y4 y5 : Nat) (S : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat) (B0 B1 B2 B3 B4 B5 : List Nat)
    (c0 : E.toEnv.call fw (kHint87 E.toEnv.cd sg) = some B0) (l0 : B0.length = 256)
    (c1 : E.toEnv.call fw (kPoly87 E.toEnv.cd sg 0) = some B1) (l1 : B1.length = 2048)
    (c2 : E.toEnv.call fw (kPoly87 E.toEnv.cd sg 1) = some B2) (l2 : B2.length = 2048)
    (c3 : E.toEnv.call fw (kPoly87 E.toEnv.cd sg 2) = some B3) (l3 : B3.length = 2048)
    (c4 : E.toEnv.call fw (kPoly87 E.toEnv.cd sg 3) = some B4) (l4 : B4.length = 2048)
    (c5 : E.toEnv.call fw (kPoly87 E.toEnv.cd sg 4) = some B5) (l5 : B5.length = 2048)
    (cr : E.toEnv.call fw (kPoly87 E.toEnv.cd sg 5) = some (wordBytes 1)) :
    RunEnd E ⟨21637, dstk sg fw y2 y3 y4 y5 S, mem, rds⟩ buf (.ret (wordBytes FAILW)) := by
  have r := pReject6 E impl helper hash fw T C sg fw y2 y3 y4 y5 S mem rds buf B0 B1 B2 B3 B4 B5 (wordBytes 1)
    (by show E.toEnv.call fw (readMem (d0 E sg mem) 0xd60 115) = _; rw [in0 E sg hsg mem]; exact c0) (by rw [l0]; decide)
    (by show E.toEnv.call fw (readMem (d1 E sg mem B0) 0x2fbc 644) = _; rw [in1 E sg mem B0]; exact c1) (by rw [l1]; decide)
    (by show E.toEnv.call fw (readMem (d2 E sg mem B0 B1) 0x323c 644) = _; rw [in2 E sg mem B0 B1]; exact c2) (by rw [l2]; decide)
    (by show E.toEnv.call fw (readMem (d3 E sg mem B0 B1 B2) 0x34bc 644) = _; rw [in3 E sg mem B0 B1 B2]; exact c3) (by rw [l3]; decide)
    (by show E.toEnv.call fw (readMem (d4 E sg mem B0 B1 B2 B3) 0x373c 644) = _; rw [in4 E sg mem B0 B1 B2 B3]; exact c4) (by rw [l4]; decide)
    (by show E.toEnv.call fw (readMem (d5 E sg mem B0 B1 B2 B3 B4) 0x39bc 644) = _; rw [in5 E sg mem B0 B1 B2 B3 B4]; exact c5) (by rw [l5]; decide)
    (by show E.toEnv.call fw (readMem (d6 E sg mem B0 B1 B2 B3 B4 B5) 0x3c3c 644) = _; rw [in6 E sg mem B0 B1 B2 B3 B4 B5]; exact cr)
    (by decide) (by decide) (by decide) (marker _)
  rw [fail_ret] at r
  exact r

theorem rej7 (E : Env3) (impl helper hash fw T : Nat) (C : HostCode87 E impl helper hash fw T) (sg : Nat)
    (hsg : sg < 2^64) (y2 y3 y4 y5 : Nat) (S : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat) (B0 B1 B2 B3 B4 B5 B6 : List Nat)
    (c0 : E.toEnv.call fw (kHint87 E.toEnv.cd sg) = some B0) (l0 : B0.length = 256)
    (c1 : E.toEnv.call fw (kPoly87 E.toEnv.cd sg 0) = some B1) (l1 : B1.length = 2048)
    (c2 : E.toEnv.call fw (kPoly87 E.toEnv.cd sg 1) = some B2) (l2 : B2.length = 2048)
    (c3 : E.toEnv.call fw (kPoly87 E.toEnv.cd sg 2) = some B3) (l3 : B3.length = 2048)
    (c4 : E.toEnv.call fw (kPoly87 E.toEnv.cd sg 3) = some B4) (l4 : B4.length = 2048)
    (c5 : E.toEnv.call fw (kPoly87 E.toEnv.cd sg 4) = some B5) (l5 : B5.length = 2048)
    (c6 : E.toEnv.call fw (kPoly87 E.toEnv.cd sg 5) = some B6) (l6 : B6.length = 2048)
    (cr : E.toEnv.call fw (kPoly87 E.toEnv.cd sg 6) = some (wordBytes 1)) :
    RunEnd E ⟨21637, dstk sg fw y2 y3 y4 y5 S, mem, rds⟩ buf (.ret (wordBytes FAILW)) := by
  have r := pReject7 E impl helper hash fw T C sg fw y2 y3 y4 y5 S mem rds buf B0 B1 B2 B3 B4 B5 B6 (wordBytes 1)
    (by show E.toEnv.call fw (readMem (d0 E sg mem) 0xd60 115) = _; rw [in0 E sg hsg mem]; exact c0) (by rw [l0]; decide)
    (by show E.toEnv.call fw (readMem (d1 E sg mem B0) 0x2fbc 644) = _; rw [in1 E sg mem B0]; exact c1) (by rw [l1]; decide)
    (by show E.toEnv.call fw (readMem (d2 E sg mem B0 B1) 0x323c 644) = _; rw [in2 E sg mem B0 B1]; exact c2) (by rw [l2]; decide)
    (by show E.toEnv.call fw (readMem (d3 E sg mem B0 B1 B2) 0x34bc 644) = _; rw [in3 E sg mem B0 B1 B2]; exact c3) (by rw [l3]; decide)
    (by show E.toEnv.call fw (readMem (d4 E sg mem B0 B1 B2 B3) 0x373c 644) = _; rw [in4 E sg mem B0 B1 B2 B3]; exact c4) (by rw [l4]; decide)
    (by show E.toEnv.call fw (readMem (d5 E sg mem B0 B1 B2 B3 B4) 0x39bc 644) = _; rw [in5 E sg mem B0 B1 B2 B3 B4]; exact c5) (by rw [l5]; decide)
    (by show E.toEnv.call fw (readMem (d6 E sg mem B0 B1 B2 B3 B4 B5) 0x3c3c 644) = _; rw [in6 E sg mem B0 B1 B2 B3 B4 B5]; exact c6) (by rw [l6]; decide)
    (by show E.toEnv.call fw (readMem (d7 E sg mem B0 B1 B2 B3 B4 B5 B6) 0x3ebc 644) = _; rw [in7 E sg mem B0 B1 B2 B3 B4 B5 B6]; exact cr)
    (by decide) (by decide) (by decide) (marker _)
  rw [fail_ret] at r
  exact r

/-- The eight calls accepted: the path to 22097. -/
theorem decode_path87 (E : Env3) (impl helper hash fw T : Nat) (C : HostCode87 E impl helper hash fw T) (sg : Nat)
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
    Run E ⟨21637, dstk sg fw y2 y3 y4 y5 S, mem, rds⟩ buf
      ⟨22097, 0x4660 :: y2 :: y3 :: y4 :: 953 :: 0xfdb52ce7 :: y5 :: S, d8 E sg mem B0 B1 B2 B3 B4 B5 B6 B7, 2048⟩ B7 := by
  have r := pDecode E impl helper hash fw T C sg fw y2 y3 y4 y5 S mem rds buf B0 B1 B2 B3 B4 B5 B6 B7
    (by show E.toEnv.call fw (readMem (d0 E sg mem) 0xd60 115) = _; rw [in0 E sg hsg mem]; exact c0) (by rw [l0]; decide)
    (by show E.toEnv.call fw (readMem (d1 E sg mem B0) 0x2fbc 644) = _; rw [in1 E sg mem B0]; exact c1) (by rw [l1]; decide)
    (by show E.toEnv.call fw (readMem (d2 E sg mem B0 B1) 0x323c 644) = _; rw [in2 E sg mem B0 B1]; exact c2) (by rw [l2]; decide)
    (by show E.toEnv.call fw (readMem (d3 E sg mem B0 B1 B2) 0x34bc 644) = _; rw [in3 E sg mem B0 B1 B2]; exact c3) (by rw [l3]; decide)
    (by show E.toEnv.call fw (readMem (d4 E sg mem B0 B1 B2 B3) 0x373c 644) = _; rw [in4 E sg mem B0 B1 B2 B3]; exact c4) (by rw [l4]; decide)
    (by show E.toEnv.call fw (readMem (d5 E sg mem B0 B1 B2 B3 B4) 0x39bc 644) = _; rw [in5 E sg mem B0 B1 B2 B3 B4]; exact c5) (by rw [l5]; decide)
    (by show E.toEnv.call fw (readMem (d6 E sg mem B0 B1 B2 B3 B4 B5) 0x3c3c 644) = _; rw [in6 E sg mem B0 B1 B2 B3 B4 B5]; exact c6) (by rw [l6]; decide)
    (by show E.toEnv.call fw (readMem (d7 E sg mem B0 B1 B2 B3 B4 B5 B6) 0x3ebc 644) = _; rw [in7 E sg mem B0 B1 B2 B3 B4 B5 B6]; exact c7) (by rw [l7]; decide)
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

/-- The free pointer after the decode stage: the decode reserves its arena up to 0x8fa0. -/
theorem d8_fp (E : Env3) (sg : Nat) (mem : Nat → Nat) (B0 B1 B2 B3 B4 B5 B6 B7 : List Nat) :
    wordAt (d8 E sg mem B0 B1 B2 B3 B4 B5 B6 B7) 64 = 0x8fa0 := by
  apply Rec.wordAt_bytes _ _ _ (by decide)
  intro j hj
  simp only [d8]
  memr

/-- The length word of c̃, 64, is at 18016. -/
theorem d8_len (E : Env3) (sg : Nat) (mem : Nat → Nat) (B0 B1 B2 B3 B4 B5 B6 B7 : List Nat) :
    wordAt (d8 E sg mem B0 B1 B2 B3 B4 B5 B6 B7) 18016 = 64 :=
  Rec.wordAt_mstore _ _ _ (by decide)

/-- The mask words, the seven blocks and c̃ in the memory after the eight calls, and the memory that
    the stage leaves unchanged. -/
theorem d8_read (E : Env3) (sg : Nat) (mem : Nat → Nat) (B0 B1 B2 B3 B4 B5 B6 B7 : List Nat) (l0 : B0.length = 256)
    (l1 : B1.length = 2048) (l2 : B2.length = 2048) (l3 : B3.length = 2048) (l4 : B4.length = 2048) (l5 : B5.length = 2048) (l6 : B6.length = 2048) (l7 : B7.length = 2048) :
    (∀ i, i < 256 → d8 E sg mem B0 B1 B2 B3 B4 B5 B6 B7 (3424 + i) = B0.getD i 0) ∧
    readMem (d8 E sg mem B0 B1 B2 B3 B4 B5 B6 B7) 3680 2048 = B1 ∧
    readMem (d8 E sg mem B0 B1 B2 B3 B4 B5 B6 B7) 5728 2048 = B2 ∧
    readMem (d8 E sg mem B0 B1 B2 B3 B4 B5 B6 B7) 7776 2048 = B3 ∧
    readMem (d8 E sg mem B0 B1 B2 B3 B4 B5 B6 B7) 9824 2048 = B4 ∧
    readMem (d8 E sg mem B0 B1 B2 B3 B4 B5 B6 B7) 11872 2048 = B5 ∧
    readMem (d8 E sg mem B0 B1 B2 B3 B4 B5 B6 B7) 13920 2048 = B6 ∧
    readMem (d8 E sg mem B0 B1 B2 B3 B4 B5 B6 B7) 15968 2048 = B7 ∧
    (∀ i, i < 64 → d8 E sg mem B0 B1 B2 B3 B4 B5 B6 B7 (18048 + i) = (E.toEnv.cd (sg + i)).toNat) ∧
    ∀ a, (a < 64 ∨ 96 ≤ a) → (a < 3424 ∨ 18112 ≤ a) → d8 E sg mem B0 B1 B2 B3 B4 B5 B6 B7 a = mem a := by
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
theorem decode_reject87 (HS : Hint87Spec) (E : Env3) (impl helper hash fw T : Nat) (C : HostCode87 E impl helper hash fw T)
    (callee : List Nat → Env3) (SC : SelfCall87 E fw callee) (sg : Nat) (hsg : sg < 2^64) (y2 y3 y4 y5 : Nat)
    (S : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat)
    (h : hintsNoble .l87 (idxOf87 (cdOfL (kHint87 E.toEnv.cd sg))) (cntOf87 (cdOfL (kHint87 E.toEnv.cd sg))) = none ∨
      ∃ j, j < 7 ∧ ¬ ZRange87 (cdOfL (kPoly87 E.toEnv.cd sg j))) :
    RunEnd E ⟨21637, dstk sg fw y2 y3 y4 y5 S, mem, rds⟩ buf (.ret (wordBytes FAILW)) := by
  obtain ⟨hh1, hh2⟩ := call_hint87 HS E fw callee SC sg
  have P := fun j => call_poly87 E fw callee SC sg j
  cases hn : hintsNoble .l87 (idxOf87 (cdOfL (kHint87 E.toEnv.cd sg))) (cntOf87 (cdOfL (kHint87 E.toEnv.cd sg))) with
  | none => exact rej0 E impl helper hash fw T C sg hsg y2 y3 y4 y5 S mem rds buf (hh2 hn)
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
                · exact rej7 E impl helper hash fw T C sg hsg y2 y3 y4 y5 S mem rds buf B0 B1 B2 B3 B4 B5 B6 c0 l0 c1 ok1.1 c2 ok2.1 c3 ok3.1 c4 ok4.1 c5 ok5.1 c6 ok6.1
                    ((P 6).2 z6)
              · exact rej6 E impl helper hash fw T C sg hsg y2 y3 y4 y5 S mem rds buf B0 B1 B2 B3 B4 B5 c0 l0 c1 ok1.1 c2 ok2.1 c3 ok3.1 c4 ok4.1 c5 ok5.1
                  ((P 5).2 z5)
            · exact rej5 E impl helper hash fw T C sg hsg y2 y3 y4 y5 S mem rds buf B0 B1 B2 B3 B4 c0 l0 c1 ok1.1 c2 ok2.1 c3 ok3.1 c4 ok4.1
                ((P 4).2 z4)
          · exact rej4 E impl helper hash fw T C sg hsg y2 y3 y4 y5 S mem rds buf B0 B1 B2 B3 c0 l0 c1 ok1.1 c2 ok2.1 c3 ok3.1
              ((P 3).2 z3)
        · exact rej3 E impl helper hash fw T C sg hsg y2 y3 y4 y5 S mem rds buf B0 B1 B2 c0 l0 c1 ok1.1 c2 ok2.1
            ((P 2).2 z2)
      · exact rej2 E impl helper hash fw T C sg hsg y2 y3 y4 y5 S mem rds buf B0 B1 c0 l0 c1 ok1.1
          ((P 1).2 z1)
    · exact rej1 E impl helper hash fw T C sg hsg y2 y3 y4 y5 S mem rds buf B0 c0 l0
        ((P 0).2 z0)

/-- The hint section and the seven polynomials accepted: the stage reaches 22097 with the mask words,
    the forward blocks and c̃ in place. -/
theorem decode_accept87 (HS : Hint87Spec) (E : Env3) (impl helper hash fw T : Nat) (C : HostCode87 E impl helper hash fw T)
    (callee : List Nat → Env3) (SC : SelfCall87 E fw callee) (sg : Nat) (hsg : sg < 2^64) (y2 y3 y4 y5 : Nat)
    (S : List Nat) (mem : Nat → Nat) (hmem : ∀ a, mem a < 256) (rds : Nat) (buf : List Nat) (hr : Rows)
    (hn : hintsNoble .l87 (idxOf87 (cdOfL (kHint87 E.toEnv.cd sg))) (cntOf87 (cdOfL (kHint87 E.toEnv.cd sg))) = some hr)
    (hz : ∀ j, j < 7 → ZRange87 (cdOfL (kPoly87 E.toEnv.cd sg j))) :
    ∃ M o, Run E ⟨21637, dstk sg fw y2 y3 y4 y5 S, mem, rds⟩ buf
        ⟨22097, 0x4660 :: y2 :: y3 :: y4 :: 953 :: 0xfdb52ce7 :: y5 :: S, M, 2048⟩ o ∧
      (∀ a, M a < 256) ∧
      (∀ r, r < 8 → ∀ k, (wordAt M (3424 + 32 * r)).testBit k = (hr[r]?.getD (fun _ => false)) k) ∧
      (∀ j, j < 7 → BlockOK (zcoef (cdOfL (kPoly87 E.toEnv.cd sg j))) (readMem M (3680 + 2048 * j) 2048)) ∧
      (∀ i, i < 64 → M (18048 + i) = (E.toEnv.cd (sg + i)).toNat) ∧
      (∀ a, (a < 64 ∨ 96 ≤ a) → (a < 3424 ∨ 18112 ≤ a) → M a = mem a) ∧ wordAt M 64 = 0x8fa0 ∧
      wordAt M 18016 = 64 := by
  obtain ⟨B0, c0, l0, b0, hbits⟩ := (call_hint87 HS E fw callee SC sg).1 hr hn
  obtain ⟨B1, c1, ok1, b1⟩ := (call_poly87 E fw callee SC sg 0).1 (hz 0 (by omega))
  obtain ⟨B2, c2, ok2, b2⟩ := (call_poly87 E fw callee SC sg 1).1 (hz 1 (by omega))
  obtain ⟨B3, c3, ok3, b3⟩ := (call_poly87 E fw callee SC sg 2).1 (hz 2 (by omega))
  obtain ⟨B4, c4, ok4, b4⟩ := (call_poly87 E fw callee SC sg 3).1 (hz 3 (by omega))
  obtain ⟨B5, c5, ok5, b5⟩ := (call_poly87 E fw callee SC sg 4).1 (hz 4 (by omega))
  obtain ⟨B6, c6, ok6, b6⟩ := (call_poly87 E fw callee SC sg 5).1 (hz 5 (by omega))
  obtain ⟨B7, c7, ok7, b7⟩ := (call_poly87 E fw callee SC sg 6).1 (hz 6 (by omega))
  obtain ⟨m0, r1, r2, r3, r4, r5, r6, r7, mc, fr⟩ := d8_read E sg mem B0 B1 B2 B3 B4 B5 B6 B7 l0 ok1.1 ok2.1 ok3.1 ok4.1 ok5.1 ok6.1 ok7.1
  refine ⟨d8 E sg mem B0 B1 B2 B3 B4 B5 B6 B7, B7,
    decode_path87 E impl helper hash fw T C sg hsg y2 y3 y4 y5 S mem rds buf B0 B1 B2 B3 B4 B5 B6 B7 c0 l0 c1 ok1.1 c2 ok2.1 c3 ok3.1 c4 ok4.1 c5 ok5.1 c6 ok6.1 c7 ok7.1,
    d8_lt E sg mem hmem B0 B1 B2 B3 B4 B5 B6 B7 b0 b1 b2 b3 b4 b5 b6 b7, ?_, ?_, mc, fr, d8_fp E sg mem B0 B1 B2 B3 B4 B5 B6 B7,
    d8_len E sg mem B0 B1 B2 B3 B4 B5 B6 B7⟩
  · intro r hr8 k
    have e : wordAt (d8 E sg mem B0 B1 B2 B3 B4 B5 B6 B7) (3424 + 32 * r) = wordN 32 (fun x => B0.getD x 0) (32 * r) := by
      rw [wordAt_eq]
      apply wordN_shift
      intro i hi
      rw [show 3424 + 32 * r + i = 3424 + (32 * r + i) by omega]
      exact m0 _ (by omega)
    rw [e]
    exact hbits r hr8 k
  · intro j hj
    have : j = 0 ∨ j = 1 ∨ j = 2 ∨ j = 3 ∨ j = 4 ∨ j = 5 ∨ j = 6 := by omega
    rcases this with rfl | rfl | rfl | rfl | rfl | rfl | rfl
    · rw [show 3680 + 2048 * 0 = 3680 from rfl, r1]; exact ok1
    · rw [show 3680 + 2048 * 1 = 5728 from rfl, r2]; exact ok2
    · rw [show 3680 + 2048 * 2 = 7776 from rfl, r3]; exact ok3
    · rw [show 3680 + 2048 * 3 = 9824 from rfl, r4]; exact ok4
    · rw [show 3680 + 2048 * 4 = 11872 from rfl, r5]; exact ok5
    · rw [show 3680 + 2048 * 5 = 13920 from rfl, r6]; exact ok6
    · rw [show 3680 + 2048 * 6 = 15968 from rfl, r7]; exact ok7

end MLDSA.KS.H87
